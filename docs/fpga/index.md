---
title: Clanker for FPGAs
description: "The same language as a circuit: one function is one clock. Clanker makes the chip's own cells itself, checks them against the program, and runs on a Cyclone IV E."
---

# Clanker for FPGAs

<span class="ck-pill ck-pill--supported">supported</span> on the Cyclone IV E. [What that covers](#what-is-supported).

A microcontroller runs your program one instruction after another. An
FPGA has no program to run: it *becomes* the circuit you describe, and
every part of it works at once. Clanker builds for both, from one
language.

<!-- figure: one-language -->

<!-- check: circuit; same examples/fpga/blink.clank -->
```clanker
public static bool led;
static uint count;

void Tick() {
    count++;
    if (count == Clock / 2) {
        count = 0;
        led = !led;
    }
}
```

```text
clanker fpga build blink.clank --board my-board.toml --load
```

- **`Tick` is one clock.** Its parameters are the circuit's inputs.
- **A variable is a register.** A `public` one is also an output.
- **No new syntax, and nothing to mark.** Whole numbers wrap, indexes are
  checked and a struct is a struct, as on a microcontroller.
- **No other hardware language in between.** Clanker makes the logic
  elements of the chip itself. Quartus, the chip maker's free tool, only
  places them, wires them and writes the file that is loaded.

<div class="ck-cards" markdown>

<a class="ck-card" href="first-circuit/">
<span class="ck-card__title">Your first circuit</span>
<span class="ck-card__text">Write a board's file, build blink, read what the build tells you, load it.</span>
</a>

<a class="ck-card" href="language/">
<span class="ck-card__title">A program as a circuit</span>
<span class="ck-card__text">What a variable, an if, a loop, a call and an array turn into, and what is refused.</span>
</a>

<a class="ck-card" href="timing/">
<span class="ck-card__title">Work over several clocks</span>
<span class="ck-card__text">One square root written three ways, with what each costs and how fast it goes.</span>
</a>

<a class="ck-card" href="checked/">
<span class="ck-card__title">How a circuit is checked</span>
<span class="ck-card__text">What a build makes of your program, and the four ways its work is checked.</span>
</a>

<a class="ck-card" href="../coming-from/verilog/">
<span class="ck-card__title">Coming from Verilog</span>
<span class="ck-card__text">An always block next to Tick, the one rule that catches people out, and what is missing.</span>
</a>

<a class="ck-card" href="boards/">
<span class="ck-card__title">FPGA boards</span>
<span class="ck-card__text">A board is a file of a few lines: its chip, its crystal, its pins by name.</span>
</a>

<a class="ck-card" href="../benchmarks/fpga/">
<span class="ck-card__title">Against Verilog</span>
<span class="ck-card__text">Size and clock rate beside Quartus's synthesis, yosys and circuits written by hand.</span>
</a>

</div>

## Microcontroller or FPGA?

| | Microcontroller | FPGA |
|---|---|---|
| Where a program starts | `void Main()`, once | `void Tick(...)`, every clock |
| A loop | goes round, one round after another | all its rounds at once, side by side in the chip |
| More work | takes longer | takes more of the chip, or a slower clock |
| Good at | decisions, protocols, text, a network | many small things at once, exact timing, a result at every clock |
| In clanker | drivers, tasks, TCP/IP, TLS | whole numbers, structs, arrays, functions |
| Command | `clanker build` | `clanker fpga build` |

## What is supported

| Family | Status | What has been done |
|---|---|---|
| Cyclone IV E | <span class="ck-pill ck-pill--supported">supported</span> | Every example has run in an EP4CE6, beside a second copy made by Quartus from Verilog, with every output compared at every clock |
| Lattice iCE40 | <span class="ck-pill ck-pill--preview">preview</span> | The cells are checked the same way on a computer, and nextpnr places and routes them. None has been loaded into a chip, and `clanker fpga netlist` is the only command for it |

What has not been shown on the Cyclone IV E, so that you know before you
rely on it:

- **No program has driven a board's own pins yet.** The runs in the chip
  used its inner oscillator, at about 17 MHz, and compared the outputs
  inside the chip. There is no board file in the repository, so you
  [write yours](boards.md) from your board's papers.
- **A clock rate is Quartus's reckoning.** It has not been measured by
  running a circuit that fast.
- **A build stays in the chip until the power goes.** Clanker doesn't
  write a board's start-up flash.

[Known limitations](https://clankerlang.dev/resources/limitations/) has the rest.
