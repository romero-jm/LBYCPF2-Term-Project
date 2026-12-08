`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03.12.2026 02:00:33
// Design Name: 
// Module Name: attempt_counter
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


module attempt_counter(
    input clk,
    input rst,
    input wrong,
    output reg [1:0] attempts
    );
    
    always @(posedge clk or posedge rst)
    begin
        if (rst)
            attempts <= 2'b00;
        else
        begin
            if (wrong)
            begin
                if (attempts < 3)
                    attempts <= attempts + 1;
            end
        end
    end
endmodule
