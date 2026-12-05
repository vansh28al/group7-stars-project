// Harsh Khanna

module alu_full_adder(
    input  logic a,
    input  logic b,
    input  logic cin,
    output logic s,
    output logic cout
);
    assign s    = a ^ b ^ cin;
    assign cout = (a & b) | ((a ^ b) & cin);
endmodule

module alu(
    input  logic [3:0] a, b, op,
    output logic [3:0] y,
    output logic       z, c, n
);
    localparam ADD = 4'b0011;
    localparam SUB = 4'b0100;
    localparam AND = 4'b0101;
    localparam OR  = 4'b0110;
    localparam XOR = 4'b0111;
    localparam NOT = 4'b1000;
    localparam SHL = 4'b1001;
    localparam SHR = 4'b1010;
    localparam CMP = 4'b1011;

    logic       sub;
    logic [3:0] b_in;
    logic [4:0] carry;
    logic [3:0] sum;

    assign sub      = (op == SUB) || (op == CMP);
    assign b_in     = sub ? ~b : b;
    assign carry[0] = sub;

    // adder
    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : fa_stage
            alu_full_adder fa_inst (
                .a(a[i]),
                .b(b_in[i]),
                .cin(carry[i]),
                .s(sum[i]),
                .cout(carry[i+1])
            );
        end
    endgenerate

    // output logic
    always_comb begin
        y = 4'b0000;
        c = 1'b0;

        case (op)
            ADD, SUB, CMP: begin
                y = sum;
                c = carry[4];
            end
            AND: y = a & b;
            OR:  y = a | b;
            XOR: y = a ^ b;
            NOT: y = ~b;
            SHL: begin
                y = {a[2:0], 1'b0};
                c = a[3];
            end
            SHR: begin
                y = {1'b0, a[3:1]};
                c = a[0];
            end
            default: begin
                y = 4'b0000;
                c = 1'b0;
            end
        endcase
    end

    // flags
    assign z = (y == 4'b0000);
    assign n = y[3];

endmodule
