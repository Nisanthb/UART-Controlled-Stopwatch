`timescale 1ns / 1ps

module top_tb;

    // Inputs
    reg clk;
    reg reset;
    reg rx;

    // Outputs
    wire tx;
    wire [3:0] D0_AN;
    wire [7:0] D0_SEG;
    wire [3:0] D1_AN;
    wire [7:0] D1_SEG;

    // Internal signals for waveform observation
    wire start_cmd;
    wire pause_cmd;
    wire reset_cmd;
    wire time_cmd;
    wire running;

    wire [6:0] hours;
    wire [5:0] minutes;
    wire [5:0] seconds;
    wire [6:0] centis;

    parameter CLK_FREQ = 100000000;
    parameter BAUD_RATE = 9600;
    parameter BIT_PERIOD = 104167;

    // DUT instantiation
    top #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) DUT (
        .clk(clk),
        .reset(reset),
        .rx(rx),
        .tx(tx),
        .D0_AN(D0_AN),
        .D0_SEG(D0_SEG),
        .D1_AN(D1_AN),
        .D1_SEG(D1_SEG)
    );

    // Access internal signals of top module
    assign start_cmd = DUT.start_cmd;
    assign pause_cmd = DUT.pause_cmd;
    assign reset_cmd = DUT.reset_cmd;
    assign time_cmd  = DUT.time_cmd;
    assign running   = DUT.running;

    assign hours     = DUT.hours;
    assign minutes   = DUT.minutes;
    assign seconds   = DUT.seconds;
    assign centis    = DUT.centis;

    // 100 MHz clock generation
    always #5 clk = ~clk;

    // UART command transmission
    task uart_send;
        input [7:0] data;
        integer i;

        begin
            // Start bit
            rx = 0;
            #BIT_PERIOD;

            // Data bits (LSB first)
            for (i = 0; i < 8; i = i + 1) begin
                rx = data[i];
                #BIT_PERIOD;
            end

            // Stop bit
            rx = 1;
            #BIT_PERIOD;
        end
    endtask

    // UART response reception
    reg [7:0] received_data;
    integer j;

    initial begin
        forever begin
            @(negedge tx);

            #(BIT_PERIOD + BIT_PERIOD/2);

            for (j = 0; j < 8; j = j + 1) begin
                received_data[j] = tx;
                #BIT_PERIOD;
            end

            $write("%c", received_data);
        end
    end

    // Test sequence
    initial begin

        clk = 0;
        reset = 1;
        rx = 1;

        #100;
        reset = 0;

        #1000;

        // Start stopwatch
        uart_send("S");
        #50000000;

        // Pause stopwatch
        uart_send("P");
        #20000000;

        // Request time
        uart_send("T");
        #20000000;

        // Resume stopwatch
        uart_send("S");
        #50000000;

        // Pause stopwatch
        uart_send("P");
        #1000000;

        // Request updated time
        uart_send("T");
        #20000000;

        // Reset stopwatch
        uart_send("R");
        #1000000;

        // Request time after reset
        uart_send("T");
        #20000000;

        $finish;

    end

endmodule