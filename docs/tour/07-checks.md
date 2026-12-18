---
title: "Tour: checks"
description: How a clanker function says what it needs with requires, and which checks the compiler proves, keeps or refuses.
---

# Tour: checks

Nothing a clanker program does is left without a meaning. Whole
numbers wrap, and the three things that could go wrong in a running
program are checked: an index outside its array, a division by zero,
and a call that breaks what its function asks for. A [check](../glossary.md#check) that fails
[stops](../glossary.md#stop) the program and says where.

The compiler tries to prove each check can never fail. A proven check
is not in the code. This step shows how to help it.

<!-- figure: checks -->

## requires

A function says what it needs from every call with `requires`, between
its parameters and its body:

<!-- check: chips h7 pico s3 -->
```clanker
static int[8] samples;

static int At(in int[] values, int i)
    requires 0 <= i && i < values.Length
{
    return values[i];           // no check here: the calls keep it
}

static int Average(in int[] values, int count)
    requires count > 0
{
    int s = 0;
    for (int i = 0; i < values.Length; i++) s += values[i];
    return s / count;           // proven: count is never zero
}

void Main() {
    for (int i = 0; i < samples.Length; i++) samples[i] = i * 10;
    PrintInt(At(samples, 3));               // proven at the call
    Print("\n");
    int which = (int)(Micros() % 10);
    PrintInt(At(samples, which));           // checked at the call
    Print("\n");
    PrintInt(Average(samples, samples.Length));
    Print("\n");
}
```

Inside `At`, the index needs no check, because every call must keep
the `requires`. At each call the compiler does one of three things:

- It proves the call keeps it, as for `At(samples, 3)`, and adds
  nothing.
- It can't tell, as for `which`, which comes from the clock and may be
  8 or 9. It puts one check at the call. If that check fails, the
  program stops, and the place it names is the call's.
- It sees that the call can never keep it, and refuses the program.

`clanker checks` shows the one check left. Saved as
`at.clank`:

```text
clanker checks at.clank --chip stm32h7 --firmware
at.clank: 7 of 8 checks proven, 1 left in the code
  at.clank:22:14: a call that may break what its function asks for
1 check(s) left in the code
```

## A call that can never keep it

<!-- check: refuse "can never give `At` what it asks for" -->
```clanker
static int[8] samples;

static int At(in int[] values, int i)
    requires 0 <= i && i < values.Length
{
    return values[i];
}

void Main() {
    PrintInt(At(samples, 8));
}
```

```text
error: this call can never give `At` what it asks for (its `requires`,
at ...)
```

The chip libraries use `requires` too. A baud rate the chip's UART
can't make, or a function a pin doesn't have, is refused when the
program is compiled, not found on the board.

## Writing code the compiler can prove

The compiler proves from what it knows of each number: the bounds of a
loop, the `requires` of the function it is in, the tests in the `if`s
around it, the cases of a `switch`. It doesn't yet follow a value
through a static variable or a register. When `checks` lists a check
you expected to be proven, these help:

- Loop up to `.Length` of the array you index.
- Test the index in an `if` before the access, or put it in a `case`
  range.
- Move the condition into a `requires`, so the callers answer for it.

The full rules are in [Checks and requires](../reference/checks.md).

Next: [Where next](08-next.md).
