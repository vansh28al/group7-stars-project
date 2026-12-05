module control_unit (
	input  logic clk,
	input  logic nRST, // Active-low asynchronous reset
	input  logic [9:0] instr, // 10-bit instruction from ROM (combinational on pc)
	input  logic z, // Zero flag from the flag register
	output logic [3:0] pc, // 4-bit Program Counter (ROM address)
	output logic [1:0] rd_addr, // Destination register address
	output logic [1:0] rs_addr, // Source register address
	output logic [3:0] imm, // 4-bit immediate / jump target
	output logic reg_we, // Register file write enable
	output logic [1:0] wdata_sel, // 0: imm, 1: rs (MOV), 2: ALU result
	output logic [3:0] alu_op, // ALU operation select = opcode ir[9:6]
	output logic [2:0] flag_we, // [0]=Z, [1]=C, [2]=N
	output logic halted, // High when in HALT state
	output logic [1:0] state // FETCH=0, DECODE=1, EXECUTE=2, HALT=3
	);

	localparam logic [3:0] OP_NOP = 4'b0000;
	localparam logic [3:0] OP_LDI = 4'b0001; // Load immediate (rd <- imm4)
	localparam logic [3:0] OP_MOV = 4'b0010; // Move register  (rd <- rs)
	localparam logic [3:0] OP_ADD = 4'b0011;
	localparam logic [3:0] OP_SUB = 4'b0100;
	localparam logic [3:0] OP_AND = 4'b0101;
	localparam logic [3:0] OP_OR = 4'b0110;
	localparam logic [3:0] OP_XOR = 4'b0111;
	localparam logic [3:0] OP_NOT = 4'b1000;
	localparam logic [3:0] OP_SHL = 4'b1001;
	localparam logic [3:0] OP_SHR = 4'b1010;
	localparam logic [3:0] OP_CMP = 4'b1011; // Compare (updates flags, no reg write)
	localparam logic [3:0] OP_JMP = 4'b1100; // Unconditional jump
	localparam logic [3:0] OP_BZ = 4'b1101; // Branch if Z == 1
	localparam logic [3:0] OP_BNZ = 4'b1110; // Branch if Z == 0
	localparam logic [3:0] OP_HLT = 4'b1111; // Halt execution

	// Write-data source select encodings
	localparam logic [1:0] WDATA_IMM = 2'd0;
	localparam logic [1:0] WDATA_RS  = 2'd1;
	localparam logic [1:0] WDATA_ALU = 2'd2;

	typedef enum logic [1:0] {
	FETCH = 2'b00,
	DECODE = 2'b01,
	EXECUTE = 2'b10,
	HALT = 2'b11
	} state_t;

	state_t state_q, next_state;
	assign state = state_q;

	logic [9:0] ir;
	logic [3:0] opcode;
	logic pc_inc;
	logic pc_load;
	logic ir_load;

	assign opcode = ir[9:6];
	assign rd_addr = ir[5:4];
	assign rs_addr = ir[3:2];
	assign imm = ir[3:0];
	assign alu_op = ir[9:6];

	always_ff @(posedge clk or negedge nRST) begin
		if (!nRST) begin
			state_q <= FETCH;
			pc <= 4'b0000;
			ir <= 10'b0;
		end else begin
			state_q <= next_state;
			if (ir_load) begin
				ir <= instr;
			end

			if (pc_load) begin
				pc <= imm;
			end else if (pc_inc) begin
				pc <= pc + 4'd1;
			end
		end
	end

	
	always_comb begin
		next_state = state_q;

		case (state_q)
			FETCH: begin
				next_state = DECODE;
			end

			DECODE: begin
				if (opcode == OP_HLT) begin
					next_state = HALT;
				end else begin
					next_state = EXECUTE;
				end
			end

			EXECUTE: begin
				next_state = FETCH;
			end

			HALT: begin
				next_state = HALT;
			end

			default: begin
				next_state = FETCH;
			end
		endcase
	end

	always_comb begin
		reg_we = 1'b0;
		wdata_sel = WDATA_ALU;
		flag_we = 3'b000;
		pc_load = 1'b0;
		pc_inc = 1'b0;
		ir_load = 1'b0;
		halted = 1'b0;

		case (state_q)
			FETCH: begin
				ir_load = 1'b1;
				pc_inc  = 1'b1;
			end

			DECODE: begin

			end

			EXECUTE: begin
				case (opcode)
					OP_NOP: begin
						// nothing
					end

					OP_LDI: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_IMM;
					end

					OP_MOV: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_RS;
					end

					OP_ADD: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b111;
					end

					OP_SUB: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b111;
					end

					OP_AND: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b101;
					end

					OP_OR: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b101;
					end

					OP_XOR: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b101;
					end

					OP_NOT: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b101;
					end

					OP_SHL: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b111;
					end

					OP_SHR: begin
						reg_we = 1'b1;
						wdata_sel = WDATA_ALU;
						flag_we = 3'b111;
					end

					OP_CMP: begin
						reg_we = 1'b0;
						flag_we = 3'b111;
					end

					OP_JMP: begin
						pc_load = 1'b1;
					end

					OP_BZ: begin
						if (z) begin
							pc_load = 1'b1;
						end
					end

					OP_BNZ: begin
						if (!z) begin
							pc_load = 1'b1;
						end
					end

					default: begin
						// Safe no-op
					end
				endcase
			end

			HALT: begin
				halted = 1'b1;
			end
		endcase
	end

	endmodule

