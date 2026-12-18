---
title: A tour of clanker
description: A short walk through the clanker language by example, for programmers who know C, C#, Rust or Arduino. No board needed.
---

# A tour of clanker

This tour shows the language one small program at a time. It is for you if
you write C, C#, Rust or Arduino sketches. Clanker looks like C#, but it
has no classes, no `new`, no heap and no exceptions. The tour says what it
has instead.

It takes about fifteen minutes to read, and you need nothing installed to
read it. Every program here runs on the computer you are sitting at and on
a microcontroller, from the same file. So you can do the whole tour without
a board.

Every block of clanker code on these pages is compiled by the project's
docs check, for a computer and for each chip it names, so what you read
here is what the compiler takes today.

## The steps

1. [Hello](01-hello.md): the smallest program, and what is under it.
2. [Values](02-values.md): whole numbers, floats, `bool`, constants
   and casts.
3. [Control](03-control.md): `if`, the loops, and `switch`.
4. [Functions](04-functions.md): parameters, `ref` and `out`,
   namespaces.
5. [Structs and enums](05-structs-enums.md): your own types.
6. [Arrays](06-arrays.md): arrays, spans, and an index outside its
   array.
7. [Checks](07-checks.md): `requires`, and the checks the compiler
   proves.
8. [Where next](08-next.md): the part that is your hardware's own.

Next: [Hello](01-hello.md).
