---
title: See what your program prints
description: Where Print's text goes on each board clanker knows, and how to read it on your computer.
---

# See what your program prints

> **Status:** supported on the chips marked supported in [the boards table](boards/index.md); preview on the others

`Print` writes to the board's console. Where that is, and how you read
it, depends on the board. This page assumes the program is already on
the board: each board's [first-program page](boards/index.md) says how
to put it there.

| Board | The console is | Speed | Read it with |
|---|---|---|---|
| ESP32-S3-DevKitC-1 | UART 0, on the port marked UART | 115,200 baud | a serial terminal |
| XIAO ESP32-S3 Sense | the chip's own USB port | any | a serial terminal |
| ESP32 boards (WROVER, WROOM) | UART 0, on the board's USB port | 115,200 baud | a serial terminal |
| STM32H7 (DevEBox H743) | RTT, through the ST-Link probe | none: no UART | OpenOCD and a TCP client |
| Pico 2 W, Pico 2 | UART 0, on GP0 and GP1 | 115,200 baud | a USB-serial adapter, or picotool after the program ends |
| RP2040 (CANBed Dual, Pico) | UART 0, on GPIO 0 and 1 | 115,200 baud | a USB-serial adapter, or picotool after the program ends |
| Arduino Uno, Nano | the UART on pins 0 and 1, on the board's USB port | 115,200 baud | a serial terminal |
| Arduino Leonardo | the chip's own USB port | any | a serial terminal |
| CH32V003 | USART1, on PD5 | 115,200 baud | a USB-serial adapter (untested on a chip) |

## A serial terminal

pyserial has one (`pip install pyserial`; esptool brings it too). Find
the port, then open it:

=== "Windows"

    ```text
    python -m serial.tools.list_ports
    python -m serial.tools.miniterm COM5 115200
    ```

=== "macOS"

    ```text
    python3 -m serial.tools.list_ports
    python3 -m serial.tools.miniterm /dev/cu.usbserial-0001 115200
    ```

=== "Linux"

    ```text
    python3 -m serial.tools.list_ports
    python3 -m serial.tools.miniterm /dev/ttyUSB0 115200
    ```

    If it says the permission is denied, add yourself to the group that
    owns the port (`dialout` on Debian and Ubuntu) and log in again.

Ctrl+] closes it. Any other serial terminal does the same job: the
Arduino IDE's serial monitor, PuTTY, screen.

## ESP32-S3 and ESP32 boards

Open the port with `--rts 0 --dtr 0` after the port's name, so that the
terminal leaves the board running:

```text
python -m serial.tools.miniterm --rts 0 --dtr 0 COM5 115200
```

Then press the board's reset button (RST or EN) to see the program from
its start. A few lines from the chip's ROM come first; they are not the
program's.

On the ESP32-S3-DevKitC-1, the port is the one marked UART. The other,
marked USB, shows nothing unless the program was built with
`--set console=usb`.

## XIAO ESP32-S3 Sense, and an S3 built with the USB console

The console is the chip's own USB port (`console = "usb"`, which the
XIAO's board file sets, or `--set console=usb` on another S3 board).
What the program prints before your terminal has the port open is lost.
A program that prints all the time shows the rest; one that prints once
at its start shows nothing. The speed you give the terminal doesn't
matter.

## STM32H7

The console is RTT: the program writes into its own memory, and the
debug probe reads it from there while the program runs. Start OpenOCD
with the RTT server, as [the STM32H7 page](boards/stm32h7.md#3-put-it-on-the-board)
does (leave out `program blink.elf verify;` to read a program that is
already on the board), then connect to port 19021:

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

## Pico 2 W, Pico 2 and RP2040 boards

There is no USB console on these chips in clanker yet: `--set
console=usb` is for the ESP32-S3 and the ATmega32U4 only. There are two
ways to read UART 0.

**While the program runs**, with a 3.3 V USB-serial adapter: its RX to
GP0 (GPIO 0; the TX pin of the CANBed Dual's header), and its GND to a
GND pin. Open the adapter's port with a serial terminal at 115,200 baud.

**After the program ends**, with picotool and no wiring: the library
keeps what was printed, and when `Main` returns it stores it in flash
and restarts the board in its USB mode. Then:

=== "Windows"

    ```text
    picotool save -r 0x101f0000 0x101f2000 console.bin
    python -c "d = open('console.bin', 'rb').read(); n = int.from_bytes(d[4:8], 'little'); print(d[8:8 + n].decode())"
    ```

=== "macOS"

    ```text
    picotool save -r 0x101f0000 0x101f2000 console.bin
    python3 -c "d = open('console.bin', 'rb').read(); n = int.from_bytes(d[4:8], 'little'); print(d[8:8 + n].decode())"
    ```

=== "Linux"

    ```text
    picotool save -r 0x101f0000 0x101f2000 console.bin
    python3 -c "d = open('console.bin', 'rb').read(); n = int.from_bytes(d[4:8], 'little'); print(d[8:8 + n].decode())"
    ```

The file starts with the letters `clnk` and the text's length; without
them, the program did not end and nothing was stored. Only the first
8,184 bytes a program prints are kept.

## Arduino Uno and Nano

Open the board's port at 115,200 baud. Opening it restarts the board,
so you see the program from its start, after about a second in the boot
loader.

## Arduino Leonardo

The console is the chip's own USB port, which appears as a serial port
of its own while a clanker program runs. Nothing is sent until a program
on the computer has the port open; build with `--set console_wait=open`
to make the firmware wait for that before `Main`, so a line printed at
the start isn't lost. Don't open the port at 1,200 baud: that asks the
board for its boot loader.

## CH32V003

USART1 sends on PD5 at 115,200 baud: a 3.3 V USB-serial adapter's RX on
PD5 and its GND on the board's GND would read it. No CH32V003 chip has
run a clanker program yet, so this is untested.
