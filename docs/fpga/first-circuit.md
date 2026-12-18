---
title: Your first circuit
description: "From a board's papers to a blinking LED made of logic: install Quartus, write a board file, build and load blink."
---

# Your first circuit

Blink, as a circuit. You need a board with a Cyclone IV E on it, its
papers (the schematic or the table of pins), and a USB-Blaster cable if
the board has none built in.

No board? Do steps 1, 3 and 4 with `--files`: everything up to Quartus
runs without one.

## 1. Install

[Install clanker](../learn/install.md), on Windows or Linux.

Then install **Quartus Prime Lite**, the chip maker's free edition, with
its Cyclone IV files. Ask clanker whether it finds it:

```text
$ clanker fpga tools
quartus_sh (builds): C:\altera_lite\25.1std\quartus\bin64\quartus_sh.exe
quartus_pgm (loads): C:\altera_lite\25.1std\quartus\bin64\quartus_pgm.exe
jtagconfig (finds the cable): C:\altera_lite\25.1std\quartus\bin64\jtagconfig.exe
```

If it says `not found`, set `QUARTUS_ROOTDIR` to the `quartus` folder of
the install.

## 2. Say what your board has

A board is a small file. Make `my-board.toml`, and fill it in **from your
board's papers**: a wrong pin number can drive a pin that something else
on the board is driving.

```toml
name = "My board"
device = "EP4CE6E22C8"          # what it says on the chip's lid
family = "Cyclone IV E"

[clock]
pin = "PIN_23"                  # the crystal's pin: look yours up
hz = 50000000                   # and its rate

[pins]
Led = { pin = "PIN_1", on = "low" }     # lit when the pin is low: look yours up
```

`on = "low"` is for an LED that is lit by a low pin, as many are. In the
program `true` is lit either way. [FPGA boards](boards.md) has the whole
form.

## 3. Write blink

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

Nothing calls `Tick`: it *is* what happens at each clock. `led` is
`public`, so it is an output, and it finds the board's `Led`. `Clock` is
the crystal's rate, so half of it is half a second on any board.

<!-- figure: tick -->

## 4. Build it

```text
$ clanker fpga build blink.clank --board my-board.toml
2 registers, 26 bits; inputs: none; outputs: led (1)
kept in fewer bits than their types, by what they can hold: count 32 to 25
for a Cyclone IV E: about 34 logic elements (34 tables, 26 flip-flops)
the project is in build/fpga/blink-my-board: blink.edf, blink.qsf, blink.sdc, blink.qpf
```

Read the second line: `count` is a `uint`, and the build has shown that
it never passes 25,000,000. So it is 25 registers and not 32. You write
the type that is easy to think about, and the circuit gets the one it
needs.

Then Quartus places and routes it, which takes about half a minute, and
the build reports two things from it: how much of the chip is used, and
**whether the circuit keeps up with your board's clock**. With `--files`
the build stops before Quartus.

## 5. Load it

Plug in the cable, power the board, and add `--load`:

```text
clanker fpga build blink.clank --board my-board.toml --load
```

The circuit is in the chip until the power goes. Off and on again, the
board is as it was.

Two builds are not loaded:

- **One that drives a pin your program doesn't name.** Something else on
  the board may be driving it.
- **One that doesn't keep up with the clock.** It would do wrong things
  now and then, and not the same ones twice. `--late` loads it all the
  same, if you know why you want that.

## 6. Change it

A button that turns the LED on and off is an input: a parameter of
`Tick`. Give the board's file a `Key`, then:

<!-- check: circuit; same examples/fpga/button.clank -->
```clanker
const uint Settle = Clock / 1000;

public static bool led;

static bool held;       // the button, settled
static uint other;      // clocks on end the pin has read the other way

void Tick(bool key) {
    if (key == held) {
        other = 0;
        return;
    }
    other++;
    if (other < Settle) return;
    other = 0;
    held = key;
    if (held) led = !led;
}
```

A real button bounces for a millisecond or so, and at 50 million clocks a
second a circuit sees every bounce. So `key` counts only once it has read
the same for a millisecond on end.

A pin also changes when it likes, not with your clock. Every input goes
through two registers before `Tick` sees it, which is the usual cure, and
the build adds them for you.

## Next

- [A program as a circuit](language.md): what each piece of the language
  turns into.
- [Work over several clocks](timing.md): for when a build doesn't keep
  up.
- [Circuit examples](https://clankerlang.dev/examples/fpga/): a serial line, a CRC, a
  median filter, Conway's Life.
