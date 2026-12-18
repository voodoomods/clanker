---
title: Functions and parameters
description: Declaring and calling functions in clanker, ref, in and out parameters, extern and Export.
---

# Functions and parameters

<!-- check: chips h7 pico s3 -->
```clanker
static bool TryDivide(int a, int b, out int q) {
    if (b == 0) {
        q = 0;
        return false;
    }
    q = a / b;
    return true;
}

static void Double(ref int x) {
    x = x * 2;
}

void Main() {
    int n = 21;
    Double(ref n);
    if (TryDivide(n, 6, out var q)) PrintLong(q);
    Print("\n");
}
```

A function is declared with what it returns (`void` for nothing), its
name, its parameters and a body. It is called by its name, from any file
of the program, before or after its declaration. There are no default
values for parameters, and no two functions share a name: a call says
which one by its name alone.

## Parameters

| Written | The function gets | At the call |
|---|---|---|
| `int n` | a copy | any value |
| `ref int n` | the caller's variable, to read and change | `ref x`, a variable, an array element or a field |
| `in Point p` | the caller's array or struct, to read only | the variable as it is, `p` |
| `out int q` | the caller's variable, which it must give a value | `out q`, or a new local, `out var q` / `out int q` |

- **A copy.** A whole number, a float, a `bool`, an enum's value, a
  `string` and a struct are passed as a copy: what the function does to
  it stays inside.
- **An array is never copied.** It is passed as `in T[N]` or `ref T[N]`,
  or as `in T[]` or `ref T[]` to take an array of any length
  ([Arrays and spans](arrays.md)). Without one: "parameter `a`: an array
  is passed by reference, `ref int[4] a` to change it or `in int[4] a`
  to read it".
- **`in`** is for an array or a struct, which it passes without a copy.
  On a number it is refused: "parameter `n`: `in` is for an array or a
  struct. int is passed by value, which the function can't change for
  its caller anyway".
- **`out`** gives the caller one value. The function gives it a value
  on every way out; the caller's variable has one after the call, even
  if it had none before. Its type is exactly the parameter's: "`T`'s
  parameter `q` is an out int, and this is long: an `out` needs exactly
  that type".
- **`ref`, `in` and `out` are written at the call** as well, except
  `in`: "`T`'s parameter `q` is an `out`: it takes a variable, written
  `out x`, or a new one, `out var x`".
- What a reference may do, and the calls the compiler refuses because
  two names would be one memory: [References and aliasing](references.md).

<!-- check: chips h7 pico s3 -->
```clanker
struct Point { public int x, y; }

static void Move(Point p) { p.x = 99; }         // its own copy
static void MoveRef(ref Point p) { p.x = 99; }  // the caller's

void Main() {
    Point p;
    Move(p);
    PrintLong(p.x);         // 0
    Print(" ");
    MoveRef(ref p);
    PrintLong(p.x);         // 99
    Print("\n");
}
```

```text
0 99
```

The compiler refuses:

| Error | When |
|---|---|
| "`F` takes 1 argument(s), and this call gives 2" | a call with too many or too few arguments |
| "a `ref` argument must be a variable, an array element or a field" | `ref 3`, `ref F()` |
| "this call returns nothing, so it has no value to use" | a `void` function's call used as a value |
| "a field of a call's result: put the Point in a variable first" | `Make(4).x` |

## Results

A function returns one value, or nothing. It may return a struct, which
is copied to the caller. More than one result goes back through `out`
parameters. A function that returns a value returns one on every way
out ([Statements](statements.md#break-continue-and-return)).

## requires

A function can say what its callers must give it, after its parameters:
`requires 0 <= i && i < from.Length`. The compiler proves it at each
call, tests it there, or refuses a call that can never keep it: see
[Checks and requires](checks.md).

## Recursion

A function may call itself, directly or through others. Each call takes
room on the stack, and the compiler doesn't bound how deep the calls go:
a function that calls itself needs a stack with room for its deepest
call. A loop needs none.

<!-- check: chips h7 pico s3 -->
```clanker
static long Fact(int n) {
    return n <= 1 ? 1 : n * Fact(n - 1);
}

void Main() {
    PrintLong(Fact(10));    // 3628800
    Print("\n");
}
```

## extern and Export

- `extern` declares a function or a static that another language
  defines: a function with `;` in place of its body, a static with no
  first value. The linker finds it by its name. See
  [Mixing with C](c.md).
- `[Export("name")]` gives a function or a static a name the linker
  knows, so that C can call or use it: "`bad name` isn't a name the
  linker takes: letters, digits, `_`, `.` and `$`, not starting with a
  digit".
- A function with no body that isn't `extern` is refused: "expected
  `{`, found `;`".

<!-- check: unlinked -->
```clanker
extern int CompassHeading();            // written in C
extern static uint compassReads;        // a C variable

[Export("clanker_heading")]
int Heading() {
    compassReads++;
    return CompassHeading() % 360;
}
```

## public and static

Every function and every variable of the program can be named from
anywhere in it, from any namespace, by its full name or through
`using` (see [Files and names](files-and-names.md)). Neither `public`
nor `static` changes that.

<!-- check: chips h7 pico s3 -->
```clanker
namespace Shapes {
    int Area(int w, int h) { return w * h; }
}

namespace Rooms {
    int Floor() { return Shapes.Area(3, 4); }   // no `public` needed
}

void Main() {
    PrintLong(Rooms.Floor());
    Print("\n");
}
```

- `public` in front of a function or a variable outside a struct makes
  it visible to the linker, by its full name (`Shapes.Area`), as
  `[Export("name")]` does by the name given. Without either, it is the
  program's own. Because code outside the program may then call a
  `public` function, it can't take or return a struct by value ("it
  can't take or return a struct by value yet: use `ref`"), and it tests
  its own `requires` itself as well. A constant has no storage, so it
  can't be `public` ("a constant has no storage to export").
- `public` in front of a struct's field or method is a different rule:
  see [Structs and methods](structs.md).
- `static` in front of a function or a variable outside a struct
  changes nothing: each of those lives for the whole program anyway.
  The library and the examples write it, as C# does. Inside a struct it
  is refused ("`static` inside a struct isn't supported yet").
