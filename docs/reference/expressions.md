---
title: Expressions
description: Clanker's operators and how tightly they bind, calls, casts, and the conditional expression.
---

# Expressions

## Operators, loosest first

As in C#:

| Binds | Operators |
|---|---|
| loosest | `c ? a : b` |
| | `\|\|` |
| | `&&` |
| | `\|` |
| | `^` |
| | `&` |
| | `==` `!=` |
| | `<` `>` `<=` `>=` |
| | `<<` `>>` |
| | `+` `-` |
| tightest binary | `*` `/` `%` |
| unary | `-` `!` `~` `+`, casts `(T)x` |
| postfix | calls `f(x)`, `.member`, `[index]` |

<!-- check: body -->
```clanker
uint flags = 0b1010;
flags |= 1u << 4;
int a = 7;
int b = a > 5 ? a * 2 : 0;
float f = (float)b / 4;
PrintLong(b);
Print("\n");
```

Operands are worked out left to right, each once.

## What each operator does

| Operators | On | Gives |
|---|---|---|
| `+` `-` `*` | whole numbers, floats | a number of the same type; whole numbers [wrap](../glossary.md#wrap) |
| `/` | whole numbers | the quotient, its fraction dropped (`-7 / 2` is -3) |
| `%` | whole numbers | the remainder, with the sign of the left side (`-7 % 2` is -1) |
| `/` `%` | floats | as IEEE 754; `%` is the remainder of a division whose quotient is whole |
| `&` `\|` `^` `~` | whole numbers | bit by bit |
| `<<` `>>` | whole numbers | `>>` on a signed number brings in copies of the sign bit; on an unsigned one, zeros |
| `==` `!=` `<` `>` `<=` `>=` | numbers | a `bool` |
| `==` `!=` | `bool`, an enum's values, strings | a `bool` |
| `&&` `\|\|` | `bool` | a `bool`; the right side is worked out only when the left one doesn't decide |
| `!` | `bool` | the other value |

- **Two sides of one type.** Both sides of an operator have one type
  after the conversions that keep every value: `int * long` is a
  `long`. Arithmetic on `byte`, `sbyte`, `short` and `ushort` is done
  in `int`. A literal takes the type of the other side, and must fit it:
  `i * 3000000000` with an `int` `i` is refused with "3000000000 doesn't
  fit in int"; write `i * 3000000000L`.
- **Signed and unsigned don't mix** without a cast: "`+` on int and
  uint: these don't mix without a cast, because one of them could lose
  values". See [Types and values](types.md#mixing-and-narrowing).
- **Shifts.** A shift by a constant must be less than the width: "a
  shift of int by 40: the count must be 0 to 31". A shift by a variable
  uses the count's low bits, as C# does: an `int` shifted by 33 is
  shifted by 1.
- **Division by zero.** A whole-number division or remainder by zero
  [stops](../glossary.md#stop) the program, unless the compiler proves
  the divisor isn't zero; then there is no test. A constant divided by
  the constant 0 is refused: "division by zero". The least `int`
  divided by -1 is itself, and its remainder is 0.
- **Comparisons don't chain.** `1 < a < 3` compares a `bool` with a
  number, and is refused: "`<` is for numbers, and this is bool".
  `a & 3 == 3` is `a & (3 == 3)`, as in C#: write `(a & 3) == 3`.

## The conditional

`c ? a : b` works out `c`, then only one of `a` and `b`. Both sides have
one type, as for an operator.

<!-- check: body -->
```clanker
int a = 7;
int sign = a > 0 ? 1 : a < 0 ? -1 : 0;
PrintLong(sign);
Print("\n");
```

## Calls and casts

- A call gives its arguments in order: a function's arguments go by
  their order, not by name. A name before a `:` in a call is only for
  a register's named bits, in `Update(...)` and `Write(...)`
  ([Registers and devices](registers.md)); anywhere else it is refused:
  "`v:` names bits of a register, in its `Update(...)` or `Write(...)`:
  a function's arguments go by their order".
- A call to a function that returns nothing is a statement, not a
  value: "this call returns nothing, so it has no value to use".
- `(T)x` converts `x` to `T`: whole numbers keep their low bits, a float
  into a whole number drops its fraction. What needs a cast is on
  [Types and values](types.md).

## Assignment

`=` `+=` `-=` `*=` `/=` `%=` `&=` `|=` `^=` `<<=` `>>=`, `x++` and `x--`
are statements, not expressions: an assignment has no value, and can't
stand inside another expression.

<!-- check: body -->
```clanker
int[4] a;
int k = 1;
a[k] = 5;
k++;            // a statement of its own
a[k] = 6;
k += 2;
PrintLong(a[1] + a[2] + k);
Print("\n");
```

| Error | When |
|---|---|
| "this expression does nothing: expected an assignment or a call" | a statement that is only a value |
| "`++` is a statement of its own, with no value: write it on its own line, `x++;`, before or after the one that uses x" | `x++` or `++x` inside an expression, `int j = k++;` |
| "an assignment is a statement of its own, with no value: write it on its own line, `x = ...;`, then use x" | `x = y = 2;` |

## Constant expressions

An expression of literals, constants and operators is a constant: the
compiler works it out exactly, and the result must fit its type.
Constants size arrays, are a switch's `case`s, and let the compiler
prove an index or a call; see
[Types and values](types.md#constants-and-statics).
