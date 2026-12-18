---
title: Clanker for CPUs
description: "The same language and compiler, making an ordinary program for Linux on x86-64 and 64-bit Arm, or a Windows .exe: one file, no C library, with every check on."
---

# Clanker for CPUs

<span class="ck-pill ck-pill--preview">preview</span> on Linux (x86-64 and 64-bit Arm) and on Windows (x86-64). [What that covers](#what-has-been-run).

The compiler that writes a chip's firmware also writes programs for the
computer on your desk. A number, an array and a check mean the same in
both: a function that worked on the chip can be run and tested on the PC,
and one written for the PC is the same source there.

<!-- check: same examples/cpu/hello.clank -->
```clanker
void Main() {
    if (Args() < 2) {
        Print("usage: hello NAME ...\n");
        Exit(2);
    }
    for (int i = 1; i < Args(); i++) {
        int n = Min(Arg(i, ref name), name.Length);     // a longer name is cut
        Print("Hello, ");
        Write(name, 0, n);
        Print("\n");
    }
}
```

What comes out is one file that needs nothing beside it. On Linux it asks
the kernel directly and has no C library in it; on Windows it uses
`kernel32.dll` alone. The same source makes both.

<!-- figure: computer -->

<div class="ck-cards" markdown>

<a class="ck-card" href="first-program/">
<span class="ck-card__title">Your first program</span>
<span class="ck-card__text">Built for Linux and as a Windows .exe: arguments, input, exit codes, and a check that fails.</span>
</a>

<a class="ck-card" href="gui/">
<span class="ck-card__title">Windows with a face</span>
<span class="ck-card__text">The Gui library: one source for Windows and Linux, buttons to sliders, four skins, and windows of any shape.</span>
</a>

<a class="ck-card" href="sound/">
<span class="ck-card__title">Sound</span>
<span class="ck-card__text">The Sound library: a program makes its own sound, the same source for Windows and Linux, with no thread and no callback.</span>
</a>

<a class="ck-card" href="files/">
<span class="ck-card__title">Files</span>
<span class="ck-card__text">Reading, writing and listing files, and calling a library the system has.</span>
</a>

<a class="ck-card" href="../gpu/from-a-program/">
<span class="ck-card__title">Work for the graphics card</span>
<span class="ck-card__text">The Gpu library: the program runs clanker kernels on an NVIDIA card, and both are in one file.</span>
</a>

<a class="ck-card" href="../examples/cpu/">
<span class="ck-card__title">Examples</span>
<span class="ck-card__text">Whole programs: a word counter, a calculator, a music player.</span>
</a>

<a class="ck-card" href="../benchmarks/cpu/">
<span class="ck-card__title">Against clang and gcc</span>
<span class="ck-card__text">Twenty-four kernels on four processors, the losses included.</span>
</a>

</div>

## What has been run

| Computer | `--cpu` | System |
|---|---|---|
| AMD BC-250 (Zen 2) | `bc-250` | Fedora |
| Intel Core i7-3770 | `i7-3770` | Ubuntu 24.04 |
| Intel Core 7 240H | `core-7-240h` | Windows 11, and Ubuntu 24.04 in WSL |
| Raspberry Pi 5 | `raspberry-pi-5` | Raspberry Pi OS |

Without `--cpu` a program is for any PC since about 2009, or, built on a
64-bit Arm computer, for any of those. With it, the program uses what that
CPU has and may not start on an older one. `clanker cpu list` has them all.

## How fast

Level with C, mostly. Twenty-four small kernels were each written once in
clanker and once in plain C, on four processors, and timed against the
faster of clang's and gcc's. Clanker is well ahead where a CRC is the
work, level in most of the rest, and behind in some. The widest loss is a
product of whole-number matrices, where gcc's takes a quarter of the time
on the Core 7. [Every figure](https://clankerlang.dev/benchmarks/cpu/).

## What is not there

- **No network,** no environment variables and no threads. Files are read,
  written and listed ([Files](files.md)), not deleted or renamed. `[Task]` and `[Interrupt]` are a
  chip's, and refused.
- **No heap,** as on a chip: arrays have a fixed size.
- **Sound goes out only**, and on Linux needs PipeWire or PulseAudio ([Sound](sound.md)).
- **Windows is x86-64 only,** and the `.exe` is not signed: SmartScreen may
  warn about it on another PC, and Smart App Control, where it is on, may
  refuse to run it.
- **The compiler runs on Linux and on Windows,** both x86-64
  ([what it needs](first-program.md#1-what-you-need)). Not on a Mac, and it
  makes no programs for one.
