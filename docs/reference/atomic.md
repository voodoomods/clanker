---
title: Atomic
description: Clanker's atomic blocks and functions, code that nothing else runs in the middle of.
---

# Atomic

<!-- check: chips h7 pico s3 -->
```clanker
static ulong total;     // 64 bits: two reads on these chips

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) total += 3;
}

void Main() {
    AlarmEvery(1000);
    Delay(5000);
    ulong seen;
    atomic {
        seen = total;   // the handler can't run in the middle
    }
    PrintLong((long)seen);
    Print("\n");
}
```

## atomic blocks and functions

- `atomic { ... }` runs its statements with interrupts off: no handler
  runs in the middle of them. An interrupt that comes meanwhile waits,
  and its handler runs when the block ends.
- `atomic` in front of a function or a method runs all of it that way:
  `atomic static void Add(uint n) { ... }`. A `Channel`'s and a
  `Signal`'s methods are `atomic`.
- A block may be inside another, or in an `atomic` function: when the
  outermost one ends, interrupts are as they were before it. `return`,
  `break` and `continue` leave a block as they leave any other.
- In a program whose tasks run on both cores, an `atomic` block also
  holds the program's one lock: no `atomic` code runs on the other core
  at the same time.
- Everything else waits while a block runs, so a block is kept short:
  the reads and writes that must go together, not the work on them.

<!-- check: chips h7 pico s3 -->
```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;
}

atomic static uint TakeTicks() {
    uint n = ticks;     // read and cleared at one moment
    ticks = 0;
    return n;
}

void Main() {
    AlarmEvery(1000);
    Delay(3000);
    PrintLong(TakeTicks());
    Print("\n");
}
```

## When the compiler asks for one

The compiler asks for `atomic` where a handler could run in the middle
of something a variable [shared](../glossary.md#shared) with it needs
done at once:

- **A value wider than the processor's word.** On the 32-bit chips that
  is a 64-bit number, `long`, `ulong` or `double`: "`total` is 64 bits
  and shared with the interrupt handler `OnTick`: it is read and written
  in two steps". On the ATmega328P and the ATmega32U4 (an Arduino Uno,
  Nano or Leonardo), whose processor works a byte at a time, it is
  anything of 16 bits or more: a `ushort`, an `int`, a `uint`. A
  `byte`, a `bool` and an enum whose values all fit a byte are shared
  as they are.
- **A change made with a read and a write,** `count += 2` or `count++`,
  of a variable a handler also writes: "this reads `count`, works out
  the new value and writes it, and the interrupt handler `OnTick`, which
  also writes `count`, can run in between: its change would be lost".
- **A whole struct, a reference or a method** on a shared variable:
  see [Interrupts and sharing](interrupts.md#what-is-refused-on-a-shared-variable).

<!-- check: chips h7 pico s3; refuse "can run in between" -->
```clanker
static int count;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) count++;
}

void Main() {
    AlarmEvery(1000);
    count += 2;
}
```

```text
error: this reads `count`, works out the new value and writes it, and
the interrupt handler `OnAlarm`, which also writes `count`, can run in
between: its change would be lost. Do the update inside `atomic { }`
```

## What is refused

| Error | When |
|---|---|
| "`InterruptsOn()` lets interrupts in, and this is reached from inside an `atomic` block, which would stop being one" | interrupts turned on in a block, or in a function it calls |
| "an extern function is another language's: it can't be made `atomic` here. Call it inside `atomic { }`" | `atomic extern` |
| "`atomic` in front of a declaration goes on a function: all of it then runs with interrupts off" | `atomic` on a variable |
| "`Blink` is a task: one that never lets interrupts in would stop every other" | an `atomic` task |
| "`atomic` is followed by a block: `atomic { ... }`" | `atomic count++;` |

## Sleeping until a handler has done something

<!-- check: chips h7 pico s3 -->
```clanker
static bool rang;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) rang = true;
}

void Main() {
    AlarmIn(2000);
    atomic {
        while (!rang) Wait();
    }
    Print("rang\n");
}
```

- **`Wait()` written in an `atomic` block sleeps with the block.** The
  block's test is made with interrupts off, and the sleep lets them in
  as it begins: an interrupt that came after the test ends the sleep at
  once. When the handler has run, interrupts are off again.
- **Without the block there is a gap.** In `while (!rang) Wait();` the
  interrupt can come after the test and before the sleep; the handler
  runs, and the sleep then waits for an interrupt that already came.
  The compiler takes that loop too: put the block around it.
- **What the block shares with a handler is read again** after each
  sleep, as it is outside a block.
- **One block deep, and written in the block itself.** A `Wait()` two
  blocks deep, or reached from a block through a call, is refused: the
  outer block would be let go of as well: "`Wait()` lets interrupts
  in, and this is two `atomic` blocks deep: the outer block would stop
  being one".
- **On one core.** In a program whose tasks run on both cores `atomic`
  is a lock as well, and `Wait()` in a block is refused: "`Wait()` in an
  `atomic` block is for a program on one core: in one whose tasks run
  on both, `atomic` is a lock as well, and a task waits with a
  `Signal`".
- **What it is on each chip:** `wfi`, then interrupts on and off again,
  on the ARM chips and the CH32V003; `waiti 0` on the ESP32s, which
  lowers the level and sleeps in one instruction; `sei` and `sleep` on
  the AVRs, which take no interrupt between the two.
