---
title: Download and install
description: "Where to download the clanker compiler for Windows or Linux, how to unpack it and build a first program, what else each kind of hardware needs, and what to do when something is missing."
---

# Download and install

The compiler is one folder, for Windows or for Linux on x86-64. Everything
it needs is inside: there is nothing to install first, no SDK and no WSL.
Five minutes from here you have built and run a program.

!!! note "This is an alpha"

    The language and its library still change, and a program may need
    changes with a new version. [Known limitations](https://clankerlang.dev/resources/limitations/)
    says what is missing.

## 1. Download it

| Your system | The package | It needs |
|---|---|---|
| Windows, x86-64 | [`clanker-0.1.0rc1-windows-x64.zip`](https://github.com/voodoomods/clanker/releases/download/v0.1.0rc1/clanker-0.1.0rc1-windows-x64.zip) | Windows 10 or later |
| Linux, x86-64 | [`clanker-0.1.0rc1-linux-x64.tar.gz`](https://github.com/voodoomods/clanker/releases/download/v0.1.0rc1/clanker-0.1.0rc1-linux-x64.tar.gz) | glibc 2.38 or later (Ubuntu 24.04, Fedora 39, Debian 13) |

Every version, with what changed in it, is on the
[releases page](https://github.com/voodoomods/clanker/releases). Beside
each package is a file ending in `.sha256` with the checksum it should
have. There is no package for macOS.

The compiler is free to use, at work and in products you sell too, and what
you build is yours. `LICENSE.txt` in the folder has
[the terms](https://github.com/voodoomods/clanker/blob/main/COMPILER-TERMS.txt).

## 2. Unpack it and put it on your PATH

The package is one folder. Unpack it where you keep programs, and add
that folder to your `PATH` so that `clanker` is a command in every
terminal.

=== "Windows"

    In PowerShell, in the folder the download is in:

    ```powershell
    Expand-Archive clanker-0.1.0rc1-windows-x64.zip -DestinationPath $HOME
    $path = [Environment]::GetEnvironmentVariable("Path", "User")
    [Environment]::SetEnvironmentVariable("Path", "$path;$HOME\clanker-0.1.0rc1-windows-x64", "User")
    ```

    Open a new terminal, and ask it which version it is:

    ```text
    > clanker --version
    clanker 0.1.0rc1
    ```

    To check the download first, with the `.sha256` file beside it (it
    prints `True`):

    ```powershell
    (Get-FileHash clanker-0.1.0rc1-windows-x64.zip).Hash -eq (Get-Content clanker-0.1.0rc1-windows-x64.zip.sha256).Split()[0]
    ```

    The program isn't signed. SmartScreen may ask before it runs the first
    time, and Smart App Control, where it is on, may refuse it.

=== "Linux"

    In the folder the download is in:

    ```sh
    tar -xzf clanker-0.1.0rc1-linux-x64.tar.gz -C ~
    echo 'export PATH="$HOME/clanker-0.1.0rc1-linux-x64:$PATH"' >> ~/.bashrc
    ```

    Open a new terminal, and ask it which version it is:

    ```text
    $ clanker --version
    clanker 0.1.0rc1
    ```

    To check the download first, with the `.sha256` file beside it:

    ```text
    $ sha256sum --check clanker-0.1.0rc1-linux-x64.tar.gz.sha256
    clanker-0.1.0rc1-linux-x64.tar.gz: OK
    ```

A newer version is another folder: unpack it, and change the folder's
name in your `PATH`. To remove clanker, delete the folder. It keeps
nothing anywhere else.

## 3. Build a first program

This one is for the computer you are sitting at, so it needs no board
and nothing else installed. Save it as `hello.clank`:

<!-- check: computer -->
```clanker
void Main() {
    Print("Hello from clanker.\n");
}
```

=== "Windows"

    ```text
    > clanker cpu build hello.clank -o hello.exe
    hello.exe: 11,264 bytes, for x86-64-v2 (x86-64, windows)
    > .\hello.exe
    Hello from clanker.
    ```

=== "Linux"

    ```text
    $ clanker cpu build hello.clank -o hello
    hello: 6,464 bytes, for x86-64-v2 (x86-64, linux)
    $ ./hello
    Hello from clanker.
    ```

`hello` is one file with nothing beside it: it runs on a computer that
has never heard of clanker.

## 4. What your hardware needs

| You build for | What else you need |
|---|---|
| **A microcontroller:** STM32H7, RP2350, RP2040, nRF52840, CH32V003 | the tool that loads your board; its page names it |
| **A microcontroller:** ESP32-S3, ESP32, ESP8266 | esptool, and Espressif's linker (`xtensa-esp32s3-elf-ld` or the chip's own). `espup`, ESP-IDF and PlatformIO each bring it; set `CLANKER_XTENSA_LD` to its path if clanker doesn't find it |
| **A microcontroller:** Arduino Uno, Leonardo | avrdude and avr-gcc |
| **An FPGA:** Cyclone IV E | Quartus Prime Lite, free from the chip's maker |
| **A graphics card** | its driver: NVIDIA's, or ROCm's runtime for AMD. [Your first kernel](../gpu/first-kernel.md#1-what-you-need) has the rest |
| **A computer** | nothing |

`clanker toolchain` prints what it found. A line that says `not found`
is a tool that the hardware in the table above needs.

## 5. Where to go next

<div class="ck-cards" markdown>

<a class="ck-card" href="../../mcu/boards/">
<span class="ck-card__title">Blink a board</span>
<span class="ck-card__text">Pick your microcontroller board: a page each, from an empty file to a blinking LED.</span>
</a>

<a class="ck-card" href="../../fpga/first-circuit/">
<span class="ck-card__title">Make a circuit</span>
<span class="ck-card__text">Blink again, as logic in an FPGA.</span>
</a>

<a class="ck-card" href="../../gpu/first-kernel/">
<span class="ck-card__title">Run a kernel</span>
<span class="ck-card__text">A function that your graphics card runs thousands of times at once.</span>
</a>

<a class="ck-card" href="../../cpu/first-program/">
<span class="ck-card__title">Write a program</span>
<span class="ck-card__text">For the computer you are sitting at. No board needed.</span>
</a>

</div>

Any of them is easier with [your editor set up](editor.md).

## When something is wrong

- **`no linker for Xtensa found`**: set `CLANKER_XTENSA_LD` to the path
  of Espressif's `xtensa-esp32s3-elf-ld` (for the ESP32:
  `xtensa-esp32-elf-ld`).
- **An Arduino build that names `avr-ld`**: avr-gcc isn't installed, or
  isn't on your `PATH`.
- **`this program is larger than the compiler takes`**: one of the
  compiler's tables is full, and the message says which: too many of
  something, or one thing inside another more than 10,000 deep. Split the
  file, or the expression.
- **`clanker: a fault in clanker itself`**: the compiler made a mistake
  of its own, and your program may be right. Please
  [report it](../resources/faq.md#how-do-i-report-a-bug-or-contribute)
  with the command and the files.

The compiler's exit code says which of these it was: 0 when it did what
was asked, 1 when it refused and said why (`error:`), 2 for a command
line it has none of, 3 for a fault of its own.

[Known limitations](https://clankerlang.dev/resources/limitations/) lists what is known not to
work.
