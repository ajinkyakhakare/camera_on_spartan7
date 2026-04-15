`timescale 1ns / 1ps

module tb_camera_init;

    reg clk;
    reg reset;
    wire scl;
    wire sda;
    wire init_done;

    // Instantiate the module
    camera_init uut (
        .clk(clk),
        .reset(reset),
        .scl(scl),
        .sda(sda),
        .init_done(init_done)
    );

    // Provide a weak pull-up resistor for the SDA line 
    // (Required for I2C simulation so it doesn't float to 'X')
    pullup(sda);

    // Generate 100 MHz clock (10ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        // Step 1: Apply Reset
        reset = 1;
        #100;
        reset = 0;
        
        $display("Starting I2C Simulation...");

        // Wait for the initialization to finish
        wait (init_done == 1'b1);
        
        $display("Camera Initialization Complete!");
        
        // Let it run a tiny bit longer to see the final signals, then stop
        #20000;
        $stop;
    end

endmodule