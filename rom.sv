// Varun Natarajan

module rom (
    input  logic [3:0] addr,
    output logic [9:0] instr    // combinational read
);

    logic [9:0] mem [16];

`ifndef SYNTHESIS
    string hexfile;
`endif

    initial begin
        // unused entries are NOP
        for (int i = 0; i < 16; i++) mem[i] = 10'h000;

        // demo program, built in so synthesis and the FPGA need no file
        mem[0] = 10'h040;   // LDI R0, 0
        mem[1] = 10'h053;   // LDI R1, 3
        mem[2] = 10'h064;   // LDI R2, 4
        mem[3] = 10'h071;   // LDI R3, 1
        mem[4] = 10'h0C4;   // ADD R0, R1
        mem[5] = 10'h12C;   // SUB R2, R3
        mem[6] = 10'h384;   // BNZ 4
        mem[7] = 10'h3C0;   // HLT

`ifndef SYNTHESIS
        // simulation only: +HEX=<file> replaces the program
        if ($value$plusargs("HEX=%s", hexfile)) $readmemh(hexfile, mem);
`endif
    end

    assign instr = mem[addr];

endmodule
