---
title: FPGA boards
description: "How to write the file that tells clanker what an FPGA board has: its chip, its crystal and its pins by name."
---

# FPGA boards

A board is one file: the chip it carries, the pin its crystal is on, and
the names of what is on its other pins. A program names none of that. It
says `led`, `key` and `Clock`, and the file says where those are.

```text
clanker fpga build blink.clank --board my-board.toml
```

**There is no board file in the repository yet.** A pin number is a fact
about a piece of circuit board. None is written here from memory, and the
first waits for a board's own papers. Until then yours is a file of your
own, and `--board` takes its path.

## The file

```toml
name = "the board, as its maker calls it"
device = "EP4CE6E22C8"          # the chip, as its lid says
family = "Cyclone IV E"
tried = ""                      # what of this has been tried on a real one
standard = "3.3-V LVTTL"        # the pins' voltage (this is the default)

[clock]
pin = "PIN_23"                  # the crystal's
hz = 50000000

[pins]
Led = { pin = "PIN_87", on = "low" }    # lit when the pin is low
Key = { pin = "PIN_88", on = "low" }    # pressed pulls it low
Tx = "PIN_114"                          # true is a high pin
Leds = { pins = ["PIN_84", "PIN_85", "PIN_86", "PIN_87"], on = "low" }   # a number: its lowest bit first

[absent]
Buzzer = "This board has none."         # what a program that names one is told

[quartus]
cable = "USB-Blaster"
settings = []                           # lines for the project's .qsf, as they are
```

**The pin numbers above show the form and are no board's.**

- **A name has a capital first**, as a microcontroller board's pins have.
  A program may write `led` or `Led`.
- **`on = "low"`** is for an LED wired to the supply, which a low pin
  lights, and a button that pulls its pin to ground. In the program
  `true` is lit or pressed either way.
- **`pins = [...]`** is a number's bits, the lowest first. A `public
  byte` on four pins is refused unless the program can be shown never to
  put more than 15 in it.
- **A pin can be named once in a build.** If one LED is also the lowest
  of `Leds`, a program uses one of the two names.
- **Different names** in the program and on the board are matched on the
  command line: `--pin level=Leds`.

## Where the numbers come from

The board's schematic, or the pin table in its maker's manual. Failing
both, the white print beside each part on the board. On a board with no
papers at all the chip's pins can be followed with a meter, with the
board off.

Some of a Cyclone IV's pins have a second job while the chip starts. A
board that uses one as an ordinary pin needs a line in `[quartus]
settings`; Quartus names the setting in the error it stops with.

## What a build makes of it

`clanker fpga build` writes a whole Quartus project into
`build/fpga/PROGRAM-BOARD/`:

| File | What it is |
|---|---|
| `PROGRAM.edf` | the circuit in the chip's own cells, with the board around it: pins by name, the right way up, every input through two registers |
| `PROGRAM.qsf` | the chip, each pin's number and voltage, and every unused pin left as an input |
| `PROGRAM.sdc` | the clock's rate, for Quartus's timing check |
| `PROGRAM.qpf` | the project, to open in Quartus if you like |

and runs Quartus on it. `--load` then puts it in the chip through the
cable, until the power goes. The board's start-up flash is not written.

## An iCE40

There is no board build for an iCE40 yet. `clanker fpga netlist` writes
the circuit's cells as the JSON that nextpnr takes, and you do the rest
with the open tools:

```text
clanker fpga netlist blink.clank --chip ice40 --clock 12000000 -o blink.json
nextpnr-ice40 --hx8k --package ct256 --json blink.json --pcf my-board.pcf --asc blink.asc
```

This is a preview: the cells are checked, and placed and routed, and no
iCE40 has been loaded with one.
