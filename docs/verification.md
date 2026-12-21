# Verification record

## Reproduce the run

[GitHub Actions](../.github/workflows/verify.yml) runs the same tests in
VHDL-2019 and VHDL-2008 modes on Ubuntu 24.04. The local reference runs
used macOS 27.3 on Apple silicon. The RTL uses the subset shared by both
language modes.

| Tool | Reference version | Purpose |
| --- | --- | --- |
| [GHDL](https://github.com/ghdl/ghdl/releases/tag/v6.1.0) | 6.1.0, LLVM backend | Simulate, synthesize to VHDL and Verilog |
| [NVC](https://www.nickg.me.uk/nvc/download.html) | 1.23.1, LLVM 19.1.7 | Independently simulate the RTL and GHDL’s VHDL netlist |
| [Yosys](https://github.com/YosysHQ/yosys/releases/tag/v0.72) | 0.72 | Check the synthesized Verilog against a separate transition model |
| GNU Make, POSIX shell, Python | 3.81, sh, Python 3.12 | Drive checks and regenerate the figure with the standard library |

Use `ghdl`, `nvc` and `yosys` on the path or set `GHDL`, `NVC` and
`YOSYS` to executable paths. The reference used the
[YoWASP build](https://pypi.org/project/yowasp-yosys/0.72.0.0.post1310/)
of Yosys in a Python 3.12.11 environment. To repeat the checks, install
GHDL and NVC first, then run the following commands.

```sh
python3.12 -m venv .venv
.venv/bin/python -m pip install yowasp-yosys==0.72.0.0.post1310
make -j3 verify YOSYS="$PWD/.venv/bin/yowasp-yosys"
make -j3 verify STD=08 YOSYS="$PWD/.venv/bin/yowasp-yosys"
```

Run the two modes sequentially because some outputs share paths. Once
the tools are installed, verification uses only local files. Use the Make
targets to regenerate each helper script’s inputs for the selected mode.
`make clean` removes `build/`.

## Which comparisons passed?

| Check | Observation | Scope |
| --- | --- | --- |
| [Historical reconstruction](../legacy/) | Remapping the decoder restored all base operations under both schedules | Reconstructed control and arithmetic path |
| [Compatibility](../sim/compatibility_tb.vhd) | Every defined result byte matched. The baseline add retained borrow on all 32,640 underflow pairs | Direct one-hot inputs to both reconstructed banks |
| [Arithmetic](../sim/exhaustive_tb.vhd) | All defined operations matched the integer model for every operand pair | Package functions, without the port wiring |
| [Manual issue](../sim/interface_tb.vhd) | 2,097,152 requests matched per implementation and simulator | Both banks × 16 codes × 256² byte pairs, including reserved codes |
| [Control transitions](../sim/interface_tb.vhd) | All 2,304 cases passed | Nine phases × 16 control combinations × 16 external codes |
| [Proof](../formal/) | Both transition queries passed and the solver found a complete extended cycle | Synthesized binary model after reset |
| [Trace](../results/trace.csv) | Same CSV across RTL and netlist runs | The directed scenario in the README |

GHDL and NVC ran the registered tests in both language modes on the RTL
and the GHDL-generated VHDL netlist. The two simulators share the same
[arithmetic oracle](../sim/oracle.vhd). It uses integer arithmetic and
per-bit truth tables. The [formal specification](../formal/transition.v)
uses a separate encoding, including a widened subtraction for borrow.
The models share the [operation definitions](operations.md), so agreement
does not establish whether those definitions match the original intent.
Both netlist formats come from the same synthesis tool.

## What the sweeps leave out

The [run check](../scripts/expect.sh) requires each simulator to exit
successfully and report the expected case count exactly once. Running the
matrix in place of the manual sweep fails that check.

The manual sweep uses a fixed initial phase. The control matrix resets,
steps into each phase, then issues a manual subtraction that sets both
flags. It applies the selected control combination to `A5` and `3C`. The
following automatic issue exposes the next phase. During the high clock level the checker inverts
both operands, the external code and the bank selection. It samples
the outputs again before and after the falling edge. These discrete samples do not measure glitches.
The controller tests use selected operand pairs. For automatic issue, the
[proof](../formal/) covers arbitrary binary inputs, while simulation checks
specific operand values.

Each bank also rejects every unsupported 16-bit selection mask at operand
pairs `00/FF` and `F0/5A`. The package checks a few unknown inputs in
simulation. The proof assumes binary signals. GHDL suppresses IEEE
warnings at time zero only in the generated netlist runs. NVC reports
startup warnings before those signals settle.

## Would the tests detect a fault?

`make sensitivity` creates two modified copies in `build/formal/`.
One gates reset with enable. The solver rejects it on the reset query.
The second forces bit 7 of A low at the boundary between the sequencer
and the ALU. The reset proof passes, then the transition proof fails.

The [sensitivity check](../scripts/sensitivity.sh) also runs the second
copy in simulation. The package test bypasses the fault. The directed
trace never supplies an A value above `0F`. Both pass. The manual sweep
fails at `80 + 00`, observing `00` where it expected `80`. The script
checks that exact failure so a compiler error cannot count as detection.

The controls establish sensitivity to these faults. They do not measure
all possible faults or certify an FPGA implementation.
