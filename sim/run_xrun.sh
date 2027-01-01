#!/usr/bin/env bash
# Usage: bash run_xrun.sh [test] [seed] [AXI width] [DQ width] [chip selects] [more xrun options]
#   test: reg|init|access|error|order|cmd|timeout|reset|random|full
# Example: bash run_xrun.sh random 5 64 8 2 +ROUNDS=100 +ITEMS=200
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

TEST="${1:-full}"
SEED="${2:-1}"
AXI="${3:-32}"
DQ="${4:-8}"
CS="${5:-1}"

xrun -64bit -sv -uvm -uvmhome CDNS-1.2 -access +rw -timescale 1ns/1ps \
  -coverage functional -covoverwrite \
  -svseed "$SEED" -f filelist.f -top tb_top \
  +define+AXI_W="$AXI" +define+DQ_W="$DQ" +define+NUM_CS="$CS" \
  +UVM_TESTNAME="hr_${TEST}_test" \
  -l "${TEST}_${AXI}_${DQ}_${CS}_${SEED}.log" "${@:6}"
