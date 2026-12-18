---
title: Registers
description: How clanker describes a device's registers and their named bits, and how a program reads and writes them.
---

# Registers

A chip's devices (its timers, pins, UARTs) are controlled through
[registers](../glossary.md#register): words at fixed addresses, each
holding a few fields of bits. In C you write them with masks and
shifts. In clanker a `registers` block names each register and each
field, and the compiler does the masks.

The examples here use timer 2 of the STM32H7, so they are built for
that chip only. The language is the same on every chip; only the
addresses change.

## A layout and a device

A `registers` block is a layout: a type. A device is one copy of it at
an address. This one describes part of the STM32H7's timer, as the
chip's own library does:

<!-- check: chips h7 -->
```clanker
registers Counter {
    uint CR1 at 0x00 {
        bool CEN at 0;          // it counts
    }
    uint EGR at 0x14 {
        bool UG at 0;           // makes an update happen now
    }
    uint CNT at 0x24;           // the count
    uint PSC at 0x28;           // counts once every PSC + 1 ticks
}

Counter Counter2 at 0x40000000;

void Main() {
    RCC.APB1LENR.TIM2EN = true;             // the timer's clock
    Counter2.PSC = TimerHz / 1000000 - 1;   // a count a microsecond
    Counter2.EGR.UG = true;                 // so PSC takes effect
    Counter2.CR1.CEN = true;
    uint start = Counter2.CNT;
    DelayMs(10);
    PrintUInt(Counter2.CNT - start);
    Print(" us\n");
}
```

`uint CR1 at 0x00` is a 32-bit register at that offset from the
device's address. Inside its braces are its [named bits](../glossary.md#named-bit):
`bool CEN at 0` is bit 0, and `uint MMS at 6:4` would be bits 4 to 6.

Setting `Counter2.CR1.CEN = true` reads the register, changes that one
bit, and writes it back. `RCC` is a device from the chip's library,
described the same way.

Every read and write of a register goes to the chip, in the order the
program says. Nothing is marked `volatile`: the compiler knows a
register is a register.

## Several bits in one write

`.Update(...)` changes several named bits with one read and one write.
`.Write(...)` writes the register with the bits you name and every
other bit 0. The library's own `Timer` layout and its devices, such as
`TIM2`, are ready to use:

<!-- check: chips h7 -->
```clanker
void Main() {
    TimerClockOn(TIM2);
    TIM2.PSC = TimerHz / 1000000 - 1;
    TIM2.EGR.Write(UG: true);
    TIM2.CR1.Update(CEN: true, ARPE: false);
    DelayMs(10);
    PrintUInt(TIM2.CNT);
    Print(" us\n");
}
```

A value that doesn't fit its bits is refused:

<!-- check: chips h7; refuse "0 to 7, and this is 9" -->
```clanker
registers Control {
    uint CR at 0x00 {
        uint DIV at 6:4;
    }
}

Control Device at 0x40000000;

void Main() {
    Device.CR.DIV = 9;
}
```

```text
error: `DIV` is 3 bit(s), 0 to 7, and this is 9
```

The layouts of every device the libraries drive are in
`clanker/lib/chips/`, one folder for each chip. The full rules are in
[Registers and devices](../reference/registers.md).

Next: [Interrupts](interrupts.md).
