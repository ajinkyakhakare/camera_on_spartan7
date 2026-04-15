`timescale 1ns / 1ps

module vga_sync(
    input clk_25mhz,       // Standard pixel clock for 640x480 @ 60Hz
    output reg hsync,
    output reg vsync,
    output reg video_active,
    output reg [9:0] pixel_x,
    output reg [9:0] pixel_y
);

    // VGA 640x480 @ 60Hz Industry Standard Timings
    localparam H_DISPLAY = 640;
    localparam H_FRONT   = 16;
    localparam H_SYNC    = 96;
    localparam H_BACK    = 48;
    localparam H_TOTAL   = 800;

    localparam V_DISPLAY = 480;
    localparam V_FRONT   = 10;
    localparam V_SYNC    = 2;
    localparam V_BACK    = 33;
    localparam V_TOTAL   = 525;

    initial begin
        pixel_x = 0;
        pixel_y = 0;
        hsync = 0;
        vsync = 0;
        video_active = 0;
    end

    always @(posedge clk_25mhz) begin
        // Horizontal Pixel Counter
        if (pixel_x == (H_TOTAL - 1)) begin
            pixel_x <= 0;
            // Vertical Line Counter
            if (pixel_y == (V_TOTAL - 1))
                pixel_y <= 0;
            else
                pixel_y <= pixel_y + 1;
        end else begin
            pixel_x <= pixel_x + 1;
        end

        // Generate Sync Pulses (Active Low for 640x480)
        hsync <= ~((pixel_x >= (H_DISPLAY + H_FRONT)) && (pixel_x < (H_DISPLAY + H_FRONT + H_SYNC)));
        vsync <= ~((pixel_y >= (V_DISPLAY + V_FRONT)) && (pixel_y < (V_DISPLAY + V_FRONT + V_SYNC)));

        // Generate Active Video Flag (Only true when we are in the visible 640x480 area)
        video_active <= (pixel_x < H_DISPLAY) && (pixel_y < V_DISPLAY);
    end
endmodule