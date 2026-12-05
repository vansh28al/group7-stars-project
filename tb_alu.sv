// Harsh Khanna

`timescale 1ns/1ps

module tb_alu;
    localparam DELAY = 10;

    logic [3:0] a, b, op;
    logic [3:0] y;
    logic       z, c, n;

    int num_tests;
    int num_passed;
    logic show_pass;

    localparam ADD = 4'b0011;
    localparam SUB = 4'b0100;
    localparam AND = 4'b0101;
    localparam OR  = 4'b0110;
    localparam XOR = 4'b0111;
    localparam NOT = 4'b1000;
    localparam SHL = 4'b1001;
    localparam SHR = 4'b1010;
    localparam CMP = 4'b1011;

    // dut
    alu DUT(
        .a(a),
        .b(b),
        .op(op),
        .y(y),
        .z(z),
        .c(c),
        .n(n)
    );

    // checks one test
    task apply_inputs(
        input logic [3:0] in_a,
        input logic [3:0] in_b,
        input logic [3:0] in_op,
        input logic [3:0] expected_y,
        input logic       expected_z,
        input logic       expected_c,
        input logic       expected_n
    );
        a  = in_a;
        b  = in_b;
        op = in_op;
        #(DELAY);

        num_tests += 1;
        if (y !== expected_y || z !== expected_z || c !== expected_c || n !== expected_n) begin
            $display("[Time %0t]: FAIL op=%b a=%b b=%b -- Expected y=%b z=%b c=%b n=%b, got y=%b z=%b c=%b n=%b",
                     $time, in_op, in_a, in_b, expected_y, expected_z, expected_c, expected_n, y, z, c, n);
        end else begin
            num_passed += 1;
            if (show_pass)
                $display("[Time %0t]: PASS op=%b a=%b b=%b -> y=%b z=%b c=%b n=%b",
                         $time, in_op, in_a, in_b, y, z, c, n);
        end
    endtask

    function automatic logic [6:0] model(input logic [3:0] ma, mb, mop);
        logic [4:0] s;
        logic [3:0] my;
        logic       mc;
        begin
            my = 4'b0000;
            mc = 1'b0;
            case (mop)
                ADD: begin s = {1'b0, ma} + {1'b0, mb}; my = s[3:0]; mc = s[4]; end
                SUB: begin s = {1'b0, ma} + {1'b0, ~mb} + 5'd1; my = s[3:0]; mc = s[4]; end
                CMP: begin s = {1'b0, ma} + {1'b0, ~mb} + 5'd1; my = s[3:0]; mc = s[4]; end
                AND: my = ma & mb;
                OR:  my = ma | mb;
                XOR: my = ma ^ mb;
                NOT: my = ~mb;
                SHL: begin my = ma << 1; mc = ma[3]; end
                SHR: begin my = ma >> 1; mc = ma[0]; end
                default: begin my = 4'b0000; mc = 1'b0; end
            endcase
            model = {my, (my == 4'b0000), mc, my[3]};
        end
    endfunction

    int i, j, k;
    logic [6:0] exp;

    initial begin
        $dumpfile("waveform.fst");
        $dumpvars;

        a = 0;
        b = 0;
        op = 0;
        num_tests = 0;
        num_passed = 0;
        show_pass = 1'b1;
        #(DELAY);

        // add tests
        apply_inputs(4'd2,  4'd3,  ADD, 4'd5,  0, 0, 0);
        apply_inputs(4'd9,  4'd8,  ADD, 4'd1,  0, 1, 0);
        apply_inputs(4'd8,  4'd8,  ADD, 4'd0,  1, 1, 0);
        apply_inputs(4'd4,  4'd4,  ADD, 4'd8,  0, 0, 1);

        // sub tests
        apply_inputs(4'd5,  4'd3,  SUB, 4'd2,  0, 1, 0);
        apply_inputs(4'd3,  4'd5,  SUB, 4'd14, 0, 0, 1);
        apply_inputs(4'd7,  4'd7,  SUB, 4'd0,  1, 1, 0);

        apply_inputs(4'd6,  4'd6,  CMP, 4'd0,  1, 1, 0);
        apply_inputs(4'd2,  4'd9,  CMP, 4'd9,  0, 0, 1);

        // logic tests
        apply_inputs(4'b1100, 4'b1010, AND, 4'b1000, 0, 0, 1);
        apply_inputs(4'b0101, 4'b1010, AND, 4'b0000, 1, 0, 0);
        apply_inputs(4'b1100, 4'b1010, OR,  4'b1110, 0, 0, 1);
        apply_inputs(4'b1100, 4'b1010, XOR, 4'b0110, 0, 0, 0);
        apply_inputs(4'b1111, 4'b1111, XOR, 4'b0000, 1, 0, 0);
        apply_inputs(4'b0000, 4'b0101, NOT, 4'b1010, 0, 0, 1);
        apply_inputs(4'b0000, 4'b1111, NOT, 4'b0000, 1, 0, 0);

        // shift tests
        apply_inputs(4'b1001, 4'b0000, SHL, 4'b0010, 0, 1, 0);
        apply_inputs(4'b0101, 4'b0000, SHL, 4'b1010, 0, 0, 1);

        apply_inputs(4'b0001, 4'b0000, SHR, 4'b0000, 1, 1, 0);
        apply_inputs(4'b1010, 4'b0000, SHR, 4'b0101, 0, 0, 0);

        apply_inputs(4'd9, 4'd9, 4'b0000, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b0001, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b0010, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b1100, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b1101, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b1110, 4'd0, 1, 0, 0);
        apply_inputs(4'd9, 4'd9, 4'b1111, 4'd0, 1, 0, 0);

        // test everything
        show_pass = 1'b0;
        for (i = 0; i < 16; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                for (k = 0; k < 16; k = k + 1) begin
                    exp = model(i[3:0], j[3:0], k[3:0]);
                    apply_inputs(i[3:0], j[3:0], k[3:0], exp[6:3], exp[2], exp[1], exp[0]);
                end
            end
        end

        // results
        if (num_passed == num_tests)
            $display("Passed %0d/%0d tests. ALL TESTS PASSED", num_passed, num_tests);
        else
            $display("Passed %0d/%0d tests. %0d FAILED", num_passed, num_tests, num_tests - num_passed);

        $finish;
    end

endmodule
