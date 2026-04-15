`timescale 1ns / 1ps
module hdmi_out(
    input clk_25mhz,
    input clk_250mhz,
    input [7:0] red,
    input [7:0] green,
    input [7:0] blue,
    input hsync,
    input vsync,
    input vde,
    output tmds_clk_p,
    output tmds_clk_n,
    output [2:0] tmds_tx_p,
    output [2:0] tmds_tx_n
);

    wire [9:0] tmds_red, tmds_green, tmds_blue;
    
    tmds_encoder enc_r(.clk(clk_25mhz), .vd(red),   .cd(2'b00),          .vde(vde), .tmds(tmds_red));
    tmds_encoder enc_g(.clk(clk_25mhz), .vd(green), .cd(2'b00),          .vde(vde), .tmds(tmds_green));
    tmds_encoder enc_b(.clk(clk_25mhz), .vd(blue),  .cd({vsync, hsync}), .vde(vde), .tmds(tmds_blue)); // Syncs go on the blue channel!

    reg [9:0] shift_r = 0, shift_g = 0, shift_b = 0;
    reg [3:0] bit_cnt = 0;

    // 10x Oversampling Shift Register
    always @(posedge clk_250mhz) begin
        if (bit_cnt == 9) begin
            shift_r <= tmds_red;
            shift_g <= tmds_green;
            shift_b <= tmds_blue;
            bit_cnt <= 0;
        end else begin
            shift_r <= {1'b0, shift_r[9:1]};
            shift_g <= {1'b0, shift_g[9:1]};
            shift_b <= {1'b0, shift_b[9:1]};
            bit_cnt <= bit_cnt + 1;
        end
    end

    // Xilinx Primitives to convert single-ended signals to Differential Pairs (+ / -)
    OBUFDS obuf_clk (.I(clk_25mhz), .O(tmds_clk_p), .OB(tmds_clk_n));
    OBUFDS obuf_r   (.I(shift_r[0]), .O(tmds_tx_p[2]), .OB(tmds_tx_n[2])); // Channel 2 = Red
    OBUFDS obuf_g   (.I(shift_g[0]), .O(tmds_tx_p[1]), .OB(tmds_tx_n[1])); // Channel 1 = Green
    OBUFDS obuf_b   (.I(shift_b[0]), .O(tmds_tx_p[0]), .OB(tmds_tx_n[0])); // Channel 0 = Blue

endmodule