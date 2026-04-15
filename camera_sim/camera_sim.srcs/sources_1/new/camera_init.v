`timescale 1ns / 1ps

module camera_init(
    input        clk,
    input        reset,
    output reg   scl,
    inout        sda,
    output reg   init_done
);

    reg [9:0] clk_div = 0;
    reg       i2c_clk = 0;

    always @(posedge clk) begin
        if (clk_div == 499) begin
            i2c_clk <= ~i2c_clk;
            clk_div <= 0;
        end else begin
            clk_div <= clk_div + 1;
        end
    end

    // Native YUV422 Initialization Array
    reg [15:0] rom [0:7];
    initial begin
        rom[0] = 16'h12_80; // COM7: Software reset
        rom[1] = 16'h12_00; // COM7: YUV mode
        rom[2] = 16'h40_C0; // COM15: Normal range 00-FF
        rom[3] = 16'h3A_00; // TSLB: YUYV sequence
        rom[4] = 16'h11_00; // CLKRC: Use XCLK directly
        rom[5] = 16'h0C_00; // COM3: Disable scaling
        rom[6] = 16'h1E_27; // MVFP: Horizontal mirror on
        rom[7] = 16'hFFFF;  // End sentinel
    end

    reg [3:0]  state    = 0;
    reg [5:0]  bit_idx  = 0;
    reg [7:0]  reg_idx  = 0;
    reg [23:0] shift_reg = 0;
    reg [11:0] delay_cnt = 0;
    reg        sda_out  = 1;
    reg        sda_dir  = 1;

    assign sda = sda_dir ? sda_out : 1'bz;
    wire [7:0] device_id = 8'h42;

    localparam  BOOT_DELAY    = 4'd0, FETCH         = 4'd1,
                START_COND    = 4'd2, SHIFT_DATA    = 4'd3,
                CLOCK_HIGH    = 4'd4, WAIT_ACK      = 4'd5,
                ACK_CLOCK     = 4'd6, POST_ACK      = 4'd7,
                STOP_SDA_LOW  = 4'd8, STOP_SCL_HIGH = 4'd9,
                STOP_EXEC     = 4'd10,RESET_DELAY   = 4'd11;

    always @(posedge i2c_clk) begin
        if (reset) begin
            state <= BOOT_DELAY; reg_idx <= 0; init_done <= 0; delay_cnt <= 0;
            scl <= 1; sda_out <= 1; sda_dir <= 1;
        end else begin
            case (state)
                BOOT_DELAY: begin
                    if (delay_cnt < 3000) delay_cnt <= delay_cnt + 1;
                    else begin delay_cnt <= 0; state <= FETCH; end
                end
                FETCH: begin
                    if (rom[reg_idx] == 16'hFFFF) begin
                        init_done <= 1;
                    end else begin
                        shift_reg <= {device_id, rom[reg_idx]};
                        state <= START_COND; scl <= 1; sda_out <= 1; sda_dir <= 1;
                    end
                end
                START_COND: begin sda_out <= 0; state <= SHIFT_DATA; bit_idx <= 23; end
                SHIFT_DATA: begin scl <= 0; sda_out <= shift_reg[bit_idx]; state <= CLOCK_HIGH; end
                CLOCK_HIGH: begin
                    scl <= 1;
                    if (bit_idx % 8 == 0) state <= WAIT_ACK;
                    else begin bit_idx <= bit_idx - 1; state <= SHIFT_DATA; end
                end
                WAIT_ACK:  begin scl <= 0; sda_dir <= 0; state <= ACK_CLOCK; end
                ACK_CLOCK: begin scl <= 1; state <= POST_ACK; end
                POST_ACK: begin
                    scl <= 0; sda_dir <= 1;
                    if (bit_idx == 0) state <= STOP_SDA_LOW;
                    else begin bit_idx <= bit_idx - 1; state <= SHIFT_DATA; end
                end
                // 3-PHASE STOP
                STOP_SDA_LOW: begin scl <= 0; sda_out <= 0; sda_dir <= 1; state <= STOP_SCL_HIGH; end
                STOP_SCL_HIGH: begin scl <= 1; state <= STOP_EXEC; end
                STOP_EXEC: begin
                    sda_out <= 1;
                    if (reg_idx == 0) begin
                        reg_idx <= reg_idx + 1; state <= RESET_DELAY; delay_cnt <= 0;
                    end else begin
                        reg_idx <= reg_idx + 1; state <= FETCH;
                    end
                end
                RESET_DELAY: begin
                    if (delay_cnt < 500) delay_cnt <= delay_cnt + 1;
                    else begin delay_cnt <= 0; state <= FETCH; end
                end
            endcase
        end
    end
endmodule