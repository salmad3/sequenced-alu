#!/bin/sh
# Run from the repository root. Each mutation must fail the expected SAT query.
set -eu

case "$#:$*" in
    0:|1:--mutations) ;;
    *) echo "usage: sh formal/check.sh [--mutations]" >&2; exit 2 ;;
esac

rtl=rtl/sequenced_alu.vhd
out=build/formal
mkdir -p "$out"

synthesize() {
    "${GHDL:-ghdl}" synth --std="${STD:-19}" --out=verilog rtl/datapath.vhd "$1" \
        -e sequenced_alu > "$out/$2.v"
}

prove() {
    "${YOSYS:-yosys}" -p "read_verilog $out/$1.v; script formal/prove.ys" \
        > "$out/$1.log" 2>&1
}

synthesize "$rtl" design
success='SAT proof finished - no model found: SUCCESS!'
if ! prove design || [ "$(grep -c "$success" "$out/design.log")" -ne 2 ] ||
    ! grep -q 'SAT solving finished - model found:' "$out/design.log"; then
    tail -50 "$out/design.log" >&2
    exit 1
fi
echo "Proved reset from arbitrary state and every transition from a legal phase."
echo "Found a full extended-bank cycle. See $out/design.log"

[ "$#" -eq 0 ] && exit 0

reject() {
    name=$1
    log=$out/$name.log
    sed "$2" "$rtl" > "$out/$name.vhd"
    if cmp -s "$rtl" "$out/$name.vhd"; then
        echo "$name mutation no longer matches the RTL" >&2
        exit 1
    fi
    synthesize "$out/$name.vhd" "$name"
    if prove "$name" || ! grep -q 'SAT proof finished - model found: FAIL!' "$log" ||
        [ "$(grep -c "$success" "$log")" -ne "$3" ]; then
        echo "Missing expected counterexample for $name. See $log" >&2
        exit 1
    fi
    echo "Rejected $name. Counterexample in $log"
}

reject gated-reset "s/if reset = '1' then/if reset = '1' and enable = '1' then/" 0
reject masked-a 's/evaluate(a, b, decode(selected), extended)/evaluate(a and x"7F", b, decode(selected), extended)/' 1
