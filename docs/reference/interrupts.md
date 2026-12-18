---
title: Interrupts and sharing
description: Interrupt handlers in clanker, and how the compiler finds and handles the variables they share.
---

# Interrupts and sharing

<!-- check: chips h7 pico s3; run h7 "200 ms" -->
```clanker
static uint ms;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ms++;
}

void Main() {
    AlarmEvery(1000);
    while (ms < 200) { }
    PrintLong(ms);
    Print(" ms\n");
}
```

`ms` is used by the handler and by `Main`, and nothing marks it: the
compiler sees that they share it, so each time `Main` tests it, it is
read again from memory.

## Handlers

`[Interrupt(n)]` makes a function the handler of interrupt `n`: the chip
calls it when that interrupt comes.

- `n` is a whole-number constant. The chip libraries name the ones they
  use: `IrqAlarm` on every chip, for `AlarmIn` and `AlarmEvery`;
  `IrqPins` for watched pins (on the STM32H7, `PinIrq(pin)`); `IrqDma`,
  `IrqCan` and others with their devices. On the Cortex-M chips
  (STM32H7, RP2350, RP2040, nRF52840) `IrqSysTick`, `IrqPendSV` and
  `IrqSVCall` are the processor's own, -1, -2 and -5.
- A handler is `void Name()`, with a body. It takes nothing and returns
  nothing.
- An interrupt has one handler.
- A program never calls a handler; the chip does. Code both need goes
  in a function of its own.
- A handler can't wait: no `Sleep`, no `Receive` or `Send` of a
  [channel](tasks.md), no `Wait` of a signal, directly or through a
  call. It takes what is there, `TryReceive`, and returns.
- A handler may be in any file of the program.

The compiler refuses:

| Error | When |
|---|---|
| "`OnTick` is an interrupt handler: the chip calls it with nothing and takes nothing back, so it must be `void OnTick()`, with a body" | parameters, a result, or no body |
| "`OnTick` is an interrupt handler: the chip calls it, a program can't" | a call to a handler |
| "interrupt 3 already has a handler, `OnTick` at main.clank:3:16" | two handlers for one interrupt |
| "`OnTick` handles interrupt 150, and stm32h7 has 0 to 149, and -1, -2 and -5 for the core's own (SysTick, PendSV, SVCall)" | a number the chip doesn't have |
| "an interrupt's number must be a whole-number constant" | a variable |
| "[Interrupt] goes on a function: the one the chip calls" | on a variable |
| "this waits for something ..., and it is reached from the interrupt handler `OnAlarm`: only a task can wait" | a handler that waits |

## Turning interrupts on and off

| Call | Does |
|---|---|
| `InterruptOn(n)` | lets interrupt `n` through to its handler |
| `InterruptOff(n)` | stops it; a request waits until it is on again |
| `InterruptPend(n)` | runs `n`'s handler as if its device had asked |
| `InterruptPriority(n, level)` | on the Cortex-M chips: 0 is the most urgent level, and the one every interrupt starts at |
| `InterruptRoute(source, line)` | on the ESP32-S3: which of the processor's lines a device's interrupt comes on |

- The library functions that use an interrupt turn it on themselves:
  `AlarmEvery`, `PinWatch`, `DmaTell`, `CanAlert`. `InterruptOn` is for
  a device the program drives itself.
- On the Cortex-M chips a handler is interrupted only by an interrupt
  of a more urgent level. `InterruptPriority` sets the levels.
- To keep every handler out for a moment, write an
  [`atomic { }`](atomic.md) block. `InterruptsOff()` and
  `InterruptsOn()` exist, but an `atomic` block also tells the compiler
  what it protects, and `InterruptsOn()` inside one is refused.
- On the ESP32-S3 the float unit is off while a handler runs. A handler
  that uses floats has it turned on, and its registers stored, around
  its call; one that doesn't pays nothing for it.

## Shared variables

