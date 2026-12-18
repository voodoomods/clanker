---
title: Arrays and spans
description: Fixed-size arrays, arrays of any length passed by in and ref, text, and arrays placed for DMA.
---

# Arrays and spans

<!-- check: chips h7 pico s3 -->
```clanker
static int[5] five;

static int Sum(in int[] a) {
    int s = 0;
    for (int i = 0; i < a.Length; i++) s += a[i];
    return s;
}

static void Fill(ref int[] a, int v) {
    for (int i = 0; i < a.Length; i++) a[i] = v + i;
}

void Main() {
    Fill(ref five, 1);
    PrintLong(Sum(five));           // 15
    Print("\n");
}
```

```text
15
```

## Arrays

- `T[N]` is an array of `N` elements of type `T`. `N` is a whole-number
  constant above 0, and part of the type: `int[4]` and `int[5]` are two
  types. `a.Length` is `N`.
- An array starts as zeros, or with values in braces: `static int[4] t
  = { 1, 2, 3, 4 };`, as many values as elements ("int[4] has 4
  elements, and there are 2 values here").
- An element is `a[i]`, for any whole number `i`. The first is `a[0]`.
- A whole array is not assigned or copied: "a whole array can't be
  assigned yet: assign its elements". A function can't return one; it
  fills a `ref` parameter instead.
- A struct may hold arrays, and an array may hold structs:
  `ps[2].pair[1]`. An array of arrays is not supported yet: "an array of
  int[2] isn't supported yet". A struct with an array in it stands in
  for one.

## Indexes

An index outside its array [stops](../glossary.md#stop) the program,
unless the compiler proves it can't happen; then the program carries no
test. A loop from 0 to `a.Length` needs none, nor do the two loops
above. An index the compiler knows is outside is refused: "index 4 is
outside this array of 4". [Checks and requires](checks.md) says what
the compiler proves, and how to see the tests it left.

```text
stopped at main.clank line 6: an index is outside its array
```

## Spans

`T[]`, with no length, is an array of any length: a
[span](../glossary.md#span). It is a parameter's type only, passed as
`in T[]` to read it or `ref T[]` to change it. Any array of `T` fits it,
and `.Length` gives the length of the one passed.

- An array is never passed by value: "parameter `a`: an array is passed
  by reference, `ref int[4] a` to change it or `in int[4] a` to read
  it".
- A span anywhere but a parameter is refused: "`int[]`, an array of any
  length, is only for a `ref` or `in` parameter: anything else needs
  its length, `int[8]`".

## Tables

A `const` array outside any function is a table: its values are worked
out by the compiler and kept with the program, in flash on a chip, and
it is never written. Its length may be left to its values.

<!-- check: chips h7 pico s3 -->
```clanker
const int[] Squares = { 0, 1, 4, 9, 16 };

void Main() {
    PrintLong(Squares[3]);          // 9
    Print(" ");
    PrintLong(Squares.Length);      // 5
    Print("\n");
}
```

Inside a function a table is refused: "a table of constants is declared
outside functions, where it is kept with the program: `const int[] NAME
= { ... };`". A local array with values in braces is an ordinary array,
set each time the function runs.

## Text

A function that reads text takes `in byte[]`. A text in quotes, a
`string` and an array of bytes all fit it
([Text and strings](text.md)). A text in quotes is never written, so it
can't be a `ref` argument: "a `ref` argument must be a variable, an
array element or a field".

<!-- check: chips h7 pico s3 -->
```clanker
static int Spaces(in byte[] t) {
    int n = 0;
    for (int i = 0; i < t.Length; i++) {
        if (t[i] == ' ') n++;
    }
    return n;
}

static byte[4] raw = { 'a', ' ', 'b', ' ' };

void Main() {
    PrintLong(Spaces("one two three"));     // 2
    Print(" ");
    PrintLong(Spaces(raw));                 // 2
    Print("\n");
}
```

## Arrays for devices

`[Dma]` goes on an array that is a static of the program, for a device
that moves memory by itself. The array sits alone on whole cache lines.
On the STM32H7 it is also put in RAM the DMA controller can reach; on
the other chips it is only lined up, so a program is the same on all of
them. A `[Dma]` array starts as zeros: "a [Dma] or [External] array
starts as zeros: it can't be given values here".

`a.Address` is where an array starts in memory, a `uint`, for a
device's address register.

<!-- check: chips h7 pico s3 -->
```clanker
[Dma] static byte[256] rx;

void Main() {
    uint where = rx.Address;    // for a DMA channel's address register
    PrintHex(where, 8);
    Print("\n");
}
```

`[External]` puts an array in a board's external RAM: see
[Attributes](attributes.md#external).
