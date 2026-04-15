`timescale 1ns / 1ps

module tb_camera_simulation;

    // --- 1. CONFIGURATION ---
    // The Camera is sending 640x480...
    parameter CAM_WIDTH  = 640;
    parameter CAM_HEIGHT = 480;
    parameter CAM_PIXELS = CAM_WIDTH * CAM_HEIGHT; 
    
    // ...But our simulated RAM is only 320x240
    parameter RAM_PIXELS = 320 * 240; // 76,800
    
    // --- 2. SIGNALS ---
    reg pclk;
    reg vsync;
    reg href;
    reg [7:0] d;
    
    wire [16:0] write_addr;
    wire [15:0] write_data;
    wire write_enable;

    // Simulated Dual-Port RAM (Port A Side)
    reg [15:0] sim_ram [0:RAM_PIXELS-1]; 
    reg [7:0] stimulus_rom [0:CAM_PIXELS*2-1]; 

    // --- 3. INSTANTIATE CAPTURE MODULE ---
    ov7670_capture dut (
        .pclk(pclk),
        .vsync(vsync),
        .href(href),
        .d(d),
        .addr(write_addr),
        .dout(write_data),
        .we(write_enable)
    );

    // --- 4. CLOCK GENERATION ---
    initial begin
        pclk = 0;
        forever #10 pclk = ~pclk;
    end

    // --- 5. SIMULATION PROCEDURE ---
    integer i, row, col, file_handle;
    
    initial begin
        // LOAD THE 640x480 IMAGE
        $readmemh("E:/Ishan_vivao/camera_stimulus.txt", stimulus_rom);
        
        vsync = 0; href = 0; d = 0; i = 0; 
        
        $display("Simulating Camera sending 640x480...");
        #100;

        vsync = 1; #500; vsync = 0; #2000; 

        for (row = 0; row < CAM_HEIGHT; row = row + 1) begin
            href = 1; 
            for (col = 0; col < CAM_WIDTH; col = col + 1) begin
                d = stimulus_rom[i]; i = i + 1; #20; 
                d = stimulus_rom[i]; i = i + 1; #20; 
            end
            href = 0; 
            #500; 
        end

        #1000;
        $display("Frame Complete. Dumping 320x240 RAM to file...");
        
        // SAVE THE NEW DOWNSAMPLED OUTPUT
        file_handle = $fopen("E:/Ishan_vivao/verilog_output_320x240.txt", "w");
        
        if (file_handle == 0) begin
            $display("Error: Could not open output file!");
            $stop;
        end

        for (i = 0; i < RAM_PIXELS; i = i + 1) begin
            if (sim_ram[i] !== 16'bx) 
                $fwrite(file_handle, "%h\n", sim_ram[i]);
            else
                $fwrite(file_handle, "0000\n"); 
        end
        $fclose(file_handle);
        
        $display("Done. Run the Python verification script.");
        $stop;
    end

    // --- 6. CAPTURE LOGIC (Mimics FPGA RAM) ---
    always @(posedge pclk) begin
        if (write_enable) begin
            sim_ram[write_addr] <= write_data;
        end
    end

endmodule