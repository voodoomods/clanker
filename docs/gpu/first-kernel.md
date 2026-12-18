---
title: Your first kernel
description: "From nothing to saxpy on a GPU: what a kernel, an item, a group, a barrier and group memory are, how a clanker program starts it, and what a failed check looks like."
---

# Your first kernel

By the end of this page you have run three small programs on your
graphics card: one that adds a million numbers to a million others, one
that sums four million numbers a group at a time, and one that stops
because a check failed. You need a computer with an NVIDIA card, on
Windows or Linux, and [clanker](../learn/install.md). Each program is two
files: a kernel, which runs on the card, and a program for the computer,
which starts it. Both are clanker.
No GPU program written before is needed.

## 1. What you need

One thing on the computer besides clanker: the card's driver. Nothing of
NVIDIA's toolkit is needed.

Ask clanker which GPU it finds:

```text
$ clanker gpu here
NVIDIA GeForce RTX 5060 Laptop GPU, sm_120: clanker writes code for it (--gpu sm_120)
```

An AMD card is different. `clanker gpu build` writes its kernels
(`--gpu bc-250`), but a clanker program can't start them: your own
program loads the file that `build` writes and starts it through ROCm's
HSA runtime (`libhsa-runtime64.so.1`), on Linux. [Section
7](#7-amd-or-nvidia) says more.

## 2. A kernel

A GPU is fast when it has the same small piece of work to do many
thousands of times. A **kernel** is that piece of work, written once.
The GPU runs it once for each **item** of a **grid**: if the grid has a
million items, the kernel runs a million times, many of them at the same
moment. Each run asks which item it is, and works on that item's part of
the data.

Here is saxpy, an old name for `y = a * x + y` done for every element of
two arrays. It is `examples/gpu/saxpy.clank`:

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

- `[Kernel(64)]` makes `Saxpy` a kernel, run in **groups** of 64 items.
  The grid is a whole number of groups.
- `Item()` is this item's place in the grid, from 0, and `Items()` how
  many items the grid has.
- `in float[] x` is an array the kernel only reads; `ref float[] y` one
  it writes. A kernel returns nothing: what it gives back, it writes into
  a `ref` array.
- `requires` says what has to hold for the kernel to start: here, that
  both arrays have an element for every item. It is tested on the GPU
  before the kernel's body runs.

Every index in a clanker program is checked, on a GPU as on a chip. The
compiler leaves out each check it can prove never fails. Ask it which
are left:

```text
$ clanker gpu checks examples/gpu/saxpy.clank --gpu bc-250
saxpy.clank: 3 of 3 checks proven
0 check(s) left in the code
```

`i` is below `Items()`, and the `requires` says both arrays are at least
that long, so all three indexes are proven inside their arrays and none
is tested while the kernel runs.

## 3. Build it

`build` writes what the GPU loads, for the GPU you name. Here it goes
beside the program of step 4:

```text
$ clanker gpu build examples/gpu/saxpy.clank --gpu gtx-1650 -o examples/cpu/gpu/saxpy.co
examples/cpu/gpu/saxpy.co: 1,537 bytes for sm_75, and saxpy.json beside it
  Saxpy(float a, in float[] x, ref float[] y), in groups of 64
```

`clanker gpu list` shows the names `--gpu` takes. `saxpy.co` is the
kernel, and `saxpy.json` says what its kernels and their parameters are.
Code for `sm_75` runs on the GTX 16 series and every NVIDIA card after
it: the driver finishes it for the card it has. The program of step 4
puts both files inside itself when it is built.

## 4. Start it from a program

`examples/cpu/gpu/million.clank` is a program for the computer. It puts
two arrays in the card's memory, runs the kernel for a million items and
reads `y` back:

<!-- check: same examples/cpu/gpu/million.clank -->
```clanker
using Gpu;

const int Many = 1 << 20;
const byte[] Code = File("saxpy.co");
const byte[] About = File("saxpy.json");

static float[Many] x, y;

void Main() {
    for (int i = 0; i < Many; i++) {
        x[i] = (float)i;
        y[i] = 1.0f;
    }
    Gpu.Open(0);
    int program = Gpu.Program(Code, About);
    int there = Gpu.Memory((long)Many * 4L), result = Gpu.Memory((long)Many * 4L);
    Gpu.PutFloats(there, 0L, x, Many);
    Gpu.PutFloats(result, 0L, y, Many);

    int list = Gpu.List();
    Gpu.Step(list, Gpu.Kernel(program, "Saxpy"), Many, 1, 1);
    Gpu.Float("a", 2.0f);
    Gpu.Array("x", there);
    Gpu.Array("y", result);
    Gpu.TakeFloats(result, ref y, Many);
    if (!Gpu.Run(list)) {               // whatever went wrong since Open, it is in `why`
        Write(Gpu.why, 0, Gpu.whyN);
        Print("\n");
        Exit(1);
    }
```

- `using Gpu;` is the library that talks to the card's driver.
  `File("saxpy.co")` puts the built kernel into the program.
- `Gpu.Open(0)` is the computer's first card, and `Gpu.Program` loads
  the kernels.
- `Gpu.Memory` takes memory on the card, and `Gpu.PutFloats` copies
  numbers into it.
- A **list** says what to run: `Gpu.Step` adds the kernel, for a grid of
  `Many` items, and the calls after it give each parameter by its name.
  `Gpu.TakeFloats` copies `y` back when the list has run, and `Gpu.Run`
  runs it and waits.
- The library looks at what each kernel is given before it starts it:
  every parameter there, each array a whole number of the kernel's
  elements, and a grid of whole groups. A mistake there makes `Run` say
  `false`, with what was wrong in `Gpu.why`, before the card sees
  anything.

The rest of the program counts the wrong numbers and prints the time
the card took, `Gpu.seconds`. Build it and run it:

```text
$ clanker cpu build examples/cpu/gpu/million.clank -o million.exe
$ million.exe
on NVIDIA GeForce RTX 5060 Laptop GPU: 1048576 numbers, 0 wrong
y[0], y[1], y[2]: 1, 3, 5; y[last]: 2097151
the kernel took 57.5 microseconds
```

That was on Windows; for Linux, `-o million` builds `million`, which
runs as `./million`. The same kernel was measured on two other cards,
started by a Python program of ours that is not part of clanker: 36.3
microseconds on an AMD BC-250, through the HSA runtime, and 135.5 on a
GTX 1650 SUPER.

## 5. Groups, a barrier and group memory

Saxpy's items never need each other. A sum does: four million numbers
have one total. On a GPU the usual way is in two steps: each group adds
up its own part, and the group totals are added after.

The items of a group run on the same part of the GPU, and they share
two things the rest of the grid hasn't got:

- **Group memory**: a variable marked `[Group] static` is one for each
  group, which all of the group's items see. It is small (64 KB on the
  AMD GPU, 48 KB on the NVIDIA one) and much quicker than the GPU's main
  memory. It starts with whatever was there before, so the kernel gives
  it its values.
