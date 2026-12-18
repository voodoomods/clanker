---
title: Enums
description: Clanker's enums, named whole numbers that are a type of their own.
---

# Enums

<!-- check: chips h7 pico s3 -->
```clanker
enum Mode { Off, Slow, Fast = 5, Faster }
enum Small : byte { A = 200, B }

static Mode Next(Mode m) {
    if (m == Mode.Off) return Mode.Slow;
    if (m == Mode.Slow) return Mode.Fast;
    return Mode.Off;
}

void Main() {
    Mode m = Next(Mode.Slow);
    PrintLong((int)m);              // 5
    Print("\n");
}
```

## Values

- An enum's values are named `Mode.Fast`: always with the enum's name
  in front. A value without it is not found: "`Fast` isn't declared".
- The first value is 0 unless it is given one, and each value after it
  is one more than the one before: above, `Faster` is 6. A value may be
  given as a constant, negative or not.
- Under the values is `int`, or the whole-number type after a `:`:
  `enum Small : byte`. A value that doesn't fit it is refused: "`Small.C`
  would be 300, which doesn't fit in byte". A float is refused.
- Two values with one name are refused: "Mode has two values named
  `On`". Two names may have one number.
- An enum variable with no first value is the enum's 0.

## An enum is a type of its own

Nothing turns into an enum, or out of one, without a cast:

| Written | Is |
|---|---|
| `Mode m = Mode.Fast;` | taken |
| `Mode m = 5;` | refused: "`m` is Mode, an enum, and this is a number: name one of its values, `Mode.NAME`, or cast it, `(Mode)...`" |
| `int n = Mode.Fast;` | refused: "`n` is int, and this is Mode, an enum: for its number, cast it, `(int)...`" |
| `int n = (int)Mode.Fast;` | taken: 5 |
| `Mode m = (Mode)7;` | taken: a value no name has; a [switch](statements.md#switch) with no `default` runs no case for it |
| `Mode.Fast + 1` | refused: "`+` is for numbers, and this is Mode: for its number, cast it, `(int)...`" |
| `Mode.Off == Level.Low` | refused: "`==` on Mode and Level: an enum's value is compared with another of Mode" |

Two values of one enum are compared with `==`, `!=`, `<`, `>`, `<=` and
`>=`, by their numbers. A [switch](statements.md#switch) on an enum
names every value, or has a `default`.

## Enums in registers

A [named bit](../glossary.md#named-bit) of a register may be an enum:
reading it gives the enum's value, and only the enum's values are
written to it. Its bits must hold every value: "`TIM.CR.M` is 1 bit(s), and
`Mode.Two` is 2".

<!-- check: chips h7 pico s3 -->
```clanker
enum Source : byte { Hsi, Csi, Hse, Pll }

registers Clock {
    uint CR at 0x00 {
        Source SW at 9:8;
        bool ON at 0;
    }
}

Clock CLOCK at 0x40000000;

static void UsePll() {
    CLOCK.CR.Update(SW: Source.Pll, ON: true);
}
```
