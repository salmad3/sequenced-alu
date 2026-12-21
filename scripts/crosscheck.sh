#!/bin/sh
# Run the same requests through a second VHDL compiler in separate libraries.
set -eu
tool=${NVC:-nvc}
standard=20${STD:-19}

nvc_run() {
    "$tool" --std="$standard" "$@" -r --exit-severity=error
}

check() (
    work=build/nvc-"$standard"-"$1"
    mkdir -p "$work"
    cd "$work"
    "$tool" --std="$standard" -a -Werror ../../rtl/datapath.vhd "$2" \
        ../../sim/oracle.vhd ../../sim/trace_tb.vhd ../../sim/interface_tb.vhd
    nvc_run -e trace_tb
    cmp ../../results/trace.csv trace.csv
    if [ "$1" = rtl ]; then
        "$tool" --std="$standard" -a -Werror ../../sim/exhaustive_tb.vhd
        nvc_run -e exhaustive_tb
    fi
    sh ../../scripts/expect.sh matrix "$tool" --std="$standard" -e interface_tb \
        -r --exit-severity=error
    sh ../../scripts/expect.sh sweep "$tool" --std="$standard" -e interface_tb \
        -gsweep=true -r --exit-severity=error
)

check rtl ../../rtl/sequenced_alu.vhd
check synth ../netlist.vhd
