# Sequenced ALU

An 8-bit arithmetic logic unit in VHDL. Supply an operation code on
each clock edge or let the sequencer step through a repeating pattern.

The starting point was a puzzle in an old lab schematic. In simulation,
the controller visited every state, but only XNOR reached the ALU.
Changing the clock sequence moved XNOR to a different cycle. Changing
the decoder made all nine operations reachable.

[Reproduce the decoder experiment](legacy/) · [Browse the operations](docs/operations.md) · [Read the proof](formal/)

## When a correct result carries the wrong flag

At 25 ns, subtracting 2 from 1 wraps the result to `FF` and raises
borrow. At 35 ns, adding those same inputs returns `03` and clears the
flag. The original arithmetic circuit also returned `03`, but it left
borrow high.

![Borrow pulses at 25 and 45 ns. At 55 ns the result holds and both flags clear.](results/trace.svg)

The trace shows the corrected circuit. At 55 ns the result bus still
reads `FF`, but `valid` is low. The sequencer resumes at XNOR on the
next edge. [Inspect the samples](results/trace.csv) or [read the testbench](sim/trace_tb.vhd).

## Run the design

Use GNU Make and [GHDL](https://github.com/ghdl/ghdl/releases/tag/v6.1.0) with
synthesis support. Run these commands from the repository root.

```sh
make trace       # Write build/trace.vcd and build/rtl/trace.csv
make legacy      # Reproduce the decoder and borrow faults
make check       # Check the RTL and the synthesized VHDL
```

The default is VHDL-2019. Use `make check STD=08` for VHDL-2008.
The [full verification run](docs/verification.md) adds NVC, a second
simulator, and a Yosys proof of the registered state after each clock edge.

One test deliberately disconnects the high bit of input A. The arithmetic
test bypasses that wire, and the short trace never sets the bit. The
registered input sweep catches the fault at `80 + 00`, when the circuit
returns `00` instead of `80`.

## Interface

Assert `reset` for at least one rising edge before use. The
[sequencer](rtl/sequenced_alu.vhd) samples both operands, the bank and
the controls on the same rising edge. Read `data` and `borrow` when
`valid` is high. The first matching row applies.

| Control | Registered outputs | Sequence position |
| --- | --- | --- |
| `reset = 1` | Clear data, issued code and flags | Return to the first position |
| `enable = 0` | Hold data and issued code, clear flags | Hold |
| `auto_mode = 0` | Execute the supplied `code` | Hold |
| `auto_mode = 1` | Execute the scheduled code | Advance |

The sequence repeats **0 → 1 → 8 → 2 → 7 → 3 → 6 → 4 → 5**.
The extended bank reserves code 8. That cycle registers `issued = 8`
with zero data and both flags low. The next automatic issue uses code 2.

The design ends at the output registers. The tests cover simulation
and synthesis. FPGA placement, timing and board behavior remain untested.
