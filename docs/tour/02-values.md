---
title: "Tour: values"
description: Clanker's whole numbers, wrapping, bool, floats, constants and casts, and what the compiler refuses.
---

# Tour: values

This step covers the values a clanker program works with, and the
mistakes with them that the compiler stops before the program runs.

## Whole numbers

Each whole-number type has a fixed size on every chip:

| Type | Bits | Range |
|---|---|---|
| `sbyte` / `byte` | 8 | -128 to 127 / 0 to 255 |
| `short` / `ushort` | 16 | -32,768 to 32,767 / 0 to 65,535 |
| `int` / `uint` | 32 | about ±2.1 billion / 0 to about 4.3 billion |
| `long` / `ulong` | 64 | about ±9.2 × 10¹⁸ / 0 to about 1.8 × 10¹⁹ |

`int` is 32 bits, the size these chips work in. Literals can be written
in decimal, hexadecimal or binary, with `_` between digits, and a
suffix: `u` for `uint`, `L` for `long`.

<!-- check: body -->
```clanker
uint mask = 0xFF00;
int million = 1_000_000;
byte flags = 0b1010;
long big = 1L << 40;
var count = 3;              // var: the type of its first value, int
int nothing;                // no first value: it starts as 0
PrintInt(million + count + nothing);
Print("\n");
```

```text
1000003
```

## Arithmetic wraps

When a result doesn't fit its type, it goes round: it wraps. This is
the language's rule, on every chip and at every optimization level,
for signed types as for unsigned ones.

<!-- check: body -->
```clanker
byte small = 250;
small += 10;                // 260 doesn't fit in a byte: 4
PrintInt(small);
Print("\n");
int most = 2147483647;
most++;                     // past the largest int: the least
PrintInt(most);
Print("\n");
uint none = 0;
none -= 1;                  // below zero: the largest uint
PrintUInt(none);
Print("\n");
PrintInt(-7 / 2);           // division goes toward zero
Print("\n");
```

```text
4
-2147483648
4294967295
-3
```

A division by zero [stops](../glossary.md#stop) the program and says
where, unless the compiler can prove the divisor is never zero. Step 7
shows how it proves things.

## bool and floats

`bool` is `true` or `false`, and nothing else turns into one: a
condition is a comparison. `float` is 32 bits and `double` 64. The
STM32H7 does both in hardware; the Pico 2 W and the ESP32-S3 do
`float` in hardware and `double` in software.

<!-- check: body -->
```clanker
float half = 0.5;
double third = 1.0 / 3;
int n = 7;
float f = (float)n * half;  // 3.5: an int needs a cast
PrintInt((int)(f * 10));    // a cast to int goes toward zero
Print("\n");
PrintInt((int)(third * 1000));
Print("\n");
PrintBool(f > 3 && third < 1);
Print("\n");
```

```text
35
333
true
```

There is no `PrintFloat` yet: print a float as a whole number of tenths
or thousandths, as here.

## Constants and casts

`const` is a value the compiler works out, and it may size an array. A
cast, `(type)value`, turns one number type into another; into a smaller
type, the value wraps.

<!-- check: body -->
```clanker
const int Rows = 4;
const int Cells = Rows * Rows;
int[Cells] grid;
long wide = 300;
byte low = (byte)wide;      // 300 wraps to 44
PrintInt(grid.Length + low);
Print("\n");
```

```text
60
```

## What the compiler refuses

Clanker converts without a cast only where no value can be lost, such
as `byte` to `int`, `int` to `long` and `float` to `double`. Everything
else needs a cast, `int` to `float` included. Mixing `int` and `uint` is refused:

<!-- check: refuse "don't mix" -->
```clanker
void Main() {
    int a = 1;
    uint b = 2;
    PrintLong(a + b);
}
```

```text
error: `+` on int and uint: these don't mix without a cast, because one
of them could lose values
```

So is putting a `long` into an `int`:

<!-- check: refuse "needs a cast" -->
```clanker
void Main() {
    long a = 5;
    int b = a;
    PrintInt(b);
}
```

```text
error: `b` is int, and this is long: that could lose something, so it
needs a cast, `(int)...`
```

And a constant that doesn't fit:

<!-- check: refuse "doesn't fit in byte" -->
```clanker
void Main() {
    byte b = 300;
}
```

```text
error: 300 doesn't fit in byte
```

The full rules are in [Types and values](../reference/types.md) and
[Expressions](../reference/expressions.md).

Next: [Control](03-control.md).
