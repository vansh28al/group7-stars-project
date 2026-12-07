// Varun Natarajan

module regfile (
    input  logic       clk, nRST, we,
    input  logic [1:0] rd_addr, rs_addr,
    input  logic [3:0] wdata,
    output logic [3:0] rd_data, rs_data,       // combinational reads
    output logic [3:0] r0, r1, r2, r3          // debug outputs, always the current values
);

    logic [3:0] regs [4];

    always_ff @(posedge clk or negedge nRST) begin
        if (!nRST) begin
            regs[0] <= 4'd0;
            regs[1] <= 4'd0;
            regs[2] <= 4'd0;
            regs[3] <= 4'd0;
        end else if (we) begin
            regs[rd_addr] <= wdata;
        end
    end

    // reading the register being written gives the old value until the next edge
    assign rd_data = regs[rd_addr];
    assign rs_data = regs[rs_addr];

    assign r0 = regs[0];
    assign r1 = regs[1];
    assign r2 = regs[2];
    assign r3 = regs[3];

endmodule
