---
title: "Files, and the system's libraries"
description: "Reading, writing and listing files from a clanker program on Windows and Linux, and calling a library the system has."
---

# Files, and the system's libraries

## Files

`using Files;` gives a program on a computer its files, the same source on
Windows and on Linux:

<!-- check: computer -->
```clanker
using Files;

static byte[65536] part;

void Main() {
    long f = Files.Open("notes.txt");
    if (f < 0) {
        Print("no such file\n");
        Exit(1);
    }
    long at = 0;
    while (true) {
        int n = Files.Get(f, at, ref part, 0, part.Length);
        if (n <= 0) break;                      // 0 is the end, -1 an error
        Write(part, 0, n);
        at += (long)n;
    }
    Files.Close(f);
}
```

An open file is a number, and -1 is none. Reading says where in the file it
starts, so a file of any size is read in parts, in any order, into an array
of the program's own. Names are UTF-8 on both systems, up to 4,000 bytes.

| | |
|---|---|
| `long Open(in byte[] path)` | opens a file to read; -1 when it isn't there or may not be read |
| `long OpenPart(in byte[] path, int at, int n)` | the same, the name being `n` bytes of an array |
| `long Create(in byte[] path)` | makes an empty file to write, **whatever was there**; -1 when it can't |
| `long CreatePart(in byte[] path, int at, int n)` | the same, the name being part of an array |
| `long Size(long file)` | its bytes |
| `int Get(long file, long from, ref byte[] into, int at, int count)` | reads up to `count` bytes from the file's byte `from` on: how many came, or -1 |
| `bool Put(long file, in byte[] from, int at, int count)` | writes at the file's end; `false` when not everything went |
| `void Close(long file)` | done with it |
| `bool List(in byte[] folder, int at, int n)` | begins a folder's list |
| `int Next(ref byte[] name, out bool isFolder)` | the next name in it, and how long it is; 0 at the end |
| `int Home(ref byte[] path)` | the user's own folder |
| `int Ask(in byte[] title, in byte[] kind, in byte[] ending, ref byte[] path)` | the system's window for choosing a file, where there is one: the length of what was chosen, or 0 |

[`folder`](https://clankerlang.dev/examples/cpu/) lists a folder with each file's size and lines.

There is no deleting, no renaming, no making of folders, and no writing into
the middle of a file.

## The system's libraries

`using Native;` calls a function of a library the system has, a `.dll` or an
`.so`, by its name. Nothing has to be there when the program is built:

<!-- check: computer -->
```clanker
using Native;

void Main() {
    long library = LibOpen("user32.dll\0");
    long width = library == 0 ? 0L : LibFind(library, "GetSystemMetrics\0");
    if (width == 0L) {
        Print("not on this system\n");
        Exit(1);
    }
    Print($"{(int)LibCall(width, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)} pixels wide\n");
}
```

`LibCall` passes up to twelve whole numbers, and addresses are whole numbers
here: `PlaceOf` gives an array's. A function that takes or returns floats
can't be called this way.

!!! warning "Nothing is checked on the other side"

    What the library does with an address is out of the compiler's sight. A
    wrong one ends the program or damages its data, as in C. Keep such calls
    in one small file that checks what it is given first, as clanker's own
    [Gpu library](../gpu/from-a-program.md) does.

On Windows a library is looked for in the system's folder only, never
beside the program. On Linux a program that uses `Native` needs the
system's C library, because that is what loads others there; all other
programs still need nothing.
