`timescale 1ns / 1ps

module top_level(
    input clk_100mhz,
    input btn0,
    input [1:0] sw,      // Physical switches SW1 and SW0
    
    // Camera I/O
    output cam_xclk,
    input  cam_vsync,
    input  cam_pclk,
    input  cam_href,
    input  [7:0] cam_d,
    output cam_pwdn,
    output cam_reset,
    output i2c_scl,
    inout  i2c_sda,
    
    // Debug LEDs
    output led_init_done,
    output led_vsync_blink,
    output led_capture_success,
    
    // HDMI Output Ports
    output hdmi_clk_p,
    output hdmi_clk_n,
    output [2:0] hdmi_tx_p,
    output [2:0] hdmi_tx_n
);

    assign cam_pwdn = 1'b0;
    assign cam_reset = 1'b1;

    wire clk_24mhz, clk_25mhz, clk_250mhz;
    clk_wiz_0 camera_clock_gen (
        .clk_in1(clk_100mhz),
        .clk_out1(clk_24mhz),
        .clk_out2(clk_25mhz),
        .clk_out3(clk_250mhz)
    );
    assign cam_xclk = clk_24mhz;

    camera_init init_block (
        .clk(clk_24mhz),
        .reset(btn0),
        .scl(i2c_scl),
        .sda(i2c_sda),
        .init_done(led_init_done)
    );

    reg vsync_reg;
    initial vsync_reg = 0;
    always @(posedge cam_vsync) vsync_reg <= ~vsync_reg;
    assign led_vsync_blink = vsync_reg;

    wire [16:0] ram_wr_addr;
    wire [15:0] ram_wr_data;
    wire ram_we;
    
    ov7670_capture pixel_grabber (
        .debug_mode(sw),     // Wires the physical switches directly
        .pclk(cam_pclk),
        .vsync(cam_vsync),
        .href(cam_href),
        .d(cam_d),
        .addr(ram_wr_addr),
        .dout(ram_wr_data),
        .we(ram_we),
        .frame_done_toggle(led_capture_success)
    );

    (* ram_style = "block" *) reg [15:0] frame_buffer [0:76799]; 
    reg [15:0] vga_read_data; 
    
    always @(posedge cam_pclk) begin
        if (ram_we) frame_buffer[ram_wr_addr] <= ram_wr_data; 
    end

    wire vga_hsync, vga_vsync, vga_active;
    wire [9:0] vga_x, vga_y;
    vga_sync sync_gen (
        .clk_25mhz(clk_25mhz),
        .hsync(vga_hsync),
        .vsync(vga_vsync),
        .video_active(vga_active),
        .pixel_x(vga_x),
        .pixel_y(vga_y)
    );

    wire [16:0] vga_read_addr;
    wire [7:0] vga_r, vga_g, vga_b;
    pixel_reader display_reader (
        .clk_25mhz(clk_25mhz),
        .vga_x(vga_x),
        .vga_y(vga_y),
        .video_active(vga_active),
        .bram_read_addr(vga_read_addr),
        .bram_data_in(vga_read_data),
        .red_out(vga_r),
        .green_out(vga_g),
        .blue_out(vga_b)
    );

    always @(posedge clk_25mhz) begin
        vga_read_data <= frame_buffer[vga_read_addr];
    end

    hdmi_out tmds_driver (
        .clk_25mhz(clk_25mhz),
        .clk_250mhz(clk_250mhz),
        .red(vga_r),
        .green(vga_g),
        .blue(vga_b),
        .hsync(vga_hsync),
        .vsync(vga_vsync),
        .vde(vga_active),
        .tmds_clk_p(hdmi_clk_p),
        .tmds_clk_n(hdmi_clk_n),
        .tmds_tx_p(hdmi_tx_p),
        .tmds_tx_n(hdmi_tx_n)
    );

endmodule