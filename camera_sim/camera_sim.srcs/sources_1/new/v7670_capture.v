`timescale 1ns / 1ps

module ov7670_capture (
    input  [1:0] debug_mode,  // Physical switches (SW1, SW0)
    input        pclk,
    input        vsync,
    input        href,
    input  [7:0] d,
    
    output reg [16:0] addr, 
    output reg [15:0] dout,
    output reg        we,
    output reg        frame_done_toggle 
);

    // --- SYNCHRONIZERS ---
    reg vsync_s1, vsync_s2;
    reg href_s1,  href_s2;
    reg [7:0] d_s1, d_s2;

    always @(posedge pclk) begin
        vsync_s1 <= vsync; vsync_s2 <= vsync_s1;
        href_s1  <= href;  href_s2  <= href_s1;
        d_s1     <= d;     d_s2     <= d_s1;
    end

    // --- STATE & COUNTERS ---
    reg [9:0] pixel_x;
    reg [9:0] pixel_y;
    reg [1:0] byte_state;
    reg       last_href;
    reg       macropixel_valid;

    reg [7:0] y0_latch, y1_latch, cb_latch, cr_latch;

    // --- BT.601 YUV TO RGB MATH (WITH CHROMA INVERSION FIX) ---
   // --- BT.601 YUV TO RGB MATH (WITH CHROMA INVERSION & YVYU SWAP) ---
    wire [7:0] y_math = (byte_state == 2'd3) ? y0_latch : y1_latch;
    
    // THE FINAL FIX: Swap U and V to map the YVYU byte order to reality
    wire [7:0] u_math = (byte_state == 2'd3) ? d_s2 : cr_latch; 
    wire [7:0] v_math = cb_latch;

    // 1. Cast unsigned 8-bit to signed 10-bit
    wire signed [9:0] y_signed = {2'b00, y_math}; 
    wire signed [9:0] u_signed = {2'b00, u_math};
    wire signed [9:0] v_signed = {2'b00, v_math};

    // 2. Center Chroma AND Rotate Color Wheel 180 Degrees
    wire signed [9:0] cb_off = 10'sd128 - u_signed;
    wire signed [9:0] cr_off = 10'sd128 - v_signed;

    // 3. Multipliers (Result is 20-bit signed)
    wire signed [19:0] r_add  = 20'sd359 * cr_off;
    wire signed [19:0] g_sub1 = 20'sd88  * cb_off;
    wire signed [19:0] g_sub2 = 20'sd183 * cr_off;
    wire signed [19:0] b_add  = 20'sd454 * cb_off;

    // 4. Summation (Cast Y to 12-bit signed, add the shifted offsets)
    wire signed [11:0] y_calc = {3'b000, y_math};
    wire signed [11:0] r_sum  = y_calc + $signed(r_add[19:8]);
    wire signed [11:0] g_sum  = y_calc - $signed(g_sub1[19:8]) - $signed(g_sub2[19:8]);
    wire signed [11:0] b_sum  = y_calc + $signed(b_add[19:8]);

    // 5. Foolproof Saturation 
    wire [7:0] r8 = (r_sum < 0) ? 8'd0 : (r_sum > 255) ? 8'd255 : r_sum[7:0];
    wire [7:0] g8 = (g_sum < 0) ? 8'd0 : (g_sum > 255) ? 8'd255 : g_sum[7:0];
    wire [7:0] b8 = (b_sum < 0) ? 8'd0 : (b_sum > 255) ? 8'd255 : b_sum[7:0];

    // --- OUTPUT MUXING ---
    wire [15:0] rgb565_colour = {r8[7:3], g8[7:2], b8[7:3]};
    wire [15:0] rgb565_bw     = {y_math[7:3], y_math[7:2], y_math[7:3]};
    wire [15:0] test_pattern  = (pixel_x < 106) ? 16'hF800 : (pixel_x < 213) ? 16'h07E0 : 16'h001F;

    wire [15:0] rgb565_out = (debug_mode == 2'b00) ? rgb565_colour :
                             (debug_mode == 2'b01) ? rgb565_bw : test_pattern;

    // --- STATE MACHINE ---
    initial begin
        addr = 0; we = 0; frame_done_toggle = 0;
        pixel_x = 0; pixel_y = 0; byte_state = 0; 
        last_href = 0; macropixel_valid = 0;
    end

    always @(posedge pclk) begin
        last_href <= href_s2;

        if (vsync_s2) begin
            addr <= 0; pixel_x <= 0; pixel_y <= 0;
            byte_state <= 0; macropixel_valid <= 0; we <= 0;
            
        end else if (href_s2) begin
            we <= 0; 
            
            // Read strictly on every valid clock. NO SKIPPING.
            case (byte_state)
                2'd0: begin
                    y0_latch <= d_s2;
                    byte_state <= 2'd1;
                    
                    if (macropixel_valid && pixel_x < 320 && pixel_y < 240) begin
                        we   <= 1;
                        dout <= rgb565_out;
                        addr <= addr + 1;
                        pixel_x <= pixel_x + 1;
                        if (addr == 76799) frame_done_toggle <= ~frame_done_toggle;
                    end
                end
                2'd1: begin
                    cb_latch <= d_s2;
                    byte_state <= 2'd2;
                end
                2'd2: begin
                    y1_latch <= d_s2;
                    byte_state <= 2'd3;
                end
                2'd3: begin
                    cr_latch <= d_s2;
                    byte_state <= 2'd0;
                    macropixel_valid <= 1; 
                    
                    if (pixel_x < 320 && pixel_y < 240) begin
                        we   <= 1;
                        dout <= rgb565_out;
                        addr <= addr + 1;
                        pixel_x <= pixel_x + 1;
                        if (addr == 76799) frame_done_toggle <= ~frame_done_toggle;
                    end
                end
            endcase
            
        end else if (last_href && !href_s2) begin
            we        <= 0;
            byte_state<= 0;
            pixel_x   <= 0;             
            pixel_y   <= pixel_y + 1;   
            macropixel_valid <= 0;
        end else begin
            we <= 0;
        end
    end
endmodule