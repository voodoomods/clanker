# Clanker

**The language for silicon.** One language for MCUs, FPGAs, GPUs, and CPUs.

Clanker reads much like C#, and one compiler turns it into four things:

- **For a microcontroller,** the whole firmware: there is no SDK, no RTOS
  and no C library underneath.
- **For an FPGA,** a circuit, down to the chip's own cells: there is no
  Verilog and no other synthesizer in between.
- **For a graphics card,** a kernel: one source for AMD and NVIDIA. On
  NVIDIA a clanker program starts it.
- **For a computer,** a program: one file for Linux or Windows, with
  windows, pictures and sound if it wants them.

Everywhere it checks array indexes, divisions and what a function asks of
its caller, proves most of those checks away, and stops with a message
where it could not. It is measured against what you would write instead
(C, Rust, Verilog, CUDA, HIP), and the losses are published beside the
wins.

### A firmware

```clanker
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

```clanker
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

```clanker
[Kernel]
void Saxpy(float a, in float[] x, ref float[] y)
    requires x.Length >= Items() && y.Length >= Items()
{
    y[Item()] += a * x[Item()];
}
```

### A program

```clanker
void Main() {
    Print("Hello from one file, with nothing beside it.\n");
}
```

```text
clanker cpu build hello.clank -o hello.exe
```

Documentation, tutorials and every benchmark: **<https://clankerlang.dev>**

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

## Getting started

1. [Install the compiler](docs/learn/install.md).
2. [Write, build and load a first program](docs/mcu/boards/index.md)
   on your board. Each board has its own page.
3. [Read what it prints](docs/mcu/console.md).
4. [The tour](docs/tour/index.md) teaches the language, one short
   program at a time. [The reference](docs/reference/index.md) is the
   whole of it.

No board yet? [Run a program in an emulator](docs/mcu/no-board.md).

For an FPGA: [your first circuit](docs/fpga/first-circuit.md). For a
graphics card: [your first kernel](docs/gpu/first-kernel.md). For a
computer: [your first program](docs/cpu/first-program.md).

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

## Testing

Every change to the compiler is run against its cases, and a release
against an acceptance run, whose tiers go from a computer to the
emulators to every supported board.

## Benchmarks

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

See [LICENSE](LICENSE), [NOTICE](NOTICE) and
[THIRD-PARTY.md](THIRD-PARTY.md), which lists everything in this
repository that came from elsewhere, with its licence.

## Credits

Clanker was created by Nicolas Houghtaling of VoodooMods, who leads its
design. Most of the compiler, the library and these pages were written by Claude, an AI model made by
Anthropic, working to that design. Clanker is not a product of
Anthropic.

Product and company names are trademarks of their owners; naming a chip
or a board here says clanker runs on it, and no more.
