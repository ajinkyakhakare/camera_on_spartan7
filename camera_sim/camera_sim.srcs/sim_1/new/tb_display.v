`timescale 1ns / 1ps

module tb_display();

    reg clk_25mhz;
    
    // Wires connecting the modules
    wire hsync, vsync, video_active;
    wire [9:0] pixel_x, pixel_y;
    wire [16:0] bram_read_addr;
    reg  [15:0] fake_bram_data;
    wire [7:0] red, green, blue;

    // 1. Generate 25 MHz Clock
    initial begin
        clk_25mhz = 0;
        forever #20 clk_25mhz = ~clk_25mhz;
    end

    // 2. Instantiate VGA Sync
    vga_sync uut_vga (
        .clk_25mhz(clk_25mhz),
        .hsync(hsync),
        .vsync(vsync),
        .video_active(video_active),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y)
    );

    // 3. Instantiate Pixel Reader
    pixel_reader uut_reader (
        .clk_25mhz(clk_25mhz),
        .vga_x(pixel_x),
        .vga_y(pixel_y),
        .video_active(video_active),
        .bram_read_addr(bram_read_addr),
        .bram_data_in(fake_bram_data),
        .red_out(red),
        .green_out(green),
        .blue_out(blue)
    );

    // 4. Mock the Block RAM with a 3-Color Stripe Pattern
    // We calculate the camera's X coordinate (0-319) to draw vertical stripes
    wire [8:0] fake_cam_x = bram_read_addr % 320; 
    
    always @(posedge clk_25mhz) begin
        if (bram_read_addr < 76800) begin
            if (fake_cam_x < 106)
                fake_bram_data <= 16'hF800; // Stripe 1: Pure Red
            else if (fake_cam_x < 212)
                fake_bram_data <= 16'h07E0; // Stripe 2: Pure Green
            else
                fake_bram_data <= 16'h001F; // Stripe 3: Pure Blue
        end else begin
            fake_bram_data <= 16'h0000;
        end
    end

    // 5. THE RAW DATA DUMP
    integer frame_file;
    integer pixel_count = 0;

    initial begin
        frame_file = $fopen("frame_dump.txt", "w");
        if (frame_file == 0) begin
            $display("ERROR: Could not create output file.");
            $finish;
        end
    end

    always @(posedge clk_25mhz) begin
        if (video_active) begin
            // Write the RGB values to the text file, separated by spaces
            $fdisplay(frame_file, "%d %d %d", red, green, blue);
            pixel_count = pixel_count + 1;

            // Stop simulation exactly when 640x480 pixels are captured
            if (pixel_count == 307200) begin
                $display("SUCCESS: Captured 1 full frame (307,200 pixels)!");
                $fclose(frame_file);
                $finish;
            end
        end
    end

endmodule