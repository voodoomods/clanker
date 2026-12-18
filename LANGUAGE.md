# The clanker language: what it is, and how it changes

## What defines the language

The [reference](docs/reference/index.md): its rules, each with an example
that the compiler checks, and the grammar. Behind it stand the compiler's
test cases, which say what each rule means and what the compiler refuses,
in which words. A rule with no case isn't part of the language yet.

What the compiler itself provides, with no declaration in any library:
the number types and `bool`; `Length` and `Address` of an array;
`File("path")`; `Bits`, `FloatFromBits`, `DoubleFromBits`; `LeadingZeros`;
`AddSat`, `SubSat` and the `Sat...` narrowings; `Min`, `Max`, `Abs`. A
program's own function of one of these names comes first. Everything
else a program calls is clanker source: the chip's library
([clanker/lib/chips](clanker/lib/chips)), the runtime ([clanker/lib/rt](clanker/lib/rt)),
the network ([clanker/lib/net](clanker/lib/net)).

## What a change keeps

1. **It comes with its test cases:** what it allows, and each thing it
   refuses, with the message.
2. **It costs nothing where it isn't used.** Firmwares are built before
   and after, and their code compared.
3. **It is as fast as what it replaces.** Slower means it isn't done.
4. **It is safe.** Whatever can go outside an array, divide by zero or
   break what a function asks for is either proven by the compiler or
   checked in the code. `clanker checks` counts what is left.
5. **It says what is wrong in words:** what the program has, what the
   language wants, and where.
6. **It is written down,** in the reference and in the
   [changelog](CHANGELOG.md).

## Versions

One number for the language and the compiler: `clanker --version`.

- **0.x, now.** The language can still change in ways that stop an old
  program from compiling. Each such change is listed under *Changed* in
  the changelog, with what to write instead. Nothing changes what a
  program that still compiles does.
- **1.0** is the promise that a program which compiles keeps compiling
  and keeps its meaning.

The chips' libraries are versioned with the compiler: a function's name
and what it asks for are part of the release it is in.

## Adding a board or a chip

A board is one file: [how to write it](docs/mcu/your-board.md). A chip
needs the compiler.
