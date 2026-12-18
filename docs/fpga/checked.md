---
title: How a circuit is checked
description: "What a build makes of your program, and the four ways clanker checks that the circuit does what the program says."
---

# How a circuit is checked

Most languages for hardware write Verilog, and somebody else's
synthesizer makes the circuit. Clanker makes it itself, down to the cells
of the chip. The chip maker's tool then does what only it can: it places
the cells, wires them up, times the result and writes the file for the
chip.

<!-- figure: pipeline -->

You don't need this page to build a circuit. It is for when you want to
know whether to trust one.

## What a chip is made of

An FPGA is thousands of small cells, all alike:

<!-- figure: cell -->

- **A table of four inputs** gives any answer you like for each of the 16
  cases its inputs can make. All logic ends up as tables.
- **A carry** runs from each cell straight to the next. Sums and
  comparisons use it, because it is far quicker than going through
  tables.
- **A flip-flop** holds one bit from one clock to the next. It can ignore
  the clock (its *enable*) or go to 0 (its *clear*) with no table spent.

An iCE40's cell has the same three parts, so one synthesis serves both
families.

## What you can count on

- **The same program gives the same circuit,** on any computer.
- **A register is as wide as it needs to be.** The build works out every
  value it can ever hold, and keeps only those bits. Where that can't be
  shown, the register keeps its type's width.
- **Nothing is left out on a guess.** Two signals become one only where
  they are proved to be the same, always.

## How it is checked

A fault in a synthesizer is nasty. The program is right and the chip
does something else. So the circuit is checked four ways, each against
something the others don't rest on.

| Check | When | What it compares |
|---|---|---|
| The netlist, read back | **at every build** | the file that goes to Quartus with the circuit, in 1,024 states: every register's next value and every output |
| The program beside its cells | in the test suite | the program, compiled as an ordinary one, with the netlist, every output at every clock, for up to 100 million clocks |
| A proof | before a release | the netlist with a Verilog copy of the circuit, from *every* state on *every* input, by yosys's solver |
| On the chip | before a release | the circuit in a Cyclone IV E with a second copy made by Quartus from Verilog, side by side in the same chip, for some 200 million clocks |

Verilog and yosys are judges here and not part of a build. They are
useful for exactly that reason: they were written by other people.

The checks are themselves tested. In each of them, netlists are broken on
purpose, by one answer of one table, and the check has to say so.

If a build ever finds its netlist to be wrong, it stops, says it is
clanker's fault and not your program's, and writes nothing.

## How good is it?

[Against Verilog](https://clankerlang.dev/benchmarks/fpga/) has every circuit, for both
families: the size and the clock rate beside Quartus's own synthesis,
beside yosys, and beside Verilog written by hand, with the circuits where
clanker loses.

Those fourteen circuits were at hand while the synthesis was made. So it
was also raced on 24 programs made at random that it had never seen. On a
Cyclone IV the middle one takes 0.73 times the logic elements Quartus
needs, and against the better of Quartus and yosys at each, clanker is
smaller in 15 and larger in 8.

What it doesn't use yet: a chip's multipliers and its block RAM. It also
doesn't move a register through logic to even out two stages, so a
pipeline's stages are where [the program puts them](timing.md).

## Using the cells yourself

`clanker fpga netlist` writes the netlist and nothing else, for a flow of
your own:

```text
clanker fpga netlist crc.clank --chip cyclone4 --clock 50000000 -o crc.edf
clanker fpga netlist crc.clank --chip ice40 --clock 12000000 -o crc.json
```
