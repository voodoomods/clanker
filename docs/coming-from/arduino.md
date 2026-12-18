---
title: Clanker for Arduino users
description: Arduino's setup, loop, digitalWrite, millis and Serial next to clanker's Main, tasks and library, and what an Arduino Uno can do under clanker today.
---

# Clanker for Arduino users

This page is for people who write Arduino sketches. It puts a sketch
next to the clanker program that does the same, names the clanker
function for each Arduino one you use most, and says plainly what an
Arduino Uno can and can't do under clanker today.

One thing first: clanker's Arduino Uno support is a **preview**. On an
Uno itself, pins, time, a timer interrupt and the console have run. The
rest of what is below (the clock, pin interrupts, tasks, I2C, SPI, PWM,
analog inputs, settings kept in the EEPROM) is in the library for both
boards' chips and has run on a board with the Leonardo's chip, which is
supported; for the Uno's chip it has run in an emulator, or not yet. [What an Uno can do today](#what-an-uno-can-do-today) has the list.

## setup() and loop() become Main()

A sketch has two functions: `setup()` runs once, then `loop()` runs for
ever.

```cpp
void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH);
  delay(500);
  digitalWrite(LED_BUILTIN, LOW);
  delay(500);
}
```

A clanker program has one, `Main()`. What would go in `setup()` goes at
its top, and the loop is written out:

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

```text
clanker build blink.clank --board arduino-uno --elf blink.elf
```

- `--board arduino-uno` picks the chip (the ATmega328P) and the board's
  pin names. `Led` is the board's LED, pin 13; the pins printed on the
  board are `D2` to `D13` and `A0` to `A5`.
- The console is on before `Main` starts, at 115,200 baud on the board's
  USB port. There is no `Serial.begin`.
- A program that returns from `Main` ends: the chip sleeps. Nothing calls
  `Main` again.
- The firmware is put on the board with avrdude, through the boot loader
  the Uno already has. There is no upload button and no `clanker flash`
  yet. Building for an AVR also needs avr-gcc installed: clanker links
  its libgcc.

On the supported boards, a program can also have **tasks**: functions
that each run as if they had the processor to themselves, so two things
that each loop and wait don't have to be woven into one `loop()`. The
Uno has no tasks yet. See [Tasks](../reference/tasks.md).

## The functions you use most

The same names work on every board that has the function; a pin is a
number, or the board's name for it.

| Arduino | Clanker | On the Uno |
|---|---|---|
| `pinMode(p, OUTPUT)` | `PinOut(p)` | yes |
| `pinMode(p, INPUT_PULLUP)` | `PinIn(p, Pull.Up)` | yes |
| `pinMode(p, INPUT)` | `PinIn(p, Pull.None)` | yes |
| `digitalWrite(p, HIGH)` | `PinHigh(p)`, or `PinSet(p, true)` | yes |
| `digitalWrite(p, !digitalRead(p))` | `PinToggle(p)` | yes |
| `digitalRead(p)` | `PinRead(p)`, which gives a `bool` | yes |
| `delay(ms)` | `DelayMs(ms)` | yes |
| `delayMicroseconds(us)` | `Delay(us)` | yes |
| `millis()`, `micros()` | `Micros()`, and `Uptime()` for 64 bits: both in microseconds | in the emulator |
| `Serial.print("text")` | `Print("text")` | yes |
| `Serial.print(n)` | `PrintInt(n)`, `PrintUInt(n)`, `PrintLong(n)`, `PrintHex(n, digits)` | yes |
| `Serial.read()`, `Serial1` | `UartOn`, `UartTake`, `UartSend`, on a UART of the program's own | no: the Uno's one UART is the console. The Leonardo has one beside its USB console |
| `attachInterrupt(...)` | `PinWatch(pin, edge)` and a function marked `[Interrupt(IrqPins)]` | in the emulator |
| `analogRead(p)` | `AdcOn`, `AdcRead(pin)`: 0 to 1023 | not run |
| `analogWrite(p, v)` | `PwmOn(pin, hz)`, `PwmDuty` | not run |
| `Wire` (I2C), `SPI` | `I2cOn`, `I2cWriteRead`, `SpiOn`, `SpiSwap` | in the emulator, with no device on the wires |
| `EEPROM.read`, `EEPROM.update` | `EepromRead`, `EepromWrite`; or `SettingGet`, `SettingSet` for numbers kept by name | in the emulator |

"In the emulator" is simavr's model of the Uno's chip; "not run" is code
that the Leonardo's chip ran on a board and the Uno's has not run
anywhere.

A pin with its pull-up needs a moment to rise before it is read: wait
10 microseconds (`Delay(10)`) between `PinIn` and the first `PinRead`.

There is no `float` printing. `PrintFixed(235, 1)` prints `23.5`: work
out a whole number of tenths, hundredths or thousandths and print that.

## Interrupts

On the Uno, `TickEvery(us)` asks for an interrupt every so many
microseconds (32,768 at most), and the function marked
`[Interrupt(IrqTimer1Compare)]` handles it. This program counts
milliseconds with it, and has run on an Uno:

