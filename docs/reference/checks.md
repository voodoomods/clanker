---
title: Checks and requires
description: What clanker checks in a running program, what the compiler proves instead, what a function can require, and what a stop does.
---

# Checks and requires

<!-- figure: checks -->

<!-- check: chips h7 pico s3 -->
```clanker
static int[8] a;

static int Get(in int[] from, int i)
    requires 0 <= i && i < from.Length
{
    return from[i];         // no test here: every call keeps the promise
}

void Main() {
    a[6] = 66;
    PrintLong(Get(a, 6));   // proven at the call: no test at all
    Print("\n");
}
```

An index the compiler knows is outside is refused before the program
ever runs:

<!-- check: refuse "outside this array" -->
```clanker
static int[4] a;

void Main() {
    a[4] = 1;
}
```

```text
error: index 4 is outside this array of 4
```

## What has a meaning

Nothing a program does is left without a meaning:

| What happens | Then |
|---|---|
| a whole number doesn't fit its type | it [wraps](../glossary.md#wrap) |
| an index is outside its array | the program [stops](../glossary.md#stop) |
| a whole number is divided by zero, or its remainder taken | the program stops |
| a call breaks its function's `requires` | the program stops |
| a float doesn't fit the whole number it is cast to | it gives the nearest the type holds, or 0 for no number |

Each of the three stops is a [check](../glossary.md#check): a test the
compiler puts in the code. Where the compiler proves the test can never
fail, it leaves it out, and the program carries nothing for it.

## What the compiler proves

The compiler knows the range of each whole-number local and parameter,
from what the code says about it: a constant, a loop's condition, an
`if` that returns, a `switch`'s case, a `requires`. It proves an index
or a divisor from those ranges, and from comparisons with the array's
`.Length`.

- **A static or a register** may change between two lines, by a
  handler or a device: the compiler doesn't use what it knows about one.
  Copy it into a local, and test the local.
- **A sum may wrap.** `first + count > from.Length` says nothing when
  `first + count` can go round. Give each number a bound first, and the
  sum is then proven.
- **Work a number out once,** before a loop, and the loop's index is
  proven from it: `int at = led * 3;`.

<!-- check: chips h7 pico s3 -->
```clanker
static byte[24] frame;
static int where;

static void Copy(in byte[] from, int first, int count) {
    if (first < 0 || count < 0) return;
    if (count > frame.Length || first > from.Length) return;
    if (first + count > from.Length) return;    // can't wrap now
    for (int i = 0; i < count; i++) frame[i] = from[first + i];
}

static void Mark() {
    int at = where;                 // a local: its range is known
    if (at >= 0 && at < frame.Length) frame[at] = 1;
}

void Main() {
    Copy("abc", 1, 2);
    Mark();
}
```

Every index in that program is proven: it carries no check.

## requires

A function says what its callers must give it with `requires` and a
condition, after its parameters. Inside, the compiler takes the
condition as true. At each call it:

- proves the condition, and there is no test;
- or puts the test at the call, which stops the program if it fails;
- or refuses the call, when the condition can never hold there.

<!-- check: refuse "can never give `Get` what it asks for" -->
```clanker
static int Get(int i)
    requires 0 <= i && i < 4
{
    return i * 10;
}

void Main() {
    PrintLong(Get(5));
}
```

```text
error: this call can never give `Get` what it asks for (its `requires`,
at main.clank:2:21)
```

A function that code outside the program may call, `public` or
`[Export]`, tests its `requires` inside as well
([Mixing with C](c.md)). An `extern` function has no `requires`: "an
extern function is another language's".

The chip libraries' functions have `requires` too. A baud rate, a pin
function, an interrupt or a DMA channel that the chip can't do is
refused when the program is compiled:

<!-- check: chips h7; refuse "can never give `UartOn` what it asks for" -->
```clanker
void Main() {
    UartOn(USART3, 300);
}
```

## Seeing the checks left

`clanker checks` lists the tests the compiler could not prove away, and
where they are. `--firmware` checks the program with the chip's library,
as a firmware is built; `--board NAME` names a board instead of a chip
(`clanker boards` lists them).

```text
clanker checks main.clank --chip stm32h7 --firmware
```

```text
main.clank: 4 of 6 checks proven, 2 left in the code
  main.clank:10:18: a division that may be by zero
  main.clank:10:18: a division that may be the least number by -1 (no stop: the result wraps)
  main.clank:17:15: a call that may break what its function asks for
2 check(s) left in the code
```

## What a stop does

A check that fails prints where, on the [console](../glossary.md#console),
and the program goes no further:

```text
stopped at main.clank line 6: an index is outside its array
```

The last words are "an index is outside its array", "a division by
zero" or "a call breaks what its function asks for". Then the chip's
library ends the program (`Halt`):

| Chip | After a stop |
|---|---|
| STM32H7 | the processor stays in a loop; the console can still be read by the probe |
| RP2350, RP2040, nRF52840 | the console is stored in flash, and the chip goes to its USB boot loader, ready for the next program |
| ESP32-S3, ESP32, ESP32-P4, ESP8266 | the console is sent out, and the processor stays in a loop |
| ATmega328P, ATmega32U4 | interrupts off, and the processor sleeps; on the ATmega32U4 with the USB console, the USB is still answered |
| a computer | the program ends with exit code 3 |

In a program whose tasks run on two cores, the core that stops makes the
other one stand still first, so only one report is printed.

`Halt()` itself is a library function: a program calls it to end there.

### A stop of your own

A program that has a function `StopAt`, outside any namespace, is given
the place in the report's stead. It gets the file's name, the line, and
which check it was: 1 an index, 2 a division by zero, 3 a `requires`.

```clanker
static bool failed;

static void StopAt(in byte[] file, int line, int what) {
    failed = true;      // put the outputs where they are safe, then end
    Halt();
}

static int[4] table;

void Main() {
    int i = 0;
    while (true) {
        table[i] = i;       // past the fourth, StopAt is called
        i++;
    }
}
```

The function must end the program. If it returns, the processor's trap
instruction does.
