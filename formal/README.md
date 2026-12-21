# Proving one clock edge

The checker compares the entire registered state after a rising edge. A
correct result byte alone would miss a phase that advanced during a stall,
or a borrow bit that survived the next addition.

Run from the repository root with GHDL and Yosys on the path. The reference
run used GHDL 6.1.0 and Yosys 0.72 via the
`yowasp-yosys==0.72.0.0.post1310` Python package.

```sh
sh formal/check.sh
YOSYS=yowasp-yosys sh formal/check.sh --mutations
```

Set `GHDL` and `YOSYS` to the respective executables as needed. Both
commands check the design. The second also reruns the proof against
deliberately faulty copies in `build/formal/`.

## Why one transition suffices

[The proof script](prove.ys) exposes the synthesized phase register as an
observation point. Its driver and the ROM address remain connected.
[The specification](transition.v) computes the schedule by alternating
low and high codes. It decodes each binary opcode directly and takes
borrow from a widened subtraction. It shares no lookup table or ALU
function with the RTL.

Yosys searches for a counterexample to each claim. Solver time 1 holds
the pre-state and sampled inputs. Time 2 holds the next phase, issued code,
result, borrow and valid flag.

1. **Reset.** Assert reset from any binary state, including unused phase
   encodings. The next state must be zero regardless of enable.
2. **Step.** Let the phase be any value from 0 through 8. Leave all other
   state bits and every input unconstrained. The next state must match the
   specification and its phase must stay in range.

Reset establishes the phase invariant and the step preserves it. This
covers arbitrary sequences after reset, including manual overrides,
disabled edges, bank changes and wrapping. The separate example in
`build/formal/design.log` starts at unused phase 15 with valid high.
Reset takes it to phase zero and clears valid. The example then runs a
full automatic cycle through the extended bank, including reserved code 8
and the return to phase zero. Only the example fixes the initial phase.

## Reading a failure

The gated-reset mutation should break the first query when enable is low.
The masked-A mutation leaves reset intact and should break the second query.
For instance, `FF XOR 7F` should produce `80`, but losing the high bit
of A gives `00`. The solver may choose a different example in
`build/formal/masked-a.log`.
The `expected` vector packs phase, issued code, data, borrow and valid
from most to least significant bit. A step counterexample may start with a
combination of old outputs that would never arise after reset.

The checks concern the binary transition relation in GHDL's synthesized
Verilog. They assume one rising-edge clock and reject incompatible register
polarity or wiring. The SAT model advances registers together, so the
printed clock level has no waveform meaning. VHDL metavalues, physical
timing and the correctness of the synthesis tools remain outside this proof.
