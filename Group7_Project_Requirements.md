# Group 7 Mini CPU: Project Requirements

**Course project:** VIP STARS CDS, Fall 2026, Group 7
**Team:** Vansh Alawat, Varun, Shaunabh, Harsh
**Key dates:** Presentation **Thu 12/10**. Final report **Fri 12/18**.

> **How to use this document with Claude (or any AI assistant):**
> 1. Upload or paste this whole file.
> 2. Tell it your name and your role from Section 3.
> 3. Ask it to help you build and test *your* module so it matches the interface in Section 4 exactly.
>
> The interfaces below are fixed. A module that works on its own but uses different port names, widths or behavior will not plug into the CPU. If anything here is unclear, ask Vansh before changing it. Follow the course's policy on AI help and describe in your report what you wrote and what you used help for.

---

## 1. What we are building

A small 4-bit processor in SystemVerilog:

- 4-bit data, four registers (R0–R3), a 4-bit program counter, a 16-entry × 10-bit instruction ROM.
- 16 instructions. Every instruction takes 3 clock cycles: **FETCH, DECODE, EXECUTE**. HLT stops the CPU in a fourth state, **HALT**.
- No data memory. Flags Z, C, N.
- The demo program multiplies 3 × 4 by repeated addition and leaves **R0 = 12**.

Blocks: ALU, register file, instruction ROM, control unit (PC, instruction register, FSM, decoder), top level.

---

## 2. Instruction set (the spec every module must follow)

Instructions are 10 bits.

| Type | bits [9:6] | bits [5:4] | bits [3:2] | bits [1:0] |
|---|---|---|---|---|
| R-type | opcode | rd | rs | unused (0) |
| I-type (LDI) | opcode | rd | imm4 = bits [3:0] | |
| Jump | opcode | unused (0) | target = bits [3:0] | |
| SHL / SHR | opcode | rd | unused (0) | |

| Opcode | Mnemonic | Operation | Flags updated |
|---|---|---|---|
| 0000 | NOP | nothing | none |
| 0001 | LDI rd, imm4 | rd ← imm4 | none |
| 0010 | MOV rd, rs | rd ← rs | none |
| 0011 | ADD rd, rs | rd ← rd + rs | Z, C, N |
| 0100 | SUB rd, rs | rd ← rd − rs, computed as rd + ~rs + 1 | Z, C, N |
| 0101 | AND rd, rs | rd ← rd & rs | Z, N |
| 0110 | OR rd, rs | rd ← rd \| rs | Z, N |
| 0111 | XOR rd, rs | rd ← rd ^ rs | Z, N |
| 1000 | NOT rd, rs | rd ← ~rs | Z, N |
| 1001 | SHL rd | rd ← rd << 1; C = old bit 3 | Z, C, N |
| 1010 | SHR rd | rd ← rd >> 1 (logical); C = old bit 0 | Z, C, N |
| 1011 | CMP rd, rs | computes rd − rs; **no write** | Z, C, N |
| 1100 | JMP target | PC ← target | none |
| 1101 | BZ target | if Z = 1, PC ← target | none |
| 1110 | BNZ target | if Z = 0, PC ← target | none |
| 1111 | HLT | stop | none |

**Flag rules.** Z = 1 if the 4-bit result is `0000`. N = bit 3 of the result. C = carry out of the 4-bit add. For SUB and CMP, **C = 1 means no borrow** (rd ≥ rs as unsigned numbers). AND, OR, XOR and NOT leave C **unchanged**. Flags are only changed by the instructions marked above.

**Worked examples.**
- ADD: 9 + 8 = 17, result 0001, C = 1, Z = 0, N = 0.
- SUB: 5 − 3 → 0101 + 1100 + 1 = 10010, result 0010, C = 1. And 3 − 5 → 0011 + 1010 + 1 = 01110, result 1110, C = 0.
- SHL on 1001 → 0010, C = 1. SHR on 0001 → 0000, C = 1, Z = 1.

---

## 3. Who owns what

