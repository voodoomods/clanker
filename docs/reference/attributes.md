---
title: Attributes
description: The nine attributes clanker has, what each one does, and where it may stand.
---

# Attributes

An attribute stands in square brackets before a declaration. Clanker
has nine; any other name is refused.

| Attribute | On | What it does |
|---|---|---|
| `[Export("name")]` | a function or static | the linker knows it by this name, so C can use it |
| `[Interrupt(n)]` | a function | it is the [handler](interrupts.md) for interrupt `n` |
| `[Task(priority)]`, `[Task(priority, bytes)]` | a function | it runs as a [task](tasks.md), on a stack of that many bytes |
| `[Core(n)]` | a task | it runs on core `n`, 0 or 1 |
| `[Ram]` | a function | it runs from RAM, not flash |
| `[Inline]` | a function | a call that gives it a constant is done in place |
| `[Small]` | a function | a build for speed keeps it as one copy, called from each place |
| `[Dma]` | an array | it sits alone on whole cache lines, for devices that move memory |
| `[External]` | an array | it is kept in the board's external RAM (PSRAM) |

Any other name is refused:

<!-- check: refuse "unknown attribute `Fast`" -->
```clanker
[Fast] static int Twice(int v) { return v * 2; }
```

```text
error: unknown attribute `Fast`: there are [Export("symbol")],
[Interrupt(number)], [Task(priority)], [Core(number)], [Ram], [Inline],
[Small], [Dma] and [External]
```

An attribute stands on its own line or on the declaration's, and a
declaration may have several: `[Task(2)] [Core(1)]`.

## Export

`[Export("name")]` goes on a function or a static. The linker knows it
by that name, so that C can call or use it: see
[Mixing with C](c.md). The name is letters, digits, `_`, `.` and `$`,
not starting with a digit: "`bad name` isn't a name the linker takes".
An exported function can't take or return a struct by value: "`Get` is
visible outside the program, so it can't take or return a struct by
value yet: use `ref`".

## Interrupt

