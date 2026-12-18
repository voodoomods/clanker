---
title: Frequently asked questions
description: Short answers to the questions people ask first about clanker, with links to the pages that say more.
---

# Frequently asked questions

## What is clanker?

One language for MCUs, FPGAs, GPUs, and CPUs. It reads much like C#.

- For a **microcontroller** it makes the whole firmware: the startup code,
  the clock, the console and the drivers are clanker too. Registers,
  interrupts and tasks are part of the language.
- For an **FPGA** it makes a circuit, in the chip's own cells, without
  another hardware language or synthesizer.
- For a **graphics card** it makes a kernel, AMD's or NVIDIA's from one
  source. A clanker program starts it on an NVIDIA card; on an AMD card
  your own program starts it, through ROCm's HSA runtime.
- For a **computer** it makes a program: one file for Linux or Windows.

Start with [your board](../mcu/boards/index.md), [your first
circuit](../fpga/first-circuit.md), [your first
kernel](../gpu/first-kernel.md) or [your first
program](../cpu/first-program.md).

## Can one program run on all four?

A function can: one that takes numbers and arrays and returns a number
means the same on all of them. [The home page](../index.md) shows one. What
is around it differs, because the hardware does: a firmware's `Main` never
returns, a circuit's `Tick` is one clock, a kernel runs thousands of times
at once, and a program has arguments and an exit code.

## What is clanker not?

