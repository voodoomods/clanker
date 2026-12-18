---
title: Benchmarks
description: "Every measurement of clanker on MCUs, FPGAs, GPUs and CPUs, against the usual tool for each, with the raw run behind each figure and the losses in plain sight."
---

# Benchmarks

On each kind of hardware clanker is measured against what you would use
there instead: C, Rust and the makers' libraries on a microcontroller,
Verilog on an FPGA, CUDA and HIP on a graphics card, clang and gcc on a
computer. There are **{{numbers}} figures** on these pages, and each names
the run it came from.

## The map { #the-map }

{{map}}

A row is compared with its own rival, never with the row above it: the
same kernel has other sizes on a computer than on a chip. So there is no
total and no average over the hardware.

Read these rows with care:

- **ESP32-P4:** clanker leaves the chip at 200 MHz, where C on ESP-IDF runs
  it at 400.
- **ESP32:** the C runs from flash, as a task of FreeRTOS. Clanker's
  firmware runs from RAM.
- **The graphics cards' kernels** are short and many of them wait for
  memory, so both sides finish together. *Level* there means inside the
  rounds' own spread. Kernels that run for a few microseconds are 2 to 12%
  behind on the BC-250.
- **A CRC written as a plain loop** is the dot furthest to the right, on
  most chips and computers. That is one optimization, seen many times.
- **A language model:** one model, against llama.cpp. On the GTX 1650 it is
  the build that ollama ships.

## By hardware

{{cards}}

<p class="ck-ran">{{last_run}}. Every page and every chart says when
its own rows were run.</p>

## Where clanker loses { #where-clanker-loses }

Those that say the most, in words:

{{losses}}

And the widest gaps, two at most from each area, straight from the data:

{{behind_list}}

Every row where clanker is behind is marked on its page: the "Clanker
behind" button there shows only those. What clanker can't do at all, and
what has not been measured, is in [Known limitations](https://clankerlang.dev/resources/limitations/).

## How to read the charts { #how-to-read-them }

- **One row, one machine, one build.** "Built for speed" is `-O2` and
  "built for size" is `-Os`, for clanker and for the other side alike,
  unless a chart says otherwise.
- **Bars in a row share a scale.** They compare within a row and not
  between rows. The line above each chart says whether lower or higher is
  better.
- **Ahead, level, behind.** Clanker is judged against the *best* of the
  other sides in the row. Within 2% is level. Where the repeated runs of a
  row spread by more than that, the spread is the limit.
- **Every figure has a source.** Open "The numbers" under a chart: each
  figure has the line it was copied from, that file, and the folder of the
  raw run. The site doesn't build if a figure no longer matches its line.
- **Every chart has a date.** Nothing is carried forward to a newer
  compiler without being run again.
- **Caveats are part of the result.** Where two sides are not quite the
  same program, the chart says so under "Read this with care".

## How they were made

- **The same job, written the way each language is written.** The clanker
  side runs with its checks, as it ships. The other sides use the flags
  their projects document.
- **On the hardware.** No figure for a chip, a card or a computer comes
  from a simulator. For circuits, the same tool places every side on the
  same chip from the same five seeds, and the figures are its report.
- **In turns, and the middle of the runs.** Where two programs share a
  computer or a card they take turns, and the figure is the median.
- **Nothing thrown away.** Each run is kept with its output, its build
  flags and the versions of both sides, the failed ones too.