`[Interrupt(n)]` goes on a function `void Name()` with a body, which
becomes the handler of interrupt `n`, a constant. One handler for each
interrupt; a program never calls one. The rules, and what the compiler
refuses: [Interrupts and sharing](interrupts.md#handlers).

## Task

`[Task(priority)]` and `[Task(priority, bytes)]` go on a function
`void Name()` with a body, which runs as a [task](tasks.md): the
priority from 0 to 255, the larger the more urgent; the bytes of its
stack from 256 to a megabyte, a multiple of 16.

| Error | When |
|---|---|
| "[Task] goes on a function: the one that runs as the task" | on a variable |
| "a task's priority is from 0 to 255, the larger the more urgent, and this is 300" | a priority outside |
| "a task's stack is from 256 bytes to a megabyte, a multiple of 16, and this is 100" | a stack outside |
| "`Both` is an interrupt handler, so it can't be a task as well" | with `[Interrupt]` |

## Core

> **Works on:** Pico 2 W (RP2350), ESP32-S3 · **Status:** preview

`[Core(n)]` goes with `[Task]`: the task runs on core `n`, 0 (the first,
where `Main` and the handlers run) or 1. See
[Tasks](tasks.md#both-cores).

| Error | When |
|---|---|
| "[Core] goes with [Task], on the function that runs as a task" | without `[Task]` |
| "a task's core is the constant 0, the first, where interrupt handlers and `Main` also run, or 1, the second" | another number |
| "a task names its core ([Core]), and on stm32h7 clanker runs tasks on one core: it runs them on two on esp32s3, rp2350" | on another chip |
| "this turns an interrupt line on, and it is reached from the task `Far` (core 1): the handler would run on the second core, and handlers are the first core's" | a second-core task that turns on an interrupt |

## Ram

`[Ram]` goes on a function with a body. Its code is kept in RAM, not
flash, for code that runs while flash can't be read (while flash is
written) or that must not wait for flash. On the ESP32-S3 all code
runs from RAM already, and `[Ram]` changes nothing there. A `[Ram]`
function takes RAM for its code, which flash would have held.

Everything a `[Ram]` function reaches must be in RAM too:

| Error | When |
|---|---|
| "`Slow` is marked [Ram], so that it runs while flash can't be read, and `Step` is in flash: mark `Step` [Ram] too" | it calls a function in flash |
| "`Slow` is marked [Ram], and a text in quotes is kept in flash: it could not be read while flash is off" | it uses a text in quotes |
| "[Ram] goes on a function with a body: an extern one is wherever its own code put it" | on an `extern` function |
| "[Ram] goes on a function: a variable is in RAM already, and a constant has no place of its own" | on a variable |

<!-- check: chips h7 pico s3 -->
```clanker
[Ram] static uint Mix(uint a, uint b) {
    return (a ^ b) * 2654435761;
}

void Main() {
    PrintLong(Mix(3, 5));
    Print("\n");
}
```

## Dma

`[Dma]` goes on an array that is a static of the program, for a device
that moves memory by itself. The array sits alone on whole cache lines,
and starts as zeros. On the STM32H7 it is also put in the RAM the DMA
controller reaches, which the chip's fastest RAM is not; on the other
chips it is only lined up, so a program is the same on all of them.
See [Arrays and spans](arrays.md#arrays-for-devices).

| Error | When |
|---|---|
| "[Dma] goes on an array that is a variable of the program: one a device fills by itself" | on a function or a single number |
| "a [Dma] or [External] array starts as zeros: it can't be given values here" | with values in braces |
| "[External] and [Dma] together" | with `[External]` |

## Inline

`[Inline]` goes on a function with a body. A call that gives it at least
one constant argument is done in place, so that what the constant
decides is decided by the compiler. A function with no parameters is
done in place at every call. A call with no constant argument is an
ordinary call to the one copy of the function.

Inside an `[Inline]` function its own parameters count as constants: a
call it makes to another `[Inline]` function with one of them is done in
place too, wherever its own call was. A function that calls itself is
not put inside itself.

<!-- check: chips h7 pico s3 -->
```clanker
const int Seven = 7;

[Inline] static int Twice(int v) { return v * 2; }

void Main() {
    int x = 5;
    PrintLong(Twice(Seven));    // a constant: done in place
    Print(" ");
    PrintLong(Twice(x));        // a variable: an ordinary call
    Print("\n");
}
```

It is for a library's small functions whose argument picks a register:
on an ATmega328P, `PinHigh(PB5)` is one instruction.

The compiler refuses `[Inline]`:

- on anything but a function: "[Inline] goes on a function";
- on an `extern` function: "[Inline] goes on a function with a body";
- with `[Interrupt]` or `[Task]`: "[Inline] and [Interrupt] don't go
  together" (the chip calls such a function, and nothing is in place
  there);
- with `[Ram]`: "[Inline] and [Ram] don't go together";
- with `[Small]`.

<!-- check: refuse "[Inline] and [Ram] don't go together" -->
```clanker
[Inline] [Ram] static int Twice(int v) { return v * 2; }
```

```text
error: [Inline] and [Ram] don't go together: done in place, the
function's code is wherever its caller's is
```

## Small

`[Small]` goes on a function with a body that is never in a hurry: one
that prints, reports, or sets something up once. A build for speed or a
build for size (`-O 1` to `-O 3`, `-O s`) keeps it as one copy, called
from each place, where the optimizer would have copied it into its callers; the
linker leaves it out if nothing calls it. At `-O z` it changes nothing.
What the function computes is the same either way.

<!-- check: chips h7 pico s3 -->
```clanker
[Small] static void Report(int v) {
    Print("value ");
    PrintLong(v);
    Print("\n");
}

void Main() {
    Report(4);
    Report(10);
}
```

The console's print routines are marked `[Small]`.

The compiler refuses `[Small]`:

- on anything but a function: "[Small] goes on a function";
- on an `extern` function: "[Small] goes on a function with a body";
- with `[Inline]`, `[Interrupt]`, `[Task]` or `[Ram]`: "[Small] and
  [Inline] don't go together".

<!-- check: refuse "[Small] and [Inline] don't go together" -->
```clanker
[Small] [Inline] static int Twice(int v) { return v * 2; }
```

```text
error: [Small] and [Inline] don't go together: [Small] is for a
function that is never in a hurry, kept out of the code that calls it
```

## External

> **Works on:** ESP32-S3, ESP32 · **Status:** preview

`[External]` goes on an array that is a variable of the program. The
array is kept in the board's external RAM (PSRAM), on 64-byte lines,
and the chip's library turns the external RAM on before `Main` when the
program has any such array. It starts as zeros.

There is external RAM on an ESP32-S3 module that has PSRAM, and on an
ESP32 in a WROVER module: there, the first 4 MB (of the 8 MB a
WROVER-E has: the chip shows 4 MB at a time), on chips of revision 3 and
later. How far each chip is tested:
[limitations](https://clankerlang.dev/resources/limitations/).

<!-- check: chips s3 -->
```clanker
[External] static uint[4096] big;

void Main() {
    for (int i = 0; i < 4096; i++) big[i] = (uint)i;
    PrintLong(big[4095]);
    Print("\n");
}
```

The compiler refuses `[External]`:

- on anything but an array variable (a function, a single number, an
  `extern` array): "[External] goes on an array that is a variable of
  the program";
- with `[Dma]`: "[External] and [Dma] together";
- with starting values: "a [Dma] or [External] array starts as zeros";
- in a firmware for a chip whose external RAM clanker doesn't set up:

<!-- check: chips h7; refuse "sets up no external RAM" -->
```clanker
[External] static uint[1024] big;

void Main() {
    big[0] = 1;
}
```

```text
error: this program has [External] arrays, and clanker sets up no
external RAM on stm32h7: the PSRAM of an ESP32-S3 or an ESP32, so far
```