A static that `Main`, a task, or another handler uses, and that a
handler uses too, is [shared](../glossary.md#shared). Nothing marks it:
the compiler finds it by following every call from each handler, and
from `Main` and each task.

- **Each read and each write of a shared variable is done, in the order
  written.** A loop that waits for a handler, `while (ms < 200) { }`,
  reads `ms` from memory each round.
- In a handler the same is true when another handler shares the
  variable too.
- A number the processor reads and writes in one instruction is shared
  as it is. One it reads in two steps, a 64-bit number on the 32-bit
  chips, is read and written inside an [`atomic`](atomic.md) block.
- A change made with a read and a write, such as `count += 2`, is done
  inside an `atomic` block when a handler also writes the variable.

## What is refused on a shared variable

Outside an `atomic` block, a shared variable is used a number at a time.
The compiler refuses:

| Error | When |
|---|---|
| "`samples` is shared with the interrupt handler `OnSample`, so here it can't be passed by reference or have a method called on it" | `ref`, `in` or a method on it |
| "`state` is shared with the interrupt handler `OnEdge`, so here it is read and written a number at a time, and this takes a whole struct at once" | a whole struct copied in or out |
| "this reads `count`, works out the new value and writes it, and the interrupt handler `OnTick`, which also writes `count`, can run in between" | `+=`, `++` and the like on a variable a handler writes |
| "`total` is 64 bits and shared with the interrupt handler `OnTick`: it is read and written in two steps" | a number wider than the processor's word |

Each one is written inside `atomic { }`, where the handler can't run in
the middle:

<!-- check: chips h7 pico s3 -->
```clanker
struct Pair { public int a, b; }

static Pair state;
static int count;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) {
        state.a++;
        count++;
    }
}

void Main() {
    AlarmEvery(1000);
    Delay(10000);
    Pair copy;
    atomic {
        copy = state;       // the whole struct, at one moment
        count += 2;
    }
    PrintLong(copy.a);
    Print("\n");
}
```

A channel's and a signal's methods are `atomic` themselves, so they are
called on a shared one without a block.

## A pin that rises or falls

`PinWatch` turns a pin's changes into an interrupt, and says which
changes: a rise, a fall, or both.

<!-- check: chips s3 -->
```clanker
const int Button = 0;       // the BOOT button: low while it is held

static uint presses;
static uint releases;

[Interrupt(IrqPins)]
void OnPins() {
    switch (PinEdge(Button)) {
        case Edge.Falling: presses++;
        case Edge.Rising: releases++;
        default:
    }
}

void Main() {
    PinIn(Button, Pull.Up);
    PinWatch(Button, Edge.Both);
    uint shown = 0;
    while (true) {
        atomic {
            while (presses == shown) Wait();    // asleep until a press
        }
        shown = presses;
        Print($"pressed {shown} times, let go {releases}\n");
    }
}
```

| To run code | Watch with | In the handler |
|---|---|---|
| when the pin rises | `PinWatch(pin, Edge.Rising)` | `if (PinChanged(pin)) { ... }` |
| when the pin falls | `PinWatch(pin, Edge.Falling)` | `if (PinChanged(pin)) { ... }` |
| one thing on a rise, another on a fall | `PinWatch(pin, Edge.Both)` | `switch (PinEdge(pin))`, with a case for each |

- **One handler serves the watched pins,** and asks each pin it
  watches. Both `PinChanged` and `PinEdge` take the pin's request
  back, so the next change asks again: a handler calls one of them for
  every pin it watches, or it runs again at once.
- **`PinEdge`** gives `Edge.Rising`, `Edge.Falling`, or `Edge.None`
  when this pin did not ask.
- **A rise and a fall before the handler ran:** the RP2040 and the
  RP2350 keep the two apart, and `PinEdge` gives `Edge.Both`. The
  STM32H7, the ESP32 and the ESP32-S3 keep one request for a pin, not
  which change made it: there `PinEdge` gives the change that fits what
  the pin reads now. A button that bounces faster than the handler
  runs is seen as one change.
- **Which chips:** the STM32H7, the RP2040, the RP2350, the ESP32, the
  ESP32-S3, the ESP32-P4, the nRF52840, the ESP8266 (not its GPIO 16)
  and the two ATmegas. On the STM32H7 the interrupt is the pin number's
  own (`PinIrq(pin)`); on the others it is `IrqPins`.
- **On the ATmegas** a few pins have an edge detector of their own (PD0
  to PD3 and PE6 on the ATmega32U4, PD2 and PD3 on the ATmega328P), and
  the chip remembers their change however short it was. The other pins
  that can ask do so as a whole port (port B on the ATmega32U4, every
  port on the ATmega328P): the library reads the port and compares, so
  a pin that went and came back within some 4 microseconds is not seen.
  The ATmega32U4's other pins can't be watched, and the compiler says so.
- `PinUnwatch(pin)` stops it.
