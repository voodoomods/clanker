---
title: What makes a GPU kernel fast
description: "A matrix times a vector, written six times and measured on an AMD and two NVIDIA GPUs. And a race on group memory."
---

# What makes a GPU kernel fast

A kernel that gives the right answer can still be ten times slower than
it needs to be. This page makes one kernel fast, a step at a time: a
matrix times a vector, written six ways, in `examples/gpu/matvec.clank`,
which you can run on your own card.

Read [Your first kernel](first-kernel.md) first: this page uses its
words (item, group, barrier, group memory, check).

## The numbers here

`examples/cpu/gpu/matrix.clank` runs each of the six kernels 21 times,
checks every answer against a sum it works out itself, and prints the
middle of the 21 times the card took. It does this for a square matrix
of 4096 x 4096 floats, 64 MiB:

```text
$ clanker gpu build examples/gpu/matvec.clank --gpu gtx-1650 -o examples/cpu/gpu/matvec.co
$ clanker cpu build examples/cpu/gpu/matrix.clank -o matrix.exe
$ matrix.exe
NVIDIA GeForce RTX 5060 Laptop GPU: a matrix of 4096 x 4096 floats
1. Rows: an item for each row              310.0 us    1.0x  right
2. Strips: 32 rows side by side           1571.1 us    0.2x  right
3. Proven: no test in the loop             273.6 us    1.1x  right
4. Eight: eight reads at once              275.1 us    1.1x  right
5. Sliced: 8 slices, and Whole             218.4 us    1.4x  right
6. Pack: eight vectors at once             234.5 us  for 8; 29.3 us each  right
```

and for a wide one, 512 x 32768, also 64 MiB:

```text
$ matrix.exe --rows 512 --cols 32768
NVIDIA GeForce RTX 5060 Laptop GPU: a matrix of 512 x 32768 floats
1. Rows: an item for each row             1279.6 us    1.0x  right
2. Strips: 32 rows side by side          11673.3 us    0.1x  right
3. Proven: no test in the loop             923.5 us    1.4x  right
4. Eight: eight reads at once              563.0 us    2.3x  right
5. Sliced: 8 slices, and Whole             264.2 us    4.8x  right
6. Pack: eight vectors at once             430.5 us  for 8; 53.8 us each  right
```

That card is a laptop's. Over four runs of the program, on the square
matrix steps 1 and 2 moved by less than 10 percent and steps 3 to 6 by
up to a third; on the wide one step 2 moved by 12 percent and the others
by less than 2.

The text below goes mostly by two other cards, an AMD BC-250 and an
NVIDIA GTX 1650 SUPER. On those the same six kernels were started by a
Python program of ours that is not part of clanker: through ROCm's HSA
runtime on the BC-250, and through the driver on the GTX 1650 SUPER. It
measured the same way, the middle of 21 runs, in microseconds:

| Step | BC-250, square | GTX 1650 SUPER, square | BC-250, wide | GTX 1650 SUPER, wide |
|---|--:|--:|--:|--:|
| 1. Rows | 6431.1 | 943.0 | 6609.5 | 1893.0 |
| 2. Strips | 1565.6 | 1228.9 | 12429.3 | 10574.2 |
| 3. Proven | 1370.0 | 392.7 | 10845.1 | 756.0 |
| 4. Eight | 212.8 | 392.0 | 1502.5 | 509.2 |
| 5. Sliced | 184.2 | 423.2 | 220.1 | 423.9 |
| 6. Pack, for 8 vectors | 203.2 | 442.9 | 250.1 | 433.2 |

Every answer was right. Over three runs, the BC-250's times moved by
less than 2 percent, step 1's by 4. The GTX 1650 SUPER is in a desktop
that also drives its screen: there steps 1 and 2 moved by up to a
quarter, and the others by less than 4 percent.

Not every step helped on every card, and the text says where it didn't.

## Why a matrix times a vector

