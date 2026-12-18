---
title: Glossary
description: The words clanker's documentation uses, each in a sentence or two.
---

# Glossary

The words this documentation uses, and what each one means here. A page
that needs a word not on this list adds it here first.

## Alarm

The chip's timer set to interrupt at a moment: once (`AlarmIn`) or every
so many microseconds (`AlarmEvery`). Its handler is
`[Interrupt(IrqAlarm)]` and calls `AlarmRang()`. The same names on the
STM32H7, the Pico 2 W and the ESP32-S3, and on the ESP32 and the RP2040.

## Atomic

A block (`atomic { }`) or a function (`atomic void F()`) that nothing else
in the program runs in the middle of: interrupts are off while it runs,
and in a program on two cores it also holds the program's one lock. Keep
it short. See [Atomic](reference/atomic.md).

## Board

The circuit board you hold: a Raspberry Pi Pico 2 W, an ESP32-S3 board, an
STM32H743 board. The [chip](#chip) is the microcontroller on it. A
firmware can be built for a board by its name, `--board NAME`, which
also gives its pins names; `clanker boards` lists the boards.

## Built for speed, built for size

The two optimization levels a firmware is usually built at: `-O 2`, the
default, and `-O s`. The numbers on this site say which they were measured
at.

## Carry chain

The wire that runs from each [logic element](#logic-element) of an FPGA
straight to the next. Sums and comparisons are made along it, because it
is much quicker than the chip's other wires.

## Channel

A `Channel` carries whole numbers (`uint`) from one task or handler to a
task, in order. It holds eight. `Send` waits while it is full and
`Receive` while it is empty; `TrySend` and `TryReceive` never wait, so a
[handler](#handler) can use them. Nothing has to be locked around a call.
See [Tasks](reference/tasks.md).

## Check

A test the compiler puts into the program where it can't
[prove](#proven) that something is right: that an index is inside its
array, that a divisor isn't zero, that a call keeps a function's
[requires](#requires). A check that fails [stops](#stop) the program.
`clanker checks file.clank --chip stm32h7 --firmware` lists
the checks left in a program. See
[Checks and requires](reference/checks.md).

## Chip

The microcontroller: an STM32H743, an RP2350 (on the Pico 2 W) or an
ESP32-S3, the three chips clanker supports. A firmware is built for a
chip, with `--chip stm32h7`, `rp2350` or `esp32s3`. Clanker also builds
for the ESP32 (`esp32`), the RP2040 (`rp2040`), the ATmega328P
(`atmega328p`), the ATmega32U4 (`atmega32u4`) and the CH32V003
(`ch32v003`), with fewer devices; how far each is tested is in
[limitations](https://clankerlang.dev/resources/limitations/).

## Chip library

The clanker code that comes with the compiler for each chip: its startup
code, clock, console and devices, in the namespaces `Chip`, `Core`,
`Console` and `Runtime`. A program uses it without naming it.

## Console

Where `Print` writes. On the STM32H7 it goes through the debug probe; on
the ESP32-S3 to UART 0, which the board's USB port carries; on the Pico 2 W
to UART 0, kept in memory and read from the board after the program ends.

## Core

One processor inside the chip. Clanker uses both cores of the Pico 2 W
and of the ESP32-S3: there, a task runs on core 0 unless it says
`[Core(1)]`. On the other chips it uses one.

## Device

One set of a [register layout](#register) at its address, such as the
timer `TIM2`: `Timer TIM2 at 0x40000000;`. A device is a value in the
program. See [Registers and devices](reference/registers.md).

## Emulator

A program on your computer that runs a firmware as the chip would: Renode
for the STM32H7, QEMU for the ESP32-S3, picoem for the Pico 2 W. Times in
an emulator are not the chip's.

## External RAM

Memory beside the chip's own (PSRAM), in its module or on the board,
which the chip reads through a cache. An array marked `[External]` is kept there. Clanker
sets it up on the ESP32-S3 and the ESP32. See
[Attributes](reference/attributes.md#external).

## Flip-flop

One bit of memory in an FPGA, which takes a new value at each clock. A
clanker variable is a row of them.

## Firmware

Everything on the chip, from the moment it starts. A clanker firmware is
clanker all the way down, its startup code included: see
[nothing underneath](#nothing-underneath).

## Group

Items of a GPU [kernel](#kernel) that run side by side and can wait for
each other at a `Barrier()`. They share group memory: `[Group]` arrays, a
small fast memory of their own. See [A first kernel](gpu/first-kernel.md).

## Handler

A function marked `[Interrupt(...)]`. The chip calls it when that
[interrupt](#interrupt) happens, in the middle of whatever else runs.

## FPGA

A chip that is wired up as a circuit instead of running a program. A
clanker program becomes that circuit: see
[Clanker for FPGAs](fpga/index.md).

## Interrupt

A signal from a device (a timer, a pin, a UART) that makes the chip stop
what it is doing and run a [handler](#handler).

## Item

One run of a GPU [kernel](#kernel), for one place of the grid it is given.

## Kernel

A function marked `[Kernel(...)]`: a GPU runs it once for each
[item](#item) of a grid, thousands at the same time. See
[Clanker for GPUs](gpu/index.md).

## Logic element

The cell an FPGA is made of: a table of four inputs, a piece of the
[carry chain](#carry-chain) and a [flip-flop](#flip-flop). A circuit's
size is counted in them.

## Main

The function a firmware starts in, after the chip library's `Boot` has
set up the clock and console. When it returns, the program's
[tasks](#task) start; a program with no tasks ends.

## Named bit

A field inside a [register](#register), by name: `bool CEN at 0;` is one
bit, `uint MMS at 6:4;` three. `TIM2.CR1.CEN = true;` sets one;
`.Update(...)` changes several in one write.

## Netlist

The list of an FPGA's cells and the wires between them that clanker makes
of a program, and that Quartus or nextpnr places in the chip.

## Nothing underneath

No SDK, RTOS or C library under the program: the startup code, the clock
and the drivers are clanker too, compiled with the program.

## Priority

The number in `[Task(n)]`: the larger, the more urgent. The most urgent
task that can run is always the one that runs.

## Proven

Said of a [check](#check) the compiler showed can never fail, from what
it knows of the numbers involved. A proven check is not in the code and
costs nothing.

## Reference

A way to pass a variable to a function without copying it: `ref` (the
function may change it), `in` (it only reads it), `out` (it gives it a
value). A reference can be passed down to other calls but never stored,
and two references to the same memory in one call are refused. See
[References and aliasing](reference/references.md).

## Register

A word in the chip that controls a device. A register layout,
`registers Timer { ... }`, names a device's registers and their
[bits](#named-bit).

## Requires

A condition a function asks of every call: `requires 0 <= i && i <
from.Length`. Each call is proven to keep it, tested where it can't be,
or refused if it never can. See [Checks and requires](reference/checks.md).

## Shared

Said of a variable that a [handler](#handler) or [task](#task) uses and
other code uses too. The compiler finds these itself and reads and
writes them in memory each time; nothing is marked `volatile`. See
[Interrupts and sharing](reference/interrupts.md).

## Signal

A `Signal` says that something happened: a handler or task calls
`Raise()`, a task waits for it with `Wait()`. It doesn't count: raised
twice before anyone waits is raised once.

## Span

An array parameter written without a length, `in int[] values` or
`ref int[] values`: it takes an array of any length, and `.Length` gives
it. See [Arrays and spans](reference/arrays.md).

## Stop

What a failed [check](#check) does: the console shows `stopped at`, the
file and line, and the reason (an index outside its array, a division by
zero, a call that breaks what its function asks for), and the program
halts.

## Synthesis

Making a chip's cells out of a circuit. Clanker does it itself:
[How a circuit is checked](fpga/checked.md).

## Task

A function marked `[Task(priority)]`, which runs on a stack of its own as
if it had the processor to itself. Tasks start when `Main` returns, and
wait by calling `Sleep`, a [channel's](#channel) `Receive` or `Send`, or a
[signal's](#signal) `Wait`. See [Tasks](reference/tasks.md).

## Tick

In a program for an FPGA, the function that is one clock: its parameters
are the circuit's inputs, and the program's variables are the registers
it changes.

## Wrap

What whole-number arithmetic does when a result doesn't fit its type: it
goes round. For a `uint`, `0 - 1` is `4294967295`. It is never undefined.
