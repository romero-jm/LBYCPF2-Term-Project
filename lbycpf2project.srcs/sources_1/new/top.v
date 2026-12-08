`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.12.2026 02:10:27
// Design Name: 
// Module Name: top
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


module top(
    input clk,
    input rst,
    input enter,
    input [3:0] digit,
    output unlocked,
    output locked
    );
    
    localparam [15:0] password = 16'h4236;
    
    wire [15:0] entered;
    wire full;
    wire clr;
    wire wrong;
    wire [1:0] attempts;
    wire match;
    
    assign match = (entered == password);
    
    digit_reg u1(clk,rst,clr,enter,digit,entered,full);
    attempt_counter u2(clk,rst,wrong,attempts);
    lock_fsm u3(clk,rst,full,match,attempts,clr,wrong,unlocked,locked);
endmodule
