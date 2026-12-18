---
title: Your first program on an Arduino Leonardo
description: Blink the LED and read the USB console on an Arduino Leonardo with clanker and avrdude, keeping the Arduino boot loader.
---

# Your first program on an Arduino Leonardo

> **Status:** supported

At the end of this page the LED marked L on your Arduino Leonardo
blinks, and you have read what a second program printed over USB.

A Leonardo has run clanker programs: the USB console, time, an
interrupt, and a pin with a pull read. The chip's other devices (pin
interrupts, the alarm, tasks, UART, I2C, SPI, PWM, the analog inputs and
settings kept in its EEPROM) have run on another board with the same
chip, a CANBed, with nothing wired to it. One thing they did not show:
no byte has been read from an I2C device. The
[known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where)
say what each test did and did not show.

The Leonardo's USB port is the chip's own, and so is its console: a
clanker program is a serial port to your computer, with no other chip
between. Clanker loads its firmware through the board's Arduino boot
loader and leaves it where it is, so the Arduino IDE uploads to the
board as before afterwards.

## What you need

- An Arduino Leonardo (or a copy of one), and a USB cable that carries
  data.
- Clanker, installed: see [Install](../../learn/install.md). A firmware for this chip links
  avr-gcc's arithmetic routines, so avr-gcc has to be installed where
  clanker runs (the package `gcc-avr` on Debian and Ubuntu).
- avrdude, which talks to the boot loader. Getting it is in step 3.
- pyserial, whose terminal reads the console and lists the ports:
  `pip install pyserial`.
- About 15 minutes once clanker is installed. Nobody has timed it on a
  fresh machine yet.

## 1. Write blink

Save this as `blink.clank`:

<!-- check: board arduino-leonardo -->
```clanker
void Main() {
    PinOut(Led);
    while (true) {
        PinToggle(Led);
        DelayMs(500);
    }
}
```

`Led` is the board's LED, pin 13 (the chip's PC7): the board file names
it. `PinOut` makes it an output, `PinToggle` flips it, and `DelayMs`
waits half a second.

## 2. Build it

```text
clanker build blink.clank --board arduino-leonardo --elf blink.elf --bin blink.bin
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

The boot loader runs for 8 seconds after you press the board's reset
button, and it is a serial port of its own, with another name than the
program's. Find its name first: press reset, and within the 8 seconds
list the ports:

```text
python -m serial.tools.list_ports
```

(`python3` on macOS and Linux.) The port that is there only during those
seconds is the boot loader's. The commands below use a typical name for
each system; put yours in its place.

Then type the command, press reset, and run it within the 8 seconds:

=== "Windows"

    In PowerShell:

    ```text
    & "$HOME\.platformio\packages\tool-avrdude\avrdude.exe" -C "$HOME\.platformio\packages\tool-avrdude\avrdude.conf" -c avr109 -p atmega32u4 -P COM16 -b 57600 -D -U flash:w:blink.bin:r
    ```

=== "macOS"

    ```text
    avrdude -c avr109 -p atmega32u4 -P /dev/cu.usbmodem1101 -b 57600 -D -U flash:w:blink.bin:r
    ```

=== "Linux"

    ```text
    avrdude -c avr109 -p atmega32u4 -P /dev/ttyACM0 -b 57600 -D -U flash:w:blink.bin:r
    ```

avrdude writes `blink.bin` from the start of flash (`:r`: the file is raw
bytes) and checks it, and the boot loader starts the program. If avrdude
says it can't open the port, the 8 seconds ran out: press reset and run
it again.

## 4. See it run

The LED marked L is on for half a second, off for half a second, and so
on. (A blink like this one has run in simavr; the board runs leave it
out, because it prints nothing for them to check.)

### The console

`Print` writes to the chip's USB port: the board file sets
`console = "usb"`. Nothing is sent until a program on your computer has
the port open; what is printed before that is dropped. For a program
that prints once, as it starts, build with `--set console_wait=open`:
the firmware then waits for the port to be opened before `Main` runs.

Save this as `hello.clank`:

<!-- check: board arduino-leonardo -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

Build it and write it as in steps 2 and 3:

```text
clanker build hello.clank --board arduino-leonardo --set console_wait=open --elf hello.elf --bin hello.bin
```

The program is a new serial port. List the ports again to find it, and
open it with pyserial's terminal:

=== "Windows"

    ```text
    python -m serial.tools.miniterm COM17 115200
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

Ctrl+] closes the terminal. Don't open the port at 1,200 baud: that is
how the Arduino IDE asks the board for its boot loader, and a clanker
program answers it the same way.

## Another board with the chip

Any board with an ATmega32U4 and the Arduino boot loader takes the same
firmware: build with `--chip atmega32u4 --set console=usb` in place of
`--board`, and name pins as the chip does (`PB5`, `PD2`); your board's
papers say which is where.

```text
clanker build hello.clank --chip atmega32u4 --set console=usb --set console_wait=open --elf hello.elf --bin hello.bin
```

A CANBed, a board with this chip and a CAN controller on its SPI, ran
the chip's tests this way with nothing wired to it: the language's
cases, and a program for each device (the clock and the alarm, pin
interrupts, tasks, the UART, SPI, I2C, PWM, the analog inputs, settings
in the EEPROM). Clanker has no driver for its CAN controller.

## 5. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- Change `DelayMs(500)` to `DelayMs(100)`, build and write again.
- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): most are written for the
  larger chips, and many need more RAM than the ATmega32U4's 2.5 KB.
- [The Leonardo's board page](index.md): its pins, what
  works on it, and its traps.
