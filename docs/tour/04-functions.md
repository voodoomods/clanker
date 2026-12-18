---
title: "Tour: functions"
description: Clanker functions, parameters passed by value, ref, out and in, and how a program's files and namespaces fit together.
---

# Tour: functions

A function is written as in C#: its return type, its name, its
parameters. It can be called from anywhere in the program, before or
after the place it is written; there are no headers and no forward
declarations.

```clanker
void Main() {
    PrintInt(Square(12));
    Print("\n");
    PrintInt(Factorial(10));
    Print("\n");
}

static int Square(int x) {
    return x * x;
}

static int Factorial(int n) {
    return n <= 1 ? 1 : n * Factorial(n - 1);
}
```

```text
144
3628800
```

At the top level `static` is optional. The chip libraries and the
examples write it, as C# does, and so does this tour. A function that
calls itself, like `Factorial`, uses more of the stack each time.

## ref, out and in

A parameter is a copy of what the call gives. To let a function change
the caller's variable, pass it by `ref`; to have a function give back a
second result, use `out`. Both are written at the call too, so a reader
sees which variables a call may change.

```clanker
static void Swap(ref int a, ref int b) {
    int t = a;
    a = b;
    b = t;
}

static bool TryDivide(int a, int b, out int q) {
    if (b == 0) {
        q = 0;
        return false;
    }
    q = a / b;
    return true;
}

void Main() {
    int x = 1;
    int y = 2;
    Swap(ref x, ref y);
    PrintInt(x * 10 + y);
    Print("\n");
    if (TryDivide(17, 5, out int q)) PrintInt(q);
    Print("\n");
}
```

```text
21
3
```

`in` passes an array or a struct without copying it, for the function
to read only. Step 6 uses it for arrays.

A reference can be passed on to another call, but never stored in a
variable. And one call can't give the same variable to two parameters
when one of them may change it: the two names would be one memory. The
rules are in [References and aliasing](../reference/references.md).

## Files and namespaces

A program is all the files you name, built together, with the chip's
library:

```text
clanker build main.clank motor.clank --chip stm32h7 --elf robot.elf
```

The order of the files doesn't matter. A namespace groups names, and
`using` lets a file use them without the namespace's name in front:

```clanker
using Shapes;

namespace Shapes {
    static int Area(int w, int h) {
        return w * h;
    }
}

void Main() {
    PrintInt(Area(3, 4));           // found through `using`
    PrintInt(Shapes.Area(5, 6));    // by its whole name
    Print("\n");
}
```

```text
1230
```

`Main` stays outside any namespace. The chip libraries keep their names
in namespaces too. `Print` is in `Console`, which the library opens to
every file with `global using Console;`: that is how step 1 found it.

The full rules are in [Functions and parameters](../reference/functions.md)
and [Files and names](../reference/files-and-names.md).

Next: [Structs and enums](05-structs-enums.md).
