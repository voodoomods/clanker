---
title: Structs and methods
description: Clanker's structs, their fields and methods, what public means, and how structs are copied.
---

# Structs and methods

<!-- check: chips h7 pico s3 -->
```clanker
struct Point {
    public int x, y;
    public int Sum() { return x + y; }
    public void Move(int dx) { x += dx; }
}

struct Box {
    public Point lo;
    public Point hi;
    public int[3] marks;
}

static Box crate;

void Main() {
    crate.hi.x = 5;
    crate.hi.Move(2);
    Point p = crate.hi;         // a copy
    p.x = 0;
    PrintLong(crate.hi.Sum());  // 7: the copy changed, not crate
    Print("\n");
}
```

```text
7
```

## Fields

- A field is declared as a variable is, without a first value: every
  field starts as zero ("a field can't have a starting value: every
  field starts as zero").
- A field may be a number, a `bool`, an enum, a `string`, another
  struct, or an array of any of them.
- A field or a method without `public` is private: only the struct's
  own methods use it. "`count` is private to Counter: only Counter's
  own methods can use it. Declare it `public` to open it".
- A struct can't hold itself, through a field or through another
  struct: "Node holds itself through its field `next`, so it would
  have no end".
- A struct has no `static` members: "`static` inside a struct isn't
  supported yet: declare it outside".

## Methods

A method is a function declared inside the struct. It is called on a
struct, `p.Move(2)`, and it reads and changes that struct's fields by
their names, or as `this.x`. What it changes is the struct it was called
on, not a copy. `this` outside a method is refused: "`this` is only for
a struct's methods".

<!-- check: chips h7 pico s3 -->
```clanker
struct Counter {
    int count;                  // private: only the methods use it
    public void Up() { count++; }
    public void Set(int count) { this.count = count; }
    public int Value() { return count; }
}

static Counter clicks;

void Main() {
    clicks.Set(5);
    clicks.Up();
    PrintLong(clicks.Value());  // 6
    Print("\n");
}
```

A struct has no constructor: a new one is all zeros, and a method such
as `Set` above gives it its values.

## Copies

A struct is a value, as a number is:

- `Point p = crate.hi;` copies it, and so does passing it to a
  parameter without `ref` or `in`, and returning it.
- `ref` and `in` pass the struct itself, not a copy
  ([Functions and parameters](functions.md#parameters)). A method can't
  be called on an `in` parameter: "`p` is an `in` parameter: it can be
  read, and the method `Move` could change it".

## Atomic methods

A method marked `atomic` runs with interrupts off, as an `atomic { }`
block does: see [Atomic](atomic.md). The library's `Channel` and
`Signal` are structs whose methods are `atomic`.

<!-- check: chips h7 pico s3 -->
```clanker
struct Tally {
    ulong total;
    public atomic void Add(uint n) { total += n; }
    public atomic ulong Read() { return total; }
}

static Tally tally;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) tally.Add(3);
}

void Main() {
    AlarmEvery(1000);
    Delay(5000);
    PrintLong((long)tally.Read());
    Print("\n");
}
```

## No operators

Operators are for numbers. `+` or `==` on two structs is refused:
"`+` is for numbers, and this is Point". Two structs are compared field
by field, in a method written for it.
