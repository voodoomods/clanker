---
title: Your first program on an ESP32 (WROOM or WROVER)
description: Blink the LED and read the console on an ESP32 WROVER or WROOM board with clanker and esptool.
---

# Your first program on an ESP32 (WROOM or WROVER)

> **Status:** supported

At the end of this page the blue LED on your ESP32 board blinks, and you
have read what a second program printed.

Clanker knows two ESP32 boards. The Freenove ESP32-WROVER board has run
the language's tests and a test of every device clanker has for the
chip: the console, pins, time, the alarm, tasks, UART, I2C, SPI, PWM,
ADC, settings kept in flash and external RAM. The NodeMCU-32S (an
ESP32-WROOM-32 board) has a board file and has not run anything yet. A
program runs on one of the two cores, and there is no WiFi or Bluetooth.

## What you need

- A Freenove ESP32-WROVER board or a NodeMCU-32S, and a USB cable that
  carries data.
- Clanker, installed: see [Install](../../learn/install.md).
- esptool, the ESP32s' flashing tool: `pip install esptool`. It brings
  pyserial, whose terminal reads the console.
- About 15 minutes once clanker is installed, and a few more for the
  backup in step 3. Nobody has timed it on a fresh machine yet.

## 1. Write blink

Save this as `blink.clank`:

<!-- check: board freenove-esp32-wrover -->
```clanker
void Main() {
    PinOut(Led);
    while (true) {
        PinToggle(Led);
        DelayMs(500);
    }
}
```

`Led` is the board's LED, GPIO 2 on both boards: the board file names
it. `PinOut` makes it an output, `PinToggle` flips it, and `DelayMs`
waits half a second.

## 2. Build it

For the WROVER board:

```text
clanker build blink.clank --board freenove-esp32-wrover --elf blink.elf
```

For the NodeMCU-32S, `--board nodemcu-32s` in its place.



When it works it prints nothing. It writes `blink.elf`, the firmware,
and beside it `blink.bin`, the image the chip's ROM loads, which is what
goes on the board (and `blink.o` and `blink.ld`, which the build used).

## 3. Put it on the board

Find the board's port. With the board plugged in:

```text
python -m serial.tools.list_ports
```

(`python3` on macOS and Linux.) The commands below use a typical name for
each system; put yours in its place.

### Keep a copy of what is on the board

A clanker firmware goes where the board's boot loader is, 0x1000 in
flash. The program on the board now (from Arduino, ESP-IDF or
PlatformIO, or the one it came with) doesn't start again until its boot
loader is written back. Read the whole flash into a file first; on a
4 MB board this takes a few minutes:

=== "Windows"

    ```text
    esptool --chip esp32 --port COM8 --baud 460800 read-flash 0 ALL esp32-backup.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32 --port /dev/cu.usbserial-0001 --baud 460800 read-flash 0 ALL esp32-backup.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32 --port /dev/ttyUSB0 --baud 460800 read-flash 0 ALL esp32-backup.bin
    ```

`esptool --chip esp32 --port COM8 write-flash 0 esp32-backup.bin` puts it
all back. An upload from Arduino, ESP-IDF or PlatformIO also writes
their boot loader back.

### Write blink

=== "Windows"

    ```text
    esptool --chip esp32 --port COM8 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x1000 blink.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32 --port /dev/cu.usbserial-0001 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x1000 blink.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32 --port /dev/ttyUSB0 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x1000 blink.bin
    ```

esptool writes the image at 0x1000, where the chip's ROM looks for what
to load, checks it, and resets the board, which starts the program.

## 4. See it run

The blue LED is on for half a second, off for half a second, and so on.
The board runs checked GPIO 2 by reading it back, not by looking at the
LED.

### The console

`Print` writes to UART 0, which the board's USB-serial chip carries, at
115,200 baud. Save this as `hello.clank`:

<!-- check: board freenove-esp32-wrover -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

Build it and write `hello.bin` as in steps 2 and 3:

```text
clanker build hello.clank --board freenove-esp32-wrover --elf hello.elf
```

Hello prints once, as it starts, so open the console first and then
restart the board. Open it with pyserial's terminal:

=== "Windows"

    ```text
    python -m serial.tools.miniterm --rts 0 --dtr 0 COM8 115200
    ```

=== "macOS"

    ```text
    python3 -m serial.tools.miniterm --rts 0 --dtr 0 /dev/cu.usbserial-0001 115200
    ```

=== "Linux"

    ```text
    python3 -m serial.tools.miniterm --rts 0 --dtr 0 /dev/ttyUSB0 115200
    ```

`--rts 0 --dtr 0` leaves the board running when the terminal opens. Press
the board's reset button (marked EN or RST). A few lines from the chip's
ROM come first, then:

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
- [The examples](https://clankerlang.dev/examples/): the ones for the ESP32, and
  those written for every board.
- [The ESP32's board page](index.md): its pins, what works
  on it, and its traps.

## The WROVER's external RAM

A WROVER module has external RAM (PSRAM) beside its flash; a WROOM
module has none. On the WROVER, an array marked `[External]` goes there,
at 40 MHz. GPIO 16 and 17 carry it, so they are not pins a program can
use on that board.

The WROVER-E's part holds 8 MB, and a program gets the first 4 MB of
it. That is the chip's limit, not the part's: an ESP32 can show a
program 4 MB of external RAM at a time. Reaching the other half means
changing which part is shown while the program runs (ESP-IDF calls it
himem), and clanker doesn't do that yet. On an ESP32-S3 module the
whole 8 MB is there at once.
