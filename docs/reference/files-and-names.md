---
title: Files and names
description: How a clanker program's files go together, and how names are found through namespaces and using.
---

# Files and names

## A program is all its files

The files named on the build line, and the chip library, are compiled
together as one program:

```text
clanker build main.clank shapes.clank --chip stm32h7 --elf app.elf
```

- There are no headers. A file names what another file declares without
  including it.
- Nothing is declared before it is used. A function may call one written
  further down, or in another file.
- The order of the files on the build line changes nothing.
- One name means one thing in the whole program. A name declared twice
  is refused: "`Two` is declared twice, here and at main.clank:1:8".
- The program starts at `void Main()`, which stands outside any
  namespace. A `Main` inside one is refused: "a firmware starts at
  `void Main()` outside any namespace, and this program's Main is in
  one".

<!-- check: chips h7 pico s3 -->
```clanker
void Main() {
    PrintLong(Later());     // declared further down
    Print("\n");
}

static int Later() { return 5; }
```

## Namespaces

A namespace puts a name in front of what it declares. From anywhere in
the program, the full name reaches it: `Shapes.Area`,
`Shapes.Round.Twice`.

<!-- check: chips h7 pico s3 -->
```clanker
using Shapes;

namespace Shapes {
    struct Point {
        public int x, y;
        public int Sum() { return x + y; }
    }

    static int Area(int w, int h) { return w * h; }
}

void Main() {
    PrintLong(Area(3, 4));
    Print("\n");
}
```

- `namespace X { ... }` puts a part of a file in `X`. The same namespace
  may be opened again, in the same file or another one.
- `namespace X;` puts the whole file in `X`. It comes once, before the
  file's first declaration.
- Namespaces nest: `namespace Round { }` inside `namespace Shapes { }`
  is `Shapes.Round`, and so is `namespace Shapes.Round;`.
- Inside a namespace, a name is looked for first in that namespace, then
  in each one around it, then outside any namespace.

A file that is all one namespace, with a namespace inside it; the
program's `Main` is in another file:

```clanker
namespace Shapes;

const int Sides = 4;

static int Area(int w, int h) { return w * h; }

namespace Round {
    // Sides is found in Shapes, around Round
    static int Twice(int r) { return 2 * r + Sides; }
}
```

The compiler refuses:

| Error | When |
|---|---|
| "`namespace NAME;` puts the whole file in the namespace: it comes once, before the file's first declaration" | `namespace X;` after a declaration |
| "`A` is a namespace: this needs another name" | a variable, function or type with a namespace's name |
| "`Shapes` is a namespace: name something in it, `Shapes.NAME`" | a namespace's name used as a value |
| "A has no `Two`" | a full name the namespace doesn't have |

## using and global using

`using X;` lets a file name what is in `X` without `X.` in front.
`global using X;` does so for every file of the program. The chip
libraries use it, so that a program names `Print` and `PinHigh` without
a namespace.

<!-- check: chips h7 pico s3 -->
```clanker
using Tools;

namespace Tools {
    static int Three() { return 3; }
}

void Main() {
    PrintLong(Three());     // Tools.Three
    Print("\n");
}
```

- `using` stands outside any `namespace { }`, anywhere in the file.
  Inside one it is refused: "`using` is for a whole file: it goes
  outside any `namespace { }`".
- The namespace must be one the program has: "`Nope` isn't a namespace
  of this program".
- A name declared outside any namespace comes before one that `using`
  brings in. A program may declare its own `Bits` or `Min`: the program
  means its own, and the library's code still uses the library's.
- A name that two `using`s bring in is refused where it is used without
  its namespace:

<!-- check: refuse "say which" -->
```clanker
using A;
using B;

namespace A { static int Value() { return 1; } }
namespace B { static int Value() { return 2; } }

void Main() {
    PrintLong(Value());
}
```

```text
error: `Value` is in A and in B, and both are used here: say which,
`A.Value` or `B.Value`
```