| Owner | Deliverable | Files |
|---|---|---|
| **Harsh** | ALU and flag logic, with its own testbench | `alu.sv`, `tb_alu.sv` |
| **Varun** | Register file and instruction ROM, each with a testbench | `regfile.sv`, `rom.sv`, `tb_regfile.sv`, `tb_rom.sv` |
| **Vansh** | Control unit (PC, IR, FSM, decoder), top-level integration, system test | `control_unit.sv`, `cpu_top.sv`, `tb_cpu.sv` |
| **Shaunabh** | Synthesis (Yosys + FreePDK45), FPGA demo plan, slide deck and report assembly | synthesis script + report, FPGA plan, slides |

Everyone also writes their own section of the final report and reviews one teammate's module.

### Schedule (proposed; Vansh to confirm)

| Date | What must be done |
|---|---|
| Fri 12/4, 11:59 pm | Harsh and Varun deliver their modules **and passing testbenches** to Vansh |
| Sun 12/6 | Vansh finishes the control unit and runs the integrated CPU |
| Mon 12/7 | Shaunabh has the synthesis report (area and timing) and the FPGA plan |
| Tue 12/8 | Slides complete and rehearsed |
| Thu 12/10 | Presentation |
| Fri 12/18 | Final report |

---

## 4. Module interfaces (exact port names and widths)

Use these names exactly. Use asynchronous active-low reset `nRST` and give every output a default value so no latches are created.

### 4.1 ALU: `alu` (Harsh)

```systemverilog
module alu (
    input  logic [3:0] a, b, op,   // a = rd value, b = rs value, op = instruction opcode
    output logic [3:0] y,
    output logic       z, c, n     // flags computed from this result
);
```

Purely combinational. `z = (y == 0)`, `n = y[3]`. Behavior by `op`:

