---
title: Mixing with C
description: Putting clanker code into an existing C firmware, and calling C from clanker.
---

# Mixing with C

> **Works on:** STM32H7, Pico 2 W, ESP32-S3 · **Status:** preview

An object file with an exported function builds for every chip clanker
builds for. Linked into a C firmware and run, it has been tried on the
three above, with ESP-IDF, the Pico SDK and ST's HAL.

The way in for a team with a C firmware: one module in clanker, the rest
as it is.

<!-- check: chips h7 pico s3 -->
```clanker
[Export("clanker_scale")]
uint Scale(uint x, uint num, uint den)
    requires den != 0
{
    return (uint)((ulong)x * num / den);
}
```

```text
clanker build scale.clank --chip stm32h7 -o scale.o
```

## Clanker in a C firmware

`-o file.o` without `--elf` writes an object file, for the C build to
link. It holds the program's functions and statics, and none of the chip
library: no `Print`, no startup code, no `Boot`. What the module needs
from the firmware it declares `extern`.

`[Export("name")]` gives a function or a static the name C knows it by.
A `public` function is known by its full name, `Shapes.Area`, which C
can't write: use `[Export]`. The calling convention is the chip's own,
as C's is.

| Clanker | C |
|---|---|
| `sbyte`, `byte` | `int8_t`, `uint8_t` |
| `short`, `ushort` | `int16_t`, `uint16_t` |
| `int`, `uint` | `int32_t`, `uint32_t` |
| `long`, `ulong` | `int64_t`, `uint64_t` |
| `float`, `double` | `float`, `double` |
| `bool` | `bool` |
| an enum | its type's number, `int32_t` unless it says another |
| `ref T`, `out T` | `T *` |
| `in T` (a struct) | `const T *` |
| `ref T[]` | two arguments: `T *` and an `int32_t` length |
| `in T[]` | two arguments: `const T *` and an `int32_t` length |

- A struct is passed by `ref` or `in`, not by value: "it can't take or
  return a struct by value yet: use `ref`". Its fields are laid out as a
  C struct's with the same fields in the same order.
- A `string` doesn't cross: "a function C calls or is called by can't
  take or return a string: C has no such type. Give it the text as `in
  byte[]`, which C sees as an address and a length".

C sees the module through a header, written by hand:

```c
#include <stdint.h>

uint32_t clanker_scale(uint32_t x, uint32_t num, uint32_t den);
int32_t clanker_sum(const int32_t *a, int32_t a_length);
```

<!-- check: chips h7 pico s3 -->
```clanker
[Export("clanker_sum")]
int Sum(in int[] a) {
    int s = 0;
    for (int i = 0; i < a.Length; i++) s += a[i];
    return s;
}
```

## requires, and stops, at a call from C

The compiler can't see C's calls, so an exported function tests its own
`requires` when it is called: `clanker_scale(1, 2, 0)` stops the
program. The other checks are as in any clanker code.

In an object file a stop is the processor's trap instruction, which the
C firmware's fault handler gets. A module that defines `StopAt` is given
the place instead:

<!-- check: unlinked -->
```clanker
extern void BoardFault(int line, int what);     // the firmware's

static void StopAt(in byte[] file, int line, int what) {
    BoardFault(line, what);     // what: 1 an index, 2 a division, 3 a requires
}
```

## C in a clanker firmware

`extern` declares a function or a static that C defines: a function with
`;` in place of its body, a static with no first value ("an extern
variable is defined elsewhere: it has no value here, and its symbol is
its name"). `--link` adds the C object file to the firmware:

```text
clanker build main.clank --chip stm32h7 --elf app.elf --link compass.o
```

<!-- check: unlinked -->
```clanker
extern int CompassHeading();
extern static uint compassReads;

void Main() {
    PrintLong(CompassHeading());
    Print($" after {compassReads} reads\n");
}
```

- An `extern` function has no `requires`, and can't be `atomic`; it is
  called inside an `atomic { }` block when it must be.
- What it does with a reference it is given, the compiler doesn't see:
  it is C's to keep the [rules of references](references.md).
