---
title: "Tour: control"
description: Clanker's if, while, for and do loops, break and continue, and switch with its cases and ranges.
---

# Tour: control

The statements that choose and repeat are C's and C#'s. This step shows
each once, and then `switch`, which has a few rules of its own.

## if and for

<!-- check: body -->
```clanker
for (int i = 1; i <= 15; i++) {
    if (i % 15 == 0) Print("fizzbuzz");
    else if (i % 3 == 0) Print("fizz");
    else if (i % 5 == 0) Print("buzz");
    else PrintInt(i);
    Print(" ");
}
Print("\n");
```

```text
1 2 fizz 4 buzz fizz 7 8 fizz buzz 11 fizz 13 14 fizzbuzz
```

A condition must be a `bool`. A number is not true or false, so
`if (x)` is refused:

<!-- check: refuse "a condition is a bool" -->
```clanker
void Main() {
    int x = 1;
    if (x) Print("one\n");
}
```

```text
error: a condition is a bool, and this is int: compare it, e.g. `!= 0`
```

## while, do, break and continue

<!-- check: body -->
```clanker
int n = 27;
int steps = 0;
while (n != 1) {
    if (n % 2 == 0) n /= 2;
    else n = 3 * n + 1;
    steps++;
}
PrintInt(steps);
Print("\n");

int sum = 0;
for (int i = 0; ; i++) {
    if (i > 10) break;          // leaves the loop
    if (i % 2 == 1) continue;   // goes on to the next i
    sum += i;
}
PrintInt(sum);
Print("\n");

int tries = 0;
do {
    tries++;
} while (tries < 3);            // the body runs before the test
PrintInt(tries);
Print("\n");
```

```text
111
30
3
```

A firmware's `Main` often ends in `while (true) { }`: a loop that runs
until the chip loses power.

## switch

A `switch` picks one case by a whole number or an enum. A case can list
several values, or a range written `low..high`, which includes both
ends:

<!-- check: body -->
```clanker
for (int x = 0; x < 30; x += 7) {
    switch (x) {
        case 0: Print("zero");
        case 1, 2, 3: Print("few");
        case 4..20: Print("some");
        default: Print("many");
    }
    Print(" ");
}
Print("\n");
```

```text
zero some some many many
```

A case never runs on into the next one, as it does in C: it ends where
the next case begins, so it needs no `break`. A `break` in a case leaves
the `switch` early; a `continue` starts the next round of the loop
around it.

On an enum, a `switch` with no `default` must have a case for every
value. Add a value to the enum and the compiler shows each switch that
needs it:

<!-- check: refuse "no case for Light.Amber" -->
```clanker
enum Light { Red, Amber, Green }

static uint Seconds(Light l) {
    switch (l) {
        case Light.Red: return 4;
        case Light.Green: return 3;
    }
    return 0;
}

void Main() {
    PrintUInt(Seconds(Light.Red));
}
```

```text
error: this switch on Light has no case for Light.Amber: give each a
case, or add `default:`
```

There is no `foreach` and no `goto`. The full rules are in
[Statements](../reference/statements.md).

Next: [Functions](04-functions.md).
