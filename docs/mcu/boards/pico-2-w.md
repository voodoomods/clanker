---
title: Your first program on a Raspberry Pi Pico 2 W
description: Blink an LED and read what a program prints on a Raspberry Pi Pico 2 W or Pico 2 with clanker, from the first line of code to the board.
---

# Your first program on a Raspberry Pi Pico 2 W

> **Status:** supported

At the end of this page an LED blinks on your Pico 2 W, and you have read
what a second program printed.

The Pico 2 W's own LED is wired to its WiFi chip, not to the RP2350, and
clanker can't light it yet. So this page has you wire an LED to a pin.
The chip has run every test suite and benchmark on the board, but this
blink program has been built and not yet seen running: no Pico example
has run on a board so far.

## What you need

- A Raspberry Pi Pico 2 W (a Pico 2 works too: see the end of step 1),
  and a USB cable that carries data.
- An LED, a resistor of 220 to 1,000 ohms, and a breadboard or two
  jumper wires.
- Clanker, installed: see [Install](../../learn/install.md).
- picotool, to read the console in step 4: the `picotool` package of
  your package manager, or the one PlatformIO installs for its Raspberry
  Pi boards.
- About 15 minutes once clanker is installed. Nobody has timed it on a
  fresh machine yet.

## 1. Write blink

Save this as `blink.clank`:

<!-- check: chips pico -->
```clanker
const int Led = 15;

void Main() {
    PinOut(Led);
    while (true) {
        PinToggle(Led);
        DelayMs(500);
    }
}
```

`PinOut` makes GP15 an output, `PinToggle` flips it, and `DelayMs`
waits half a second.

Wire the LED and the resistor in a line from GP15 (pin 20, at the
board's edge) to a GND pin, with the LED's longer leg towards GP15.

On a Pico 2 without the W, the board's own LED is GP25: set `Led` to 25,
wire nothing, and build with `--board pico-2` in step 2. That board file
has not been tried on a board.

## 2. Build it

```text
clanker build blink.clank --board pico-2-w --elf blink.elf --uf2 blink.uf2
```



When it works it prints nothing. It writes `blink.uf2`, the file the
board takes, and `blink.elf`, the firmware (with `blink.o` and `blink.ld`
beside it, which the build used). `--board pico-2-w` picks the chip, the
RP2350.

## 3. Put it on the board

Hold the BOOTSEL button while you plug the board into your computer. A
drive called `RP2350` appears. Copy `blink.uf2` onto it:

=== "Windows"

    Drag `blink.uf2` onto the drive in File Explorer, or in PowerShell
    (the drive's letter may not be E:):

    ```text
    copy blink.uf2 E:\
    ```

=== "macOS"

    ```text
    cp blink.uf2 /Volumes/RP2350/
    ```

=== "Linux"

    ```text
    cp blink.uf2 /media/$USER/RP2350/
    ```

The board's boot ROM writes the file to flash and starts it, and the
drive goes away.

## 4. See it run

The LED is on for half a second, off for half a second, and so on. If it
stays dark, turn the LED round.

Blink never ends. A Pico whose program never ends takes the next one
only one way: unplug it, hold BOOTSEL, and plug it in again.

### The console

`Print` writes to UART 0, on GP0 and GP1, at 115,200 baud. The Pico has
no USB console in clanker yet. Without a USB-serial adapter you read the
console after the program ends: the library keeps what was printed, and
when `Main` returns it stores it in flash and restarts the board in its
USB mode.

Save this as `hello.clank`:

<!-- check: chips pico -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

Build it, and load it as in step 3 (BOOTSEL first: blink is still
running):

```text
clanker build hello.clank --board pico-2-w --elf hello.elf --uf2 hello.uf2
```

Hello prints its line and ends, and the `RP2350` drive comes back by
itself. Read what it printed with picotool, which saves the console's
part of flash to a file, and Python, which takes the text out of it:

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

```text
hello from clanker
```

If the file does not start with the letters `clnk`, the program did not
end, and nothing was stored.

To see the console while a program runs, connect a 3.3 V USB-serial
adapter: its RX to GP0, its GND to a GND pin. [See what your program
prints](../console.md) says how to read it.

## 5. What to try next

You wrote a program, built it into a firmware, put it on the board, and
read its console. Next:

- Change `DelayMs(500)` to `DelayMs(100)` and load blink again.
- [The tour](../../tour/index.md): the language, one short program at a
  time.
- [The examples](https://clankerlang.dev/examples/): a button, PWM, the analog
  converter, an LED strip, both cores.
- [The Pico 2 W's board page](index.md): its pins, what
  works on it, and its traps.
