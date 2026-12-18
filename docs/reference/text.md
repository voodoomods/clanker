---
title: Text and strings
description: Clanker's string and char types, text with values in it ($"..."), the Text library for comparing, searching, parsing and building text, and what none of it costs.
---

# Text and strings

Clanker has three things for text, and none of them needs a heap:

- **`string`**: a text that never changes. It can be kept, passed,
  returned and put in a table.
- **`$"..."`**: a text with values in it, written out piece by piece.
- **The `Text` library**: compare, search, split, parse numbers, and
  build a text in an array of your own.

<!-- check: chips h7 pico s3; run h7 "motor 2 is on, 1250 rpm" -->
```clanker
static string[3] names = { "pump", "fan", "motor" };

static string OnOff(bool on) {
    return on ? "on" : "off";
}

void Main() {
    int which = 2;
    int rpm = 1250;
    Print($"{names[which]} {which} is {OnOff(rpm > 0)}, {rpm} rpm\n");
}
```

```text
motor 2 is on, 1250 rpm
```

## `string`

A `string` is two words: where the text is, and how long it is. The
bytes themselves are a constant of the program, in flash on a chip
whose code runs there.

<!-- check: chips h7 pico s3; body -->
```clanker
string s = "hello";         // or: var s = "hello";
int n = s.Length;           // 5
char first = s[0];          // 'h'; an index outside the text stops the program
if (s == "hello") Print("the same text\n");
Print(s);                   // a string goes wherever a text is read
```

- **Where a string comes from:** a text in quotes, a `const string`,
  or another string. Nothing else. So a string never refers to memory
  that changes or goes away, and there is nothing to free.
- **Where a string can go:** a local, a `static`, a struct's field, an
  array (`string[7]`), a parameter, a function's result, an `out`
  parameter.
- **`==` and `!=`** compare the texts, byte for byte.
- **A string with no value yet** is the empty text: its `Length` is 0.
- **An `in byte[]` parameter takes a string**, and an array of bytes,
  and a text in quotes. A function that only reads text should take
  `in byte[]`: then it works for all three.

What a string can't do, each refused by the compiler with what to
write instead:

- **Change.** `s[0] = 'H'` is refused. A text that changes is an array
  of bytes: see [Building a text](#building-a-text).
- **Be joined with `+`.** The new text would need a heap to go in.
  Print the pieces, `Print($"{a}{b}")`, or build them in an array.
- **Be made from an array.** An array can change, and a string never
  does.
- **Cross into C.** A function C sees takes its text as `in byte[]`,
  which C sees as an address and a length.

## `char`

`char` is another name for `byte`: one character of a text is one
byte. A character in single quotes is its number, so `'A'` is 65 and
`c - '0'` is a digit's value. Text is bytes, in whatever encoding the
file has (UTF-8 passes through; one `char` is then one byte of it, not
one letter).

## Text with values in it

A text that begins `$"` can have values in braces. It is given to a
function as its last argument:

<!-- check: chips h7 pico s3; run h7 "x is 42, mask 0x00FF, ok true" -->
```clanker
void Main() {
    int x = 42;
    uint mask = 0xFF;
    bool ok = true;
    Print($"x is {x}, mask 0x{mask:X4}, ok {ok}\n");
}
```

```text
x is 42, mask 0x00FF, ok true
```

The compiler turns that one line into the calls you would have
written by hand:

```clanker
void Main() {
    int x = 42;
    uint mask = 0xFF;
    bool ok = true;
    Print("x is ");
    PrintInt(x);
    Print(", mask 0x");
    PrintHex(mask, 4);
    Print(", ok ");
    PrintBool(ok);
    Print("\n");
}
```

Nothing reads a format while the program runs, and no formatter is
linked in: a firmware built from the first version is the same as one
built from the second, byte for byte. (Measured at `-Os` on the
ESP32-S3, the STM32H7, the CH32V003 and the ATmega328P.)

What can go in the braces:

| Written | Printed | The function called |
|---|---|---|
| `{x}`, a whole number | `42`, `-7` | `PrintInt`, `PrintUInt`, `PrintLong`, `PrintULong`, by the value's type |
| `{s}`, a string, a text in quotes or an array of bytes | the text | `Print` |
| `{b}`, a `bool` | `true` or `false` | `PrintBool` |
| `{c:c}` | the character with that number | `PrintChar` |
| `{x:X}`, `{x:X4}` | hexadecimal: all of the type's digits, or that many | `PrintHex` |
| `{x,6}` | at least 6 wide, spaces on the left | `PrintWide` |
| `{x:D4}` | at least 4 digits, zeros on the left | `PrintWide` |
| `{{` and `}}` | a brace | |

The value can be any expression: `{count * 2}`, `{Name(state)}`,
`{(on ? "on" : "off")}`.

**Any family of functions takes such a text**, not only `Print`. The
function for a value is the one named for its type beside the function
the text is given to: `Log($"...")` calls `Log`, `LogInt`, `LogBool`
and so on, and the compiler says which one is missing if one is.
Arguments before the text are given to every call:
`Text.Add(ref line, ref n, $"t={t}")`.

Not there:

- **A `$"..."` text as a value.** It can't be kept in a variable or
  returned: it is calls, not a text. To keep one, build it in an array.
- **Floats.** `{f}` is refused. Work out a whole number and print it;
  `PrintFixed` puts in a decimal point.
- **Lowercase hexadecimal**, and an enum's name: an enum is cast to its
  number, `{(int)mode}`, or given a function that returns its name as a
  `string`.

## The `Text` library

Every function reads its text through `in byte[]`, so each takes a
string, a text in quotes or an array of bytes. They are in every chip's
library, and a firmware carries only the ones it calls.

<!-- check: chips h7 pico s3; run h7 "led 1 at 250" -->
```clanker
void Main() {
    string line = "set led=1 rate=250";
    if (!Text.StartsWith(line, "set ")) return;

    int led = 0;
    int rate = 0;
    int at = 4;
    while (Text.Next(line, line.Length, ' ', ref at, out var start, out var count)) {
        int eq = Text.IndexOfAt(line, start, count, '=');
        if (eq < 0) continue;
        int v = 0;
        if (!Text.TryParseIntAt(line, eq + 1, start + count - eq - 1, out v)) continue;
        if (Text.SameAt(line, start, eq - start, "led")) led = v;
        if (Text.SameAt(line, start, eq - start, "rate")) rate = v;
    }
    Print($"led {led} at {rate}\n");
}
```

| To | Functions |
|---|---|
| compare | `Same`, `SameNoCase`, `Compare` (which comes first), `StartsWith`, `EndsWith` |
| search | `IndexOf`, `LastIndexOf` (a character), `Find`, `Contains` (a text) |
| take apart | `Next` (the parts between a separator), `Trim` |
| read a number | `TryParseInt`, `TryParseUInt`, `TryParseHex`: false if the text is not a number or does not fit |
| look at a character | `IsDigit`, `IsLetter`, `IsUpper`, `IsLower`, `IsSpace`, `ToUpper`, `ToLower` |
| build | `Add` and its family: see below |

Most have a second form ending in `At`, which works on a part of a
text: `SameAt(line, start, count, "led")`. A part is said with where it
starts and how long it is, so taking a text apart copies nothing.

## Building a text

A text that is put together while the program runs goes in an array
the program owns, with a count of how much of it is used:

<!-- check: chips h7 pico s3; run h7 "T=21 H=40% id=00BEEF" -->
```clanker
static byte[32] line;

void Main() {
    int temp = 21;
    int humid = 40;
    uint id = 0xBEEF;

    int n = 0;
    Text.Add(ref line, ref n, $"T={temp} H={humid}% id={id:X6}\n");
    if (n < 0) return;          // it did not fit
    Write(line, 0, n);          // or hand line and n to a socket, a file, a queue
}
```

- **It can't run past the array.** When a piece does not fit, nothing
  of it is put in, and `n` becomes -1 and stays -1. One test after the
  last `Add` covers all of them.
- **The size is yours to pick,** and it is in the type: `byte[32]`
  holds 32 bytes, in the firmware's RAM figure from the day it is
  built.
- `Add`'s family is the same as `Print`'s: `AddInt`, `AddUInt`,
  `AddLong`, `AddULong`, `AddBool`, `AddChar`, `AddHex`, `AddWide`.

## Why there is no growing string

A C# `string` that is joined, sliced and formatted makes a new object
on the heap each time. Clanker has no heap, on purpose: a firmware's
memory is known when it is built, and nothing can run out of it after
a week of running. So the two jobs of a C# string are two things here:

| The job | In clanker |
|---|---|
| a text that is known when the program is written: a name, a message, a table of commands | `string` |
| a text that is put together while it runs: a line to send, a reply | an array of bytes and a count, filled with `Text.Add` |

Both go to the same functions, because those take `in byte[]`.