- **A barrier**: `Barrier()` waits until every item of the group has got
  there. After it, each item sees what the others wrote before it.

`examples/gpu/sums.clank`:

<!-- check: same examples/gpu/sums.clank -->
```clanker
[Group] static int[256] tree;

[Kernel(256)]
void GroupSums(in int[] values, ref int[] sums)
    requires values.Length >= Items() && sums.Length >= Items() / 256 {
    int i = LocalX();
    tree[i] = values[Item()];
    Barrier();
    for (int half = 128; half > 0; half >>= 1) {
        if (i < half) tree[i] += tree[i + half];
        Barrier();
    }
    if (i == 0) sums[GroupX()] = tree[0];
}
```

`LocalX()` is the item's place in its group, 0 to 255, and `GroupX()`
the group's place among the groups. Each item puts its number in `tree`.
Then, again and again, the first half of the items add the second half's
numbers to their own: 256 numbers become 128, then 64, down to one. The
barrier after each round makes sure that every item has added before any
reads the next round's numbers. Item 0 writes the group's total.

`examples/cpu/gpu/total.clank` runs it on four million random whole
numbers, adds up the 16,384 group totals, and adds up the four million
itself, to compare:

```text
$ clanker gpu build examples/gpu/sums.clank --gpu gtx-1650 -o examples/cpu/gpu/sums.co
$ clanker cpu build examples/cpu/gpu/total.clank -o total.exe
$ total.exe
16384 groups of 256 in 158.3 microseconds
the card's sum:    -2448674
the program's sum: -2448674
```

