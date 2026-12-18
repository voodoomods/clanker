# Contributing to clanker

## Reporting a fault

Open an issue with:

- the program, as small as still shows the fault;
- the command you built it with, and what `clanker --version` and
  `clanker toolchain` print;
- the chip and the board, and whether it ran on the board or in an
  emulator;
- what you expected and what happened: the compiler's message, or what
  the console printed.

A fault in what a compiled program does on a chip is the most valuable
kind of report. Say which optimisation level (`-O 2` or `-O s`) shows
it, and whether the other does.

## Asking for something

[Known limitations](LIMITATIONS.md) lists what is not there. If what you
need is on it, an issue saying what you would use it for helps decide
the order. Changes to the language itself follow
[LANGUAGE.md](LANGUAGE.md).

## Making a change

The compiler's source is private, so a change to the compiler starts as an
issue. The library, the examples and the documentation are open:

1. Fork the repository and [install the compiler](docs/learn/install.md).
2. Make the change. A driver comes with a program that runs on the chip and
   checks itself.
3. Open a pull request that says what changed, why, and what you ran. If
   you ran it on a board, say which board.

A pull request builds every example in the repository with the released
compiler and your library. The same check on your computer, from the
repository's folder:

```text
bash .github/scripts/build-examples.sh clanker build/examples
```

## What a change must keep

- **A program that compiled still means the same.** A change that makes
  an old program stop compiling is listed under *Changed* in the
  changelog, with what to write instead.
- **No cost for what a program does not use.** A library addition must
  leave the firmware of a program that does not call it byte for byte
  the same.
- **Measured, not claimed.** A change made for speed or size comes with
  the numbers, before and after, on the chip it is for.
- **A new board** for a chip that is there is one file
  ([how](clanker/lib/chips/README.md)). A new chip needs the compiler too:
  open an issue.

## Style

- Clanker source reads like the library's: names in full words, a
  comment where the reason is not in the code.
- Documentation follows
  [docs/contributing/style.md](docs/contributing/style.md).
