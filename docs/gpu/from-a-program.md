---
title: Kernels from a program
description: "A clanker program starts clanker kernels on an NVIDIA card by itself: one file for Windows or Linux, with the kernels inside and nothing to install."
---

# Kernels from a program

A clanker program starts kernels on an NVIDIA card itself, on Windows and
on Linux: with `using Gpu;`. What comes out is one file with the kernels
in it. It needs the graphics driver, and no toolkit.

<!-- check: same examples/cpu/gpu/million.clank -->
```clanker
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

The kernel is [the first one of these pages](first-kernel.md), unchanged.
Two commands build the program: one for the card, one for the computer.

```text
$ clanker gpu build examples/gpu/saxpy.clank --gpu sm_75 -o examples/cpu/gpu/saxpy.co
$ clanker cpu build examples/cpu/gpu/million.clank -o million.exe
$ million.exe
on NVIDIA GeForce RTX 5060 Laptop GPU: 1048576 numbers, 0 wrong
y[0], y[1], y[2]: 1, 3, 5; y[last]: 2097151
the kernel took 57.5 microseconds
```

`const byte[] Code = File("saxpy.co");` is what puts the built kernels into
the program. That `million.exe` is 53 KB.

## Lists of kernels

Kernels run from a **list**. It is written once: each step names a kernel,
its grid, and what each of its parameters is. Then it runs as often as
wanted, every step seeing what the one before it wrote.

| | |
|---|---|
| `bool Open(int index)` | the computer's card number `index`, from 0 |
| `int Program(in byte[] code, in byte[] about)` | the two files `clanker gpu build` wrote |
| `int Kernel(int program, in byte[] name)` | one of its kernels |
| `int Memory(long bytes)` | memory on the card; `Free(m)` gives it back |
| `bool Put`, `PutFloats`, `Get` | copies now, and waits for it |
| `int List()` | a new list, empty |
| `int Step(int list, int kernel, int x, int y, int z)` | one more step, with its grid in items |
| `int Beside(int list, int kernel, int x, int y, int z)` | the same, at the same time as the step before it |
| `void Int`, `Long`, `Float`, `Array` | a parameter of the step written last, by its name |
| `bool Grid(int list, int step, int x, int y, int z)` | another grid for a step that is there |
| `bool GiveFloats`, `GiveInts` | copies a static array to the card before the next run |
| `bool TakeFloats(int m, ref float[] a, int n)` | copies to a static array after it |
| `bool Go(int list)` | starts a list and **comes back at once** |
| `bool Ready()` | whether it has ended |
| `bool Wait()`, `bool Run(int list)` | wait for it; `Run` is `Go` and `Wait` |
| `float seconds` | what the card took for the kernels of the list that ended last |
| `void Close()` | gives everything back |

Between `Go` and `Ready` the program is free. A window goes on drawing
itself while the card works: [the language model's](language-model.md) does.

## When something is wrong

The library looks at a step when it is written: a parameter left out, an
array that isn't a whole number of elements, a grid of broken groups, one
memory given twice to a kernel that writes it. Any of these makes it
**fail**, and so does anything the driver refuses. From then on each call
does nothing and says `false` or -1, and `why` keeps the first thing that
was wrong, as text. So a program may write a whole list and ask once, as
the one above does.

A check that fails inside a kernel is told the same way, with its file, its
line and the item.

## What it runs on

NVIDIA cards, from the GTX 16 series on: kernels built for `sm_75` are put
into the card's own code by the driver, so one build does for later cards
too. It was run on a GTX 1650 SUPER under Linux and an RTX 5060 Laptop
under Windows and WSL.

A clanker program can't start a kernel on an AMD card. `clanker gpu
build --gpu bc-250` writes the kernels' file for it, a code object, and
the `.json` beside it, which lists each kernel and its parameters. Your
own program loads the code object and starts it through ROCm's HSA
runtime.
