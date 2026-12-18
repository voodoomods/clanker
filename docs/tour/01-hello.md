---
title: "Tour: hello"
description: The smallest clanker program, how to build it for your computer or a chip, and what runs before Main.
---

# Tour: hello

The smallest clanker program prints one line on the console:

<!-- check: run h7 "hello from clanker" -->
```clanker
void Main() {
    Print("hello from clanker\n");
}
```

```text
hello from clanker
```

Put it in a file called `hello.clank`, and build it for what you have:

=== "Windows"

    ```text
    clanker cpu build hello.clank -o hello.exe
    ```

=== "Linux"

    ```text
    clanker cpu build hello.clank -o hello
    ```

=== "A microcontroller"

    ```text
    clanker build hello.clank --board pico-2-w --uf2 hello.uf2
    ```

    [Your board's page](../mcu/boards/index.md) says how to load it and
    where to read its console.

## Nothing underneath

On a computer the result is one file that needs nothing beside it: no
runtime and no C library.

On a microcontroller it is a firmware: everything that runs on the chip
from the moment it is powered. The startup code, the setup of the clock and
the console that `Print` writes to are all clanker, compiled with your
program as one. When `Main` returns, the program's tasks start; this one
has none, so it ends.

## The console

`Print` takes text. A text that begins `$"` can have values in braces:

<!-- check: run h7 "the answer is 42" -->
```clanker
void Main() {
    int answer = 42;
    bool sure = true;
    Print($"the answer is {answer}\n");
    Print($"{sure}, and in hexadecimal {answer:X4}\n");
}
```

```text
the answer is 42
true, and in hexadecimal 002A
```

The compiler turns each of those lines into plain calls, one for each
piece: `Print("the answer is ")`, `PrintInt(answer)`, `Print("\n")`.
Nothing reads a format while the program runs, so the line costs what
the calls cost. You can write the calls yourself too: `PrintInt`,
`PrintUInt`, `PrintLong`, `PrintULong`, `PrintBool`, `PrintChar` and
`PrintHex`.

Text has a type, `string`, and one character of it is a `char`.
[Text and strings](../reference/text.md) has all of it.

You have a program that prints. Next it needs some numbers.

Next: [Values](02-values.md).
