---
title: Interrupts
description: Clanker's interrupt handlers, how the compiler finds what they share with the rest of the program, and atomic blocks.
---

# Interrupts

An [interrupt](../glossary.md#interrupt) makes the chip stop what it is
doing and run a [handler](../glossary.md#handler). In clanker a handler
is a function marked `[Interrupt(...)]`, with the interrupt's name.

## A handler

Every chip's library has an alarm: the chip's timer, set to interrupt
every so many microseconds. Its interrupt is `IrqAlarm` on all three
chips. This program counts milliseconds in a handler, and `Main` prints
each second:

```clanker
static uint ms;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ms++;
}

void Main() {
    AlarmEvery(1000);           // every 1,000 microseconds
    for (uint second = 1; second <= 3; second++) {
        while (ms < second * 1000) Wait();
        PrintUInt(second);
        Print(" s\n");
    }
    AlarmOff();
}
```

```text
1 s
2 s
3 s
```

`AlarmRang()` tells the handler the alarm caused the interrupt, and
clears it. `Wait()` sleeps until the next interrupt. A handler takes no
parameters, returns nothing, and is never called by the program: the
chip calls it.

## What a handler shares

`ms` is written by the handler and read by `Main`. In C it would have to
be `volatile`, and forgetting that is a classic bug: the compiler reads
`ms` once and loops for ever.

In clanker nothing is marked. The compiler sees which variables a
handler and the rest of the program both use, the
[shared](../glossary.md#shared) ones, and reads and writes those in
memory each time.

## atomic

A handler can run between any two instructions of `Main`. So
`ms += 10` in `Main` could read `ms`, be interrupted by a handler that
adds one, and then write back a value that loses it. The compiler
refuses that:

<!-- check: refuse "Do the update inside `atomic { }`" -->
```clanker
static uint ms;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ms++;
}

void Main() {
    AlarmEvery(1000);
    ms += 10;
}
```

```text
error: this reads `ms`, works out the new value and writes it, and the
interrupt handler `OnAlarm`, which also writes `ms`, can run in
between: its change would be lost. Do the update inside `atomic { }`
```

Inside `atomic { }` interrupts are off, so nothing runs in the middle.
The compiler asks for it in the same way for a 64-bit value, which
these 32-bit chips read in two steps (on an Arduino Uno, whose
processor reads a byte at a time, it asks from 16 bits up):

```clanker
static ulong total;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) total += 3;
}

void Main() {
    AlarmEvery(1000);
    DelayMs(100);
    ulong seen;
    atomic {
        seen = total;           // both halves from the same moment
        total = 0;
    }
    PrintULong(seen);
    Print("\n");
}
```

Keep an `atomic` block short: every interrupt waits while it runs. The
handler above needs none for what it shares with `Main`, because `Main`
can't run in the middle of a handler. When two handlers share a
variable, the compiler says where each needs one.

## Waiting for a handler

`while (!rang) Wait();` looks right and has a gap. If the interrupt
comes after the test and before the sleep, the handler runs, and then
the chip sleeps with nothing left to wake it. (The first program on this
page can only be a millisecond late: its alarm rings again.) The test
and the sleep go in one `atomic` block:

<!-- check: chips h7 pico s3; run h7 "rang"; run s3 "rang" -->
```clanker
static bool rang;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) rang = true;
}

void Main() {
    AlarmIn(500000);            // once, in half a second
    atomic {
        while (!rang) Wait();
    }
    Print("rang\n");
}
```

```text
rang
```

Inside the block the test is made with interrupts off. `Wait()` written
there lets them in as the sleep begins, in one step, so an interrupt
that came after the test ends the sleep at once. When the handler has
run, interrupts are off again and the test is made again. In C# terms it
is `Monitor.Wait` inside a `lock`.

## On a rise, on a fall

A pin can interrupt too. `PinWatch` says which of its changes should: a
rise, a fall, or both. With both, `PinEdge` tells the handler which one
it was, so a program does one thing when a button goes down and another
when it comes up. This one times each press:

<!-- check: chips pico s3 -->
```clanker
const int Button = 0;       // joins the pin to ground while it is held

static uint downAt;
static uint heldFor;        // microseconds
static uint presses;

[Interrupt(IrqPins)]
void OnPins() {
    switch (PinEdge(Button)) {
        case Edge.Falling: downAt = Micros();
        case Edge.Rising:
            heldFor = Micros() - downAt;
            presses++;
        default:
    }
}

void Main() {
    PinIn(Button, Pull.Up);
    PinWatch(Button, Edge.Both);
    uint shown = 0;
    while (true) {
        atomic {
            while (presses == shown) Wait();
        }
        shown = presses;
        Print($"held for {heldFor / 1000} ms\n");
    }
}
```

```text
held for 412 ms
held for 96 ms
```

- **The pull-up** holds the pin high, so it falls when the button goes
  down and rises when it is let go.
- **For one change only,** watch with `Edge.Rising` or `Edge.Falling`,
  and the handler asks `if (PinChanged(Button))`.
- **The handler asks every pin it watches.** `PinEdge` and `PinChanged`
  take the pin's request back; a pin that is never asked interrupts
  again at once.
- **The interrupt's name** is `IrqPins` on the ESP32s and the Picos. The
  STM32H7 has one for each pin number.
- **A real button bounces:** one press is several falls and rises in a
  millisecond or two. The [`hold` example](https://clankerlang.dev/examples/mcu/esp32-s3/#hold)
  is this program with the bounce taken out.

[A pin that rises or falls](../reference/interrupts.md#a-pin-that-rises-or-falls)
has the table of which to use, and what each chip does when a rise and
a fall come close together.

The full rules are in [Interrupts and sharing](../reference/interrupts.md)
and [Atomic](../reference/atomic.md).

Next: [Tasks](tasks.md).
