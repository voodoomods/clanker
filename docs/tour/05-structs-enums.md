---
title: "Tour: structs and enums"
description: Clanker structs with fields and methods, how they are copied, and enums as named numbers of their own type.
---

# Tour: structs and enums

Clanker has no classes. Its own types are structs, which hold fields
and methods, and enums, which name a set of numbers.

## Structs

A struct's fields are private unless marked `public`: only its own
methods can touch the others. A method works on the struct it is
called on, and can change it.

```clanker
struct Counter {
    int count;              // private: only Counter's methods see it
    public int limit;

    public void Tick() {
        if (count < limit) count++;
    }

    public int Value() {
        return count;
    }
}

static Counter presses;

void Main() {
    presses.limit = 3;
    for (int i = 0; i < 5; i++) presses.Tick();
    PrintInt(presses.Value());
    Print("\n");
}
```

```text
3
```

There is no `new` and no constructor. A struct is a value, like an
`int`: a static or a local holds one, all its fields start as zero, and
it needs no memory from anywhere else.

Being values, structs are copied by `=` and when passed to a parameter.
Pass one by `ref` to change the caller's, or by `in` to read it without
a copy.

```clanker
struct Counter {
    int count;
    public int limit;
    public void Tick() { if (count < limit) count++; }
    public int Value() { return count; }
}

void Main() {
    Counter a;
    a.limit = 10;
    a.Tick();
    Counter b = a;          // a copy
    b.Tick();
    PrintInt(a.Value() * 10 + b.Value());
    Print("\n");
}
```

```text
12
```

Using a private field from outside the struct is refused:

<!-- check: refuse "private to Counter" -->
```clanker
struct Counter {
    int count;
    public void Tick() { count++; }
}

void Main() {
    Counter c;
    c.Tick();
    PrintInt(c.count);
}
```

```text
error: `count` is private to Counter
```

## Enums

An enum's values count up from 0, or from a value you give. Its numbers
can sit in a smaller type, written after a colon. An enum is a type of
its own: it doesn't mix with whole numbers, and a cast gives its number.

```clanker
enum Mode : byte { Off, Slow, Fast = 5, Faster }

static Mode Next(Mode m) {
    switch (m) {
        case Mode.Off: return Mode.Slow;
        case Mode.Slow: return Mode.Fast;
        default: return Mode.Off;
    }
}

void Main() {
    Mode m = Next(Mode.Slow);
    PrintInt((int)m);
    PrintInt((int)Mode.Faster);
    Print("\n");
}
```

```text
56
```

Giving a number where an enum is wanted is refused:

<!-- check: refuse "name one of its values" -->
```clanker
enum Mode { Off, On }

void Main() {
    Mode m = 1;
}
```

```text
error: name one of its values, `Mode.NAME`, or cast it
```

The full rules are in [Structs and methods](../reference/structs.md)
and [Enums](../reference/enums.md).

Next: [Arrays](06-arrays.md).
