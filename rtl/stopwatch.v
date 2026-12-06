`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 18.11.2026 22:17:45
// Design Name: 
// Module Name: stopwatch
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



module stopwatch #(
    parameter CLK_FREQ = 100000000
)(
    input wire clk,
    input wire reset,
    input wire start_cmd,
    input wire pause_cmd,
    input wire reset_cmd,

    output reg running,
    output reg [6:0] hours,
    output reg [5:0] minutes,
    output reg [5:0] seconds,
    output reg [6:0] centis,

    output wire [3:0] D0_AN,
    output wire [7:0] D0_SEG,
    output wire [3:0] D1_AN,
    output wire [7:0] D1_SEG
);

    localparam TICK_COUNT = CLK_FREQ / 100;
    reg [31:0] tick_counter;

    always @(posedge clk or posedge reset) begin
        if (reset) 
            begin
                tick_counter <= 0;
                hours <= 0;
                minutes <= 0;
                seconds <= 0;
                centis <= 0;
                running <= 0;
            end 
        else if (reset_cmd) 
            begin
                tick_counter <= 0;
                hours <= 0;
                minutes <= 0;
                seconds <= 0;
                centis <= 0;
                running <= 0;
            end 
        else 
        begin
            if (start_cmd)
                running <= 1;
            else if (pause_cmd)
                running <= 0;

            if (running && !pause_cmd) begin
                if (tick_counter == TICK_COUNT - 1) begin
                    tick_counter <= 0;

                    if (centis == 99) begin
                        centis <= 0;

                        if (seconds == 59) begin
                            seconds <= 0;

                            if (minutes == 59) begin
                                minutes <= 0;

                                if (hours == 99)
                                    hours <= 0;
                                else
                                    hours <= hours + 1;
                            end else
                                minutes <= minutes + 1;
                        end else
                            seconds <= seconds + 1;
                    end else
                        centis <= centis + 1;
                end else
                    tick_counter <= tick_counter + 1;
            end
        end
    end

    // Display 0: HHMM
    seven_segment_driver #(
        .CLK_FREQ(CLK_FREQ)
    ) display0 (
        .clk(clk),
        .reset(reset),
        .digit3(hours / 10),
        .digit2(hours % 10),
        .digit1(minutes / 10),
        .digit0(minutes % 10),
        .dp_mask(4'b1011),
        .an(D0_AN),
        .seg(D0_SEG)
    );

    // Display 1: SSCC
    seven_segment_driver #(
        .CLK_FREQ(CLK_FREQ)
    ) display1 (
        .clk(clk),
        .reset(reset),
        .digit3(seconds / 10),
        .digit2(seconds % 10),
        .digit1(centis / 10),
        .digit0(centis % 10),
        .dp_mask(4'b1011),
        .an(D1_AN),
        .seg(D1_SEG)
    );

endmodule


// Four-digit multiplexed 7-segment driver
// seg[7] = decimal point
// seg[6:0] = gfedcba
// Active-low outputs

module seven_segment_driver #(
    parameter CLK_FREQ = 100000000
)(
    input wire clk,
    input wire reset,

    input wire [3:0] digit3,
    input wire [3:0] digit2,
    input wire [3:0] digit1,
    input wire [3:0] digit0,
    input wire [3:0] dp_mask,

    output reg [3:0] an,
    output reg [7:0] seg
);

    localparam SCAN_COUNT = CLK_FREQ / 4000;

    reg [31:0] scan_counter;
    reg [1:0] digit_select;
    reg [3:0] current_digit;
    reg current_dp;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            scan_counter <= 0;
            digit_select <= 0;
        end else begin
            if (scan_counter == SCAN_COUNT - 1) begin
                scan_counter <= 0;
                digit_select <= digit_select + 1;
            end else
                scan_counter <= scan_counter + 1;
        end
    end

    always @(*) begin
        case (digit_select)
            2'd0: begin
                an = 4'b1110;
                current_digit = digit0;
                current_dp = dp_mask[0];
            end

            2'd1: begin
                an = 4'b1101;
                current_digit = digit1;
                current_dp = dp_mask[1];
            end

            2'd2: begin
                an = 4'b1011;
                current_digit = digit2;
                current_dp = dp_mask[2];
            end

            default: begin
                an = 4'b0111;
                current_digit = digit3;
                current_dp = dp_mask[3];
            end
        endcase

        case (current_digit)
            4'd0: seg[6:0] = 7'b1000000;
            4'd1: seg[6:0] = 7'b1111001;
            4'd2: seg[6:0] = 7'b0100100;
            4'd3: seg[6:0] = 7'b0110000;
            4'd4: seg[6:0] = 7'b0011001;
            4'd5: seg[6:0] = 7'b0010010;
            4'd6: seg[6:0] = 7'b0000010;
            4'd7: seg[6:0] = 7'b1111000;
            4'd8: seg[6:0] = 7'b0000000;
            4'd9: seg[6:0] = 7'b0010000;
            default: seg[6:0] = 7'b1111111;
        endcase

        seg[7] = current_dp;
    end

endmodule
