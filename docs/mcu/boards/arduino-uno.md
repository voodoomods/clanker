---
title: Your first program on an Arduino Uno
description: Blink the LED and read the console on an Arduino Uno (or Nano) with clanker and avrdude, keeping the Arduino boot loader.
---

# Your first program on an Arduino Uno

> **Status:** preview

At the end of this page the LED marked L on your Arduino Uno blinks, and
you have read what a second program printed.

An Uno R3 has run clanker programs: the console, time, an interrupt, and
a pin with a pull read. The chip's other devices (pin interrupts, the
alarm, tasks, I2C, SPI, PWM, the analog inputs and settings kept in its
EEPROM) share their code with the Arduino Leonardo's chip, where they
ran on a board; on the ATmega328P itself they have run in simavr, an
emulator of the chip, or not at all. The
[known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where) say
which.
The Arduino Nano has a board file and has run in simavr, an emulator of
the chip, but not on a board.

Clanker loads its firmware through the board's Arduino boot loader and
leaves it where it is, so the Arduino IDE uploads to the board as before
afterwards.

## What you need

- An Arduino Uno (R3, or a copy of one), and its USB cable.
- Clanker, installed: see [Install](../../learn/install.md). A firmware for this chip links
  avr-gcc's arithmetic routines, so avr-gcc has to be installed where
  clanker runs (the package `gcc-avr` on Debian and Ubuntu).
- avrdude, which talks to the boot loader. Getting it is in step 3.
- pyserial, whose terminal reads the console: `pip install pyserial`.
- About 15 minutes once clanker is installed. Nobody has timed it on a
  fresh machine yet.

## 1. Write blink

Save this as `blink.clank`:

<!-- check: board arduino-uno -->
```clanker
void Main() {
    PinOut(Led);
    while (true) {
        PinToggle(Led);
        DelayMs(500);
    }
}
```

`Led` is the board's LED, pin 13 (the chip's PB5): the board file names
it. `PinOut` makes it an output, `PinToggle` flips it, and `DelayMs`
waits half a second.

## 2. Build it

```text
clanker build blink.clank --board arduino-uno --elf blink.elf --bin blink.bin
```



When it works it prints nothing. It writes `blink.elf`, the firmware,
and `blink.bin`, the bytes of flash it fills, which is what avrdude
writes (and `blink.o` and `blink.ld`, which the build used).

## 3. Put it on the board

Get avrdude:

=== "Windows"

    PlatformIO brings one (`pip install platformio` first, if you don't
    have it):

    ```text
    python -m platformio pkg install -g --tool platformio/tool-avrdude
    ```

=== "macOS"

    Homebrew's package is `avrdude`:

    ```text
    brew install avrdude
    ```

=== "Linux"

    Your package manager's `avrdude`, for example:

    ```text
    sudo apt install avrdude
    ```

Find the board's port. With the board plugged in:

```text
python -m serial.tools.list_ports
```

(`python3` on macOS and Linux.) The commands below use a typical name for
each system; put yours in its place. Then write the firmware through the
boot loader:

=== "Windows"

    In PowerShell:

    ```text
    & "$HOME\.platformio\packages\tool-avrdude\avrdude.exe" -C "$HOME\.platformio\packages\tool-avrdude\avrdude.conf" -c arduino -p m328p -P COM14 -b 115200 -D -U flash:w:blink.bin:r
    ```

=== "macOS"

    ```text
    avrdude -c arduino -p m328p -P /dev/cu.usbmodem1101 -b 115200 -D -U flash:w:blink.bin:r
    ```

=== "Linux"

    ```text
    avrdude -c arduino -p m328p -P /dev/ttyACM0 -b 115200 -D -U flash:w:blink.bin:r
    ```

avrdude resets the board into its boot loader, writes `blink.bin` from
the start of flash (`:r`: the file is raw bytes), checks it, and the
board starts the program.

On a Nano, build with `--board arduino-nano`. An older Nano's boot
loader talks at 57,600 baud: give avrdude `-b 57600`.

## 4. See it run

The LED marked L is on for half a second, off for half a second, and so
on. (A blink like this one has run in simavr; the board runs leave it
out, because it prints nothing for them to check.)

### The console

`Print` writes to the chip's UART on pins 0 and 1, which the board's USB
port carries, at 115,200 baud. Save this as `hello.clank`:

<!-- check: board arduino-uno -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

Build it and write it as in steps 2 and 3:

```text
clanker build hello.clank --board arduino-uno --elf hello.elf --bin hello.bin
```

Then open the port with pyserial's terminal. Opening it restarts the
board, so you see the program from its start, after about a second in
the boot loader:

=== "Windows"

    ```text
    python -m serial.tools.miniterm COM14 115200
    ```

=== "macOS"

    ```text
    python3 -m serial.tools.miniterm /dev/cu.usbmodem1101 115200
    ```

=== "Linux"

    ```text
    python3 -m serial.tools.miniterm /dev/ttyACM0 115200
    ```

```text
hello from clanker
```

Ctrl+] closes the terminal.

## 5. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- Change `DelayMs(500)` to `DelayMs(100)`, build and write again.
- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): written for the
  supported chips; many use devices the ATmega328P doesn't have in
  clanker yet.
- [The Uno's board page](index.md): its pins, what works on
  it, and its traps.