Every neural network is mostly this, and so is much else. Nothing is
reused: each of the matrix's 16 million numbers is read once, multiplied once and
added once. The question on every line of this page is how quickly the
kernel gets the numbers in.

## 1. An item for each row

The plain way: item `row` adds up its row.

<!-- check: same examples/gpu/matvec.clank -->
```clanker
[Kernel(32)]
void Rows(int cols, in float[] m, in float[] x, ref float[] y) requires y.Length >= Items() {
    int row = Item();
    float sum = 0.0f;
    for (int c = 0; c < cols; c++) sum += m[row * cols + c] * x[c];
    y[row] = sum;
}
```

It is right, and on the BC-250 it takes 6.4 ms.

## 2. Neighbours read neighbours

A GPU runs 32 items side by side, with one instruction for all 32.
When their 32 reads are of 32 neighbouring numbers, memory sends them
together, 128 bytes at once. In `Rows` the 32 items of a group read
numbers a whole row apart, 16 KB from each other: 32 separate pieces of
memory for one instruction.

So the matrix is laid out again before the kernel sees it: 32 rows side
by side, a **strip**. Number `c` of the strip's row `r` is at
`(strip * cols + c) * 32 + r`, so when the 32 items read column `c`,
they read 32 neighbours.

<!-- check: same examples/gpu/matvec.clank -->
```clanker
[Kernel(32)]
void Strips(int cols, in float[] m, in float[] x, ref float[] y) requires y.Length >= Items() {
    int r = LocalX(), strip = GroupX();
    float sum = 0.0f;
    for (int c = 0; c < cols; c++) sum += m[(strip * cols + c) * 32 + r] * x[c];
    y[Item()] = sum;
}
```

On the BC-250 this took the square matrix from 6.4 ms to 1.57 ms. On
the GTX 1650 SUPER it was slower (0.94 ms to 1.23 ms), on the RTX 5060
five times slower (0.31 ms to 1.57 ms), and on the wide matrix it was
slower on all three: the next two steps are what it needed.

## 3. A check in the loop

`Strips` reads `m` and `x` with indexes the compiler can't prove are
inside their arrays, so it tests both, in every round of the loop:

```text
$ clanker gpu checks examples/gpu/matvec.clank --gpu bc-250
matvec.clank: 25 of 30 checks proven, 5 left in the code
  matvec.clank:17:44: an index that may be outside its array
  matvec.clank:17:64: an index that may be outside its array
  matvec.clank:26:44: an index that may be outside its array
  matvec.clank:26:77: an index that may be outside its array
  matvec.clank:128:38: an index that may be outside its array
5 check(s) left in the code
```

Lines 17 and 26 are the loops of `Rows` and `Strips`. Line 128 is the
last kernel's write of its eight results, once for each item, after its
loop.

What a check costs is more than its comparison. The listing that
`clanker gpu build ... --asm FILE` writes shows what happened
here: for the GTX 1650 SUPER, `Strips` has two reads from memory, one of
`m` and one of `x`, made once in each round of its loop. The next
kernel, `Proven`, has seven, one of them four numbers at once: with no
test between one read and the next, the compiler wrote the loop out
several rounds at a time.

`Proven` is `Strips` written so that the compiler can prove every read:

<!-- check: same examples/gpu/matvec.clank -->
```clanker
[Kernel(32)]
void Proven(int cols, int blocks, in float[] m, in float[] x, ref float[] y)
    requires blocks >= 1 && (long)blocks * 32 <= m.Length && y.Length >= Items() {
    int r = LocalX();
    int at = Max(GroupX() * cols, 0);
    int n = Min(Min(cols, x.Length), blocks - at);
    float sum = 0.0f;
    for (int c = 0; c < n; c++) {
        int q = at + c;
        sum += m[q * 32 + r] * x[c];
    }
    y[Item()] = sum;
}
```

