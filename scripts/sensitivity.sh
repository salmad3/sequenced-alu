#!/bin/sh
# formal/check.sh generates a faulty top in a separate build directory.
# Check which simulations distinguish it from the reference design.
set -eu
tool=${GHDL:-ghdl}
std=--std=${STD:-19}
mkdir -p build/sensitivity
cd build/sensitivity
"$tool" -a "$std" ../../rtl/datapath.vhd ../formal/masked-a.vhd \
    ../../sim/oracle.vhd ../../sim/exhaustive_tb.vhd ../../sim/trace_tb.vhd \
    ../../sim/interface_tb.vhd

run() {
    "$tool" --elab-run "$std" "$@" --assert-level=error
}

run exhaustive_tb
run trace_tb
cmp trace.csv ../../results/trace.csv

# A compiler or elaboration error must never count as a detected fault.
if run interface_tb -gsweep=true > sweep.log 2>&1 ||
    ! grep -Fq 'pin mismatch after rise rst/en/auto/ext=0100 code=0 a=80 b=00' sweep.log ||
    ! grep -Fq 'expected op/data/borrow/valid=0/80/' sweep.log ||
    ! grep -Fq 'observed=0/00/' sweep.log; then
    cat sweep.log >&2
    exit 1
fi
echo "The package bypasses the wiring. The short trace passed. The sweep rejected 80 + 00."
