---
title: Registers and devices
description: Describing a chip's registers in clanker, their named bits, and devices at their addresses.
---

# Registers and devices

A register layout names a device's registers and their bits; a device is
one set of them at its address. The chip libraries describe every device
they drive this way, and a program can describe more.

<!-- check: chips h7 pico s3 -->
```clanker
registers Blinker {
    uint CR at 0x00 {
        bool ON at 0;
        uint DIV at 6:4;
    }
    uint COUNT at 0x04;
}

Blinker BLINK at 0x40000000;

static void Start() {
    BLINK.CR.Update(ON: true, DIV: 3);  // one read, one write
    uint now = BLINK.COUNT;
}
```

## Layouts and devices

- `registers Name { ... }` is a layout: a type, as a struct is. Each
  register in it has a type and an offset from the device's start:
  `uint COUNT at 0x04;`.
- `Name DEV at address;` is a device: one set of those registers at an
  address. A device is a value. It may be a parameter, a local, a field,
  a static, returned, and compared with `==`; a parameter of type
  `Name` takes any device of that layout.
- `(Name)address` makes a device of a number, for an address worked out
  while the program runs.
- `registers NAME at address { ... }` declares a layout and its one
  device at once: a block of registers, `NAME.CR`.

<!-- check: chips h7 pico s3 -->
```clanker
registers Timer {
    uint CNT at 0x00;
    uint CTRL at 0x04 {
        bool ON at 0;
        uint SCALE at 7:4;
    }
}

Timer TIMER0 at 0x40000000;
Timer TIMER1 at 0x40000100;

static void Start(Timer t, uint scale) {
    t.CTRL.Update(ON: true, SCALE: scale);
}

static void StartBoth() {
    Start(TIMER0, 2);
    Start(TIMER1, 5);
}
```

## Registers

- A register is a whole number (`byte`, `ushort`, `uint`, `ulong`, or
  a signed one), an array of them, or another layout's registers.
- Its offset is a multiple of its size, and so is a device's address:
  "`T.A` is uint at offset 0x2: a register's offset is a multiple of its
  size".
- `uint[4] SLOT at 0x10` is four registers one after another; `SLOT[i]`
  is one of them.
- A layout may hold another's registers, once (`Pin SPARE at 0x44;`) or
  several times over (`Pin[8] PIN at 0x00;`), and `every 0x80` says how
  far apart the sets are when they are further apart than they are
  long: `Port[4] PORT at 0x200 every 0x80;`. `IO.PIN[1].CTRL` is one
  register of one of them.
- Every read and every write of a register goes to the chip, once, in
  the order the program has them. Nothing is marked `volatile`: a
  register is never kept in a processor register or left out.
- A register is not passed as `ref`: "a `ref` argument can't be a
  register: a reference to one would be read and written like memory.
  Read it into a variable".

<!-- check: chips h7 pico s3 -->
```clanker
registers Pin {
    uint STATUS at 0x0;
    uint CTRL at 0x4 {
        uint FUNCSEL at 4:0;
    }
}

registers Bank {
    Pin[8] PIN at 0x00;
    uint IRQ at 0x40;
}

Bank IO at 0x40014000;

static uint Function(int pin) {
    return IO.PIN[pin].CTRL.FUNCSEL;
}
```

## Named bits

A register may name its bits, in braces after it. A
[named bit](../glossary.md#named-bit) is one bit or several:

| Written | Is |
|---|---|
| `bool ON at 0;` | bit 0, read and written as `true` or `false` |
| `uint DIV at 6:4;` | bits 6 to 4, the higher bit first, as a whole number from 0 to 7 |
| `Source SW at 9:8;` | bits 9 and 8, as a value of the [enum](enums.md#enums-in-registers) `Source` |

A whole number of bits is a `byte`, `ushort`, `uint` or `ulong`.

| Written | Does |
|---|---|
| `x = DEV.CR.DIV;` | reads the register, and gives those bits |
| `DEV.CR.DIV = 3;` | reads the register, changes those bits, and writes it back: the other bits stay |
| `DEV.CR.Update(ON: true, DIV: 3);` | one read and one write for several named bits |
| `DEV.CR.Write(ON: true, DIV: 3);` | one write, with every bit not named 0; no read |
| `DEV.CR = 0x31;` | writes the whole register |

- A constant that doesn't fit the bits is refused: "`D` is 3 bit(s), 0
  to 7, and this is 9". A variable keeps only the bits that fit, and
  the bits next to them stay.
- Named bits are given a value with `=`, not `+=` or `|=`: "`D` is bits
  of a register: they are given a value with `=`".
- Each read of a named bit is a read of the register. Two named bits
  read one after the other are two reads.

The compiler refuses:

| Error | When |
|---|---|
| "`T.A.X` is at 3:5: the higher bit comes first, and T.A has bits 31 to 0" | bits backwards, or outside the register |
| "T.A has two names `X`" | a name given twice |
| "the register A has no bits named `Q`" | a name the register doesn't have |
| "`T.A.D`: named bits are a bool, an enum, or a whole number without a sign (byte, ushort, uint, ulong), and this is int" | a signed type or a float |
| "`Update` needs at least one `NAME: value`" | `Update()` |
| "`D` is given twice" | one name twice in an `Update` or `Write` |
| "T has no register `B`" | a register the layout doesn't have |
| "`T` is a layout of registers, not a device: a device is declared `T NAME at address;`" | a layout used as a value |

## Not yet

- Registers whose bits are cleared by writing 1 to them are not marked
  as such: write them whole, with `Write(...)` or `=`.
- Several named bits from one read: read the register into a variable,
  and take the bits from it with `&` and `>>`.
