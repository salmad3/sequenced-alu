# Operation banks

The [datapath](../rtl/datapath.vhd) decodes a four-bit code to a one-hot
selection. The inputs and result are unsigned bytes. Arithmetic wraps
modulo 256. A borrow records unsigned underflow on base subtraction only.
A result with its high bit set can have borrow clear.

| Code | Base, `extended = 0` | Extended, `extended = 1` |
| ---: | --- | --- |
| 0 | A + B | Shift A right two bits, filling with zeros |
| 1 | A − B | A − B + 4 |
| 2 | NOT A | Larger of A and B |
| 3 | A NAND B | Low nibble of B above low nibble of A |
| 4 | A NOR B | A + 1 |
| 5 | A AND B | A AND B |
| 6 | A OR B | Invert the upper nibble of A |
| 7 | A XOR B | Rotate B left three bits |
| 8 | A XNOR B | Reserved |
| 9–15 | Reserved | Reserved |

## Reading the result

For `A = 85` and `B = AC` in hexadecimal, extended code 0 returns `21`
and extended code 3 returns `C5`. The shift fills with zeros. Code 3
concatenates the low nibbles of the two operands.

A defined operation sets `valid`, even when its result is zero. On a
reserved code the result and both flags are zero, while `issued` records
the requested code. In the extended bank this gives the old don't-care
code 8 a defined output.

## Changes from the baseline

The [baseline](../legacy/) samples the previous contents of two input
registers. The new [top level](../rtl/sequenced_alu.vhd) samples inputs
directly at the active edge and exposes an eight-bit output. A single
synchronous reset replaces the earlier independent controls. Each enabled
automatic issue advances once, including reserved operations. Manual
issue leaves the sequence position unchanged.
