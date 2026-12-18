<div align="center">

<img src="docs/assets/img/clanker-badge-360.webp" width="176" alt="Clanker's badge: a riveted robot's head over the words clanker lang">

# Clanker

**The language for silicon.**<br>
One language for MCUs, FPGAs, GPUs, and CPUs.

[**Download**](https://github.com/voodoomods/clanker/releases) · [Documentation](https://clankerlang.dev) · [The tour](docs/tour/index.md) · [Examples](examples/) · [Benchmarks](https://clankerlang.dev/benchmarks/) · [Changelog](CHANGELOG.md)

[![Examples](https://github.com/voodoomods/clanker/actions/workflows/examples.yml/badge.svg)](https://github.com/voodoomods/clanker/actions/workflows/examples.yml)
[![Release](https://img.shields.io/github/v/release/voodoomods/clanker?include_prereleases&label=release&color=687405)](https://github.com/voodoomods/clanker/releases)
[![Runs on Windows and Linux](https://img.shields.io/badge/runs%20on-Windows%20%7C%20Linux-687405)](docs/learn/install.md)
[![Library: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/library-Apache--2.0%20WITH%20LLVM--exception-687405)](LICENSE)

</div>

Clanker reads much like C#, and one compiler turns it into four things:

| For | You get | With |
|---|---|---|
| **A microcontroller** | the whole firmware | no SDK, no RTOS and no C library underneath |
| **An FPGA** | a circuit, down to the chip's own cells | no Verilog and no other synthesizer in between |
| **A graphics card** | a kernel | one source for AMD and NVIDIA; on NVIDIA a clanker program starts it |
| **A computer** | a program | one file for Linux or Windows, with windows, pictures and sound if it wants them |

Everywhere it checks array indexes, divisions and what a function asks of
its caller, proves most of those checks away, and stops with a message
where it could not. It is measured against what you would write instead
(C, Rust, Verilog, CUDA, HIP), and the losses are published beside the
wins.

> **This is an alpha.** The language and its library still change, and a
> program may need changes with a new version.
> [Known limitations](LIMITATIONS.md) says what is missing.

## Quick start

**1. Download** the package for your system from the
[releases page](https://github.com/voodoomods/clanker/releases): a `.zip`
for Windows, a `.tar.gz` for Linux, both for x86-64. It is one folder
with everything in it: no SDK, no WSL, nothing to install first.

**2. Unpack it** and add the folder to your `PATH`.

```text
$ clanker --version
clanker 0.1.0rc1
```

**3. Build a program** for the computer you are sitting at. Save this as
`hello.clank`:

```csharp
void Main() {
    Print("Hello from clanker.\n");
}
```

```text
$ clanker cpu build hello.clank -o hello
hello: 6,464 bytes, for x86-64-v2 (x86-64, linux)
$ ./hello
Hello from clanker.
```

**4. Then a board.** Each one has a page that goes from an empty file to
a blinking LED: [pick yours](docs/mcu/boards/index.md).

```text
$ clanker build blink.clank --board pico-2-w --uf2 blink.uf2
```

[Download and install](docs/learn/install.md) has the commands for each
system, how to check the download, and what else each kind of hardware
needs. [Your editor](docs/learn/editor.md) sets up VS Code: colouring,
snippets, and a build on Ctrl+Shift+B.

## One language, four places

### A firmware

```csharp
const int Led = 15;

void Main() {
    PinOut(Led);
    while (true) {
        PinToggle(Led);
        DelayMs(500);
    }
}
```

```text
clanker build blink.clank --board pico-2-w --uf2 blink.uf2
```

### A circuit

```csharp
public static bool led;
static uint count;

void Tick() {
    count++;
    if (count == Clock / 2) {
        count = 0;
        led = !led;
    }
}
```

```text
clanker fpga build blink.clank --board my-board.toml --load
```

### A kernel

```csharp
[Kernel]
void Saxpy(float a, in float[] x, ref float[] y)
    requires x.Length >= Items() && y.Length >= Items()
{
    y[Item()] += a * x[Item()];
}
```

```text
clanker gpu build saxpy.clank --gpu sm_75 -o saxpy.co
```

### A program

```csharp
void Main() {
    Print("Hello from one file, with nothing beside it.\n");
}
```

```text
clanker cpu build hello.clank -o hello.exe
```

## Supported hardware

### Microcontrollers

| Chip | Processor | Boards it was run on | Status |
|---|---|---|---|
| ESP32-S3 | Xtensa LX7, two cores | ESP32-S3-DevKitC-1, XIAO ESP32-S3 Sense | supported |
| RP2350 | Arm Cortex-M33, two cores | Raspberry Pi Pico 2 W | supported |
| STM32H743 | Arm Cortex-M7 | DevEBox STM32H743VIT6 | supported |
| ESP32 | Xtensa LX6, two cores | ESP32-WROVER, ESP32-WROOM-32 | supported |
| RP2040 | Arm Cortex-M0+, two cores | CANBed Dual | supported |
| nRF52840 | Arm Cortex-M4F | nice!nano | supported |
| ATmega32U4 | AVR, 8 bits | Arduino Leonardo | supported |
| ATmega328P | AVR, 8 bits | Arduino Uno | preview |
| ESP32-P4 | RISC-V, 32 bits | one board, no board file | preview |
| ESP8266 | Xtensa LX106 | one board, no board file | preview |
| CH32V003 | RISC-V, RV32EC | a software model only | experimental |

**Supported** means the language's tests and a test of every core device
(console, pins and their interrupt, time, tasks, UART, I2C, SPI, PWM,
ADC, settings) pass on a board, and the chip was measured against C.
[Known limitations](LIMITATIONS.md) says what each chip's tests did and
did not show.

### FPGAs

| Family | Chip it was run in | Placed and routed by | Status |
|---|---|---|---|
| Cyclone IV E | EP4CE6E22 | Quartus Prime Lite | supported |
| Lattice iCE40 | none yet | nextpnr | preview |

**Supported** here means that every example circuit has run in the chip
and given the same outputs at every clock as a second copy made by
another synthesizer, and that its size and clock rate were measured
against Verilog's. No program has driven a board's own pins yet, and a
board's file is yours to write:
[Clanker for FPGAs](docs/fpga/index.md).

### Graphics cards

| Card | Through | Status |
|---|---|---|
| AMD BC-250 (gfx1013) | ROCm's runtime, Linux | preview |
| NVIDIA GTX 1650 SUPER (sm_75) | the driver, Linux | preview |
| NVIDIA RTX 5060 Laptop (sm_120) | the driver, Linux or Windows | preview |

### Computers

| Processor | System | Status |
|---|---|---|
| x86-64: AMD Zen 2, Intel Core i7-3770, Intel Core 7 240H | Linux, Windows | preview |
| 64-bit Arm: Raspberry Pi 5 | Linux | preview |

## Documentation

The whole of it is at **<https://clankerlang.dev>**, and in
[`docs/`](docs/) here.

| If you want to | Start at |
|---|---|
| Install the compiler | [Download and install](docs/learn/install.md) |
| Learn the language, with no board | [The tour](docs/tour/index.md): one short program at a time |
| Blink your board | [Your first program](docs/mcu/boards/index.md), a page for each board; then [reading what it prints](docs/mcu/console.md) |
| Run a firmware with no board | [In an emulator](docs/mcu/no-board.md) |
| Make a circuit | [Your first circuit](docs/fpga/first-circuit.md) |
| Run a kernel on your graphics card | [Your first kernel](docs/gpu/first-kernel.md) |
| Write a program for your computer | [Your first program](docs/cpu/first-program.md) |
| See what changes from the language you know | [Coming from C, Rust, C#, Arduino or Verilog](docs/coming-from/index.md) |
| Look something up | [The reference](docs/reference/index.md) |

## What is in this repository

| Folder | What it holds |
|---|---|
| [`clanker/lib/`](clanker/lib/) | The library, written in clanker: a folder a chip under `chips/`, a file a board. It is what is built into your program |
| [`docs/`](docs/) | The documentation, as published at clankerlang.dev |
| [`examples/`](examples/) | Whole programs: firmwares by board in `mcu/`, circuits in `fpga/`, kernels in `gpu/`, programs in `cpu/` |
| [`editors/`](editors/) | Syntax colouring and snippets for VS Code |

The compiler's source is not here: clanker's compiler is a program you
install, and its source is private. What ends up in your program is here
to be read.

The compiler is itself a clanker program. It was first written in Python
and then written again in clanker; the one you install has no Python in
it, and builds itself to the same bytes.

## How it is checked

Every change to the compiler is run against its cases, and a release
against an acceptance run, whose tiers go from a computer to the
emulators to every supported board. The compiler written in clanker and
the Python one it took over from are given every build command of the
tests, and what they write is compared byte for byte. Every change to this repository
builds every example here with the released compiler
([the workflow](.github/workflows/examples.yml)).

The [benchmark pages](https://clankerlang.dev/benchmarks/) compare
clanker with C, Rust and the usual libraries: speed, firmware size,
memory, drivers, tasks, networking, cryptography and TLS; and its
circuits with Verilog's, through Quartus and yosys; its kernels with
CUDA's and HIP's; and its programs with clang's and gcc's. Every figure
names the run it came from.

## Versions and changes

[The changelog](CHANGELOG.md) lists each release.
[How the language changes](LANGUAGE.md) says what defines the language
and what a change to it must keep.

## Contributing and security

[CONTRIBUTING.md](CONTRIBUTING.md) says how to report a fault and how a
change is tested. [SECURITY.md](SECURITY.md) says how to report a
vulnerability.

## Licence

The library, the examples and the documentation in this repository are
under the Apache License 2.0 with the LLVM exception: a program you build
with clanker carries no notice and no condition from clanker itself. See
[LICENSE](LICENSE), [NOTICE](NOTICE) and
[THIRD-PARTY.md](THIRD-PARTY.md), which lists everything here that came
from elsewhere, with its licence.

The compiler is free to use, at work and in products you sell too, and
what you build is yours. [COMPILER-TERMS.txt](COMPILER-TERMS.txt) has its
terms; they come with it too, as `LICENSE.txt` in its folder.

## Credits

Clanker was created by Nicolas Houghtaling of VoodooMods, who leads its
design. Most of the compiler, the library and these pages were written by Claude, an AI model made by
Anthropic, working to that design. Clanker is not a product of
Anthropic.

Product and company names are trademarks of their owners; naming a chip
or a board here says clanker runs on it, and no more.
