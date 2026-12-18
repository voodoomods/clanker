---
title: Clanker for C programmers
description: How clanker compares with embedded C, from registers and interrupts to integers, arrays, linking C objects and what is still missing.
---

# Clanker for C programmers

This page is for engineers who write firmware in C. It puts small pieces
of C next to the clanker that does the same, says what the compiler does
differently, and ends with what a C engineer will miss today.

Two things first. A clanker program is the whole firmware: the startup
code, the clock, the console and the drivers are clanker too, compiled
with no SDK, RTOS or C library underneath. And clanker is
an alpha: read [Known limitations](https://clankerlang.dev/resources/limitations/) before
planning anything on it.

## Registers: named bits instead of masks

In C, a register is a pointer cast and a set of `#define`s for its
fields. Nothing stops a mask from one register being used on another, or
a value too wide for its field.

```c
#define BLINK_CR      (*(volatile uint32_t *)0x40000000)
#define BLINK_CR_ON   (1u << 0)
#define BLINK_CR_DIV  (7u << 4)

uint32_t cr = BLINK_CR;
cr &= ~BLINK_CR_DIV;
cr |= BLINK_CR_ON | (3u << 4);
BLINK_CR = cr;
```

In clanker, a `registers` block is the layout, and its bits have names
and widths. A device is that layout at an address.

```clanker
registers Blinker {
    uint CR at 0x00 {
        bool ON at 0;
        uint DIV at 6:4;
    }
    uint COUNT at 0x04;
}

Blinker BLINK at 0x40000000;

void Main() {
    BLINK.CR.Update(ON: true, DIV: 3);  // one read, one write
    BLINK.CR.ON = false;                // one named bit
    uint now = BLINK.COUNT;
}
```

- A constant that doesn't fit its field is refused: setting `DIV` to 9
  gives "`DIV` is 3 bit(s), 0 to 7, and this is 9".
- Every read and write of a register goes to the chip, in the order the
  program says. Nothing is marked `volatile`.
- The chip libraries describe the devices they drive this way, and they
  are clanker source you can read.
- Not there yet: marking a register whose bits are cleared by writing 1.

The rules are in [Registers and devices](../reference/registers.md).

## Interrupts and shared state

In C, a variable a handler shares is marked `volatile`, and a
read-modify-write outside the handler is wrapped in code that turns
interrupts off. Forgetting either compiles without a word.

```c
static volatile uint32_t ticks;

void TIM2_IRQHandler(void) {
    TIM2->SR = 0;
    ticks++;
}

uint32_t take_ticks(void) {
    __disable_irq();
    uint32_t seen = ticks;
    ticks = 0;
    __enable_irq();
    return seen;
}
```

In clanker, `[Interrupt(...)]` makes a function a handler. The compiler
finds what the handler shares with the rest of the program by itself,
and reads and writes it in memory each time. `atomic { }` is code
that no handler runs in the middle of.

<!-- check: run h7 "ticks" -->
```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;
}

void Main() {
    AlarmEvery(1000);                   // every 1,000 microseconds
    for (int n = 0; n < 3; n++) {
        DelayMs(100);
        uint seen;
        atomic {
            seen = ticks;
            ticks = 0;
        }
        PrintUInt(seen);
        Print(" ticks\n");
    }
}
```

The difference from C is what happens when the guard is forgotten. A
change to a shared variable that reads it, works out a new value and
writes it back is refused outside `atomic`:

<!-- check: refuse "can run in between" -->
```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;
}

void Main() {
    AlarmEvery(1000);
    ticks -= 10;
}
```

```text
error: this reads `ticks`, works out the new value and writes it, and the
interrupt handler `OnAlarm`, which also writes `ticks`, can run in between:
its change would be lost. Do the update inside `atomic { }`
```

A 64-bit variable shared with a handler is refused outside `atomic` too,
since a 32-bit processor reads it in two steps.

A loop such as `while (!flag) Wait();` can sleep for good if the
interrupt arrives between the test and the sleep, as it can in C. In C
the cure is a different sequence on each processor (`sei(); sleep_cpu();`
on an AVR, `wfi` under `PRIMASK` on a Cortex-M). In clanker it is one
block on all of them, `atomic { while (!flag) Wait(); }`: the sleep lets
interrupts in as it begins, so the interrupt can't fall between the
two. The rules are in
[Interrupts and sharing](../reference/interrupts.md) and
[Atomic](../reference/atomic.md).

## Whole numbers

C leaves signed overflow undefined, converts between signed and unsigned
without a word, and narrows on assignment:

```c
int32_t big = INT32_MAX;
big++;          /* undefined: the optimizer may assume it can't */

int64_t wide = 5000000000;
int32_t narrow = wide;      /* compiles; the high bits are lost */

int32_t a = -1;
uint32_t b = 1;
if (a < b) { }              /* false: a becomes 4294967295 */
```

In clanker, every whole-number type wraps, signed ones too, and the
optimizer knows it. Narrowing needs a cast, and so does mixing signed
with unsigned.

<!-- check: body -->
```clanker
int big = 2147483647;
big++;                      // wraps to -2147483648
long wide = 5000000000L;
int narrow = (int)wide;     // the cast says the high bits go
int a = -1;
uint b = 1;
if (a < (int)b) Print("smaller\n");
PrintInt(big);
Print("\n");
```

Without the cast, the compiler refuses the line and says why:

<!-- check: refuse "needs a cast" -->
```clanker
void Main() {
    long wide = 5000000000L;
    int narrow = wide;
}
```

```text
error: `narrow` is int, and this is long: that could lose something, so
it needs a cast, `(int)...`
```

A literal that doesn't fit its type is refused too. A division or a
remainder by zero stops the program, unless the compiler proves the
divisor isn't zero. The types are `sbyte`, `byte`, `short`, `ushort`,
`int`, `uint`, `long` and `ulong`, of 8 to 64 bits; `int` is 32. See
[Types and values](../reference/types.md).

## Arrays that know their length

A C array passed to a function is a pointer, and its length travels
beside it, if at all:

```c
int sum(const int *a, size_t n) {
    int s = 0;
    for (size_t i = 0; i < n; i++) s += a[i];
    return s;
}
```

A clanker array carries its length. A parameter written `in int[]` or
`ref int[]` (a span) takes an array of any length, and `.Length` gives
it.

```clanker
static int[8] samples;

static int Sum(in int[] a) {
    int s = 0;
    for (int i = 0; i < a.Length; i++) s += a[i];
    return s;
}

void Main() {
    samples[3] = 7;
    PrintInt(Sum(samples));
    Print("\n");
}
```

An index outside its array stops the program, and the console says the
file and the line. Where the compiler can prove an index is inside, as
in the loop above, there is no test in the code. An index it knows is
outside is refused before the program runs ("index 8 is outside this
array of 8"). `clanker checks` lists the tests that are left
in a program and where they are. See
[Checks and requires](../reference/checks.md).

A function can say what it asks of its callers with `requires`, and the
compiler holds every call to it:

```clanker
static int[8] table;

static int Get(in int[] from, int i)
    requires 0 <= i && i < from.Length
{
    return from[i];     // no test: every call keeps the promise
}

void Main() {
    PrintInt(Get(table, 6));
    Print("\n");
}
```

A call it can prove keeps the promise has no test; a call it can't prove
is tested at the call; a call that can never keep it is refused. The
chip libraries use this to turn a baud rate or a pin function the chip
can't do into a compile error.

## No headers, no preprocessor

There is no `#include`, `#define` or `#ifdef`. The files named on the
command line and the chip's library are compiled together as one
program, so nothing is declared before it is used, and the order of the
files doesn't matter. A `const` takes the place of a `#define` for a
number, and can size an array. Namespaces and `using` keep names apart.

```clanker
const int Samples = 16;
static int[Samples * 2] buffer;

namespace Filter {
    public static int Half(int x) { return x / 2; }
}

void Main() {
    PrintInt(Filter.Half(buffer.Length));
    Print("\n");
}
```

```text
clanker build main.clank filter.clank --chip stm32h7 --elf app.elf
```

Because the whole program is compiled at once, the optimizer sees every function
at the same time. There is no separate compilation, and no build system
to write: one command builds the firmware. See
[Files and names](../reference/files-and-names.md).

## Linking existing C

A team with a C firmware can bring clanker in one module at a time, and
a clanker firmware can call C.

- `[Export("name")]` gives a clanker function a name C can call.
  `-o file.o` writes an object file to link into a C build. This is how
  the benchmark rigs put clanker code inside ESP-IDF, the Pico SDK and
  ST's HAL.
- `extern` declares a function or a static that C defines, and
  `--link other.o` links that object into a clanker firmware.

```clanker
// Called from C as clanker_scale.
[Export("clanker_scale")]
uint Scale(uint x, uint num, uint den)
    requires den != 0
{
    return (uint)((ulong)x * num / den);
}

// Defined in C, in filter.o.
extern int c_filter(int x);
```

```c
uint32_t clanker_scale(uint32_t x, uint32_t num, uint32_t den);

int c_filter(int x) { return x / 2; }
```

What crosses today is whole numbers, floats and `bool`; arrays and
structs as parameters don't yet. A `requires` on an exported function is
tested at the call from C. The C header is written by hand. This is a
preview; see [Mixing with C](../reference/c.md).

## What you will miss

Said plainly, so it doesn't surprise you later. The full list is in
[Known limitations](https://clankerlang.dev/resources/limitations/).

- **No debugger information.** The compiler writes no DWARF, so a
  clanker program can't be stepped through in a debugger yet. A failed
  check says the file and line on the console.
- **Fewer devices than a vendor's HAL.** On the STM32H7, the RP2350
  and the ESP32-S3 there are pins, time, UART, SPI, I2C, PWM,
  ADC, DMA, LED strips, I2S and settings in flash, and CAN on the S3 and
  the H7; the RP2040 has pins, time, UART, SPI, I2C, PWM, ADC and
  settings. That is far less than ST's or Espressif's libraries cover. The
  preview chips have pins, time and a few devices each.
- **Few chips.** Eleven, seven of them supported. A new board is a file
  of a few lines; a new chip needs the compiler.
- **No heap.** Everything is static or on the stack.
- **No macOS.** The compiler runs on Windows and on Linux, x86-64.
- **No `clanker flash`.** A board is loaded with its maker's tool:
  esptool, a UF2 drive or picotool, OpenOCD, avrdude.
- **The compiler stops at the first error** it finds.
- **Bigger when built for speed.** A bare firmware built for speed is
  2.3 times C's size on the H7 and 54% larger on the S3; built for size
  it is smaller on both.
- **Slower where the chip has no instruction.** On the ESP32-S3,
  `long / long` takes 1.5 times as long as GCC's library routine.

## The numbers

Each feature is timed against C on the boards: the language's kernels,
interrupts, drivers, size. The results, with the losses, are in the
[benchmarks](https://clankerlang.dev/benchmarks/): see
[the language](https://clankerlang.dev/benchmarks/language/),
[size](https://clankerlang.dev/benchmarks/size/) and [drivers](https://clankerlang.dev/benchmarks/drivers/).
