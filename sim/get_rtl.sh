#!/usr/bin/env bash
# Downloads the design under test at the verified commits into ../rtl.
# Usage: bash get_rtl.sh
# Author of the RTL: Nguyen Hung Quan (nguyenquanicd), Apache-2.0.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

BASE="${BASE:-https://github.com/nguyenquanicd}"
HYPERRAM_COMMIT="${HYPERRAM_COMMIT:-2afe959f9e145432a91abe6deceeea1a810aa852}"
LIBRARY_COMMIT="${LIBRARY_COMMIT:-d1256ad5818018479200169dda69f07ef2c10fb4}"

# fetch <repository> <commit>: the files are in $tmp
fetch() {
  tmp="$(mktemp -d)"
  git -C "$tmp" init -q
  git -C "$tmp" fetch -q --depth 1 "$BASE/$1" "$2"
  git -C "$tmp" -c core.autocrlf=false checkout -q FETCH_HEAD
  echo "$1 @ $2"
}

mkdir -p ../rtl/hyperram/csr ../rtl/common

fetch 012_HyperRAM_Controller "$HYPERRAM_COMMIT"
cp "$tmp"/rtl/*.sv ../rtl/hyperram/
cp "$tmp"/rtl/csr/*.sv ../rtl/hyperram/csr/
cp "$tmp/LICENSE" ../rtl/hyperram/LICENSE
rm -rf "$tmp"

fetch VLSIT_OPEN_IP_CORE "$LIBRARY_COMMIT"
cp "$tmp"/000_Common/rtl_cells/VLSIT_CELL_*.sv ../rtl/common/
cp "$tmp"/000_Common/rtl_lib/m_vlsit_{afifo_cell_sync,clk_inv,tie}.sv ../rtl/common/
cp "$tmp/LICENSE" ../rtl/common/LICENSE_COMMON
rm -rf "$tmp"

# Xcelium 25.03 does not accept $countones of a parameter in an elaboration check.
# The same test for a power of two, in the module that only checks parameters:
sed -i -E 's/\$countones\((PARA_[A-Z_]+)\) != 1/(\1 \& (\1 - 1)) != 0/' \
  ../rtl/hyperram/m_vlsit_hyperram_param_chk.sv
