---
title: Statements
description: Local variables, if, switch, the loops, break, continue, return and blocks in clanker.
---

# Statements

<!-- check: body -->
```clanker
int total = 0;
for (int i = 0; i < 10; i++) {
    if (i % 3 == 0) continue;
    total += i;
}
int n = 0;
while (total > 0) {
    total /= 2;
    n++;
}
do {
    n--;
} while (n > 5);
PrintLong(n);
Print("\n");
```

## Local variables

A local is declared with its type, or with `var` and a first value; see
[Types and values](types.md). It is seen from its declaration to the end
of its block.

<!-- check: body -->
```clanker
int count = 3;
var limit = 10;             // an int
int a = 1, b = 2;
const int Twice = 2;        // worked out by the compiler
long total;                 // starts as 0
total = (count + a + b) * Twice;
PrintLong(total);
Print("\n");
```

- A local with no first value starts as zero; an array or a struct
  starts as zeros.
- A local can't have the name of another local that is still seen, in
  the same function: "`i` is already a local here". Two blocks one after
  the other may each declare their own.

<!-- check: refuse "already a local here" -->
```clanker
void Main() {
    int i = 0;
    for (int i = 0; i < 3; i++) { }
}
```

```text
error: `i` is already a local here
```

## if and the loops

| Statement | Runs |
|---|---|
| `if (c) s` | `s` when `c` is true |
| `if (c) s else t` | `s` when `c` is true, `t` otherwise |
| `while (c) s` | `s` for as long as `c` is true, testing first |
| `do s while (c);` | `s`, then again for as long as `c` is true |
| `for (first; c; next) s` | `first` once, then `s` and `next` for as long as `c` is true |

- Each condition is a `bool`: "a condition is a bool, and this is int:
  compare it, e.g. `!= 0`".
- A `for` may declare several locals of one type, `int i = 0, j = 5`,
  and its `next` may be several statements separated by commas,
  `i++, j--`. Each of its three parts may be left out: `for (;;)` runs
  until a `break` or a `return`.
- A block `{ ... }` is a statement, and its locals are its own.

## break, continue and return

- `break` leaves the loop or the [switch](#switch) it is in. Outside both
  it is refused: "`break` outside a loop or a switch".
- `continue` goes to the next round of the loop it is in; in a `for`,
  the `next` part runs first. Outside a loop it is refused: "`continue`
  outside a loop".
- `return` leaves the function, with a value when the function returns
  one. A function that returns a value returns one on every way out:
  "`F` can reach its end without returning a value". A loop the
  compiler can see never ends, such as `while (true)` with no `break`,
  needs no `return` after it.

<!-- check: chips h7 pico s3 -->
```clanker
static int FirstOver(in int[] a, int limit) {
    for (int i = 0; i < a.Length; i++) {
        if (a[i] > limit) return i;
    }
    return -1;
}

static int[4] marks = { 3, 9, 4, 12 };

void Main() {
    PrintLong(FirstOver(marks, 5));     // 1
    Print("\n");
}
```

An `atomic { }` block is a statement too: see [Atomic](atomic.md).

## Not in clanker

| C# has | Write instead |
|---|---|
| `foreach (var x in a)` | `for (int i = 0; i < a.Length; i++)`: the compiler proves `a[i]` inside, so it carries no test |
| `goto` | a `break`, a `continue`, a `return`, or a function of its own |
| `x++` or `x = y` inside an expression | a statement of its own before it ([Expressions](expressions.md#assignment)) |
| `try`, `throw` | a `bool` result, or an `out` parameter ([Functions and parameters](functions.md)) |

## switch

<!-- check: chips h7 pico s3 -->
```clanker
enum Mode { Idle, Run, Stop }

static int Kind(int x) {
    switch (x) {
        case 0: return 10;
        case 1, 2: return 20;       // either value
        case 3:
        case 4: return 30;          // labels in a row share a body
        case 10..19: return 40;     // every value from 10 to 19
        case 'A': return 50;
        default: return -1;
    }
}

static int Speed(Mode m) {
    int r = 0;
    switch (m) {                    // every member has a case
        case Mode.Idle: r = 0;
        case Mode.Run: r = 5;
        case Mode.Stop: r = -1;
    }
    return r;
}

void Main() {
    PrintLong(Kind(15));
    Print(" ");
    PrintLong(Speed(Mode.Run));
    Print("\n");
}
```

- `switch (value)` is on a whole number or an enum's value. Any other
  type is refused: "a switch is on a whole number or an enum's value,
  and this is float". The value is worked out once.
- A case is `case`, one or more values separated by commas, and `:`.
  Each value is a constant the compiler can compute, or `low..high`:
  every value from `low` to `high`, both included. Labels written one
  after another with nothing between them share the statements that
  follow.
- The statements of a case run, and then the switch ends: a case never
  goes on into the next one. `break` ends a case early; a `break` as a
  case's last statement changes nothing.
- `default:` runs when no case has the value. A switch has at most one,
  in any place among the cases. With no `default` and no case for the
  value, nothing runs.
- A switch on an enum names every member of the enum in its cases, or
  has a `default`. When a member is added to the enum later, each
  switch that misses it is then refused. On an enum, `..` is refused:
  each member is named.
- Each case is a block of its own: a variable declared in one is not
  seen in the others.
- Inside a loop, `break` in a case leaves the switch, and the loop goes
  on after it; `continue` goes to the loop's next round. A `break` in a
  loop inside a case leaves that loop.
- A switch with a `default` whose every case returns, with no `break`,
  counts as returning: nothing after it needs a `return`.
- When the switch is on a local variable or a parameter, the compiler
  knows its range inside each case: an index it is used as in
  `case 0..7:` on an array of 8 needs no [check](../glossary.md#check).

<!-- check: body -->
```clanker
int sum = 0;
for (int i = 0; i < 20; i++) {
    switch (i % 4) {
        case 0: continue;           // the loop's next round
        case 1:
            if (sum > 10) break;    // leaves the switch only
            sum += i;
        default: sum++;
    }
}
PrintLong(sum);
Print("\n");
```

The compiler refuses:

| Error | When |
|---|---|
| "this must be a constant the compiler can compute" | a case's value is a variable |
| "3 is already a case of this switch (line 3)" | a value is in two cases |
| "`5..1` holds nothing: the smaller number comes first" | a range is backwards |
| "this switch has a `default` already" | two `default`s |
| "this switch on Mode has no case for Mode.Stop" | an enum's member is missing, and there is no `default` |
| "`..` is from one number to another, and these are Mode's values" | a range on an enum |
| "expected `case` or `default`, found ...: a switch's statements come after one" | a statement before the first label |
| "`case` is part of a `switch (...) { }`" | `case` or `default` outside a switch |

A switch on an enum that misses a member, with no `default`, is
refused:

<!-- check: refuse "has no case for Mode.Stop" -->
```clanker
enum Mode { Idle, Run, Stop }

static int Speed(Mode m) {
    switch (m) {
        case Mode.Idle: return 0;
        case Mode.Run: return 5;
    }
    return -1;
}
```

```text
error: this switch on Mode has no case for Mode.Stop: give each a case,
or add `default:`
```
