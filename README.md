# HyperRAM Controller Verification

A UVM 1.2 environment that verifies an open-source HyperRAM controller. An AXI4 manager sends the traffic, an APB4 agent programs the registers, and a HyperRAM model answers on the HyperBus pins.

The design is [012_HyperRAM_Controller](https://github.com/nguyenquanicd/012_HyperRAM_Controller) by Nguyen Hung Quan (Apache License 2.0), with cells of [VLSIT_OPEN_IP_CORE](https://github.com/nguyenquanicd/VLSIT_OPEN_IP_CORE). Both are not part of this repository; `sim/get_rtl.sh` downloads the verified versions. This repository contains the testbench.

## What Is Checked

| Area | Checks |
|---|---|
| Data | Every byte from AXI to the device and back, strobes, read after write |
| Bursts | INCR and WRAP, narrow and unaligned, split at the page, device, buffer and CS# time limit |
| HyperBus | Command, fixed and variable latency, wrapped bursts, write mask, driver conflicts |
| Timing | Each programmed time, clock period and phase, CS# low limit, start-up sequence |
| Order | Three arbitration modes, merging of sequential requests, posted writes |
| Registers | Reset values, bit bash, interrupts, refused APB accesses |
| Errors | DECERR, SLVERR, illegal settings, wrong device ID, device that stops answering |
| Resets | Core reset, APB reset, disable and power loss during traffic |

The [verification plan](docs/VERIFICATION_PLAN.md) links the requirements of the specification to tests, checks and coverage, and lists what is not covered.

## Architecture

```text
hr_*_test
  virtual sequences
  hr_env
    apb_agent  <-> register model (RAL)
      driver, monitor ------> apb_if ------+
    axi_agent                              |
      driver, monitor ------> axi_if ---- DUT ---- hyperbus_if
                                                     |
    hyperram_agent                                   |
      device model (one for each chip select) -------+
      bus monitor -----------------------------------+
    scoreboard       AXI, HyperBus and device content
    timing checker   pins against the programmed registers
    coverage
  hr_sva             rules on the pins
```

- The device model knows nothing about the controller. The bus monitor decodes the pins on its own.
- The scoreboard keeps the history of every byte, so it can tell old data from new data when reads and writes overlap.
- The HyperBus interface models the delay line for the read strobe.

## Files

```text
vip/apb/       apb_if, item, driver, monitor, agent
vip/axi/       axi_if, burst item, driver, monitor, agent
vip/hyperram/  hyperbus_if, device model, bus monitor, agent
ral/           register model and APB adapter
env/           scoreboard, timing checker, coverage, environment
seq/           random setup and virtual sequences
tests/         base test and ten tests
tb/            tb_top.sv, hr_sva.sv
sim/           get_rtl.sh, run_xrun.sh, filelist.f, rtl.f, eda_testbench.sv
docs/          VERIFICATION_PLAN.md
```

## Tests

| Test | Purpose |
|---|---|
| `hr_reg_test` | Reset values, bit bash, interrupt registers, refused accesses |
| `hr_init_test` | Start-up with random timing, illegal settings, device ID, stop and restart |
| `hr_access_test` | Sizes, alignment, borders, latencies, wraps, shortest CS# limit |
| `hr_error_test` | Refused AXI requests, counters and logs |
| `hr_order_test` | Arbitration, read after write, merging, posted writes |
| `hr_cmd_test` | Device registers through the command port |
| `hr_timeout_test` | Device that stops answering, recovery, extra strobe edges |
| `hr_reset_test` | Resets, disable and power loss during traffic |
| `hr_random_test` | Random setup and traffic, `+ROUNDS=<n>` (24) of `+ITEMS=<n>` (60) |
| `hr_full_test` | All of the above in one run (default) |

## Run

With Cadence Xcelium:

```bash
cd sim
bash get_rtl.sh
bash run_xrun.sh full 1            # test, seed
bash run_xrun.sh full 1 64 8 2     # AXI 64 bits, DQ 8 bits, two chip selects
```

`get_rtl.sh` also changes three parameter checks of the design that Xcelium 25.03 does not accept (`$countones` of a parameter). They contain no logic.

On EDA Playground: select UVM 1.2 and Xcelium, paste `sim/eda_testbench.sv` into `testbench.sv`, upload the other files as tabs, and use the run options `-access +rw -coverage functional +UVM_TESTNAME=hr_full_test`.

## Results

Cadence Xcelium 25.03 on EDA Playground, January 1, 2027. `hr_full_test` with seeds 1 to 4 in each build:

| AXI | DQ | Chip selects | Runs passed | AXI bursts | Bus accesses | UVM errors |
|---:|---:|---:|---:|---:|---:|---:|
| 32 | 8 | 1 | 4 of 4 | 11153 | 16200 | 0 |
| 64 | 16 | 1 | 4 of 4 | 12178 | 17805 | 0 |
| 64 | 8 | 2 | 4 of 4 | 12402 | 20065 | 0 |
| 32 | 16 | 2 | 4 of 4 | 11377 | 15246 | 0 |

Functional coverage of a single run is 100% in nine of the eleven groups, and at least 97.8% in the other two. In each build every group reaches 100% in at least one seed. Code coverage was not collected.

These results are for an AXI interface on the core clock (`PARA_AXI_CLK_ASYNC` = 0). The device model is generic; it does not replace a vendor model.

### Injected Faults

Twenty-eight faults were put into a copy of the RTL, one at a time. `hr_full_test` failed for each one (AXI 64, DQ 8, two chip selects, seed 1).

| # | Fault | First found by |
|---:|---|---|
| 1 | Read priority without a limit | Order check |
| 2 | Round robin always prefers reads | Order check |
| 3 | CS# low two clocks too long | Timing checker |
| 4 | Second latency of a refresh ignored | Timing checker |
| 5 | Address does not wrap | Scoreboard |
| 6 | `t_rwr` ignored | Timing checker |
| 7 | Wrapped burst sent as linear | Scoreboard |
| 8 | Write mask ignored | Scoreboard |
| 9 | Hybrid wrap bit not written to CR0 | Timing checker (start-up) |
| 10 | Timeout after half of the time | Timeout check |
| 11 | Word count of the timeout log stays 0 | Log check |
| 12 | Second timeout in the start-up restarts again | Timeout check |
| 13 | AXI requests accepted during the start-up | Timing checker |
| 14 | RESET# low too short | Timing checker |
| 15 | Limit of `t_csm` one too low | Status check |
| 16 | Merging cannot be switched off | Scoreboard |
| 17 | Delay tap always 0 | Timing checker |
| 18 | Read does not wait for an overlapping write | Scoreboard |
| 19 | Wrong ID in the read error log | Log check |
| 20 | B sent too early | Scoreboard |
| 21 | Disable does not wait for open writes | Scoreboard |
| 22 | Interrupt injection works on the level | Register check |
| 23 | Interrupt enable ignored | Interrupt check |
| 24 | CK# always high | Timing checker |
| 25 | Capture overflow not reported | Event check |
| 26 | Latency mismatch not reported | Event check |
| 27 | Automatic restart repeats forever | Timeout check |
| 28 | Lost posted write not reported | Event check |
