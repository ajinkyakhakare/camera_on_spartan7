`timescale 1ns / 1ps

module pixel_reader(
    input clk_25mhz,
    input [9:0] vga_x,
    input [9:0] vga_y,
    input video_active,
    
    output reg [16:0] bram_read_addr,
    input [15:0] bram_data_in, 
    
    output reg [7:0] red_out,
    output reg [7:0] green_out,
    output reg [7:0] blue_out
);

    wire [8:0] cam_x;
    wire [7:0] cam_y;

    // Pixel Doubling
    assign cam_x = vga_x[9:1]; 
    assign cam_y = vga_y[9:1]; 

    always @(posedge clk_25mhz) begin
        bram_read_addr <= {cam_y, 8'd0} + {cam_y, 6'd0} + cam_x;

        if (video_active) begin
            // STANDARD RGB565 TO RGB888 MAPPING
            red_out   <= {bram_data_in[15:11], 3'b000};
            green_out <= {bram_data_in[10:5],  2'b00};
            blue_out  <= {bram_data_in[4:0],   3'b000};
        end else begin
            red_out   <= 8'd0;
            green_out <= 8'd0;
            blue_out  <= 8'd0;
        end
    end
endmodule