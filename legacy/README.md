# Why only XNOR reached the ALU

Run `make legacy` at the repository root. The tests pass when these
simulation models reproduce the two faults. The modern RTL uses its own
[decoder and arithmetic](../rtl/datapath.vhd).

## Separate clock behavior from decoding

The original schematic connected the state to the decoder and the
decoder to the ALU. Both buses ran in descending bit order, with
`current_state[3..0]` feeding `w[3..0]` and `y[15..0]` feeding
`OP[15..0]`.

The [baseline decoder](baseline_decoder.vhd) maps codes 0–4 to bits
15–11. Code 5 selects nothing. Codes 6–15 select bits 10–1. The ALU
recognizes bits 0–8, and the controller emits only codes 0–8. The
only overlap is code 8, which selects XNOR. Subtraction would need
code 15. No code selects addition.

The [experiment](../sim/legacy_tb.vhd) holds the operands and arithmetic
constant while changing the sequence timing and the decoder mapping.
Both ALU instances receive the same registered operands, `A5` and `3C`.
The [state model](baseline_fsm.vhd) starts at code 0. The test releases
hold with advance low before enabling it on rising edges.

| When the state advances | Codes sampled on rising edges | Baseline mapping | Code *k* selects bit *k* |
| --- | --- | --- | --- |
| Both edges | 0 8 7 6 5 1 2 3 4 | XNOR | All nine |
| Rising edges only | 0 1 8 2 7 3 6 4 5 | XNOR | All nine |

With the baseline mapping, XNOR returns `66` on the second sample of the
first run and the third sample of the second run. The other results are
zero. After remapping, every operation has a distinct result for this
operand pair. In code order, the bytes are `E1 69 5A DB 42 24 BD 99 66`.

The old controller reacted to changes on either clock or hold. In the
second run the bench sets advance low before each falling edge. Releasing
hold while advance is high can also step the model without a clock edge.
This behavior describes the simulation. The old Quartus build failed,
so there is no working board baseline for the combined circuit.

## Isolate the flag fault

The decoder cannot issue a subtraction followed by an addition.
The [compatibility test](../sim/compatibility_tb.vhd) bypasses it by
supplying one-hot masks directly to the [baseline ALUs](baseline_alu.vhd)
and the new datapath function.

For every pair of byte operands the test subtracts, adds and then
checks the remaining defined codes. All result bytes agree. Whenever
A is smaller than B, subtraction raises borrow and the baseline addition
leaves it high. There are 256 × 255 / 2 = 32,640 such pairs. The count
applies to this instruction order. The new addition clears borrow on
every pair.

## What the models preserve

These files reconstruct the arithmetic, decoder, state and input-register
behavior from earlier coursework. The original project files are private.
The public tests use the models throughout.

Before publication, a separate local comparison with GHDL and NVC checked
the models against the earlier sources. A missing semicolon in the second
ALU needed repair before simulation. Both simulators agreed on data and
flags for every defined operation and byte pair in the order above, as
well as the binary decoder table and the sampled control and register
transitions. The comparison excluded the extended bank’s don't-care
code 8, unsettled signals and physical timing. It requires the private
sources and is separate from the reproducible checks in this repository.
