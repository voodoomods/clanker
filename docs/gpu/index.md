---
title: Clanker for GPUs
description: "Kernels written in clanker, for an AMD or an NVIDIA graphics card: one source for both makers, with every check on, started on NVIDIA cards by a clanker program."
---

# Clanker for GPUs

<span class="ck-pill ck-pill--preview">preview</span> on an AMD BC-250, an NVIDIA GTX 1650 SUPER and an RTX 5060 Laptop. [What that covers](#what-has-been-run).

A graphics card runs one small function thousands of times at once, each
time on a different piece of the data. In clanker that function is a
**kernel**: an ordinary function marked `[Kernel(64)]`. The same
compiler that writes a chip's firmware writes it, so an expression means
the same on both, and an index the compiler can't prove inside its array
is tested on the GPU as it is on a chip.

<!-- check: same examples/gpu/saxpy.clank -->
```clanker
[Kernel(64)]
void Saxpy(float a, in float[] x, ref float[] y)
    requires x.Length >= Items() && y.Length >= Items()
{
    int i = Item();
    y[i] = a * x[i] + y[i];
}
```

On an NVIDIA card [a clanker program](from-a-program.md) starts it, gives
it its arrays and reads back the results. For an AMD card `clanker gpu
build` writes the kernel's file, and your own program starts it through
ROCm's HSA runtime: a clanker program can't. Nothing in the kernel changes
between an AMD GPU and an NVIDIA one.

<!-- figure: gpu "A kernel is written for one item. The card runs it for all of them, thousands at the same moment." -->

<div class="ck-cards" markdown>

<a class="ck-card" href="first-kernel/">
<span class="ck-card__title">Your first kernel</span>
<span class="ck-card__text">From nothing to saxpy on the GPU: items, groups, barriers, group memory, and a check that fails.</span>
</a>

<a class="ck-card" href="fast/">
<span class="ck-card__title">What makes a kernel fast</span>
<span class="ck-card__text">A matrix times a vector, written six times, each step measured on three GPUs. And a race.</span>
</a>

<a class="ck-card" href="from-a-program/">
<span class="ck-card__title">Kernels from a program</span>
<span class="ck-card__text">One file for Windows or Linux, with the kernels in it: the library and its calls.</span>
</a>

<a class="ck-card" href="../examples/gpu/">
<span class="ck-card__title">Examples</span>
<span class="ck-card__text">Whole programs: the kernels, and the programs that start them.</span>
</a>

<a class="ck-card" href="../benchmarks/gpu/">
<span class="ck-card__title">Against CUDA and HIP</span>
<span class="ck-card__text">Ten kernels on three cards, each against the card's own language.</span>
</a>

<a class="ck-card" href="language-model/">
<span class="ck-card__title">A language model</span>
<span class="ck-card__text">Talk to one in a window or a terminal: an engine written in clanker, raced against llama.cpp.</span>
</a>

</div>

## What has been run

| GPU | `--gpu` | What has run on it |
|---|---|---|
| AMD BC-250 | `bc-250` (gfx1013) | Every kernel of these pages, started by a Python program of ours through the HSA runtime |
| NVIDIA GTX 1650 SUPER | `gtx-1650` (sm_75) | Every kernel of these pages, started the same way through its driver. The `Gpu` library, under Linux |
| NVIDIA RTX 5060 Laptop | `rtx-5060` (sm_120) | Every program of these pages, under Windows; the ten benchmark kernels, the failed checks, and the language model |

What is not there yet, so that you know before you rely on it:

- **AMD cards on Linux only, and started by your own program.** A clanker
  program starts kernels on NVIDIA cards, on Linux and Windows.
- **No textures, no graphics, one card at a time.**
- **A race between items is not found.** Two items that touch one element
  without a `Barrier()` or an atomic compile, and can be wrong on one card
  and right on another: [an example](fast.md#a-race-on-group-memory).

[Known limitations](https://clankerlang.dev/resources/limitations/#gpus) has the rest.
