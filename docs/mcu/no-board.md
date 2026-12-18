---
title: No board? Start here
description: What you can do with clanker and only a computer: write a program, see the checks the compiler leaves in it, build a firmware and read its size, and what the emulators are.
---

# No board? Start here

> **Status:** preview

Without a board you can write a clanker program, see which of its
checks the compiler proved, build it into the firmware a board would
run, and read how large it is. At the end of this page you have done all
four. Running a program needs a board, or the project's emulators, which
today are driven by the repository's test scripts and not by a clanker
command (the end of the page says what that means).

## What you need

- Clanker, installed: see [Install](../learn/install.md).
- About 10 minutes once clanker is installed.

## 1. Write a program

Save this as `average.clank`:

```clanker
static int[8] readings;

static int Average(int count) {
    int sum = 0;
    for (int i = 0; i < count; i++) sum += readings[i];
    return sum / count;
}

void Main() {
    for (int i = 0; i < 8; i++) readings[i] = i * 10;
    Print($"average {Average(8)}\n");
}
```

## 2. See its checks

Where the compiler can't prove that an index is inside its array, or
that a divisor isn't zero, it puts a test in the code, which stops the
program if it fails: a check. `clanker checks` lists the ones it could
not prove away:

```text
clanker checks average.clank --chip esp32s3 --firmware
```

```text
average.clank: 1 of 3 checks proven, 2 left in the code
  average.clank:5:52: an index that may be outside its array
  average.clank:6:16: a division that may be by zero
  average.clank:6:16: a division that may be the least number by -1 (no stop: the result wraps)
2 check(s) left in the code
```

`Average` takes any `count`, so `readings[i]` may be outside the array
and `sum / count` may divide by zero. Say what `Average` asks of its
caller with `requires`:

```clanker
static int[8] readings;

static int Average(int count)
    requires 0 < count && count <= readings.Length
{
    int sum = 0;
    for (int i = 0; i < count; i++) sum += readings[i];
    return sum / count;
}

void Main() {
    for (int i = 0; i < 8; i++) readings[i] = i * 10;
    Print($"average {Average(8)}\n");
}
```

```text
average.clank: 4 of 4 checks proven
0 check(s) left in the code
```

The compiler now proves every check, inside `Average` and at the call,
and none is left in the code. Where it can't prove that a call keeps
what `Average` requires, it tests it at the call; where it can never
hold, it refuses the program. [Checks and
requires](../reference/checks.md) has the rules.

`--chip` names the chip the program is for (`stm32h7`,
`rp2350`, `esp32s3`, or one of the others), and `--firmware` checks it
with that chip's library.

## 3. Build a firmware and read its size

Building makes the firmware a board would run. For the STM32H7:

```text
clanker build average.clank --chip stm32h7 --elf average.elf --bin average.bin
```

When it works it prints nothing. `average.bin` is the bytes of the
chip's flash the firmware fills, so its size is the flash the firmware
takes. For the ESP32-S3 the build writes `average.bin` beside the ELF
file by itself (the image the chip's ROM loads), and `--bin` is not for
it.

To see where those bytes go, add `--map average.map`: the linker's map
lists each part of the firmware (`.text` is the code) with its address
and size. `-O s` builds for size; compare the two.

## Emulators

Clanker has no command that runs a firmware on your computer. An image it
builds is an ordinary one, so an emulator that knows the chip can run it.
These are the ones clanker's own tests use:

| Chip | Emulator |
|---|---|
| STM32H7 | Renode |
| ESP32-S3, ESP32 | QEMU, in Espressif's build |
| RP2350 (Pico 2 W), RP2040 | picoem |
| ATmega328P, ATmega32U4 | simavr |

What an emulator doesn't tell you:

- Times are not the chip's. Renode has no cycle counter for the H7.
- Some devices are missing: neither Renode nor QEMU has CAN, Renode has
  no analog converter, and none of them has pins wired to anything.
- picoem runs no tasks: a Pico program with tasks is built, not run.
- QEMU doesn't model some of the ESP32-S3's vector instructions.

## What to try next

- [The tour](../tour/index.md): the language, one short program at a
  time; each builds without a board.
- [The examples](https://clankerlang.dev/examples/): whole programs for each board.
- [Pick your board](boards/index.md), when you have one.
