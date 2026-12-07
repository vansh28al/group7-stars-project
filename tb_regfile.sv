// Varun Natarajan

`timescale 1ns/1ps

module tb_regfile;
    localparam PERIOD = 10;

    logic       clk, nRST, we;
    logic [1:0] rd_addr, rs_addr;
    logic [3:0] wdata;
    logic [3:0] rd_data, rs_data;
    logic [3:0] r0, r1, r2, r3;

    int num_tests;
    int num_passed;
    int errors;

    // dut
    regfile DUT (
        .clk(clk), .nRST(nRST), .we(we),
        .rd_addr(rd_addr), .rs_addr(rs_addr),
        .wdata(wdata),
        .rd_data(rd_data), .rs_data(rs_data),
        .r0(r0), .r1(r1), .r2(r2), .r3(r3)
    );

    initial clk = 0;
    always #(PERIOD/2) clk = ~clk;

    // checks one value
    task check(input string name, input logic [3:0] got, input logic [3:0] expected);
        num_tests += 1;
        if (got !== expected) begin
            errors += 1;
            $display("FAIL %s -- expected %04b, got %04b", name, expected, got);
        end else begin
            num_passed += 1;
            $display("PASS %s = %04b", name, got);
        end
    endtask

    // checks r0-r3
    task check_all(input string name, input logic [3:0] e0, e1, e2, e3);
        check({name, " r0"}, r0, e0);
        check({name, " r1"}, r1, e1);
        check({name, " r2"}, r2, e2);
        check({name, " r3"}, r3, e3);
    endtask

    // one write, inputs change on the falling edge
    task write(input logic [1:0] addr, input logic [3:0] data, input logic en);
        @(negedge clk);
        rd_addr = addr;
        wdata   = data;
        we      = en;
        @(posedge clk);
        #1;
        we = 1'b0;
    endtask

    // checks both read ports
    task read_check(input string name, input logic [1:0] ra, rb,
                    input logic [3:0] exp_rd, exp_rs);
        rd_addr = ra;
        rs_addr = rb;
        #1;
        check({name, " rd_data"}, rd_data, exp_rd);
        check({name, " rs_data"}, rs_data, exp_rs);
    endtask

    logic [3:0] vals [4];

    initial begin
        num_tests = 0;
        num_passed = 0;
        errors = 0;
        we = 0; rd_addr = 0; rs_addr = 0; wdata = 0;

        // reset
        nRST = 0;
        #(PERIOD);
        check_all("reset", 4'd0, 4'd0, 4'd0, 4'd0);
        for (int i = 0; i < 4; i++)
            read_check($sformatf("reset read %0d", i), i[1:0], i[1:0], 4'd0, 4'd0);
        nRST = 1;
        #(PERIOD);
        check_all("after release", 4'd0, 4'd0, 4'd0, 4'd0);

        // write each register, read back on both ports
        vals[0] = 4'd5; vals[1] = 4'd10; vals[2] = 4'd15; vals[3] = 4'd1;
        for (int i = 0; i < 4; i++) begin
            write(i[1:0], vals[i], 1'b1);
            read_check($sformatf("write R%0d", i), i[1:0], i[1:0], vals[i], vals[i]);
        end
        check_all("all written", 4'd5, 4'd10, 4'd15, 4'd1);

        // ports with different addresses
        read_check("ports R0/R3", 2'd0, 2'd3, 4'd5,  4'd1);
        read_check("ports R3/R0", 2'd3, 2'd0, 4'd1,  4'd5);
        read_check("ports R1/R2", 2'd1, 2'd2, 4'd10, 4'd15);
        read_check("ports R2/R1", 2'd2, 2'd1, 4'd15, 4'd10);

        // we = 0 changes nothing
        for (int i = 0; i < 4; i++) write(i[1:0], 4'b0110, 1'b0);
        check_all("we=0", 4'd5, 4'd10, 4'd15, 4'd1);

        @(negedge clk); we = 0; wdata = 4'b1111; rd_addr = 2'd2;
        repeat (3) @(posedge clk);
        #1;
        check_all("we=0 multi-edge", 4'd5, 4'd10, 4'd15, 4'd1);

        // writing one register leaves the others alone
        write(2'd1, 4'd7, 1'b1);
        check_all("write R1 only", 4'd5, 4'd7, 4'd15, 4'd1);
        write(2'd3, 4'd0, 1'b1);
        check_all("write R3 only", 4'd5, 4'd7, 4'd15, 4'd0);
        write(2'd0, 4'd12, 1'b1);
        check_all("write R0 only", 4'd12, 4'd7, 4'd15, 4'd0);
        write(2'd2, 4'd9, 1'b1);
        check_all("write R2 only", 4'd12, 4'd7, 4'd9, 4'd0);

        // read during write gives the old value until the edge
        @(negedge clk);
        rd_addr = 2'd0; rs_addr = 2'd0; wdata = 4'd3; we = 1;
        #2;
        check("read-during-write rd_data (old)", rd_data, 4'd12);
        check("read-during-write rs_data (old)", rs_data, 4'd12);
        @(posedge clk);
        #1;
        check("after edge rd_data (new)", rd_data, 4'd3);
        check("after edge rs_data (new)", rs_data, 4'd3);
        we = 0;

        // overwrite
        write(2'd0, 4'd8, 1'b1);
        write(2'd0, 4'd2, 1'b1);
        check_all("overwrite R0", 4'd2, 4'd7, 4'd9, 4'd0);

        // async reset, no clock edge
        @(negedge clk);
        we = 0;
        #1 nRST = 0;
        #1;
        check_all("async reset", 4'd0, 4'd0, 4'd0, 4'd0);
        read_check("async reset read", 2'd1, 2'd2, 4'd0, 4'd0);

        // write while reset is held is ignored
        write(2'd1, 4'd6, 1'b1);
        check_all("write during reset", 4'd0, 4'd0, 4'd0, 4'd0);

        // write after reset
        nRST = 1;
        write(2'd2, 4'd11, 1'b1);
        check_all("write after reset", 4'd0, 4'd0, 4'd11, 4'd0);

        $display("-----");
        $display("%0d / %0d tests passed, %0d errors", num_passed, num_tests, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("SOME TESTS FAILED");
        $finish;
    end
endmodule
