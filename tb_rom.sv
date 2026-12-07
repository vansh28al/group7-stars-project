// Varun Natarajan

`timescale 1ns/1ps

module tb_rom;
    localparam DELAY = 10;

    logic [3:0] addr;
    logic [9:0] instr;

    int num_tests;
    int num_passed;
    int errors;

    // dut
    rom DUT (
        .addr(addr),
        .instr(instr)
    );

    // checks one address
    task check(input logic [3:0] in_addr, input logic [9:0] expected);
        addr = in_addr;
        #(DELAY);

        num_tests += 1;
        if (instr !== expected) begin
            errors += 1;
            $display("FAIL addr=%0d -- expected %03h, got %03h", in_addr, expected, instr);
        end else begin
            num_passed += 1;
            $display("PASS addr=%0d -> %03h", in_addr, instr);
        end
    endtask

    initial begin
        num_tests = 0;
        num_passed = 0;
        errors = 0;
        addr = 4'd0;
        #(DELAY);

        // demo program (run without +HEX)
        check(4'd0, 10'h040);
        check(4'd1, 10'h053);
        check(4'd2, 10'h064);
        check(4'd3, 10'h071);
        check(4'd4, 10'h0C4);
        check(4'd5, 10'h12C);
        check(4'd6, 10'h384);
        check(4'd7, 10'h3C0);

        // unused entries are NOP
        for (int i = 8; i < 16; i++) check(i[3:0], 10'h000);

        // repeated and out-of-order reads
        check(4'd6, 10'h384);
        check(4'd6, 10'h384);
        check(4'd0, 10'h040);

        $display("-----");
        $display("%0d / %0d tests passed, %0d errors", num_passed, num_tests, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("SOME TESTS FAILED");
        $finish;
    end
endmodule