<!-- check: board arduino-uno -->
```clanker
static uint ms;

[Interrupt(IrqTimer1Compare)]
void OnTick() {
    TickSeen();
    ms++;
}

void Main() {
    PinOut(Led);
    TickEvery(1000);            // every 1,000 microseconds
    uint last = 0;
    while (true) {
        Wait();                 // sleeps until the next interrupt
        uint now;
        atomic { now = ms; }    // 32 bits are four reads on this chip
        if (now - last >= 500) {
            last += 500;
            PinToggle(Led);
        }
    }
}
```

- **Nothing is marked `volatile`.** The compiler sees that `ms` is used
  by the handler and by `Main`, and reads it from memory each time.
- **`atomic { }`** is code no interrupt runs in the middle of. The
  compiler refuses some uses of a shared variable outside it, and says
  why.
- **While `TickEvery` is on,** `Delay`, `DelayMs`, `Ticks` and `Micros`
  are not for use: the timer they read starts again from 0 at each
  interrupt. `AlarmEvery(us)` with a handler marked
  `[Interrupt(IrqAlarm)]` does the same job and leaves the timer
  counting.

`PinWatch` turns a pin's change into an interrupt, which is what
`attachInterrupt` does:

| A sketch | Clanker |
|---|---|
| `attachInterrupt(n, f, RISING)` | `PinWatch(pin, Edge.Rising)` |
| `attachInterrupt(n, f, FALLING)` | `PinWatch(pin, Edge.Falling)` |
| `attachInterrupt(n, f, CHANGE)` | `PinWatch(pin, Edge.Both)`, and `PinEdge(pin)` in the handler says which it was |
| `detachInterrupt(n)` | `PinUnwatch(pin)` |

On the Uno every pin can be watched. On the Leonardo it is the pins
marked 0 to 3 and 7, each with an edge detector of its own, and 8 to 11
with the SPI pins, which ask together as a port. One handler, marked
`[Interrupt(IrqPins)]`, takes them all. See
[A pin that rises or falls](../reference/interrupts.md#a-pin-that-rises-or-falls).

## What the compiler does for you

Some mistakes that a sketch compiles and runs with, clanker refuses or
stops:

- **An index outside its array** stops the program, and the console
  says the file and the line. In a sketch it writes over some other
  variable. Where the compiler can prove the index is inside, as in most
  `for` loops over an array, there is no test in the code.
- **A division by zero** stops the program the same way.
- **Whole numbers wrap**, every time: a `byte` at 255 plus one is 0.
- **Mixing types** without saying so, such as a `long` into an `int`, is
  refused with a message that says which cast to write.

<!-- check: body -->
```clanker
int[4] readings = { 10, 20, 30, 40 };
int total = 0;
for (int i = 0; i < readings.Length; i++) total += readings[i];
PrintInt(total / readings.Length);
Print("\n");
```

## What an Uno can do today

From the [known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where)
and the Uno's benchmark write-up:

- **It runs on an Uno R3:** the console, time (`Delay`, `DelayMs`), a
  timer interrupt, and pins, with a pull-up read. The language's test
  programs pass on the board.
- **In simavr, an emulator of the chip, and not yet on an Uno:** the
  clock (`Micros`, `Uptime`) and the alarm, pin interrupts, tasks (7 at
  most, in the chip's 2 KB), settings kept in the EEPROM, and I2C and
  SPI with nothing on their wires.
- **Not run for the Uno's chip at all:** PWM and the analog inputs. The
  code is the Leonardo's chip's, which ran it on a board.
- **No UART beyond the console** (the chip has one), **and no floats.**
- **Texts are in RAM.** The chip can't read flash as memory, so every
  text in quotes takes some of the Uno's 2 KB of RAM. There is nothing
  like `PROGMEM` yet.
- **A clanker program can be smaller than C,** or larger. Against C on
  avr-libc, built for size, three of five programs are smaller and two
  are larger: one with a timer interrupt by 42%, one of 64-bit
  arithmetic by 6%. The [small chips benchmarks](https://clankerlang.dev/benchmarks/small-chips/)
  have the table. An Arduino sketch itself has not been measured.
- **The Arduino Nano's board file** is from the board's papers and has
  not been tried on a board.

The Leonardo (ATmega32U4) is supported, with a console over its own
USB port. Its board name is `arduino-leonardo`. Its chip has run all of
the above on a board (I2C without a byte read), with the limits the
[known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where) list.

## What there isn't yet

- **No library manager and no shields.** There is no package of drivers
  for sensors, displays or motor shields. A part is driven from its
  datasheet, through the pins and the devices the library has.
- **No IDE upload button.** Clanker builds from the command line.
  [Editor setup](../learn/editor.md) covers Visual Studio Code.
- **No macOS.** The compiler runs on Windows and on Linux.
- **No forum full of answers.** Clanker is new, and an alpha. The
  [FAQ](../resources/faq.md) has the questions asked so far.
