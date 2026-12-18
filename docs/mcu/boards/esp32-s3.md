---
title: Your first program on an ESP32-S3 board
description: Blink the colour LED and read the console on an ESP32-S3-DevKitC-1 (or a XIAO ESP32-S3 Sense) with clanker and esptool.
---

# Your first program on an ESP32-S3 board

> **Status:** supported

At the end of this page the colour LED on your ESP32-S3-DevKitC-1 changes
colour every half second, and you have read what a second program
printed. The chip has run every test suite and benchmark on this board;
this blink program has been built and not yet seen running on it. A XIAO
ESP32-S3 Sense is at the end of the page.

## What you need

- An ESP32-S3-DevKitC-1, and a USB cable that carries data.
- Clanker, installed: see [Install](../../learn/install.md).
- esptool, the ESP32s' flashing tool: `pip install esptool`. It brings
  pyserial, whose terminal reads the console.
- About 15 minutes once clanker is installed, and a few more for the
  backup in step 3. Nobody has timed it on a fresh machine yet.

The board has two USB ports. **Plug into the one marked UART.** The
console is there, through the board's USB-serial chip. The other port,
marked USB, is the chip's own and shows nothing from this page's
programs.

## 1. Write blink

The board's LED is a colour LED of the kind LED strips are made of, so
"blink" means changing colour. Save this as `blink.clank`:

<!-- check: chips s3 -->
```clanker
const int Led = 38;

static byte[3] colours;             // one LED: three bytes

static void Show(byte red, byte green, byte blue) {
    StripSet(ref colours, 0, red, green, blue);
    StripShow(colours);
}

void Main() {
    StripOn(0, Led);
    while (true) {
        Show(32, 0, 0);
        DelayMs(500);
        Show(0, 32, 0);
        DelayMs(500);
        Show(0, 0, 32);
        DelayMs(500);
        Show(0, 0, 0);
        DelayMs(500);
    }
}
```

`StripOn` sends a strip's signal on the LED's pin, `StripSet` puts a
colour in the array, and `StripShow` sends it. 32 of 255 is bright
enough to look at.

The LED is on GPIO 38 on board revision 1.1 and GPIO 48 on revision 1.0.
The revision is printed on the board, under the module. On 1.0, set `Led`
to 48.

## 2. Build it

```text
clanker build blink.clank --board esp32-s3-devkitc-1 --elf blink.elf
```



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

A clanker firmware goes where the board's boot loader is, at the start
of flash. The program on the board now (from Arduino, ESP-IDF or
PlatformIO, or the one it came with) doesn't start again until its boot
loader is written back. Read the whole flash into a file first. On a
16 MB board this takes several minutes:

=== "Windows"

    ```text
    esptool --chip esp32s3 --port COM5 --baud 460800 read-flash 0 ALL s3-backup.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32s3 --port /dev/cu.usbserial-0001 --baud 460800 read-flash 0 ALL s3-backup.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32s3 --port /dev/ttyUSB0 --baud 460800 read-flash 0 ALL s3-backup.bin
    ```

`esptool --chip esp32s3 --port COM5 write-flash 0 s3-backup.bin` puts it
all back. An upload from Arduino, ESP-IDF or PlatformIO also writes
their boot loader back, so the board is never left unusable.

### Write blink

=== "Windows"

    ```text
    esptool --chip esp32s3 --port COM5 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x0 blink.bin
    ```

=== "macOS"

    ```text
    esptool --chip esp32s3 --port /dev/cu.usbserial-0001 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x0 blink.bin
    ```

=== "Linux"

    ```text
    esptool --chip esp32s3 --port /dev/ttyUSB0 --baud 460800 write-flash --flash-mode keep --flash-freq keep --flash-size keep 0x0 blink.bin
    ```

esptool writes the image at the start of flash (`0x0`), checks it, and
resets the board, which starts the program.

## 4. See it run

The LED is red, green, blue and off, half a second each, over and over.
If it stays dark, your board is the other revision: change `Led` (step
1), build and write again.

### The console

`Print` writes to UART 0, which is the port marked UART, at 115,200 baud.
Save this as `hello.clank`:

<!-- check: chips s3 -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

Build it and write `hello.bin` as in steps 2 and 3:

```text
clanker build hello.clank --board esp32-s3-devkitc-1 --elf hello.elf
```

Hello prints once, as it starts, so open the console first and then
restart the board. Open it with pyserial's terminal:

=== "Windows"

    ```text
    python -m serial.tools.miniterm --rts 0 --dtr 0 COM5 115200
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
the board's RST button. A few lines from the chip's ROM come first, then:

```text
hello from clanker
```

Ctrl+] closes the terminal.

## 5. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- Change the colours in `Show(...)`, build and write again.
- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): a rainbow, the BOOT button,
  PWM, I2C, both cores.
- [The ESP32-S3's board page](index.md): its pins, what
  works on it, and its traps.

## On a XIAO ESP32-S3 Sense

The XIAO has one USB port, the chip's own, and its console is there: its
board file sets `console = "usb"`. It has an orange LED on GPIO 21. What
a program prints before your terminal has the port open is lost, so this
program prints all the time. Save it as `blink.clank`:

<!-- check: board xiao-esp32s3-sense -->
```clanker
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

```text
clanker build blink.clank --board xiao-esp32s3-sense --elf blink.elf
```

Back it up and write it with the same esptool commands as above, on the
XIAO's port, with `xiao-backup.bin` for the backup (8 MB). Open the port
with the terminal as above: the LED blinks, and the console counts
`blink 1`, `blink 2`, and so on. The XIAO has run the console, its
external RAM and its camera with clanker; this program has not run on it.
