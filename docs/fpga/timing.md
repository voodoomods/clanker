---
title: Work over several clocks
description: "One square root written three ways for an FPGA: all in one clock, a round at each clock, and as a pipeline, with the size and the clock rate of each."
---

# Work over several clocks

Everything in `Tick` happens in one clock. So the longest way through it
decides how fast the clock can be, and a program that does a lot between
two clocks needs a slow one. If a build tells you that the circuit can't
keep up with your board's crystal, do less in each clock. This page
shows how, with one sum written three ways.

The sum is the square root of a 16-bit number: eight rounds of compare
and subtract, each resting on the one before.

<!-- figure: clocks -->

<!-- circuits: root root_steps root_pipe -->
| Circuit | Clocks to a root | A new number | Logic elements | Clock rate | Roots a second, at most |
|---|--:|---|--:|--:|--:|
| `root` | 1 | every clock | 75 | 64 MHz | 64 million |
| `root_steps` | 9 | every 9 clocks | 113 | 129 MHz | 14 million |
| `root_pipe` | 4 | every clock | 154 | 130 MHz | 130 million |
<!-- /circuits -->

A clock rate here is Quartus's reckoning for the slowest case on an
EP4CE6E22C8: the middle of five tries.
[Against Verilog](https://clankerlang.dev/benchmarks/fpga/) has the rest.

## All in one clock

<!-- check: same examples/fpga/root.clank -->
```clanker
void Tick(ushort data, bool valid) {
    if (!valid) return;
    ushort rest = data;
    ushort got = 0;
    for (int i = 14; i >= 0; i -= 2) Round(ref rest, ref got, (ushort)(1 << i));
    root = (byte)got;
    of = data;
}
```

The eight rounds are eight pieces of logic, one behind the other. It is
the plainest to write, and a root is ready one clock after its number.
Start here, and change it only if the clock is too fast for it.

## A round at each clock

<!-- check: same examples/fpga/root_steps.clank -->
```clanker
void Tick(ushort data, bool valid) {
    if (one == 0) {
        if (valid) {
            rest = data;
            got = 0;
            one = 0x4000;
            number = data;
        }
        return;
    }
    Round(ref rest, ref got, one);
    one >>= 2;
    if (one == 0) {
        root = (byte)got;
        of = number;
    }
}
```

The program keeps the step it is at in a register, and does one round at
each clock. The clock can be about twice as fast, because only one round
lies between two registers. In return a root takes nine clocks, and no
new number is taken until it is done.

This is the way for work that comes now and then. It shares one piece of
logic over the steps, so it saves the most where a step is large.

## A pipeline

<!-- check: same examples/fpga/root_pipe.clank -->
```clanker
void Tick(ushort data, bool valid) {
    for (int s = Stages - 1; s >= 0; s--) {
        Work now;
        if (s == 0) {
            now.rest = data;
            now.number = data;
            now.full = valid;
        } else {
            now = after[s - 1];
        }
        for (int i = s * Each; i < (s + 1) * Each; i++) {
            Round(ref now.rest, ref now.got, (ushort)(1 << (14 - 2 * i)));
        }
        if (s < Stages - 1) {
            after[s] = now;
        } else if (now.full) {
            root = (byte)now.got;
            of = now.number;
        }
    }
}
```

The rounds stand in four stages with registers between them, like a
production line. A root takes four clocks, and a new number still goes in
at *every* clock. It is the way for data that never stops, and it costs
registers: each stage keeps all that the later ones need.

**Write the last stage first.** A line of `Tick` sees what the lines
above it did. A stage has to read what the one before it left on the
clock *before*, so it must come before that stage in the program. That is
why the loop counts down. Counting up gives a program that is still
correct and still gives a root, but all of it in one clock again.

## Which one?

| You need | Write |
|---|---|
| an answer at the next clock, and the clock is slow enough | all in one clock |
| an answer now and then, from little logic | a step at each clock |
| an answer at every clock, with a fast clock | a pipeline |

`examples/fpga` has two more, `root_hold` and `root_late`. They leave the
logic in one piece and only look at its answer later. They are there to
be measured and gain nothing in a build: clanker doesn't move registers
into logic, and doesn't tell the placing tool that a signal may take
several clocks.

## Reading the rate of your own circuit

A build says whether the circuit keeps up with your board's crystal, at
what rate, and how much is to spare. One that doesn't isn't loaded,
unless you ask for it with `--late`: a circuit too slow for its clock is
wrong now and then, and not the same way twice.

To find the longest way, open the project in Quartus and look in the
Timing Analyzer for the worst path: the two registers at its ends say
which part of `Tick` to cut in two.
