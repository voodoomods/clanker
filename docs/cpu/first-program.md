---
title: Your first program for a computer
description: "A clanker program for Linux and a Windows .exe from one source: how to build it, arguments, input and output, exit codes, and what a failed check looks like."
---

# Your first program for a computer

By the end of this page you have built two programs, each for Linux and
for Windows: one that greets whoever you name, and one that counts the
words in a file. No board is needed.

## 1. What you need

[Clanker, installed](../learn/install.md), on Windows or on Linux. No SDK
and no C compiler: the linker is inside. Either system makes programs for
both.

On Linux, ask which CPU clanker sees:

```text
$ clanker cpu here
Intel(R) Core(TM) 7 240H: --cpu raptorlake (Intel Raptor Lake: AVX2, FMA, AVX-VNNI, no AVX-512)
```

On Windows clanker can't read that yet, and says so. A build without
`--cpu` is for any PC since about 2009, and `clanker cpu list` has the
names `--cpu` takes.

## 2. Hello

A program begins at `void Main()`, as a firmware does. This one is
`examples/cpu/hello.clank`:

<!-- check: same examples/cpu/hello.clank -->
```clanker
static byte[64] name;

void Main() {
    if (Args() < 2) {
        Print("usage: hello NAME ...\n");
        Exit(2);
    }
    for (int i = 1; i < Args(); i++) {
        int n = Min(Arg(i, ref name), name.Length);     // a longer name is cut
        Print("Hello, ");
        Write(name, 0, n);
        Print("\n");
    }
}
```

`Args()` is how many words the command line has, the program's own name
first. `Arg(i, ref name)` copies one of them into an array and gives its
whole length, which may be more than fits. Build and run it:

```text
$ clanker cpu build examples/cpu/hello.clank -o hello
$ ./hello Ada Grace
Hello, Ada
Hello, Grace
```

For Windows, give `-o` a name that ends in `.exe`:

```text
$ clanker cpu build examples/cpu/hello.clank -o hello.exe
```

That file runs on a PC with Windows 10 or 11 and nothing installed.

`clanker cpu run examples/cpu/hello.clank -- Ada Grace` builds
and runs in one go, on Linux and in WSL. On Windows, build the `.exe` and
run it.

## 3. Input

`examples/cpu/count.clank` reads all of its input, 64 KB at a time, and
counts lines, words and bytes:

<!-- check: same examples/cpu/count.clank -->
```clanker
    int n = Read(ref piece, 0, piece.Length);
    while (n > 0) {
        for (int i = 0; i < n && i < piece.Length; i++) {
            if (piece[i] == '\n') lines++;
            bool blank = Blank(piece[i]);
            if (!blank && !inside) words++;
            inside = !blank;
        }
        bytes += n;
        n = Read(ref piece, 0, piece.Length);
    }
```

`Read` waits until there is something, and gives 0 at the end.

```text
$ clanker cpu build examples/cpu/count.clank -o count
$ printf 'one two\n  three\tfour\n\nfive' | ./count
3 5 26
```

What a program has for input, output and time:

| Function | What it does |
|---|---|
| `Print($"...")` | text and numbers to standard output |
| `Write(s, start, count)` | bytes of an array to standard output |
| `Read(ref data, at, most)` | up to `most` bytes of input; 0 at its end |
| `ReadByte()` | the next byte, or -1 at the end |
| `ReadLine(ref line)` | the next line's length, or -1 at the end |
| `Args()`, `Arg(i, ref into)` | the command line's words |
| `Exit(code)` | ends the program, with a code from 0 to 255 |
| `Micros()`, `Uptime()`, `Nanos()` | time since the start |
| `Sleep(us)`, `DelayMs(ms)` | waits |

`Print` collects what it is given and writes it in large pieces, or a line
at a time to a terminal. Text is UTF-8 on both systems: a Windows console
shows it right whatever its code page.

## 4. A check that fails

An index outside its array stops the program, as it stops a firmware.
This one adds up as many days as it is told, and has only seven:

<!-- check: computer -->
```clanker
static int[7] sold = { 3, 1, 4, 1, 5, 9, 2 };

void Main() {
    int days = ReadByte() - '0';        // a digit, 0 to 9
    int sum = 0;
    for (int i = 0; i < days; i++) sum += sold[i];
    Print($"{sum}\n");
}
```

Save it as `late.clank`. The compiler can say before it runs that one test
must stay in the program:

```text
$ clanker cpu checks late.clank
late.clank: 0 of 1 checks proven, 1 left in the code
  late.clank:6:47: an index that may be outside its array
1 check(s) left in the code
$ clanker cpu build late.clank -o late
$ echo 7 | ./late
25
$ echo 9 | ./late

stopped at late.clank line 6: an index is outside its array
```

The last line goes to standard error, and the exit code is 3, on Linux and
on Windows. Write `i < days && i < sold.Length` and the compiler proves
the index: no test is left, and nothing can stop the program.

## 5. With C

`--obj kernels.o` makes an object file that C links, with the functions
marked `[Export("name")]` in it; `--link other.o` links C's objects into a
clanker program. [Mixing with C](../reference/c.md) has the rules.
