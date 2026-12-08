`timescale 1ns/1ps

// DO NOT INCLUDE IN FINAL SUBMISSION, JUST FOR TESTING! - JM

module tb_top;

    // ---------------------------------------------------------------
    // PASSWORD DIGITS: change these four if the password in top.v changes
    // (top.v must have: localparam [15:0] PASSWORD = 16'h4236;)
    // ---------------------------------------------------------------
    localparam [3:0] P1 = 4'd4;
    localparam [3:0] P2 = 4'd2;
    localparam [3:0] P3 = 4'd3;
    localparam [3:0] P4 = 4'd6;

    reg clk;
    reg rst;
    reg enter;
    reg [3:0] digit;
    wire unlocked;
    wire locked;

    integer pass_count;
    integer fail_count;
    integer wrong_pulses;   // counts how many times 'wrong' pulsed since last reset

    // Device under test
    top dut (
        .clk(clk),
        .rst(rst),
        .enter(enter),
        .digit(digit),
        .unlocked(unlocked),
        .locked(locked)
    );

    // 10 ns clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Count wrong pulses (should be exactly 1 per failed attempt)
    always @(posedge clk)
        if (dut.wrong === 1'b1)
            wrong_pulses = wrong_pulses + 1;

    // ---------------------------------------------------------------
    // Tasks
    // ---------------------------------------------------------------

    // Hold reset for 2 clocks, then release
    task apply_reset;
    begin
        @(negedge clk);
        rst = 1; enter = 0; digit = 4'd0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        wrong_pulses = 0;
        @(negedge clk);
    end
    endtask

    // Enter ONE digit with a one-clock enter pulse (1 idle clock after it)
    task press;
        input [3:0] d;
    begin
        @(negedge clk);
        digit = d;
        enter = 1;
        @(negedge clk);
        enter = 0;
    end
    endtask

    // Enter 4 digits, then wait for CHECK / WRONG / result to settle
    task enter_code;
        input [3:0] d1, d2, d3, d4;
    begin
        press(d1);
        press(d2);
        press(d3);
        press(d4);
        repeat (5) @(negedge clk);
    end
    endtask

    // Enter 4 digits back-to-back (enter held high, no idle clocks)
    task burst4;
        input [3:0] d1, d2, d3, d4;
    begin
        @(negedge clk); digit = d1; enter = 1;
        @(negedge clk); digit = d2;
        @(negedge clk); digit = d3;
        @(negedge clk); digit = d4;
        @(negedge clk); enter = 0;
        repeat (5) @(negedge clk);
    end
    endtask

    // Compare the outputs and counters with what we expect
    task check_state;
        input [8*44:1] name;
        input exp_u;
        input exp_l;
        input [1:0] exp_att;
        input integer exp_pulses;
    begin
        if (unlocked === exp_u && locked === exp_l &&
            dut.attempts === exp_att && wrong_pulses === exp_pulses)
        begin
            pass_count = pass_count + 1;
            $display("PASS: %0s", name);
        end
        else
        begin
            fail_count = fail_count + 1;
            $display("FAIL: %0s", name);
            $display("      got      unlocked=%b locked=%b attempts=%0d wrong_pulses=%0d",
                     unlocked, locked, dut.attempts, wrong_pulses);
            $display("      expected unlocked=%b locked=%b attempts=%0d wrong_pulses=%0d",
                     exp_u, exp_l, exp_att, exp_pulses);
        end
    end
    endtask

    // ---------------------------------------------------------------
    // Test sequence
    // ---------------------------------------------------------------
    initial begin
        pass_count   = 0;
        fail_count   = 0;
        wrong_pulses = 0;
        clk = 0; rst = 1; enter = 0; digit = 4'd0;

        // T1: state after reset
        apply_reset;
        check_state("T1  after reset: everything off", 0, 0, 0, 0);

        // T2: correct code unlocks
        enter_code(P1, P2, P3, P4);
        check_state("T2  correct code unlocks", 1, 0, 0, 0);

        // T3: unlocked state ignores further input (even a wrong code)
        press(4'd5);
        press(4'd6);
        enter_code(4'd9, 4'd9, 4'd9, 4'd9);
        check_state("T3  unlocked ignores more input", 1, 0, 0, 0);

        // T4: reset from UNLOCKED, then unlock again
        apply_reset;
        check_state("T4a reset from unlocked clears output", 0, 0, 0, 0);
        enter_code(P1, P2, P3, P4);
        check_state("T4b correct code works after reset", 1, 0, 0, 0);

        // T5: one wrong, then correct
        apply_reset;
        enter_code(P1, P2, P3, 4'd5);
        check_state("T5a one wrong code: not locked, attempts=1", 0, 0, 1, 1);
        enter_code(P1, P2, P3, P4);
        check_state("T5b correct after one wrong: unlocks", 1, 0, 1, 1);

        // T6: two wrong, then correct
        apply_reset;
        enter_code(4'd0, 4'd0, 4'd0, 4'd0);
        check_state("T6a first wrong: attempts=1", 0, 0, 1, 1);
        enter_code(4'd5, 4'd6, 4'd7, 4'd8);
        check_state("T6b second wrong: attempts=2, not locked", 0, 0, 2, 2);
        enter_code(P1, P2, P3, P4);
        check_state("T6c correct on 3rd try: unlocks", 1, 0, 2, 2);

        // T7: three wrong codes lock the system
        apply_reset;
        enter_code(4'd9, 4'd9, 4'd9, 4'd9);
        enter_code(4'd8, 4'd8, 4'd8, 4'd8);
        check_state("T7a after two wrong: still not locked", 0, 0, 2, 2);
        enter_code(4'd7, 4'd7, 4'd7, 4'd7);
        check_state("T7b three wrong: LOCKED", 0, 1, 3, 3);

        // T8: locked ignores everything, even the correct code
        enter_code(P1, P2, P3, P4);
        check_state("T8a locked ignores correct code", 0, 1, 3, 3);
        enter_code(4'd0, 4'd0, 4'd0, 4'd0);
        check_state("T8b locked ignores wrong code (no recount)", 0, 1, 3, 3);

        // T9: reset recovers from LOCKED
        apply_reset;
        check_state("T9a reset from locked clears everything", 0, 0, 0, 0);
        enter_code(P1, P2, P3, P4);
        check_state("T9b correct code works after lockout reset", 1, 0, 0, 0);

        // T10: partial entry does nothing until 4 digits are in
        apply_reset;
        press(P1);
        press(P2);
        repeat (3) @(negedge clk);
        check_state("T10a two digits only: no result yet", 0, 0, 0, 0);
        press(P3);
        press(P4);
        repeat (5) @(negedge clk);
        check_state("T10b remaining digits complete the code", 1, 0, 0, 0);

        // T11: reset in the middle of an entry clears the partial code
        apply_reset;
        press(P1);
        press(P2);
        apply_reset;
        check_state("T11a reset mid-entry", 0, 0, 0, 0);
        enter_code(P1, P2, P3, P4);
        check_state("T11b partial code was cleared by reset", 1, 0, 0, 0);

        // T12: a wrong digit in each position is rejected
        apply_reset; enter_code(4'd9, P2, P3, P4);
        check_state("T12a wrong 1st digit", 0, 0, 1, 1);
        apply_reset; enter_code(P1, 4'd9, P3, P4);
        check_state("T12b wrong 2nd digit", 0, 0, 1, 1);
        apply_reset; enter_code(P1, P2, 4'd9, P4);
        check_state("T12c wrong 3rd digit", 0, 0, 1, 1);
        apply_reset; enter_code(P1, P2, P3, 4'd9);
        check_state("T12d wrong 4th digit", 0, 0, 1, 1);

        // T13: right digits, wrong order
        apply_reset; enter_code(P4, P3, P2, P1);
        check_state("T13a reversed code", 0, 0, 1, 1);
        apply_reset; enter_code(P2, P1, P3, P4);
        check_state("T13b first two digits swapped", 0, 0, 1, 1);

        // T14: special values
        apply_reset; enter_code(4'd0, 4'd0, 4'd0, 4'd0);
        check_state("T14a all zeros (0000)", 0, 0, 1, 1);
        apply_reset; enter_code(4'd9, 4'd9, 4'd9, 4'd9);
        check_state("T14b all nines (9999)", 0, 0, 1, 1);
        apply_reset; enter_code(4'd1, 4'd1, 4'd1, 4'd1);
        check_state("T14c repeated digit (1111)", 0, 0, 1, 1);

        // T15: reset clears the attempt counter
        apply_reset;
        enter_code(4'd0, 4'd0, 4'd0, 4'd0);
        enter_code(4'd9, 4'd9, 4'd9, 4'd9);
        check_state("T15a two wrong before reset", 0, 0, 2, 2);
        apply_reset;
        check_state("T15b reset clears attempts", 0, 0, 0, 0);
        enter_code(4'd0, 4'd0, 4'd0, 4'd0);
        enter_code(4'd9, 4'd9, 4'd9, 4'd9);
        check_state("T15c two more wrong: still not locked", 0, 0, 2, 2);
        enter_code(P1, P2, P3, P4);
        check_state("T15d correct code still unlocks", 1, 0, 2, 2);

        // T16: digit input changing without enter is ignored
        apply_reset;
        @(negedge clk); digit = 4'd7;
        @(negedge clk); digit = P1;
        @(negedge clk); digit = P2;
        @(negedge clk); digit = P3;
        @(negedge clk); digit = P4;
        repeat (4) @(negedge clk);
        check_state("T16a digit changes without enter ignored", 0, 0, 0, 0);
        enter_code(P1, P2, P3, P4);
        check_state("T16b correct code still works", 1, 0, 0, 0);

        // T17: back-to-back enter pulses (no idle clock between digits)
        apply_reset;
        burst4(P1, P2, P3, P4);
        check_state("T17a back-to-back correct code", 1, 0, 0, 0);
        apply_reset;
        burst4(P1, P2, P3, 4'd8);
        check_state("T17b back-to-back wrong code", 0, 0, 1, 1);

        // T18: extra digits after the 4th are ignored (enter held high for 6 clocks)
        apply_reset;
        @(negedge clk); digit = P1; enter = 1;
        @(negedge clk); digit = P2;
        @(negedge clk); digit = P3;
        @(negedge clk); digit = P4;
        @(negedge clk); digit = 4'd5;
        @(negedge clk); digit = 4'd6;
        @(negedge clk); enter = 0;
        repeat (5) @(negedge clk);
        check_state("T18 5th and 6th digit ignored", 1, 0, 0, 0);

        // T19: three different wrong codes then lock, then recover
        apply_reset;
        enter_code(P1, P2, P3, 4'd0);
        enter_code(4'd0, P2, P3, P4);
        enter_code(P1, 4'd0, P3, P4);
        check_state("T19a three different wrong codes: LOCKED", 0, 1, 3, 3);
        apply_reset;
        enter_code(P1, P2, P3, P4);
        check_state("T19b recover after lockout", 1, 0, 0, 0);

        // Summary
        $display("--------------------------------------------");
        $display("TOTAL: %0d passed, %0d failed", pass_count, fail_count);
        if (fail_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");
        $display("--------------------------------------------");
        $finish;
    end

endmodule