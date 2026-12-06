//`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 13:30:56
// Design Name: 
// Module Name: uart_rx
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////



module top #(
    parameter CLK_FREQ = 100000000,
    parameter BAUD_RATE = 9600
)(
    input wire clk,
    input wire reset,
    input wire rx,

    output wire tx,

    output wire [3:0] D0_AN,
    output wire [7:0] D0_SEG,
    output wire [3:0] D1_AN,
    output wire [7:0] D1_SEG
);

    // UART receiver signals
    wire [7:0] rx_data;
    wire rx_valid;

    // Stopwatch signals
    wire running;
    wire [6:0] hours;
    wire [5:0] minutes;
    wire [5:0] seconds;
    wire [6:0] centis;

    wire start_cmd;
    wire pause_cmd;
    wire reset_cmd;
    wire time_cmd;

    // UART transmitter signals
    reg tx_start;
    reg [7:0] tx_data;
    wire tx_busy;

    // Time snapshot
    reg [6:0] snap_hours;
    reg [5:0] snap_minutes;
    reg [5:0] snap_seconds;
    reg [6:0] snap_centis;

    reg [3:0] char_index;
    reg [1:0] tx_state;

    localparam TX_IDLE = 2'd0,
               TX_SEND = 2'd1,
               TX_WAIT_BUSY = 2'd2,
               TX_WAIT_DONE = 2'd3;

    // Decode PC commands
    assign start_cmd = rx_valid && (rx_data == "S");
    assign pause_cmd = rx_valid && (rx_data == "P");
    assign reset_cmd = rx_valid && (rx_data == "R");
    assign time_cmd  = rx_valid && (rx_data == "T");

    // UART Receiver
    uart_rx #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) UART_RX (
        .clk(clk),
        .reset(reset),
        .rx(rx),
        .data_out(rx_data),
        .data_valid(rx_valid)
    );

    // Stopwatch
    stopwatch #(
        .CLK_FREQ(CLK_FREQ)
    ) STOPWATCH (
        .clk(clk),
        .reset(reset),
        .start_cmd(start_cmd),
        .pause_cmd(pause_cmd),
        .reset_cmd(reset_cmd),
        .running(running),
        .hours(hours),
        .minutes(minutes),
        .seconds(seconds),
        .centis(centis),
        .D0_AN(D0_AN),
        .D0_SEG(D0_SEG),
        .D1_AN(D1_AN),
        .D1_SEG(D1_SEG)
    );

    // UART Transmitter
    uart_tx #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) UART_TX (
        .clk(clk),
        .reset(reset),
        .start(tx_start),
        .data_in(tx_data),
        .tx(tx),
        .busy(tx_busy)
    );

    // Select ASCII character for transmission
    function [7:0] get_char;
        input [3:0] index;
        input [6:0] h;
        input [5:0] m;
        input [5:0] s;
        input [6:0] c;

        begin
            case (index)
                0:  get_char = 8'd48 + h / 10;
                1:  get_char = 8'd48 + h % 10;
                2:  get_char = ":";
                3:  get_char = 8'd48 + m / 10;
                4:  get_char = 8'd48 + m % 10;
                5:  get_char = ":";
                6:  get_char = 8'd48 + s / 10;
                7:  get_char = 8'd48 + s % 10;
                8:  get_char = ".";
                9:  get_char = 8'd48 + c / 10;
                10: get_char = 8'd48 + c % 10;
                11: get_char = 8'h0D; // CR
                12: get_char = 8'h0A; // LF
                default: get_char = 8'h20;
            endcase
        end
    endfunction

    // UART response controller
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            snap_hours <= 0;
            snap_minutes <= 0;
            snap_seconds <= 0;
            snap_centis <= 0;

            char_index <= 0;
            tx_state <= TX_IDLE;
            tx_start <= 0;
            tx_data <= 0;
        end else begin
            tx_start <= 0;

            case (tx_state)

                TX_IDLE: begin
                    if (time_cmd) begin
                        snap_hours <= hours;
                        snap_minutes <= minutes;
                        snap_seconds <= seconds;
                        snap_centis <= centis;

                        char_index <= 0;
                        tx_state <= TX_SEND;
                    end
                end

                TX_SEND: begin
                    if (!tx_busy) begin
                        tx_data <= get_char(
                            char_index,
                            snap_hours,
                            snap_minutes,
                            snap_seconds,
                            snap_centis
                        );

                        tx_start <= 1;
                        tx_state <= TX_WAIT_BUSY;
                    end
                end

                TX_WAIT_BUSY: begin
                    if (tx_busy)
                        tx_state <= TX_WAIT_DONE;
                end

                TX_WAIT_DONE: begin
                    if (!tx_busy) begin
                        if (char_index == 12)
                            tx_state <= TX_IDLE;
                        else begin
                            char_index <= char_index + 1;
                            tx_state <= TX_SEND;
                        end
                    end
                end

                default: tx_state <= TX_IDLE;

            endcase
        end
    end

endmodule


