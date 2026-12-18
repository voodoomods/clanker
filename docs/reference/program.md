---
title: A firmware's life
description: What happens in a clanker firmware from reset to Main, its tasks and its end, and where its console goes.
---

# A firmware's life

<!-- check: chips h7 pico s3; run h7 "hello" -->
```clanker
void Main() {
    Print("hello\n");
}
```

```text
clanker build hello.clank --chip stm32h7 --elf hello.elf
```

## From reset to Main

1. **The startup code**, which the compiler writes for the chip, sets up
   the stack, gives each static its first value (zero where none is
   given), and puts `[Ram]` functions in RAM.
2. **`Boot`**, the chip library's, turns on what every program uses:
   the console, the clock at the chip's full speed, the caches where
   there are any, and the time (`Micros`, `Delay`).
3. **`Main`** runs.

The whole program, its files and the chip's library, is compiled at
once, so each firmware carries only what the program calls.

## After Main

- **A program with tasks:** when `Main` returns the tasks start, and the
  program ends when the last task's function returns
  ([Tasks](tasks.md)).
- **A program without:** it ends when `Main` returns.

At the end the chip's library runs `Finish`:

| Chip | At the end |
|---|---|
| STM32H7, ESP32-S3, ESP32, ESP32-P4, ESP8266, the ATmegas, CH32V003 | the chip sleeps, and its interrupts go on being handled; the console sends what it was given |
| Pico 2 W (RP2350), RP2040 | the console is stored in flash, and the chip goes to its USB mode, ready for picotool and the next program |
| nRF52840 | the console is stored in flash, and the chip goes to its boot loader; with the USB console it stays a serial port |

A program that is to go on handling interrupts after its setup keeps
`Main` from returning:

<!-- check: chips h7 pico s3 -->
```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;
}

void Main() {
    AlarmEvery(1000);
    while (true) Wait();    // asleep between interrupts, never the end
}
```

## The console

`Print` and the other print functions write to the board's
[console](../glossary.md#console): a UART on most boards, the chip's
own USB port on some, RTT through the debug probe on the STM32H7.
[See what your program prints](../mcu/console.md) has each board's.

## Where things go

| What | Where |
|---|---|
| code | flash; on the ESP32-S3, RAM |
| a `[Ram]` function | RAM |
| a table (`const` array), a text in quotes | flash |
| a static | RAM |
| a local | the stack of the function that declares it |
| an `[External]` array | the board's external RAM |

[Memory](../mcu/memory.md) says more, with each chip's sizes.

## Stops and Halt

A check that fails prints where, and the chip's library ends the
program with `Halt`: see [Checks and requires](checks.md#what-a-stop-does).
A program calls `Halt()` itself to end there.

## Building

```text
clanker build main.clank more.clank --chip stm32h7 --elf app.elf
clanker build main.clank --board pico-2-w --uf2 app.uf2
```

| Option | Does |
|---|---|
| `--chip NAME` | the chip to build for |
| `--board NAME` | the board, which names the chip and lets the program use the board's names, such as `Led`; `clanker boards` lists them |
| `--elf FILE` | a whole firmware |
| `--uf2 FILE` | the firmware as a UF2 file, for a board's USB drive |
| `--bin FILE` | the firmware as the bytes of the chip's flash, for a programmer that takes those |
| `-o FILE` | an object file, for a C build ([Mixing with C](c.md)) |
| `--link FILE` | with `--elf`: another object file to link in |
| `-O 0`, `1`, `2`, `3`, `s`, `z` | how to optimize: 2 when not said; `s` and `z` for size |
| `--map FILE` | with `--elf`: the linker's map |
| `--asm FILE` | the assembly the compiler made |
| `--set NAME=VALUE` | a build setting, such as `--set console=usb` |

The chips clanker builds for, and how far each is tested:
[limitations](https://clankerlang.dev/resources/limitations/).
