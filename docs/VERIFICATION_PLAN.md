# Verification Plan

Design under test: `m_vlsit_hyperram_controller`, an AXI4 subordinate that controls one or two HyperRAM devices and is programmed over APB4. The requirements (`REQ-...`, `ERR-...`) come from the [specification](https://github.com/nguyenquanicd/012_HyperRAM_Controller/blob/2afe959f9e145432a91abe6deceeea1a810aa852/spec/HyperRAM_Controller_Design_Specification.md) in the repository of the design. Expected results come from that specification, never from the RTL.

## Scope

| Area | Status |
|---|---|
| AXI4 reads and writes: INCR and WRAP, narrow, unaligned, partial strobes, four open reads and writes | Verified |
| Burst splitting: page, device border, buffer, `t_csm`, wrap point | Verified |
| Arbitration, read after write, merging, posted writes | Verified |
| Registers, interrupts, APB errors | Verified |
| Start-up, timing registers, device ID | Verified |
| Device register commands | Verified |
| Read timeout, hold, resume, automatic restart, extra strobe edges | Verified |
| Core reset, APB reset, disable, power loss during traffic | Verified |
| AXI 32/64 bits, DQ 8/16 bits, one and two chip selects | Four of the eight combinations, see [Pass Criteria](#pass-criteria) |
| Separate AXI clock (`PARA_AXI_CLK_ASYNC` = 1) | Not covered, its bridge is not built |
| Bandwidth and latency goals (REQ-PERF-001, REQ-PERF-002) | Not covered |
| Other buffer, page and memory sizes; illegal parameters | Not covered |
| Timing of real parts | Not covered, the device model is generic and not from a vendor |
| Scan mode, lint, synthesis, static CDC, code coverage | Not covered |

## Requirements

| Requirement | Meaning | Stimulus | Check |
|---|---|---|---|
| REQ-FUNC-001 | Data reach the device and come back unchanged | All sequences | Scoreboard, device content at the end of traffic |
| REQ-FUNC-002 | B after the data are in the device, or early with `wr_posted` | `hr_order_vseq`, random | Scoreboard, idle pin |
| REQ-FUNC-003 | Arbitration modes, a read waits for an overlapping write | `hr_order_vseq`, random | Order on the bus, at most eight accesses in a row, scoreboard |
| REQ-FUNC-004 | Merging of sequential requests | `hr_order_vseq`, random | Number of bus accesses |
| REQ-IF-001, 002 | AXI4 profile, DECERR and SLVERR | `hr_access_vseq`, `hr_error_vseq`, random | Scoreboard, AXI assertions, no bus access for a refused request |
| REQ-IF-003 | Splitting and wrapped bursts | `hr_access_vseq`: borders, every `blen` with every wrap length | Scoreboard: page, device, buffer, wrapped or linear |
| REQ-CSR-001, 003 | Register access, raw, enable, status, injection | `hr_reg_vseq` | RAL reset and bit-bash sequences, interrupt pin |
| REQ-CSR-002 | Timing counts | Random values in every start | Timing checker |
| REQ-CSR-004, ERR-003 | No start with an illegal field | `hr_init_vseq`: values at both sides of each limit | `cfg_valid`, event, RESET# |
| REQ-CSR-005 | Refused APB accesses | `hr_reg_vseq` | PSLVERR, registers unchanged |
| REQ-CSR-008, REQ-MEM-016, ERR-008 | Read timeout and its log | `hr_timeout_vseq`: first word, later word, register read, start-up | Number of clocks, log, SLVERR |
| REQ-MEM-003, 005 | Limit of the CS# low time | `hr_access_vseq`, random `t_csm` from the smallest legal value to 800 | Timing checker |
| REQ-MEM-004 | `t_cshi`, `t_rwr`, `t_css` | Random values | Timing checker |
| REQ-MEM-006, 011 | Fixed and variable latency | `hr_access_vseq`: 3 to 8 clocks, random refresh | Bus monitor, scoreboard |
| REQ-MEM-008, 009 | Clock period, phase, CK# | Random `ck_div`, `ck_phase`, `ck_diff` | Timing checker, assertions |
| REQ-MEM-010, ERR-009 | Read capture with the delayed RWDS | Random `tap`, extra strobe edges | Scoreboard, tap pins, event |
| REQ-MEM-012 | Two chip selects | Builds with two chip selects | Scoreboard, one chip select at a time |
| REQ-MEM-013, ERR-006 | Device register commands | `hr_cmd_vseq`: during traffic, before the start, with the enable cleared | Command result, device registers |
| REQ-MEM-014, ERR-004 | Device ID | `hr_init_vseq`: right, wrong, not checked | ID register, event |
| REQ-MEM-015, ERR-005 | Other latency written to CR0 | `hr_cmd_vseq` | Event |
| REQ-MEM-017, ERR-010 | Hold, resume, restart, lost posted write | `hr_timeout_vseq` | Status, events, traffic after the recovery |
| REQ-RST-002 | Idle output | All sequences | `a_idle`, `hr_order_vseq` |
| REQ-RST-004, 005 | Reset and start-up sequence | `hr_init_vseq`, `hr_reset_vseq` | Timing checker, no AXI request before the end |
| REQ-RST-006 | APB reset keeps registers and traffic | `hr_reset_vseq` | Register values, scoreboard |
| REQ-PWR-001, ERR-007 | Power loss | `hr_reset_vseq` | RESET#, status, event, new start |

## Environment

- The **AXI agent** is a pipelined manager with random gaps and random BREADY and RREADY.
- The **APB agent** drives the register model (RAL) through an adapter; a predictor updates the model from the monitor.
- The **HyperRAM agent** has one device model for each chip select and a bus monitor. The model decodes the command, counts the latency, applies the write mask, handles wrapped bursts and the CR0, CR1 and ID registers. It can add refresh latency, stop answering, or send extra strobe edges.
- The **interface** of the bus also models the delay line that turns RWDS into the capture clock.
- The **scoreboard** keeps the history of every written byte. The bus must carry each byte once and in order. A read may return the newest data accepted before its address, or later data, but never older data.
- The **timing checker** measures the pins and compares them with the programmed registers. It also checks each step of the start-up.
- The **assertions** check the pins alone: AXI and APB rules, one chip select, no driver conflict, a quiet bus between accesses and during reset.

Checks that need the device content are paused after a timeout, a reset or a power loss, until the lost work is known.

## Coverage

| Group | Content |
|---|---|
| `cg_request` | Direction x burst type, size, alignment, page crossing, wrap length |
| `cg_strobe`, `cg_response` | Strobe patterns, direction x response |
| `cg_wait`, `cg_open` | Wait time of each AXI channel, number of open requests, overlap of a read with a write |
| `cg_access`, `cg_select` | Bus accesses: direction, space, wrapped, latency, length, end at the limit, merged, chip select |
| `cg_setup` | Clock, arbitration, merging, wrap length, delay tap |
| `cg_register` | Read and write of each register, kinds of APB error |
| `cg_event`, `cg_timeout` | Each event with and without its enable, place and recovery of a timeout |

## Pass Criteria

- `hr_full_test` ends without a UVM error or an assertion failure for four seeds in each build: AXI/DQ/chip selects 32/8/1, 64/16/1, 64/8/2 and 32/16/2.
- In each build every coverage group reaches 100% in at least one of the seeds.
- Each fault put into a copy of the RTL makes `hr_full_test` fail.

## Status

All criteria are met. Results are in the [README](../README.md#results). No functional defect was found in the covered area.

Two things differ from a literal reading of the specification or are not stated there. The checks accept both:

- **Power loss:** if an access starts at that moment, CS# can still go low for one clock period, without clock edges, just after RESET# goes low. Section 10 of the specification asks for an inactive CS#. The device is in reset, so no access takes place.
- **Disable during start-up:** RESET# goes low up to one clock period before the CS# of a running access goes high.
