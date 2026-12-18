---
title: Clanker for C# programmers
description: What will feel familiar to a C# developer in clanker, what is not there and what to write instead, and what is new on a microcontroller.
---

# Clanker for C# programmers

Clanker looks like C#, and that is on purpose. It is not C# for
microcontrollers, though: there is no .NET, no runtime and no garbage
collector, and a good part of C# is not there. This page says what will
feel familiar, lists what is missing before you go looking for it, and
shows what is new.

## What will feel familiar

```clanker
enum Mode { Off, Slow, Fast }

struct Blinker {
    public Mode mode;
    public uint count;

    public uint PeriodMs() {
        switch (mode) {
            case Mode.Slow: return 1000;
            case Mode.Fast: return 100;
            default: return 0;
        }
    }
}

static bool TryHalf(int x, out int half) {
    half = x / 2;
    return x % 2 == 0;
}

static Blinker led;

void Main() {
    led.mode = Mode.Fast;
    var period = led.PeriodMs();
    string name = "status";
    if (TryHalf(10, out var h)) Print($"{name}: half is {h}\n");
    Print($"{name}: every {period} ms\n");
}
```

- **The syntax:** braces, `if`, `for`, `while`, `do`, `switch`,
  `? :`, the C# operators and how tightly they bind, `var`, `const`,
  `static`, `public`.
- **Structs with methods and `this`.** Structs are values: assigning or
  passing one copies it, as in C#.
- **Enums**, with an underlying type when you want one
  (`enum Level : byte { ... }`).
