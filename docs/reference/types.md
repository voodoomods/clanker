---
title: Types and values
description: Clanker's whole numbers, floats and bool, constants, conversions, and what happens when a number doesn't fit.
---

# Types and values

## Whole numbers

| Type | Bits | Signed |
|---|---|---|
| `sbyte` / `byte` | 8 | yes / no |
| `short` / `ushort` | 16 | yes / no |
| `int` / `uint` | 32 | yes / no |
| `long` / `ulong` | 64 | yes / no |

`char` is another name for `byte`: one character of a text. `string`
is a text that never changes, as a value of two words. Both are on
[Text and strings](text.md).

- `int` is 32 bits, the word of the 32-bit chips. Arithmetic on `long`
  and `ulong` takes more instructions, and their division is done in
  software.
- Whole numbers [wrap](../glossary.md#wrap): a sum that doesn't fit
  goes round, `int` as `uint` does. The least `int` divided by -1 is
  itself.
- Arithmetic on `byte`, `sbyte`, `short` and `ushort` is done in `int`,
  as in C#: `b + b` is an `int`, and giving it back to a `byte` needs a
  cast.
- `AddSat` and `SubSat` give a sum or a difference that stops at the
  type's limits instead of wrapping; `SatByte`, `SatShort`, `SatInt`
  and the others bring a number within a narrower type's limits.

<!-- check: body -->
```clanker
int big = 2147483647;
big = big + 1;                  // wraps: -2147483648
byte b = 250;
b += 10;                        // 4
short s = 30000;
short t = AddSat(s, s);         // 32767
PrintLong(big);
Print(" ");
PrintLong(b);
Print(" ");
PrintLong(t);
Print("\n");
```

```text
-2147483648 4 32767
```

### Literals

| Written | Is |
|---|---|
| `42`, `1_000_000` | decimal; `_` may stand between digits |
| `0xFF`, `0xFFFF_0000` | hexadecimal |
| `0b1010` | binary |
| `'A'`, `'\n'` | one character's number |
| `3u` | a `uint` |
| `5L` | a `long` |
| `7uL` | a `ulong` |

The suffixes may be capitals or not. A literal with no suffix is an `int`
when it fits one, then a `uint`, then a `long`. Wherever a literal is
given to a type, it must fit that type: `byte b = 300;` is refused with
"300 doesn't fit in byte", and `uint u = -1;` with "-1 doesn't fit in
uint". There is no octal: `017` is seventeen.

### Mixing and narrowing

A conversion that keeps every value is made without a word: `int` to
`long`, `byte` to `int`, `uint` to `ulong`. Any other needs a cast,
`(T)value`.

<!-- check: body -->
```clanker
int a = 300;
long wide = a;                  // every int fits a long
byte low = (byte)a;             // 44: the low 8 bits
uint u = (uint)a;
PrintLong(low);
Print("\n");
```

A cast between whole numbers keeps the low bits.

| Error | When |
|---|---|
| "`b` is byte, and this is int: that could lose something, so it needs a cast, `(byte)...`" | a wider type given to a narrower one, or `long` to `ulong` |
| "`+` on int and uint: these don't mix without a cast, because one of them could lose values" | signed and unsigned in one operation |
| "`-` on uint, which has no negative values: cast it first" | `-` before an unsigned number |
| "2147483648 doesn't fit in int" | a literal or a constant outside its type |

## Floats

`float` is 32 bits and `double` 64, as IEEE 754.

| Chip | `float` | `double` |
|---|---|---|
| STM32H7 | float unit | float unit |
| Pico 2 W (RP2350), ESP32-S3 | float unit | software |
| a chip with no float unit, such as the RP2040 | software | software |

The CH32V003 has no floats. How far each chip is tested:
[limitations](https://clankerlang.dev/resources/limitations/).

- A literal with a point or an exponent (`0.5`, `2e3`) is a `float`.
  `1.5d` is a `double`; `1.5f` is a `float`.
- `float` turns into `double` without a word; `double` into `float`
  needs a cast.
- A whole number into a float needs a cast, `(float)n`, because a
  `float` doesn't hold every `int` exactly.
- A float into a whole number needs a cast, which drops the fraction:
  `(int)-2.7` is -2. A float too large for the type gives the type's
  nearest limit, and a float that is no number (0.0 / 0.0) gives 0.
- `%` works on floats. Bit operations (`&`, `|`, `^`, `~`, shifts) are
  for whole numbers only: "`&` is for whole numbers".
- A float divided by zero gives an infinity or no number, as IEEE 754
  says; it doesn't stop the program.

<!-- check: body -->
```clanker
float f = 7.5;
int n = 3;
float g = f * (float)n;         // 22.5
int whole = (int)g;             // 22
double d = g;
PrintLong(whole);
Print("\n");
```

| Error | When |
|---|---|
| "`f` is float, and this is int: that could lose something, so it needs a cast, `(float)...`" | a whole number given to a float |
| "`a` is int, and this is float: that could lose something, so it needs a cast, `(int)...`" | a float given to a whole number |
| "`x` is int, and 1.5 is not a whole number: cast it, e.g. `(int)1.5`" | a float literal given to a whole number |
| "1e+300 is too large for float" | a constant outside `float`, `var` too: `var x = 1e300;` |

## bool

`bool` is `true` or `false`. A condition (`if`, `while`, `for`, `? :`,
`requires`) is a `bool`, and nothing else is turned into one: a number
is compared, `n != 0`.

- `&&` and `||` test their right side only when the left one doesn't
  decide; `!` turns one over.
- `==` and `!=` compare two bools. `&`, `|` and `^` are for whole
  numbers, not bools.
- There is no cast between `bool` and a number: "bool can't be cast to
  int". Write `b ? 1 : 0`.

<!-- check: refuse "a condition is a bool" -->
```clanker
void Main() {
    int n = 1;
    if (n) {
        Print("one\n");
    }
}
```

```text
error: a condition is a bool, and this is int: compare it, e.g. `!= 0`
```

## Constants and statics

<!-- check: chips h7 pico s3 -->
```clanker
const int Rows = 4;
const int Cols = Rows * 2 + 1;
const uint Poly = 0xEDB88320;
const float Half = 0.5;
const long Big = 1L << 40;
static int[Rows * Cols] grid;
static uint seed = 12345;

void Main() {
    uint wrap = 0xFFFFFFFF;
    wrap = wrap + 2;                // goes round to 1
    PrintLong(wrap);
    Print("\n");
    PrintLong((int)(Half * 9));     // 4
    Print("\n");
}
```

- A `const` is worked out by the compiler, from literals, other
  constants and operators. It may size an array, be a `case`, or be an
  argument the compiler checks. A `const` may be a whole number, a
  float, a `bool`, a `string`, or a table of them
  ([Arrays and spans](arrays.md)); it may be declared inside a function
  too.
- The compiler works a constant out exactly, and the result must fit
  its type: `const int X = 1 << 31;` is refused with "2147483648
  doesn't fit in int". A constant division by zero is refused:
  "division by zero".
- A constant can't be assigned to: "a constant can't be assigned to".
- A `static` is a variable outside any function. It lives for the whole
  program. Its first value is a constant, or zero when none is given;
  anything else is refused: "this must be a constant the compiler can
  compute".
- `var` takes its type from its first value: `var n = 5;` is an `int`,
  `var f = 2.5;` a `float`, `var big = 5000000000;` a `long`. It
  declares one variable, with a value: "`var` declares one variable:
  its type is its value's".
