---
title: Memory
description: Where a clanker program's data and code live, with no heap, and the attributes Ram, Dma and External that place them.
---

# Memory

Clanker has no heap: no `new`, no `malloc`, nothing to free. Every
piece of data has its place when the program is compiled, so there is
no allocation that can fail while the program runs.

## Statics and locals

A `static` lives for the whole program, at an address the linker gives
it. A local lives on the stack of the function that declares it, while
that function runs. Both start as zero when given no first value.

```clanker
static uint[256] history;   // in RAM, for the whole program
static int at;

static int SumOfLast(int n) {
    int[16] last;           // on the stack, while this runs
    int count = Min(n, last.Length);
    for (int i = 0; i < count; i++) last[i] = i * i;
    int s = 0;
    for (int i = 0; i < count; i++) s += last[i];
    return s;
}

void Main() {
    history[at] = 7;
    at++;
    PrintInt(SumOfLast(4));
    Print("\n");
}
```

```text
14
```

Each task has its own stack too, of a size the compiler picks unless
`[Task(n, bytes)]` gives one. Keep big arrays static, not local, so
the stacks stay small.

## Attributes that place things

An attribute in square brackets before a declaration says where it
goes.

`[Ram]` puts a function's code in RAM instead of flash, for code that
must not wait on the flash. On the ESP32-S3 all code already runs from
RAM.

`[Dma]` puts an array on whole cache lines of its own, in memory a
DMA device can reach. A DMA device moves memory while the processor
does something else. On the STM32H7 the fastest RAM is out of the
DMA's reach, so a DMA buffer needs it. On the other chips it only
lines the array up, so a program stays the same on all three.

```clanker
[Dma] static byte[512] frame;

[Ram]
static void Clear() {
    for (int i = 0; i < frame.Length; i++) frame[i] = 0;
}

void Main() {
    Clear();
    PrintUInt(frame.Address % 32);  // starts on a 32-byte line
    Print("\n");
}
```

```text
0
```

Two more attributes decide how a function's code is laid out, not
where. `[Inline]` does a call in place when it gives the function a
constant, so the compiler works out what the constant decides.
`[Small]` keeps one copy of a function that is never in a hurry, such
as one that prints, where a build for speed would copy it into each
caller.

```clanker
[Inline] static uint Bit(int n) {
    return 1u << n;
}

[Small] static void Report(uint flags) {
    Print("flags: ");
    PrintHex(flags, 2);
    Print("\n");
}

void Main() {
    Report(Bit(3) | Bit(0));
}
```

```text
flags: 09
```

## External RAM

> **Works on:** ESP32-S3 and ESP32 boards with PSRAM

`[External]` puts an array in the chip's external RAM, the PSRAM, and
the startup code sets the PSRAM up before `Main`. It holds megabytes
where the chip's own RAM holds hundreds of kilobytes.

<!-- check: chips s3 -->
```clanker
[External] static uint[262144] samples;     // 1 MB, in the PSRAM

void Main() {
    for (int i = 0; i < samples.Length; i++) samples[i] = (uint)i;
    PrintUInt(samples[1000]);
    Print("\n");
}
```

```text
1000
```

On a chip with no external RAM for clanker to set up, it is refused:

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

The full rules are in [Attributes](../reference/attributes.md) and
[A firmware's life](../reference/program.md).

Next: [A firmware's life](../reference/program.md), from reset to the end.