The sums come back as bytes, `Gpu.Get`, and the program makes whole
numbers of them. Started by our Python program, the same kernel took
263.9 microseconds on the BC-250 and 328.6 on the GTX 1650 SUPER, each
on its own random numbers, and each sum was right.

This time the compiler could not prove every index:

```text
$ clanker gpu checks examples/gpu/sums.clank --gpu bc-250
sums.clank: 6 of 7 checks proven, 1 left in the code
  sums.clank:18:21: an index that may be outside its array
1 check(s) left in the code
```

Line 18 is `sums[GroupX()]`: the compiler doesn't know that there are
no more groups than `sums` has elements. That check stays in the code,
and runs once for each group, which costs next to nothing. A check
inside a loop that runs thousands of times is another matter:
[What makes a kernel fast](fast.md#3-a-check-in-the-loop) shows one.

## 6. When a check fails

`examples/cpu/gpu/stopped.clank` starts Saxpy for 256 items with a `y`
of 192 numbers, which its `requires` doesn't allow:

<!-- check: same examples/cpu/gpu/stopped.clank -->
```clanker
    Gpu.TakeFloats(result, ref y, 192);
    if (Gpu.Run(list)) {
        Print("the kernel ran: it should have stopped\n");
        Exit(2);
    }
    Write(Gpu.why, 0, Gpu.whyN);
    Print($"\ny afterwards: {(int)y[0]}, {(int)y[1]}, {(int)y[2]}, {(int)y[3]} ...\n");
    Exit(1);
```

```text
$ clanker cpu build examples/cpu/gpu/stopped.clank -o stopped.exe
$ stopped.exe
a check failed on the card: saxpy.clank:6, what a function asks for does not hold, at item 128, 0, 0
y afterwards: 0, 0, 0, 0 ...
```

An item whose check fails stops there, and writes down which check it
was and which item it is. When the kernel is done, `Run` says `false`,
and `Gpu.why` has the file, the line, what failed and the item. Only the
first item to write it down is told, and which one that is can change from
run to run: three runs on the RTX 5060 named item 128 each time, and
earlier runs on the BC-250 and the GTX 1650 SUPER named items 192, 32, 0
and 64. The other items go on or stop as they meet the check, so
the arrays the kernel writes hold whatever was written before. Here the
`requires` was false for every item, so none wrote. From then on the
library does nothing more, as after any failure, so a program that
wants to go on opens the card again: `Gpu.Close()`, then `Gpu.Open(0)`.

The same is true of an index outside its array and of a division by
zero: the GPU doesn't read or write past an array, it stops the item
and tells you where.

## 7. AMD or NVIDIA

Nothing in a kernel's source changes from one maker to the other: the
same `saxpy.clank` gave the times on all three cards above. What changes
is what the compiler makes from it:

- for an NVIDIA GPU, PTX, a listing that the driver compiles for the GPU
  it finds (`--gpu gtx-1650`, or `--gpu rtx-5060` for the newest). A
  clanker program starts it, as on this page.
- for an AMD GPU, the code object that ROCm loads (`--gpu bc-250`), and
  the same `.json` beside it, which lists each kernel and its
  parameters. A clanker program can't start it: your own program loads
  the code object and starts it through ROCm's HSA runtime. The
  BC-250's times on these pages were taken that way, by a program of ours
  in Python that is not part of clanker.

A file made with `build` is for the GPU it was built for.

## What you have learned

- A kernel runs once for each item of a grid; `Item()` says which.
- Items come in groups. A group's items share `[Group]` variables and
  wait for each other at `Barrier()`.
- Indexes are checked on the GPU as on a chip, unless the compiler
  proves them; `clanker gpu checks` lists those it couldn't.
- A program for the computer starts kernels with `using Gpu;`, from a
  list, and puts the files `clanker gpu build` wrote inside itself.
- A failed check makes `Gpu.Run` say `false`, and `Gpu.why` has the line
  and the item.

Next: [what makes a kernel fast](fast.md), measured step by step.
