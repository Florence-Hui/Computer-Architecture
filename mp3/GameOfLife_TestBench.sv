`timescale 1ns / 1ps

module GameOfLife_TestBench;
    logic clk;
    logic reset;
    logic dout; 

    // Instantiate the main module
    GameOfLife uut (
        .clk(clk),
        .reset(reset),
        .dout(dout)
    );

    // Generate a 12 MHz clock (83.33 ns period)
    always #41.667 clk = ~clk;

    initial begin
        // Initialize signals
        clk = 0;
        reset = 1; // Active low reset inactive

        // Dump waveforms for GTKWave
        $dumpfile("simulation.vcd");
        $dumpvars(0, GameOfLife_TestBench);

        // Wait a few game ticks to simulate evolution
        // Note: Since game_tick triggers every 3,000,000 clock cycles, 
        // a full simulation takes a long time. For testing the logic, 
        // you may temporarily change the timer_count threshold in LED_test.sv 
        // from 2_999_999 to 10 just for the iverilog simulation.
        #100000; 

        $display("Simulation complete.");
        $finish;
    end
endmodule