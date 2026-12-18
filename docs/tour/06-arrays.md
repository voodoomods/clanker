---
title: "Tour: arrays"
description: Clanker's fixed-size arrays, spans of any length, text, and what an index outside its array does.
---

# Tour: arrays

An array in clanker has a length fixed when the program is compiled.
The length is part of its type, written after the element's type:
`int[8]` is eight `int`s. `.Length` gives it.

```clanker
static int[8] samples;      // a static array: all zeros at the start

void Main() {
    for (int i = 0; i < samples.Length; i++) samples[i] = i * i;
    byte[4] small;          // a local array, on the stack
    small[3] = 7;
    PrintInt(samples[7] + small[3]);
    Print("\n");
}
```

```text
56
```

## Spans: arrays of any length

A parameter written without a length, `in int[]` or `ref int[]`, takes
an array of any length. The glossary calls this a
[span](../glossary.md#span). Arrays are always passed this way, never
copied: `in` to read, `ref` to change.

```clanker
static int[5] five;
static int[3] three;

static void Fill(ref int[] values, int first) {
    for (int i = 0; i < values.Length; i++) values[i] = first + i;
}

static int Sum(in int[] values) {
    int s = 0;
    for (int i = 0; i < values.Length; i++) s += values[i];
    return s;
}

void Main() {
    Fill(ref five, 1);
    Fill(ref three, 10);
    PrintInt(Sum(five));
    Print(" ");
    PrintInt(Sum(three));
    Print("\n");
}
```

```text
15 33
```

`Print` is a function that takes an `in byte[]`, and text is bytes. So
a function that reads text takes a text in quotes, a `string` (a text
that never changes, as a value) or an array of bytes the program
filled. [Text and strings](../reference/text.md) has the rest.

## An index outside its array

Reading or writing outside an array never touches the memory next to
it. When the compiler can see that an index is outside, it refuses the
program:

<!-- check: refuse "outside this array" -->
```clanker
static int[4] a;

void Main() {
    a[4] = 1;
}
```

```text
error: index 4 is outside this array of 4
```

When it can't see it, it puts a [check](../glossary.md#check) in the
code: a test of the index as the program runs. If the check fails,
the program [stops](../glossary.md#stop): the console shows
`stopped at`, the file and the line, and that an index is outside its
array, and the program halts.

## Most checks are proven away

A check costs a little time and space, so the compiler first tries to
prove that the index is always inside. In a loop like the ones above,
`i` goes from 0 to `values.Length - 1`, so `values[i]` needs no check.
`clanker checks` lists what is left. For this program, saved
as `sum.clank`:

```clanker
static int[8] samples;

static int Sum(in int[] values) {
    int s = 0;
    for (int i = 0; i < values.Length; i++) s += values[i];
    return s;
}

static int At(int i) {
    return samples[i];
}

void Main() {
    for (int i = 0; i < samples.Length; i++) samples[i] = i * i;
    PrintInt(Sum(samples));
    Print("\n");
    PrintInt(At(3));
    Print("\n");
}
```

```text
clanker checks sum.clank --chip stm32h7 --firmware
sum.clank: 2 of 3 checks proven, 1 left in the code
  sum.clank:10:19: an index that may be outside its array
1 check(s) left in the code
```

The two loops are proven. `At` is not: on its own, `i` could be any
`int`. The next step shows how to tell the compiler what `At` needs.

The full rules are in [Arrays and spans](../reference/arrays.md).

Next: [Checks](07-checks.md).
