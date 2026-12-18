---
title: References and aliasing
description: What a ref, in or out reference may do in clanker, and the calls the compiler refuses because two names would be one memory.
---

# References and aliasing

A call that would make two of a function's parameters one variable is
refused:

<!-- check: refuse "twice" -->
```clanker
static int[4] a;

static void Copy(in int[] from, ref int[] to) {
    for (int i = 0; i < to.Length; i++) to[i] = from[i];
}

void Main() {
    Copy(a, ref a);     // the same array as both: refused
}
```

```text
error: this call gives `Copy` `a` twice, and at least once to be changed:
inside, its two parameters would be one variable. Copy one into a local first
```

## What a reference is

A `ref`, `in` or `out` parameter, and a span (`in T[]`, `ref T[]`), is a
[reference](../glossary.md#reference): the function reaches the
caller's variable itself, not a copy.

- A reference lives for its call. It may be passed on to the functions
  the call makes, as `ref`, `in` or `out` again. There is no way to keep
  one in a local, a field or a static, or to return one, so it never
  outlives the variable it names.
- `in` is read only: "`a` is an `in` parameter: it can be read, and an
  assignment could change it". A method can't be called on an `in`
  struct, and it can't be passed on as `ref`.
- `out` has no value until the function gives it one: "`q` has no value
  yet: it is an `out` parameter, and `Try` gives it one before it reads
  it". The function gives it one on every way out.
- A reference to a register, or to a text in quotes, is refused: see
  [Registers and devices](registers.md#registers) and
  [Arrays and spans](arrays.md#text).

## One variable, one name

Inside a function, two of its references never name the same memory,
and a reference never names memory that the function, or a function it
calls, also reaches by a static's name. A call that would break this is
refused. Then writing through one name never changes what another name
reads, and a function means what it says read on its own.

<!-- check: chips h7 pico s3 -->
```clanker
static int[4] a;

static void Swap(ref int x, ref int y) {
    int t = x;
    x = y;
    y = t;
}

static int Sum(in int[] p, in int[] q) { return p[0] + q[0]; }

void Main() {
    Swap(ref a[0], ref a[1]);   // two elements the compiler tells apart
    PrintLong(Sum(a, a));       // two readers of one array: taken
    Print("\n");
}
```

The compiler refuses:

| Error | When |
|---|---|
| "this call gives `Swap` `x` twice, and at least once to be changed: inside, its two parameters would be one variable. Copy one into a local first" | one variable as two references, at least one of them `ref` or `out` |
| "this call gives `Swap` `a[...]` twice, and at least once to be changed" | two elements of one array, whose indexes may be the same |
| "this call gives `Set` `pair` and `pair.first`, which may be the same memory" | a struct and a part of it |
| "this call gives `Add` `c` and `c.count`, which may be the same memory: once as the struct it is called on and once as an argument" | a method given a part of its own struct |
| "`Fill` is given `table` by reference, as `into`, and it (or a function it calls) also uses `table` by its name" | a static passed to a function that also uses it by its name |
| "`Sum` is given `table` to read, as `of`, and it (or a function it calls) changes `table` by its name" | a static passed as `in` to a function that changes it |
| "`Reset` is given `total` by reference, as the struct it is called on, and it (or a function it calls) also uses `total` by its name" | a method called on a static it also uses by name |

Each message says what to write instead: copy the value into a local
for the call, or use the parameter in place of the static's name.

A variable [shared](../glossary.md#shared) with an interrupt handler or
a task has rules of its own: see
[Interrupts and sharing](interrupts.md#what-is-refused-on-a-shared-variable).
