`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03.12.2026 02:00:33
// Design Name: 
// Module Name: digit_reg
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


module digit_reg(
    input clk,
    input rst,
    input clr,
    input enter,
    input [3:0] digit,
    output reg [15:0] entered,
    output reg full
    );
    
    reg [2:0] count;
    
    always @(posedge clk or posedge rst)
    begin
        if (rst || clr)
        begin
            entered <= 16'b0000000000000000;
            full <= 1'b0;
            count <= 3'b000;
        end
        
        else if (enter && !full)
        begin
            case (count)
                3'b000: begin
                    entered[15:12] <= digit;
                    count <= 3'b001;
                end
                3'b001: begin
                    entered[11:8] <= digit;
                    count <= 3'b010;
                end
                3'b010: begin
                    entered[7:4] <= digit;
                    count <= 3'b011;
                end
                3'b011: begin
                    entered[3:0] <= digit;
                    full <= 1'b1;
                end
            endcase
        end
    end
    
endmodule