- **`ref`, `in` and `out` parameters**, and `out var` at the call.
- **Attributes** in square brackets: `[Interrupt(...)]`, `[Task(...)]`.
- **Namespaces and `using`**, including `global using`.
- **`string`, `char` and `$"..."`.** A `string` has `.Length`, `s[i]`
  and `==`. `$"x is {x}"` takes `{x:X4}`, `{x:D4}` and `{x,8}` as in
  C#. What is different is under them: see
  [Strings without a heap](#strings-without-a-heap).
- **Names:** `PascalCase` for functions, types and constants,
  `camelCase` for variables and fields, as the library writes them.
- **`switch`** on a whole number or an enum. Unlike C#, a case doesn't
  need `break` at its end: it never runs into the next one. `case 2, 3:`
  shares a body, and `case 10..19:` covers a range. A `switch` on an enum
  with no `default` must name every member.

## What is not there

Missing things first, so none of them is a surprise later.

| C# has | Clanker | Write instead |
|---|---|---|
| `class`, interfaces, inheritance | no | a `struct` with methods |
| `new` | no | declare the variable, as a `static` or a local; a `static` starts with every field zero |
| the heap, the garbage collector | no | everything is static or on the stack, with sizes known when the program is built |
| `a + b` on strings, `string.Format`, `StringBuilder` | no: each makes a new text on the heap | `Print($"{a}{b}")`, or build the text in an array of your own with `Text.Add` |
| `s.ToUpper()`, `s.Split(',')`, `s.Substring(2)` | no methods on a string | the [`Text` library](../reference/text.md#the-text-library): `Text.StartsWith(s, ...)`, `Text.Next(...)`; a part of a text is said with its start and its length |
| a `char` of 16 bits, Unicode | no | `char` is one byte; text is bytes, and UTF-8 passes through |
| `List<T>`, `Dictionary<K,V>` | no | a fixed-size array, with a count beside it |
| generics | no | a function for each type |
| `foreach` | no | `for (int i = 0; i < a.Length; i++)` |
| LINQ, lambdas, delegates, events | no | loops, and functions called by name |
| exceptions: `try`, `catch`, `throw` | no | an `out` parameter or a returned `bool`; a failed check stops the program, and nothing can catch it |
| properties | no | a public field, or a method |
| `async` and `await` | no | [tasks](../reference/tasks.md), each with a stack of its own |
| `goto` | no | `break`, `continue`, `return` |
| printing a `float` or a `double` | no | work out a whole number and print it (`PrintFixed` puts in the decimal point) |
| `Math.Sin`, `Math.Sqrt` | no | only `Min`, `Max` and `Abs` |
| assemblies and NuGet | no | the files named on the command line are the program; there is no package manager |

## Strings without a heap

In C# one type does two jobs. Clanker has one thing for each:

- **A text known when the program is written** is a `string`: a name,
  a message, a table of commands. It never changes, so it can be kept,
  passed, returned and compared with nothing to free.
- **A text put together while the program runs** goes in an array you
  declare, with a count: `Text.Add(ref line, ref n, $"T={temp}\n")`.
  It can't run past the array, and its size is in the firmware's RAM
  figure from the day it is built.

`$"..."` is not a string either: the compiler turns it into one call
for each piece, so nothing is formatted while the program runs and no
formatter is linked in. That is why it is given to a function
(`Print($"...")`, `Text.Add(..., $"...")`) and can't be kept in a
variable. [Text and strings](../reference/text.md) has all of it.

Some C# habits that the compiler refuses:

- **Implicit conversions.** `float f = i;` with `i` an `int` is refused:
  it needs a cast, `(float)i`. Mixing `int` and `uint` in one operation
  is refused too, where C# would widen both to `long`.
- **Arrays are not objects.** `int[4]` is the type of an array of four,
  and the length is part of the type. A parameter `in int[]` or
  `ref int[]` takes an array of any length. An array is never passed by
  value, and there is no `int[] a = new int[n]`.
- **Overflow is not an option.** Whole numbers always wrap, like C#'s
  `unchecked`. There is no `checked` context.

**What `namespace` means.** It groups names, as in C#: `namespace X;`
for the rest of a file, `namespace X { }` for part of one, and `X.Name`
or `using X;` to reach them. There are no assemblies behind it. The
program is every file named on the command line plus the chip's
library, compiled at once, and `void Main()` stands outside any
namespace. The library's own namespaces (`Chip`, `Core`, `Console`)
come in with `global using`, which is why `Print` needs no prefix. See
[Files and names](../reference/files-and-names.md).

The [language limitations](https://clankerlang.dev/resources/limitations/#the-language) say
the same, with what else is not there yet.

## What is new

These have no C# counterpart. They are what the language is for.

### Registers with named bits

A chip's device is a set of registers at an address. A `registers`
block describes them, with named bits of a given width, and every read
and write goes to the chip.

```clanker
registers Timer {
    uint CR at 0x00 {
        bool ON at 0;
        uint DIV at 6:4;
    }
    uint COUNT at 0x04;
}

Timer TIM at 0x40000000;

static void Start() {
    TIM.CR.Update(ON: true, DIV: 3);    // several bits in one write
    uint now = TIM.COUNT;
}
```

See [Registers and devices](../reference/registers.md).

### Interrupt handlers and atomic

A function marked `[Interrupt(...)]` runs when the chip's device asks,
in the middle of whatever else is running. The compiler works out which
variables a handler shares with the rest of the program. Code that must
not be cut in the middle goes in `atomic { }`, where no handler runs.

```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;
}

void Main() {
    AlarmEvery(1000);       // every 1,000 microseconds
    DelayMs(100);
    uint seen;
    atomic {
        seen = ticks;
        ticks = 0;
    }
    PrintUInt(seen);
    Print("\n");
}
```

See [Interrupts and sharing](../reference/interrupts.md) and
[Atomic](../reference/atomic.md).

### Tasks on bare metal

A `[Task(priority)]` function runs on a stack of its own. There is no
operating system: the scheduler is part of the firmware. The most urgent
task that can run is the one that runs. Tasks talk through a `Channel`,
which carries one `uint` at a time, or a `Signal`.

<!-- check: run h7 "got 25" -->
```clanker
static Channel squares;

[Task(2)]
void Printer() {
    while (true) {
        uint n = squares.Receive();
        Print("got ");
        PrintUInt(n);
        Print("\n");
    }
}

[Task(1)]
void Counter() {
    for (uint n = 1; n <= 5; n++) {
        Sleep(1000000);         // microseconds
        squares.Send(n * n);
    }
}

void Main() { }             // the tasks start when Main returns
```

See [Tasks](../reference/tasks.md).

### Requires and checks

A function can say what it asks of every call. The compiler proves the
call keeps it, tests it at the call, or refuses the call. An index
outside its array and a division by zero stop the program and print the
file and the line, where C# would throw.

```clanker
static int[8] table;

static int Get(in int[] from, int i)
    requires 0 <= i && i < from.Length
{
    return from[i];
}

void Main() {
    PrintInt(Get(table, 6));
    Print("\n");
}
```

See [Checks and requires](../reference/checks.md).

### Fixed size, everywhere

Every array's size is known when the program is built, every variable
is a static or a local, and nothing is allocated while the program
runs, so there is no collector and nothing for one to do.
