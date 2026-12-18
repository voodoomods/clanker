---
title: Add your own board
description: "A board is one small file: its LED, its console and its pins by name. How to write one for a chip clanker knows, and how to check it."
---

# Add your own board

A board is a chip on a piece of circuit board, and for clanker it is one
file of a few lines. With it a program says `Led` and not a number, and
`clanker build --board` knows the chip, the console and the pins.

You need this page if your board has a chip clanker knows (the ones on
[Boards and chips](boards/index.md)) and isn't in `clanker boards`. You can
also do without: build with `--chip` and write pins as numbers.

## 1. Copy the file beside it

The files are in the library, in `lib/chips/<chip>/boards/`. Copy
the one of a board with the same chip, and give it your board's name: that
is what `--board` takes.

## 2. Change it

```toml
name = "Seeed Studio XIAO ESP32-S3 Sense"   # as its maker calls it
usb = ["303a:1001"]                         # vendor:product, as the computer sees the board
tried = "what of this file has been tried on a real one"

[settings]          # the build's settings for this board
console = "usb"

[pins]              # each is `const int` in the program
Led = 21            # a number, or the chip's own name for the pin in quotes: "PA1"
Button = 0

[flags]             # each is `const bool`
LedLitLow = true

[absent]            # what a program is told that names a pin the board doesn't have
RgbLed = "It has one plain LED, `Led`."
```

Use these names where they fit, so that a program written for one board
builds for another:

| Name | What it is |
|---|---|
| `Led`, `LedLitLow` | a plain LED on a pin, and whether a low pin lights it |
| `RgbLed` | the data pin of an LED that takes a strip's signal (`StripOn`) |
| `Button` | a button the program can read; pressed is low |
| `Tx`, `Rx` | the console's UART, where the board has one |
| `Sda`, `Scl` | the pins the board marks for I2C |

A board that has more gives it a name of its own (`Key2`).

## 3. Try it

Build blink for it, and load it as your chip's page says:

```text
clanker build blink.clank --board my-board --elf blink.elf
```

Then say in `tried` what you saw. Be honest in it: a pin copied from the
board's drawing and never lit is "from the board's papers", not "tried".

## Another chip

A chip clanker doesn't know needs the compiler, so it isn't a file you can
add. [Known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where) has
the chips there are.

An FPGA board is a file too: [FPGA boards](../fpga/boards.md).
