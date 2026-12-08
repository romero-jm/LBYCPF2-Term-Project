`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03.12.2026 02:00:33
// Design Name: 
// Module Name: lock_fsm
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


module lock_fsm(
    input clk,
    input rst,
    input full,
    input match,
    input [1:0] attempts,
    output clr,
    output wrong,
    output unlocked,
    output locked
    );
    
    reg[2:0] state;
    
    assign clr = (state == 3'b010);
    assign wrong = (state == 3'b010);
    assign unlocked = (state == 3'b011);
    assign locked = (state == 3'b100);
    
    always @(posedge clk or posedge rst)
    begin
        if (rst)
        begin
            state <= 3'b000;
        end
        
        else
        begin
            case(state)
                3'b000: begin
                    if (full)
                        state <= 3'b001;
                end
                3'b001: begin
                    if (match)
                        state <= 3'b011;
                    else
                        state <= 3'b010;
                end
                3'b010: begin
                    if (attempts == 2)
                        state <= 3'b100;
                    else
                        state <= 3'b000;
                end
                3'b011: begin
                    state <= 3'b011;
                end
                3'b100: begin
                    state <= 3'b100;
                end
            endcase
        end
    end
    
endmodule
