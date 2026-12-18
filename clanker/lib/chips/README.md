# Chips and boards

A chip is what the compiler builds for: one folder here. A board is a
chip on a piece of circuit board: one file in its chip's `boards/`.

```
chips/rp2350/
  chip.toml             what the compiler and the build have to know
  chip.clank            registers, clock, console: Boot, Fault, Finish
  pins.clank  ...       the devices, one file each
  boards/
    pico-2.toml
    pico-2-w.toml
```

## A chip

`chip.toml` says what the chip is, and nothing in the compiler names a
chip but through it:

```toml
name = "RP2350"
family = "arm"              # whose startup code and linker script

[processor]                 # what LLVM is told
llvm = "ARM"
triple = "thumbv8m.main-unknown-none-eabihf"
cpu = "cortex-m33"
features = ""

[firmware]                  # the memory a firmware is laid out in: [first address, bytes]
runtime = "arm.ll"
flash = [0x1000_0000, 0x1F_0000]
ram = [0x2000_0000, 0x8_0000]
irqs = 52

[library]                   # every firmware's files, in the order they are compiled
files = ["arch/cortex_m/core.clank", "core/print.clank", "chip.clank", "pins.clank", "time.clank"]
tasks = ["core/tasks.clank", "arch/cortex_m/tasks.clank"]    # added for a program with tasks
cores = ["cores.clank"]                                      # for one whose tasks name their core
```

A bare name in `[library]` is a file in the chip's folder; one with a
folder is from `clanker/lib`. The linker keeps what a program uses, so a
long list costs a firmware nothing.
Each chip's own file says why its values are what they are.

The device files have the same names and the same functions on every
chip (`PinOut`, `PinSet`, `Delay`, `UartOn`, ...). That is the whole of
how a program moves between chips: it changes its board.

A new chip needs the compiler too, so it starts as an issue. A new board
is one file.

## A board

`--board` names a board's file:

    clanker build blink.clank --board xiao-esp32s3-sense --elf blink.elf
    clanker boards

The board picks the chip, gives the build its settings, and puts its
pins in the program by name:

```
void Main() {
    PinOut(Led);
    PinSet(Led, !LedLitLow);
}
```

### Adding one

Copy the file of a board beside it, and change it. The file's name is
what `--board` takes; the folder it is in is its chip.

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

The names, so that a program written for one board builds for another:

| Name | What it is |
|---|---|
| `Led`, `LedLitLow` | a plain LED on a pin, and whether a low pin lights it |
| `RgbLed` | the data pin of an LED that takes a strip's signal (`StripOn`) |
| `Button` | a button the program can read; pressed is low |
| `Tx`, `Rx` | the console's UART, where the board has one |
| `Sda`, `Scl` | the pins the board marks for I2C |

A board that has more gives it a name of its own (`Key2`).

`tried` is there to be honest in: a pin copied from the board's drawing
and never lit is "the board's papers'", not "tried".

Compile a program that names each pin, then try each one on the board.

A board whose chip has no folder here yet needs the chip first.
