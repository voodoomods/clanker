---
title: Your first program on an ESP32-P4 board
description: Print over the chip's own USB port and drive a pin on an ESP32-P4 board with clanker and esptool.
---

# Your first program on an ESP32-P4 board

> **Status:** preview

At the end of this page your ESP32-P4 board has printed a line to your
computer over its own USB port, and a pin on it changes twice a second.

One ESP32-P4 board has run the language's tests and a test of every
device clanker has for the chip: the console, pins and their interrupt,
time, the alarm, tasks, UART, I2C, SPI, PWM, the ADC and settings kept in
flash. It stays a preview because that board's make is not known, so
there is no board file: a program gives GPIO numbers. It is for revision
3 of the chip and later (esptool says which yours is; earlier ones have
another memory map). A program runs at 200 MHz on one of the chip's two
cores, from the chip's RAM.
[Known limitations](https://clankerlang.dev/resources/limitations/) says what of this
chip is not there.

Clanker has no board file for a P4 board yet, so a build names the chip
(`--chip esp32p4`) and a program names its pins by GPIO number.

## What you need

- An ESP32-P4 board whose USB socket is the chip's own USB port (the
  one esptool calls "USB-Serial/JTAG"), and a USB cable that carries
  data.
- Clanker, installed: see [Install](../../learn/install.md).
- esptool, the ESP32s' flashing tool: `pip install esptool`. It brings
  pyserial, whose terminal reads the console.
- About 15 minutes once clanker is installed, and a few more for the
  backup in step 3. Nobody has timed it on a fresh machine yet.

## 1. Write hello

Save this as `hello.clank`:

<!-- check: chip esp32p4 -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

## 2. Build it

```text
clanker build hello.clank --chip esp32p4 --set console=usb --elf hello.elf
```



When it works it prints nothing. It writes `hello.elf`, the firmware,
and beside it `hello.bin`, the image the chip's ROM loads, which is what
goes on the board (and `hello.o` and `hello.ld`, which the build used).

`--set console=usb` makes the chip's own USB port the console; without
it `Print` writes to UART 0, which has not been tried on this chip.

## 3. Put it on the board

Find the board's port. With the board plugged in:

```text
python -m serial.tools.list_ports
```

(`python3` on macOS and Linux.) The commands below use a typical name for
each system; put yours in its place.

### Keep a copy of what is on the board

A clanker firmware goes where the board's boot loader is, 0x2000 in
flash. The program on the board now doesn't start again until its boot
loader is written back. Read the whole flash into a file first. This
takes a while: the board that ran these has 32 MB of flash.

=== "Windows"

    ```text
    esptool --chip esp32p4 --port COM19 --baud 460800 read-flash 0 ALL esp32p4-backup.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32p4 --port /dev/cu.usbmodem1101 --baud 460800 read-flash 0 ALL esp32p4-backup.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32p4 --port /dev/ttyACM0 --baud 460800 read-flash 0 ALL esp32p4-backup.bin
    ```

`esptool --chip esp32p4 --port COM19 write-flash 0 esp32p4-backup.bin`
puts it all back. An upload from ESP-IDF also writes its boot loader
back.

### Write hello

=== "Windows"

    ```text
    esptool --chip esp32p4 --port COM19 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x2000 hello.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32p4 --port /dev/cu.usbmodem1101 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x2000 hello.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32p4 --port /dev/ttyACM0 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x2000 hello.bin
    ```

esptool writes the image at 0x2000, where this chip's ROM looks for what
to load, checks it, and restarts the chip, which starts the program.

## 4. See it run

Open the port with pyserial's terminal:

=== "Windows"

    ```text
    python -m serial.tools.miniterm --rts 0 --dtr 0 COM19 115200
    ```

=== "macOS"

    ```text
    python3 -m serial.tools.miniterm --rts 0 --dtr 0 /dev/cu.usbmodem1101 115200
    ```

=== "Linux"

    ```text
    python3 -m serial.tools.miniterm --rts 0 --dtr 0 /dev/ttyACM0 115200
    ```

`--rts 0 --dtr 0` leaves the chip as it is when the terminal opens. Hello
printed its line when esptool started it, before the terminal was there,
so restart the chip from the terminal: press Ctrl+T and then Ctrl+R,
which switches the port's RTS line on. The chip restarts; a few lines
from its ROM come first, then:

```text
hello from clanker
```

Ctrl+T and Ctrl+R again switch RTS off, ready for the next restart: do
that before closing the terminal with Ctrl+].

## 5. A pin

With no board file there is no `Led`: look up in your board's papers
which GPIO its LED is on, or pick a free pin and put an LED with a
resistor from it to ground. This program uses GPIO 20, the pin the board
run found free and drove; put your pin's number in its place.

Save this as `blink.clank`:

<!-- check: chip esp32p4 -->
```clanker
const int Light = 20;

void Main() {
    PinOut(Light);
    while (true) {
        PinToggle(Light);
        DelayMs(500);
    }
}
```

Build it and write `blink.bin` as in steps 2 and 3:

```text
clanker build blink.clank --chip esp32p4 --set console=usb --elf blink.elf
```

The pin is high for half a second, low for half a second, and so on.
The board run checked a pin by reading it back, not by looking at an
LED.

## 6. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): written for boards with a
  board file; on this chip their pins are given as GPIO numbers.
- [The ESP32-P4's page](esp32-p4.md): what clanker has on
  the chip.
- [Known limitations](https://clankerlang.dev/resources/limitations/): what the port
  does not do, among them 400 MHz and the second core.