The loop's end is the least of what it should do (`cols`) and what is
there (`x.Length`, and `blocks - at`, the matrix's columns of 32 left
from this strip's start). `requires` ties `blocks` to `m.Length`. From
those the compiler proves `q * 32 + r` inside `m` and `c` inside `x`,
and writes no test. For the right arrays `n` is `cols`, and the kernel
does what `Strips` did. For wrong ones it does less, and never reads
outside them.

| | `Strips` | `Proven` |
|---|--:|--:|
| BC-250, square matrix | 1565.6 µs | 1370.0 µs |
| GTX 1650 SUPER, square matrix | 1228.9 µs | 392.7 µs |
| RTX 5060 Laptop, square matrix | 1571.1 µs | 273.6 µs |

On the GTX 1650 SUPER, `Strips` took three times as long as `Proven`,
or more, in each of the three runs, and on the RTX 5060 five times as
long or more in each of four. On the BC-250 the gain was smaller: there
the compiler still reads one number of `m` a round, and step 4 is about
that.

Where a loop runs to the end of an array, write that end into the loop:
`int n = Min(count, a.Length - at);`, then count to `n`.

Keep the checks and make them provable: don't turn them off.
`CLANKER_CHECKS=0` builds without them, to measure what they cost, and
for nothing else.

## 4. Waiting for one number at a time

A read from the GPU's memory takes a long time to come back, and an item
that needs the number waits. `Strips` reads one number of the matrix in
each round and adds it in before the next round's read starts. Divide
its time by its 4096 rounds: 382 ns a round on the BC-250. On the wide
matrix, with 32768 rounds, 379 ns a round. The two shapes give the same
figure because the kernel is not limited by how many numbers memory can
send; it is waiting for each one to arrive.

`Eight` reads eight numbers before it uses any of them, so that it waits
once for eight:

<!-- check: same examples/gpu/matvec.clank -->
```clanker
        for (int c = 0; c < end; c += 8) {
            int q = at + c;
            float[8] w;
            for (int k = 0; k < 8; k++) w[k] = m[(q + k) * 32 + r];
            for (int k = 0; k < 8; k++) sum += w[k] * x[c + k];
        }
```

On the BC-250, 1370.0 µs became 212.8 µs on the square matrix, and
10845.1 µs became 1502.5 µs on the wide one. On the GTX 1650 SUPER
nothing changed on the square matrix (392.7 µs and 392.0 µs): its
compiler had already read ahead in step 3. The RTX 5060 was the same on
the square matrix, and went from 923.5 µs to 563.0 µs on the wide one.

## 5. More items at work

The wide matrix has 512 rows: 16 groups of 32 items. The BC-250 says it
has 38 compute units and the GTX 1650 SUPER 20, each able to run several
groups at once, so most of the GPU has nothing to do. Even reading eight
numbers at once, each of the 16 groups goes through 32768 columns alone.

`Sliced` cuts the columns into 8 slices, with a group for each strip and
slice: 128 groups, each doing an eighth of its strip's columns. Each
writes its part, and a second kernel, `Whole`, adds up the parts:

<!-- check: same examples/gpu/matvec.clank -->
```clanker
[Kernel(64)]
void Whole(int slices, in float[] parts, ref float[] y)
    requires slices >= 1 && (long)slices * Items() <= parts.Length && y.Length >= Items() {
    int row = Item(), rows = Items();
    float sum = 0.0f;
    for (int s = 0; s < slices; s++) sum += parts[s * rows + row];
    y[row] = sum;
}
```

The wide matrix went from 1502.5 µs to 220.1 µs on the BC-250, from
509.2 µs to 423.9 µs on the GTX 1650 SUPER, and from 563.0 µs to
264.2 µs on the RTX 5060 (each time includes `Whole`). The square matrix, which had 128 groups already, gained little
on the BC-250 (212.8 µs to 184.2 µs) and lost on the GTX 1650 SUPER
(392.0 µs to 423.2 µs): there, the second kernel and the parts were only
extra work.

How fast can it get? The square matrix is 67 million bytes: in 184.2 µs
that is 364 GB a second on the BC-250, and in 392.7 µs, 171 GB a second
on the GTX 1650 SUPER. Past that point a kernel is as fast as memory delivers, and the
only way on is to read fewer bytes.

## 6. Many vectors at once

When the time goes into bringing the matrix in, use each number more than
once while it is there. `Pack` multiplies the matrix by eight vectors at
once: each item reads a number of the matrix and multiplies it by the
eight vectors' numbers, keeping eight sums.

<!-- check: same examples/gpu/matvec.clank -->
```clanker
            for (int k = 0; k < 8; k++) w[k] = m[(q + k) * 32 + r];
            for (int k = 0; k < 8; k++) {
                int i = j + k;
                for (int t = 0; t < 8; t++) sum[t] += w[k] * x8[i * 8 + t];
            }
```

Eight vectors took 203.2 µs on the BC-250, against 184.2 µs for one:
25.4 µs each, 7.3 times less. On the GTX 1650 SUPER, 442.9 µs for eight
against 423.2 µs for one: 55.4 µs each.

## 7. Smaller numbers, and fewer reads for each product

A GPU multiplies and adds two pairs of 16-bit floats in the time of one
pair of 32-bit ones. `MulAddHalves(a, b, c)` does that with two of them
in each `uint`. They have 11 bits, so add up only a little in them and carry the sum over to a `float`.

Then the reads are what is left. A GeForce card reads a number from its
cache several times more slowly than it multiplies, so it pays to use each
number for more than one product. Which shape is best differs from card
to card: try both, and measure on yours.

What the compiler has to see for this to work:

- **Every index into an array of the item's own must be known when it is
  compiled.** One index that isn't puts the whole array in memory, and
  the kernel was three times slower. Loops with a fixed count are
  written out in full, so those are fine.
- **A check between two reads keeps them apart.** Four neighbouring words
  are read in one instruction if nothing stands between the four.

## 8. Tensor cores

NVIDIA's RTX cards have an instruction that multiplies a matrix of 16 by
16 with one of 16 by 8, in 16-bit floats, for 32 items together.
`TensorMulAdd` is that instruction, and `TensorMulAddHalves` the same
with its sums in 16 bits, which the RTX 5060 does twice as fast. Which
item holds what is written beside them in `clanker/lib/gpu/gpu.clank`. A
program that uses them is refused for a GPU that has none.

## 9. Energy

A kernel that waits for memory can still get faster by working less. A
laptop's GPU has a limit on its power, 55 W on the RTX 5060 here, and
the driver lowers clocks to keep to it. It moves the memory's clock too:
between 9,001, 11,026 and 12,026 MHz here. We don't know its rule, but
kernels that used less energy had the faster memory more often.

Whole numbers cost less than floats. `Dot4(a, b, sum)` adds up four
products of bytes, exactly, in one instruction, where a card has it.


## 10. Two kernels at once

Kernels of a list run one after another, and while one computes, the
memory has nothing to do. `Gpu.Beside` adds a kernel to a list that the
steps after it needn't wait for, so that they run at the same time:

<!-- check: computer; using Gpu; body; given "int list = Gpu.List()"; given "int n = 1024"; given "int first = 0"; given "int ahead = 0"; given "int second = 0"; given "int third = 0"; given "int a = 0"; given "int b = 0"; given "int c = 0"; given "int y = 0"; given "int nextWeights = 0"; given "int oneWord = 0" -->
```clanker
Gpu.Step(list, first, n, 1, 1);
Gpu.Array("a", a);
Gpu.Array("b", b);
Gpu.Beside(list, ahead, 512, 1, 1);
Gpu.Array("words", nextWeights);
Gpu.Array("none", oneWord);
Gpu.Step(list, second, n, 1, 1);        // may start before Ahead is done
Gpu.Array("a", b);
Gpu.Array("b", c);
Gpu.Step(list, third, n, 1, 1);
Gpu.Array("words", nextWeights);
Gpu.Array("x", c);
Gpu.Array("y", y);
```

None of the later ones may write what it reads, or touch what it writes.
The library does not look for that: keep to it yourself. Keep it small. With 16 groups `Ahead` made
tokens 8% faster on the RTX 5060; with 24 it took the GPU from the kernels
beside it, and most of the gain was gone.

## A race on group memory

The steps above change how fast a kernel is. This one is about a kernel
that is wrong, and how it can look right.

A group's items share `[Group]` variables, and `Barrier()` keeps them in
step. The compiler checks indexes, but it does not find a race on group
memory: an item writing a place that another item has not read yet. In
an engine we wrote, a helper that sums a number over the group's items
returned `lane[0]` of a group array, and the next use of that array came
right after it. A quick item could go on and write `lane[0]` again before
a slow one had read the sum from it. On the BC-250 and the GTX 1650
SUPER the engine's answers were right with this fault in it. An RTX 5060
gave NaN.

`examples/gpu/race.clank` has the same fault in a small kernel. Each
group finds how far its 256 numbers spread around their mean, which takes
two sums one after the other:

<!-- check: same examples/gpu/race.clank -->
```clanker
float SumTooSoon(float v) {
    int i = LocalX() & 255;
    lane[i] = v;
    Barrier();
    for (int step = 128; step > 0; step >>= 1) {
        if (i < step) lane[i] += lane[(i + step) & 255];
        Barrier();
    }
    return lane[0];
}
```

The fix is one more barrier, after the read, so that every item has read
`lane[0]` before any goes on to write it:

<!-- check: same examples/gpu/race.clank -->
```clanker
    float all = lane[0];
    Barrier();
    return all;
```

`examples/cpu/gpu/spread.clank` runs both versions a thousand times on
the same numbers and counts the groups that are wrong:

```text
$ clanker gpu build examples/gpu/race.clank --gpu gtx-1650 -o examples/cpu/gpu/race.co
$ clanker cpu build examples/cpu/gpu/spread.clank -o spread.exe
$ spread.exe --runs 1000
NVIDIA GeForce RTX 5060 Laptop GPU: 1000 runs of 4096 groups each
SpreadTooSoon  23817 wrong groups, in 1000 of 1000 runs
Spread         0 wrong groups, in 0 of 1000 runs
```

The same thousand runs of each, started by our Python program on the
other two cards, on numbers of their own:

| | `SpreadTooSoon` | `Spread` |
|---|---|---|
| BC-250 | 2 wrong groups, in 1 of 1000 runs | 0 wrong groups |
| GTX 1650 SUPER | 32178 wrong groups, in 1000 of 1000 runs | 0 wrong groups |

The two NVIDIA cards show this one in every run. The BC-250 showed it in
one run of a thousand: a test run there would almost always pass. So
for group memory, read the code rather than trust a run: every place a
group's items share is written, then `Barrier()`, then read, then
`Barrier()` again before it is written the next time.

## What to look for

- **Neighbouring items read neighbouring numbers.** Lay the data out for
  the kernel, not for the file it came from.
- **No checks in the inner loop.** `clanker gpu checks` lists
  them; write the loop's end as the least of what it should do and what
  the arrays have.
- **More than one read in flight.** Read several numbers before using
  any, where the compiler hasn't done it for you.
- **Enough groups.** Hundreds, not tens: cut long work into slices and
  add the parts up after.
- **Use what you read more than once,** when there is more than one
  vector to multiply.
- **Products for each read.** Count both in the inner loop. If there is
  a read for every two products, the reads are the limit.
- **A barrier after the last read** of group memory that is written
  again.

Measure each step: on these three GPUs the same change helped one and not
another more than once.