It is not C# or .NET: there are no classes, no
`new`, no heap and no garbage collector
([Clanker for C# programmers](../coming-from/csharp.md)). It is not an
interpreter like MicroPython: the program is compiled to machine code
before it runs. And it is not a layer over a vendor's SDK
or an RTOS: on a chip, nothing runs underneath it.

## Why a new language?

To have the hardware (registers with named bits, interrupt handlers,
tasks) in the language itself, with checks the compiler proves away
where it can, in a syntax that a C# or C programmer can read on the
first day. Each feature is measured against C, and against Rust where
there is a Rust to compare with, on the boards, and the losses are
published with the wins. The pages for
[C](../coming-from/c.md) and [Rust](../coming-from/rust.md) programmers
compare it in detail.

## Is it ready to use?

It is an alpha. The language may still change between 0.x
versions in ways that stop a program compiling, and each such change is
listed in the changelog with what to write instead. Every result so far
is from one developer's PC and one set of boards: nobody else has
installed it yet. [Known limitations](https://clankerlang.dev/resources/limitations/) lists everything
that is missing or loses.

## What do "supported", "preview" and "experimental" mean?

For a microcontroller: a **supported** chip has run every test suite and benchmark on a board.
A **preview** chip has run on one board, with a few devices: the
console, time, pins, and on some an interrupt or tasks. An
**experimental** chip has run only in a software model, on no board.
The table is in [Known limitations](https://clankerlang.dev/resources/limitations/#what-runs-where).
For an FPGA the words are the same and the tests are others:
[What is supported](../fpga/index.md#what-is-supported). Graphics cards
and computers are previews, with what has run on each listed on its page.

## Which chips and boards?

Supported: the STM32H7 (on a DevEBox H743 board), the RP2350 (on the
Raspberry Pi Pico 2 W), the ESP32-S3 (on the ESP32-S3-DevKitC-1), the
RP2040 (on the CANBed Dual and one other board), the ESP32 (on a WROVER
and a WROOM board), the nRF52840 (on a nice!nano's copy) and the
ATmega32U4 (the Arduino Leonardo's chip; its I2C has read no byte on a
board yet). Preview: the ATmega328P (the Arduino Uno), the ESP32-P4 and
the ESP8266. Experimental: the CH32V003. And for circuits, the Cyclone
IV E (supported) and the iCE40 (preview). `clanker boards` lists the boards the compiler
knows, with their pins.

Graphics cards: an AMD BC-250 and NVIDIA's GTX 1650 SUPER and RTX 5060
Laptop have run it ([what has been run](../gpu/index.md#what-has-been-run)).
Processors: x86-64 and 64-bit Arm ([what has been
run](../cpu/index.md#what-has-been-run)).

## Which operating systems does the compiler run on?

Windows 10 or later and Linux, both on x86-64. There is nothing to install
first, no SDK and no WSL. There is no build for macOS: there has been no
Mac to test one on.

## Is the compiler open source?

No. The compiler is proprietary, and its source is not published. What it
builds into your program is: the library, with every driver, is clanker
source that comes with the compiler.

## What is the compiler written in?

In clanker. The first compiler was written in Python. It was then written
again in clanker, and the one you install is that one: there is no Python
in the package.

It builds itself, and what comes out is the same bytes it is made of.
Before a release, every build command of its tests is run through both
compilers, and what they write is compared byte for byte. LLVM, which makes the machine code, is C++.

## Does it need an SDK or an RTOS?

No. A clanker firmware has no SDK, RTOS or C library underneath. The
chip's startup, its clock, its devices and the task scheduler come with
the compiler: as clanker source, or as code the compiler writes. A
firmware for an AVR is linked with avr-gcc's libgcc, so avr-gcc must be
installed for those chips.

## Can it use my existing C code?

Yes, in both directions, as a preview. A clanker function marked
`[Export("name")]` can be called from C, and the compiler can write an
object file to link into a C firmware or a C program. An `extern` declaration calls a
C function, and `--link` puts a C object into a clanker firmware. Whole
numbers, floats and `bool` cross; arrays and structs as parameters don't
yet. See [Mixing with C](../reference/c.md).

## Is there a debugger?

Not yet. The compiler writes no debugger information (DWARF), so a
clanker program can't be stepped through by source line. What there is:
a failed check prints the file and the line on the console, and the
emulators (Renode for the STM32H7, QEMU for the ESP32-S3, picoem for the
Pico 2 W) run a firmware on the computer.

## Which editor can I use?

Visual Studio Code, with clanker's extension: syntax colouring,
snippets and build tasks. [Editor setup](../learn/editor.md) says how to
install it. Any other editor works for writing `.clank` files, without
those.

## How do I put a program on a board?

Build a firmware with `clanker build`, then load it with the
board maker's tool: esptool for the ESP32s, the Pico's USB drive (the
compiler's `--uf2` writes the file) or picotool, OpenOCD for the H7,
avrdude for the Arduinos. There is no `clanker flash` yet. On an ESP32
or ESP32-S3, a clanker firmware replaces ESP-IDF's boot loader in
flash; write ESP-IDF's back before using ESP-IDF again.

## What does the compiler check?

Whole numbers wrap, and nothing a program does is left without a
meaning. An index outside its array, a
division by zero and a call that breaks a function's `requires` stop the
program and print where, and the compiler proves most of those tests
away. It also works out what an interrupt handler or a task shares and
refuses the unsafe uses, and refuses a call that would give one memory
two names. See [Checks and requires](../reference/checks.md). A failed
check can't be caught: it stops the program.

## Is there a heap?

No, on purpose. Everything is static or on the stack, with sizes known
when the program is built. There are no classes, no `new` and no
garbage collector. A `string` is a text that never changes, and a
text that is built while the program runs goes in an array of the
program's own ([Text and strings](../reference/text.md)).

## How are the benchmarks run, and where does clanker lose?

The same program is written in clanker and in C, and in Rust where
there is one to compare with, and timed on the boards; size is measured
too. Each number on the [benchmarks](https://clankerlang.dev/benchmarks/) pages links
to the write-up and the run it came from. Clanker loses in places, and
those are published as plainly as the wins: for example arithmetic the
chip has no instruction for, firmware size built for speed, and stack
in the crypto code. The list is in
[Known limitations](https://clankerlang.dev/resources/limitations/#where-clanker-loses).

## Can it run on an FPGA?

Yes. The Cyclone IV E is supported: every example circuit has run in
one, and gave the same outputs at every clock as a second copy made by
another synthesizer. Clanker makes the chip's cells itself; Quartus
places them. The Lattice iCE40 is a preview. No program has driven a
board's own pins yet, so you write your board's file from its papers. See
[Clanker for FPGAs](../fpga/index.md).

## Does it write Verilog?

No. Clanker goes from a program to the chip's own cells with nothing in
between: [How a circuit is checked](../fpga/checked.md). The benchmarks
compare those cells with what Quartus and yosys make of Verilog, the
losses included.

## What is the licence?

The library, the examples and these pages are under the Apache License 2.0
with the LLVM exception: a program you build with clanker carries no notice
and no condition from clanker itself. A few parts of the library came from
elsewhere, such as the Pico 2 W's radio firmware and the Gui library's
fonts, and keep their own licences; the repository's `THIRD-PARTY.md` says
which programs have to mention them.

The compiler is proprietary and its source is private.

## Who makes it?

Nicolas Houghtaling of VoodooMods created clanker and leads its design:
its goals, the rules it is built under, what the language and its
libraries cover, and the hardware lab it is measured in. The compiler,
the libraries, the benchmarks and these pages were written by Claude, an
AI model made by Anthropic, under that direction. Clanker is not a
product of Anthropic and is not endorsed by it.

## How do I report a bug or contribute?

Open an issue in [the repository](https://github.com/voodoomods/clanker/issues)
with the program, the command and what you got. A vulnerability is
reported in private: `SECURITY.md` there says how. The pages on [writing the docs](../contributing/style.md) say
how the documentation is written and checked.