| op | y | c |
|---|---|---|
| 0011 ADD | a + b (low 4 bits) | carry out |
| 0100 SUB, 1011 CMP | a + ~b + 1 (low 4 bits) | carry out |
| 0101 AND | a & b | 0 |
| 0110 OR | a \| b | 0 |
| 0111 XOR | a ^ b | 0 |
| 1000 NOT | ~b | 0 |
| 1001 SHL | {a[2:0], 1'b0} | a[3] |
| 1010 SHR | {1'b0, a[3:1]} | a[0] |
| anything else | 0 | 0 |

The control unit decides which flags actually get stored. The ALU only reports them.

### 4.2 Register file: `regfile` (Varun)

```systemverilog
module regfile (
    input  logic       clk, nRST, we,
    input  logic [1:0] rd_addr, rs_addr,
    input  logic [3:0] wdata,
    output logic [3:0] rd_data, rs_data,       // combinational reads
    output logic [3:0] r0, r1, r2, r3          // debug outputs, always the current values
);
```

Four 4-bit registers, reset to 0. Write happens at the clock edge when `we` is 1, into the register addressed by `rd_addr`. Reads are combinational. Reading the register being written returns the old value until the next edge.

### 4.3 Instruction ROM: `rom` (Varun)

```systemverilog
module rom (
    input  logic [3:0] addr,
    output logic [9:0] instr    // combinational read
);
```

Sixteen 10-bit entries. Unused entries are `000` (NOP). The ROM must contain the demo program (Section 6). For simulation, the shared test setup loads the contents from a hex file with `+HEX=<file>`. For synthesis and the FPGA, the demo program must also be available as a built-in default (an `initial` block or a constant table) so the design works without a file.

### 4.4 Control unit: `control_unit` (Vansh)

```systemverilog
module control_unit (
    input  logic clk, nRST,
    input  logic [9:0] instr,        // ROM output for address pc
    input  logic z,                  // Z flag
    output logic [3:0] pc,
    output logic [1:0] rd_addr, rs_addr,
    output logic reg_we,
    output logic [1:0] wdata_sel,    // 0 = imm, 1 = rs value (MOV), 2 = ALU result
    output logic [3:0] imm,
    output logic [3:0] alu_op,       // the opcode, ir[9:6]
    output logic [2:0] flag_we,      // [0] = Z, [1] = C, [2] = N
    output logic halted,
    output logic [1:0] state         // FETCH=0, DECODE=1, EXECUTE=2, HALT=3
);
```

### 4.5 Top level: `cpu_top` (Vansh)

Wires the ROM (address = `pc`), control unit, ALU (`a = rd_data`, `b = rs_data`), register file, a write-data mux selected by `wdata_sel`, and the three flag registers updated when `flag_we` bits are set.

---

## 5. Control-unit behavior (so everyone knows what to expect from it)

- **FETCH:** instruction register ← `instr`, PC ← PC + 1.
- **DECODE:** nothing is written. If the opcode is 1111, go to HALT, otherwise EXECUTE.
- **EXECUTE:** the register write, flag update or PC load happens, then back to FETCH.
- **HALT:** stays until reset.
- `reg_we` is set for LDI, MOV, ADD, SUB, AND, OR, XOR, NOT, SHL, SHR (not CMP, NOP, jumps, HLT).
- `flag_we`: ADD, SUB, CMP, SHL, SHR = `111`. AND, OR, XOR, NOT = `101`. All others = `000`.
- Cycle count: an instruction takes 3 clock cycles. The CPU reaches HALT after `3 × (instructions executed) + 2` clock edges.

---

## 6. Demo program and the answer every correct CPU must give

| Addr | Assembly | Hex | Meaning |
|---|---|---|---|
| 0 | LDI R0, 0 | 040 | total = 0 |
| 1 | LDI R1, 3 | 053 | number to add |
| 2 | LDI R2, 4 | 064 | loop counter |
| 3 | LDI R3, 1 | 071 | constant 1 |
| 4 | ADD R0, R1 | 0C4 | total += 3 *(loop starts)* |
| 5 | SUB R2, R3 | 12C | counter −= 1, sets Z when it reaches 0 |
| 6 | BNZ 4 | 384 | repeat until the counter is 0 |
| 7 | HLT | 3C0 | stop |

**Correct result:** R0 = 12, R1 = 3, R2 = 0, R3 = 1; flags Z = 1, C = 1, N = 0; 16 instructions executed; HALT reached after **50** clock edges.

---

## 7. How each person tests their module

1. **Write your own testbench** for your module (`tb_alu.sv`, `tb_regfile.sv`, `tb_rom.sv`). It must be self-checking: it prints a clear PASS or FAIL for each case and an error count at the end.
2. **ALU tests must include:** ADD with and without carry; SUB with no borrow, with borrow, and giving zero; AND, OR, XOR, NOT; SHL when bit 3 is 1 and 0; SHR when bit 0 is 1 and 0; and Z and N for results of zero and for results with bit 3 set.
3. **Register file tests must include:** reset to zero; writing each register and reading it back through both ports; a write with `we = 0` changes nothing; writing one register leaves the others unchanged.
4. **ROM tests must include:** every demo address returns the right word, and unused addresses return `000`.
5. **System test:** Vansh will share a test folder with a testbench and three programs. Put your module in that folder in place of the stand-in with the same name and run `bash run.sh`. All three programs must print PASS.

Compile with Verilator on asicfab, for example: `verilator --binary --timing --top-module tb_alu tb_alu.sv alu.sv`.

---

## 8. Definition of done for the project

- [ ] `alu.sv`, `regfile.sv`, `rom.sv` pass their own testbenches and the system test
- [ ] `control_unit.sv` and `cpu_top.sv` run the demo and give R0 = 12
- [ ] All three test programs print PASS
- [ ] Yosys + FreePDK45 synthesis report for the CPU (area and timing)
- [ ] FPGA / simulator demo plan: single-step clock button, reset button, register select switches, LEDs or 7-segment for the value, PC and state shown
- [ ] Block diagram, instruction table and FSM diagram in the slides and report
- [ ] Presentation 12/10 and final report 12/18, each person's section written by that person
- [ ] Every code file has the author's name in a comment at the top

## 9. Prompt you can give Claude along with this file

> I am \<name\> on Group 7 and my role is \<role from Section 3\>. Using this requirements file, help me build and test my module so its ports and behavior match Section 4 exactly. Walk me through it step by step, and check my code against the spec and my testbench against the cases in Section 7.
