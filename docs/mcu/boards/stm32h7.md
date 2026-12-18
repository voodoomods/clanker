---
title: Your first program on an STM32H743 board
description: Blink the LED and read the console on a DevEBox STM32H743 board with clanker, an ST-Link and OpenOCD.
---

# Your first program on an STM32H743 board

> **Status:** supported

At the end of this page the LED on your DevEBox STM32H743VIT6 board
blinks, and its console counts each blink on your screen. The chip has
run every test suite and benchmark on this board. This program has run
on it and printed what it should; the run read the console, and nobody
has looked at the LED yet. The LED's pin (PA1) is from the board's
papers.

The H7's console is not a UART but the debug probe itself: what the
program prints comes back through the ST-Link, with no other wire. That
is called RTT.

## What you need

- A DevEBox STM32H743VIT6 board. (On another H743 board, change `Led`
  in step 1: a Nucleo-H743ZI2's LEDs are PB0, PE1 and PB14.)
- An ST-Link debug probe (an ST-Link V2 or V2-1) and four jumper wires.
- Clanker, installed: see [Install](../../learn/install.md).
- OpenOCD, which writes the firmware through the probe and passes the
  console on. Getting it is in step 3.
- On Windows, PuTTY or another program that opens a raw TCP connection,
  for the console.
- About 15 minutes once clanker is installed. Nobody has timed it on a
  fresh machine yet.

Wire the ST-Link to the board's SWD pins: SWDIO to SWDIO, SWCLK to
SWCLK, GND to GND, and 3.3 V to 3.3 V. Then plug the ST-Link into your
computer.

## 1. Write blink

Save this as `blink.clank`:

<!-- check: chips h7; run h7 "blink 2" -->
```clanker
const int Led = PA1;

void Main() {
    PinOut(Led);
    for (uint n = 1; ; n++) {
        PinToggle(Led);
        Print("blink ");
        PrintLong(n);
        Print("\n");
        DelayMs(500);
    }
}
```

`PinOut` makes PA1 an output and turns its port's clock on, `PinToggle`
flips it, and `Print` and `PrintLong` write the count to the console.

## 2. Build it

```text
clanker build blink.clank --board devebox-stm32h743 --elf blink.elf
```



When it works it prints nothing. It writes `blink.elf`, the firmware,
which is what goes on the board (and `blink.o` and `blink.ld` beside it,
which the build used).

## 3. Put it on the board

Get OpenOCD:

=== "Windows"

    PlatformIO brings one (`pip install platformio` first, if you don't
    have it):

    ```text
    python -m platformio pkg install -g --tool platformio/tool-openocd
    ```

=== "macOS"

    Homebrew's package is `open-ocd`:

    ```text
    brew install open-ocd
    ```

=== "Linux"

    Your package manager's `openocd`, for example:

    ```text
    sudo apt install openocd
    ```

Then, in the folder with `blink.elf`, write the firmware, start it, and
open the console:

=== "Windows"

    In PowerShell:

    ```text
    & "$HOME\.platformio\packages\tool-openocd\bin\openocd.exe" -s "$HOME\.platformio\packages\tool-openocd\openocd\scripts" -f interface/stlink.cfg -c "transport select dapdirect_swd" -f target/stm32h7x.cfg -c "init; program blink.elf verify; reset run; sleep 300; rtt setup 0x20000000 64 {SEGGER RTT}; rtt start; rtt server start 19021 0"
    ```

=== "macOS"

    ```text
    openocd -f interface/stlink.cfg -c "transport select dapdirect_swd" -f target/stm32h7x.cfg -c "init; program blink.elf verify; reset run; sleep 300; rtt setup 0x20000000 64 {SEGGER RTT}; rtt start; rtt server start 19021 0"
    ```

=== "Linux"

    ```text
    openocd -f interface/stlink.cfg -c "transport select dapdirect_swd" -f target/stm32h7x.cfg -c "init; program blink.elf verify; reset run; sleep 300; rtt setup 0x20000000 64 {SEGGER RTT}; rtt start; rtt server start 19021 0"
    ```

OpenOCD writes the firmware, checks it (`verify`), starts it
(`reset run`), finds the console in the chip's memory, and serves it on
port 19021 of your computer. Leave it running.

## 4. See it run

The LED is on for half a second, off for half a second, and so on.

### The console

Connect to port 19021 in a second window:

=== "Windows"

    In PuTTY: connection type **Raw**, host `localhost`, port `19021`.

=== "macOS"

    ```text
    nc localhost 19021
    ```

=== "Linux"

    ```text
    nc localhost 19021
    ```

```text
blink 1
blink 2
blink 3
```

and one more line every half second. Ctrl+C in OpenOCD's window ends the
console; the program goes on running on the board.

## 5. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- Change `DelayMs(500)` to `DelayMs(100)`, build, and run OpenOCD again.
- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): the board's two keys, PWM,
  the DAC, CAN, a UART of its own.
- [The STM32H7's board page](index.md): its pins, what
  works on it, and its traps.
