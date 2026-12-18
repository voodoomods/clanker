# Clanker: one language for MCUs, FPGAs, GPUs and CPUs, measured against the usual tool on each

**Nicolas Houghtaling**, *VoodooMods LLC*, ORCID
[0009-0001-3192-544X](https://orcid.org/0009-0001-3192-544X)

Technical white paper, version 1.1, 18 December 2026.
DOI: [10.5281/zenodo.25263613](https://doi.org/10.5281/zenodo.25263613).
Written with Claude, an AI model made by Anthropic
([Section 11](#11-who-made-this)).

*The language for silicon.*

## Abstract

Clanker is one programming language for four kinds of hardware. A program
becomes the whole firmware of a microcontroller, with no SDK, RTOS or C
library under it; the circuit in an FPGA, with no hardware language in
between; a kernel for an AMD or an NVIDIA graphics card, from one source;
or a program for Windows or Linux that needs nothing beside it. Its own
compiler is such a program: first written in Python, it was written again
in clanker, and builds itself to the same bytes. It reads
like C# and has no heap. Types and arithmetic mean the same on all four,
and every index is checked, unless the compiler can prove that it never
fails; a circuit has nowhere to stop, so there the build counts the ones
it could not prove. This paper describes the language, says what a program becomes on
each kind of hardware, and measures the result there against what a
programmer would use instead: C, Rust, the makers' libraries, FreeRTOS,
Embassy, lwIP and mbedTLS on microcontrollers; Verilog through Quartus and
yosys on two FPGA families; CUDA and HIP on three graphics cards; gcc and
clang on four processors. Two larger programs are measured as well: a TLS
1.3 client on a microcontroller, and an inference engine for language
models, raced against llama.cpp. Clanker is ahead in many of those
comparisons, level in many, and behind in many, and all are reported:
every table of results here is generated from the published data, and
Section 7.12 lists the losses.

**Keywords:** programming languages, compilers, embedded systems,
microcontrollers, FPGA, logic synthesis, graphics processors, safety
checks, language model inference, benchmarking.

## 1. Introduction

A product with a chip in it is often written in several languages. The
firmware is C on a vendor's SDK. The FPGA beside it is Verilog. The program
that tests both on a computer is something else again, and if there is a
graphics card in the story, its kernels are CUDA, or HIP, or both. Each has
its own rules for what `a + b` does when it overflows, and its own answer,
often none, to an index outside an array. A function that is needed in two
of those places is written twice and tested twice.

Clanker asks whether one small language can do for all of them, and what
that costs. The questions it was built to answer are:

1. Can one function be the same source in a firmware, a circuit, a graphics
   card's kernel and a computer's program, and mean the same in each?
2. Can the language's own compiler go all the way down on each, with no
   SDK, hardware language or C library in the middle?
3. Can every index be checked, and cost next to nothing?
4. Is the result as fast and as small as what people use there today, when
   that is measured on the hardware and not argued from design?

<!-- figure: one-language "Fig. 1. One function on four kinds of hardware, with the sizes the build printed." -->

This paper's contributions:

- **A language** in which the hardware is not a library: a device is a
  `registers` block, a handler is `[Interrupt(n)]`, a task is `[Task(n)]`,
  a circuit is a function called once a clock, and a kernel is
  `[Kernel(n)]` (Section 2).
- **Checks without a heap or a borrow checker,** for bounds, division and
  `requires`, of which the compiler proves most away and lists the rest
  (Section 2.4).
- **Four targets from one compiler:** whole firmwares for eleven chips of
  four processor families (Section 3); circuits, by a logic synthesis
  of its own whose every netlist is compared with its program (Section
  4); kernels for two makers' cards from one source (Section
  5); and programs for two operating systems (Section 6).
- **A compiler written in its own language,** which builds itself to the
  same bytes, and is compared on every build command of its tests with the
  Python compiler it took over from (Section 6.1).
- **An evaluation on the hardware itself,** against the usual tool for
  each, with the losses beside the wins (Section 7).

The short version of the results, by hardware. On microcontrollers clanker
is ahead more often than behind in compute kernels, tasks, networking and
cryptography. It is behind more often than ahead in drivers against
hand-written bare C and in signal processing, where its code is larger, and
its firmware built for speed is larger than bare C's. Its circuits are
smaller than the best Verilog flow's more often than not, and their clock
rates are level or behind more often than ahead on one of two FPGA
families. On graphics cards it is level with CUDA and HIP in nearly
everything, with every check on, until the work is so short that the checks
at a kernel's start show. Its language-model engine is ahead of llama.cpp,
or level with it, in every test on the three cards it was raced on. On
computers it is level with the better of gcc and clang in much, far ahead
in some kernels, and well behind in others.

## 2. The language

### 2.1 A program

This is a whole firmware, not an excerpt. There is no SDK to link and no
start-up file to write:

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

The syntax is C#'s where C# has one: `static`, `const`, `struct`,
`enum`, `switch`, `ref` and `out` parameters, `$"..."` interpolated
text. What C# has and clanker leaves out is deliberate: no classes, no
`new`, no garbage collector, no exceptions.

### 2.2 The same function, four times

`Step` is one step of a CRC. It is the same text in a firmware, a circuit,
a kernel and a program for a computer; only what calls it differs:

```clanker
byte Step(byte crc, byte data) {
    byte c = (byte)(crc ^ data);
    for (int i = 0; i < 8; i++)
        c = (c & 0x80) != 0
            ? (byte)((c << 1) ^ 0x07)
            : (byte)(c << 1);
    return c;
}
```

```clanker
void Main() {                        // a firmware: a byte from a serial port
    UartOn(UART1, 115200);
    byte crc = 0;
    while (true) {
        if (!UartTake(UART1, out byte data)) continue;
        crc = Step(crc, data);
        Print($"{crc:X2}\n");
    }
}

void Tick(byte data, bool valid) {   // a circuit: a byte at every clock
    if (valid) crc = Step(crc, data);
}

[Kernel(64)]                         // a kernel: a message for each item
void Check(int size, in byte[] messages, ref byte[] crcs)
    requires size > 0 && (long)size * Items() <= messages.Length
             && crcs.Length >= Items()
{
    int at = Item() * size;
    byte crc = 0;
    for (int i = 0; i < size; i++)
        crc = Step(crc, messages[at + i]);
    crcs[Item()] = crc;
}
```

The fourth, a program that reads its standard input, is a loop around
`Read`. The documentation's front page has all four whole, and a test
compiles them and holds that `Step` is the same in each.

What differs between the targets is what the hardware lacks. A circuit has
no floats and no loop whose end cannot be shown. A kernel has no interrupts
and no tasks, and neither has a program for a computer. Using one of those
where it does not exist is an error that says so.

### 2.3 A chip's hardware is in the language

**Registers.** A device is a layout at an address. The compiler does the
masks and shifts, and every write reaches the chip in the order written:

```clanker
registers Counter {
    uint CR1 at 0x00 {
        bool CEN at 0;          // it counts
    }
    uint EGR at 0x14 {
        bool UG at 0;           // makes an update happen now
    }
    uint CNT at 0x24;           // the count
    uint PSC at 0x28;           // counts once every PSC + 1 ticks
}

Counter Counter2 at 0x40000000;
```

Every driver in clanker's library is written this way, from the chip's
documentation, so a driver is ordinary source a user can read and
change.

**Interrupts and tasks.** A handler and a task are functions with an
attribute. The compiler fills the vector table, gives each task its
stack, and builds the scheduler into the firmware:

```clanker
static Channel beats;      // OnAlarm -> Control: when each beat rang
static Channel worst;      // Control -> Report

[Interrupt(IrqAlarm)]      // rings every millisecond
void OnAlarm() {
    if (AlarmRang()) beats.TrySend(Micros());
}

[Task(2)]                  // more urgent: runs the moment a beat arrives
void Control() {
    while (true) {
        uint most = 0;
        for (int i = 0; i < 1000; i++) {
            uint us = Micros() - beats.Receive();
            if (us > most) most = us;
        }
        worst.Send(most);
    }
}

[Task(1)]                  // less urgent: prints while Control waits
void Report() {
    while (true) {
        uint us = worst.Receive();
        Print($"interrupt to task, at worst: {us} us\n");
    }
}

void Main() {
    AlarmEvery(1000);      // the tasks start when Main returns
}
```

Nothing here is marked volatile and nothing is locked by hand. Tasks have
fixed priorities and preempt one another; on the two chips with two
usable cores (the RP2350 and the ESP32-S3) a task can be placed on
either.

**What a handler shares.** The compiler finds every variable that a
handler or a task shares with other code. A read or write that the
processor cannot do in one instruction (a 64-bit number on a 32-bit
chip, a 16-bit one on an AVR) must be inside an `atomic { }` block, or
the program does not compile. Waiting for a handler without a lost
wake-up is a language form too: `atomic { while (!flag) Wait(); }`
sleeps and re-enables interrupts as one step.

### 2.4 Safety

Whole numbers wrap, and nothing a program does is left without a
meaning. Three things stop a program, with a report that names the source line: an index outside its array, a division by zero,
and a call that breaks a function's `requires`:

```clanker
static int At(in int[] values, int i)
    requires 0 <= i && i < values.Length
{
    return values[i];           // no check here: the calls keep it
}
```

The compiler carries ranges for values through the program and removes
every check it can prove. A call of `At` with a constant in range costs
nothing; one with a number it cannot bound gets one comparison at the
call. `clanker checks` lists the checks that were kept, so the cost is
visible and can be argued away with a `requires`. Section 7.6 measures
what is left.

There is no heap. Every array has a size known when the program is
built, a `string` is a text that never changes, and a text built while
the program runs goes into an array the program owns. A task's stack
has a fixed size, the compiler's default or the one its attribute gives,
and a stack that proves too small stops the program with a report that
names the task. A call that would give one piece of memory two names is
refused, which is the one rule clanker shares with Rust's borrow
checker; it has no lifetimes to write.

<!-- figure: checks "Fig. 2. What becomes of a check. Most are proven when the program is built, and are not in it." -->

What a failed check does depends on where the program is:

- **A firmware** prints the report on its console and stops.
- **A program for a computer** prints it on its error output and ends with
  an exit code of its own.
- **A kernel** stops, and the program that started it is told the file,
  the line and the item: in a clanker program, `Gpu.Run` says false and
  `Gpu.why` has them.
- **A circuit** has nowhere to stop. The build says how many indexes it
  could not prove to be inside; such a read gives some element of its array,
  and such a write changes nothing outside it. This is the one place where
  an index can be wrong in silence, so the count is printed at every build.

### 2.5 What is left out

No dynamic memory, no generics, no function values, no closures, no
inheritance. A firmware that needs a callback table writes a `switch`.
These are costs, and Section 8 says so again; they are also why every
size in a program is known before it runs.

## 3. A firmware

### 3.1 From source to image

The compiler reads the whole program at once, checks its types, what its
handlers and tasks share, and the range of every value, and generates
machine code through LLVM [6], as it does for graphics cards and
computers. It writes the image in the form the chip's
loader takes (a UF2 file for the Raspberry Pi chips, an ESP image for
Espressif's). The libraries are clanker source compiled with the program,
so the optimiser sees the driver and the program as one, and a driver
function the program does not call is not in the image.

A change to the compiler must keep six rules: it comes with its test cases, it costs nothing where it is
not used (firmwares are compared byte for byte before and after), it is
as fast as the code it replaces, it is safe, it reports errors in words,
and it is written down.

### 3.2 Nothing underneath

A clanker firmware contains the reset handler, the clock set-up, the
console, the drivers, the scheduler and the program, and nothing else.
Table 1 lists the chips. "Supported" means the language's tests and a
test of every core device (console, pins and their interrupt, time,
alarm, tasks, UART, I2C, SPI, PWM, ADC, settings kept in flash) pass on
a board, and the chip has been measured against C. "Preview" chips pass
the language's tests with fewer drivers. An "experimental" one has run
in a software model only.

**Table 1. Chips.**

<!-- chips -->
| Chip | Processor | Maker | Boards it was run on | Status |
|---|---|---|---|---|
| ESP32-S3 | Xtensa LX7, two cores | Espressif | Espressif ESP32-S3-DevKitC-1, Seeed Studio XIAO ESP32-S3 Sense | supported |
| RP2350 | Arm Cortex-M33, two cores | Raspberry Pi | Raspberry Pi Pico 2 W | supported |
| STM32H743 | Arm Cortex-M7 | STMicroelectronics | DevEBox STM32H743VIT6 | supported |
| ESP32 | Xtensa LX6, two cores | Espressif | Freenove ESP32-WROVER | supported |
| RP2040 | Arm Cortex-M0+, two cores | Raspberry Pi | CANBed Dual, one of a make not known | supported |
| nRF52840 | Arm Cortex-M4F | Nordic Semiconductor | nice!nano (a copy) | supported |
| ESP32-P4 | RISC-V, 32 bits | Espressif | one of a make not known | preview |
| ESP8266 | Xtensa LX106 | Espressif | an ESP8266MOD module | preview |
| ATmega328P | AVR, 8 bits | Microchip | Arduino Uno | preview |
| ATmega32U4 | AVR, 8 bits | Microchip | Arduino Leonardo, CANBed (Longan Labs) | supported |
| CH32V003 | RISC-V, RV32EC | WCH | none: a software model only | experimental |
<!-- /chips -->

### 3.3 The libraries

Above the drivers, also in clanker and also with no heap:

- **Tasks:** preemptive, fixed priority, channels and signals, on one or
  two cores.
- **Network:** Ethernet, ARP, IPv4, ICMP, UDP, TCP, DHCP and DNS; a WiFi
  driver for the Pico 2 W's radio; MQTT, HTTP, WebSocket, SNTP and mDNS.
  Sockets are static: the stack holds no pool and allocates nothing.
- **TLS 1.3:** a client with ChaCha20-Poly1305 and AES-128-GCM, X25519
  key exchange, and X.509 chains with ECDSA P-256 and P-384 and RSA
  2048 to 4096 signatures [1]–[4], written in clanker, in
  constant time where a secret is involved, and checked against
  published test vectors, RFC 8448's handshake traces [5] among them.
- **Signal processing and inference:** saturating arithmetic as language
  functions, and int8 neural-network layers that run two of Espressif's
  published detection models.

### 3.4 What a plain loop reaches

A processor often has units that C compilers leave to intrinsics, to
assembly or to the vendor's library. Clanker's compiler uses several of
them for ordinary code. This section says what a program gets; the
compiler is proprietary, and how it does it is not described here. The
measurements do not depend on that: each compares finished firmwares, and
the sources of every side are the benchmark's.

**The ESP32-S3's vector unit, for ordinary loops.** The S3 has eight
128-bit registers and instructions that work on 16 bytes, 8 halfwords or
4 words at once. Espressif's toolchains reach them through intrinsics or
hand-written assembly, which is how the vendor's signal-processing
library is written. In clanker a plain `for` loop over an array of
`short` uses the unit with no hint and no intrinsic, a sum of products
included. Tasks save and restore the unit's registers only where they use
them. Section 7.2 measures the result against the vendor's assembly.

**Arm's paired DSP instructions.** Two 16-bit products and their sum are
one instruction on a Cortex-M4, M7 or M33. Clanker uses it for a plain
loop, built for speed and for size, and pairs saturating adds of halfwords
and bytes as well.

**Smaller things, everywhere.** A CRC written a bit at a time becomes a
table lookup. On the 8-bit AVR a quotient and its remainder are one
division. Every index a loop can be shown to keep inside its array costs
nothing (Section 2.4).

## 4. A circuit

An FPGA runs no program: it is wired up as the circuit one describes. The
usual way there is a hardware language, Verilog or VHDL, and a
synthesizer from the chip's maker or the open yosys [7]. Clanker takes
neither. This section says what a program means as a circuit, how the
circuit is made, and how it is checked.

### 4.1 One function is one clock

```clanker
public static byte crc;

void Tick(byte data, bool valid) {
    if (valid) crc = Step(crc, data);
}
```

With `Step` of Section 2.2 above it, this is a whole circuit. `Tick`
is what one clock does. Its parameters are inputs, the program's
variables are registers, and the `public` ones are outputs. A local is a
wire, an `if` is a choice between two values, a call is the function's
logic put in place, and a loop is its body as many times as it goes
round: the eight rounds above are eight pieces of logic in one clock.
There is no new syntax and no attribute. Whole numbers, `bool`, structs,
arrays, `ref` parameters and methods mean what they mean on a processor;
floats, text, recursion and loops not shown to end are refused.

So a program is its own simulator. It is an ordinary function that a
computer can call in a loop, and what it leaves in its variables is, by
definition, what the circuit must have in its registers.

### 4.2 From whole numbers to cells

A build works out what `Tick` does to every register and output, keeps
only the bits each register can be shown to need (a `uint` that counts to
25,000,000 is 25 flip-flops), and covers the logic with the chip's own
tables, carry chains and flip-flops. It merges two signals only where it
has proved that they are always the same. The synthesis is clanker's own,
and how it finds a small circuit is not described here; Section 7.8
measures what it finds. The same program gives the same circuit on any
computer.

<!-- figure: pipeline "Fig. 3. From a program to a chip. The netlist is read back and compared with the circuit at every build." -->

The result is written as EDIF in the Cyclone IV's own cells, which
Quartus places and routes, or as JSON in the iCE40's, which nextpnr [7]
does. Placing, routing and the file for the chip are still theirs.

### 4.3 How a circuit is checked

A synthesizer's fault is hard to find from outside: the program is right
and the chip is wrong. Four checks stand against that, none resting on
the others.

- **At every build** the netlist file is read back and compared with the
  circuit: the next value of every register and every output, in 1,024
  states. Half are reached from power-up and half are made at random,
  near the program's own constants. A build that finds a difference
  writes nothing.
- **In the test suite** the netlist is turned back into a clanker program
  and compiled beside the one it came from, and the two run in one
  process, every output compared at every clock, for up to 100 million
  clocks. So the reference is the language's own meaning of the program,
  through LLVM.
- **A proof** by yosys's SAT solver that netlist and circuit have the
  same next state from every state on every input. The circuit's side is
  written in Verilog for this; yosys judges and makes nothing.
- **On the chip:** each example is loaded twice into one Cyclone IV E,
  once as clanker's cells and once as Quartus's synthesis of Verilog,
  and the chip compares all outputs at every clock.

The checks are tested by breaking netlists on purpose, one answer of one
table at a time. Section 7.8 has the results.

## 5. A kernel for a graphics card

A graphics card runs one small function for thousands of items at once. In
clanker that function is an ordinary one marked `[Kernel(n)]`, where `n` is
the size of a group. `Item()` is the item's number and `Items()` how many
there are. The items of a group may share memory marked `[Group]`, and wait
for each other at a `Barrier()`.

<!-- figure: gpu "Fig. 4. Items, groups, and the memory each can see." -->

One source serves both makers. The compiler writes what each card's own
driver loads: a code object for AMD's runtime, and PTX for NVIDIA's. Python
starts the kernel, hands it arrays and reads back the results. Neither the
CUDA toolkit nor HIP is needed to build the kernel or to run it.

**Checks on a card.** One item of a million cannot stop the program as a
failed check does on a chip. The run ends, and the host gets the error with
the item's number. The `requires` of a kernel is tested before its body, and
is what lets the compiler prove the indexes inside it. In the kernel of
Section 2.2 one of two checks is proven and one is left, and
`clanker gpu checks` says which.

**What is not found:** two items that use one element without a barrier or
an atomic. Such a program compiles, and may give the right answer on one
card and a wrong one on another. That happened during this work.

## 6. A program for a computer

The same compiler writes programs for Linux on x86-64 and 64-bit Arm, and
for Windows on x86-64, from either system. On Linux the program asks the
kernel directly and has no C library in it. On Windows a program for the
console uses `kernel32.dll` alone. The CRC of Section 2.2 is a file of
14,336 bytes for Windows.

<!-- figure: computer "Fig. 5. One source, three files to give to somebody." -->

Two libraries, also clanker, make programs with a face. **Gui** opens a
window and draws everything in it: text, buttons, sliders, pictures, four
skins, and windows of any shape. **Sound** plays what the program computes.
Both are one source for both systems, with no thread and no callback: the
program asks for a frame, and draws it. The example that uses most of them
is a media player with a brushed-metal skin, a spectrum, and music that the
program makes itself.

This is also where the other targets are tested. A function written for a
chip can be compiled for the computer and run there over many more inputs
than a chip has time for, and a circuit's netlist is checked beside its
program that way (Section 4.3).

### 6.1 The compiler is one of them

The largest clanker program so far is clanker's compiler. The first
compiler was written in Python. It has since been written again in
clanker, and the compiler that is installed is that one: three programs
for the computer it runs on, and no Python among them. One reads the
command line and holds what each chip needs to start. One is the front
end: it reads a program, checks it, and writes it out for LLVM. One makes
circuits (Section 4). Together they are 41,756 lines of clanker in 81
files, and 3 MB as programs for Windows. LLVM, which makes the machine
code, is C++ and is used as a library; the linker is LLVM's, or GNU's for
two of the processor families.

Like every clanker program, the compiler has no heap. Each of its tables
has a size that was fixed when it was built, and a program that fills one
is refused, with a message that says which.

The aim was the same compiler, and not a second one that mostly agrees:

- **Every build command of the tests through both.** 1,535 commands were
  run through the Python compiler and the clanker one, on Windows and on
  Linux. The files, the messages and the exit codes were the same, byte
  for byte, for all 1,535 on each system. (A command line that is itself
  wrong is refused by both, each in its own words.) The front end alone
  was compared on 1,232 programs, with the same result.
- **It builds itself.** The Python compiler builds the three programs;
  those build them again, and those a third time. All three sets are the
  same bytes.
- **Again from the package.** A package is kept only after the compiler in
  it has been unpacked on a clean machine with no Python on its path, has
  built every example to the same bytes as the Python compiler, and has
  built itself to the bytes it is made of. That is done for Windows and
  for Linux.

The Python compiler is kept as the reference. A change to the language
goes into both, and the comparison is run again, so each of the two checks
the other.

## 7. Evaluation

### 7.1 Method

Everything was measured on the hardware it is for, against the same work
written in the language, or done by the library, that people use there. The
exceptions are the clock rates of circuits, which are the placing tool's
reckoning, and the CH32V003, which has run in a software model only and is
compared by size.
These rules hold throughout; what is special to circuits, graphics cards
and computers is said in their sections.

- **Boards:** firmware was built at two optimisation levels (speed: `-O2`;
  size: `-Os`) and run on an ESP32-S3 at 240 MHz, an STM32H743 at 400 MHz and a
  Raspberry Pi Pico 2 W (RP2350) at 150 MHz for nearly everything; the
  smaller chips for size.
- **Compilers and libraries:** GCC for C; Rust at `opt-level = 3` with
  LTO and one codegen unit for the kernels. Each library's version is in
  its table, and every flag is in the write-ups.
- **Timing:** kernels are medians of 75 samples (5 boots, 15 samples
  each) in microseconds, and every kernel run checks that all sides
  computed the same result. Most other timings are processor cycles read
  from the chip's cycle counter; transfers over WiFi are timed in
  milliseconds from outside.
- **Verdicts:** a row is judged against the *best* of the other sides,
  and "level" means within 2%. Where the rounds of a race spread by more
  than that (clock rates of circuits, graphics cards, computers), it means
  inside the spread. The last column of each table says which, and the best
  figure of a row is in bold.
- **Evidence:** each published number quotes the line of the write-up it
  came from and names its raw run; a script fails the build of the site
  and of this paper when a number and its write-up disagree. Runs that
  failed are kept and labelled.

Table 2 counts every comparison published so far. It has no total
on purpose: a kernel on a graphics card and a driver on an 8-bit chip do not
add up to anything.

**Table 2. Comparisons by area: rows in which clanker is ahead of,
level with, or behind the best other side.**

<!-- score -->
| Area | Ahead | Level | Behind |
|---|--:|--:|--:|
| The language against C and Rust | 127 | 17 | 84 |
| Signal processing | 33 | 8 | 43 |
| Tasks | 54 | 0 | 12 |
| Drivers and bare firmware | 78 | 139 | 161 |
| Network | 104 | 1 | 6 |
| TLS 1.3 and MQTT | 10 | 5 | 7 |
| Cryptography | 128 | 28 | 90 |
| Firmware size and checks | 4 | 7 | 11 |
| Small chips | 65 | 10 | 29 |
| External RAM, camera, inference | 15 | 56 | 14 |
| FPGA circuits against Verilog | 28 | 19 | 9 |
| GPU kernels against CUDA and HIP | 2 | 31 | 7 |
| A language model against llama.cpp | 14 | 1 | 0 |
| Computers, against clang and gcc | 30 | 42 | 24 |
<!-- /score -->

The areas differ a great deal, and the rest of this section goes through
them.

### 7.2 Microcontrollers: kernels and signal processing

Eight kernels (a CRC, a heapsort, two float kernels, a particle update,
a FIR filter, a cipher and a sieve) were written once in each language.
Table 3 has them linked into the vendor's own firmware on the ESP32-S3,
where Rust can be compared too; Table 4 has them on the STM32H7 with
nothing underneath.

**Table 3. ESP32-S3: eight kernels, microseconds, lower is better. Rust
"tuned" removes index checks by hand.**

<!-- table: language kernels-esp32s3-sdk -->
| | clanker O2 | clanker O3 | C, GCC -O2 | C, GCC -O3 | Rust, safe | Rust, tuned | Clanker is |
|---|--:|--:|--:|--:|--:|--:|---|
| crc32 | **551** | **551** | 3,977 | 2,949 | 3,618 | 3,618 | ahead |
| heapsort | **2,355** | **2,355** | 2,412 | 2,397 | 3,458 | 2,527 | level |
| mandel_f32 | **6,004** | **6,004** | 7,256 | 7,499 | 8,274 | 7,281 | ahead |
| matmul_f32 | **410** | **410** | 1,292 | 767 | 1,127 | 675 | ahead |
| particles | **1,170** | **1,170** | 1,994 | 1,409 | 2,199 | 2,199 | ahead |
| fir_i16 | 419 | **300** | 2,579 | 1,554 | 1,793 | 1,793 | ahead |
| xtea | **566** | **566** | 737 | 739 | 1,005 | 1,005 | ahead |
| sieve | **598** | **598** | 1,363 | 1,002 | 1,970 | 1,728 | ahead |
<!-- /table -->

**Table 4. STM32H7: the same kernels as bare firmware, microseconds.**

<!-- table: language kernels-stm32h7-bare-speed -->
| | clanker O2 | C, GCC -O2 | Clanker is |
|---|--:|--:|---|
| crc32 | **255.3** | 1,679.5 | ahead |
| heapsort | **761.5** | 840.5 | ahead |
| mandel_f32 | **3,581.8** | 3,981.1 | ahead |
| matmul_f32 | **232.2** | 611.1 | ahead |
| particles | **350.4** | 669.1 | ahead |
| fir_i16 | **186.9** | 619.8 | ahead |
| xtea | **158.9** | 252.2 | ahead |
| sieve | **231.5** | 499.6 | ahead |
<!-- /table -->

The signal-processing kernels are the test of Section 3.4's vector work:
seven fixed-point kernels against C, Rust and the chip maker's own
library, which on the ESP32-S3 is hand-written assembly for the vector
unit.

**Table 5. ESP32-S3: seven fixed-point kernels, microseconds. esp-dsp is
Espressif's library; three kernels have no counterpart in it.**

<!-- table: vectors dsp-esp32s3-speed-time -->
| | clanker, LLVM | C, GCC | esp-dsp 1.8.2, GCC | Rust | Clanker is |
|---|--:|--:|--:|--:|---|
| dot_q15 | **28.9** | 187.8 |  | 324.5 | ahead |
| fir_q15 | **426.9** | 2,607.5 | 670.7 | 1,732.8 | ahead |
| dense_s8 | **17.9** | 828.0 | 23.4 | 1,031.3 | ahead |
| mix_q15 | **8.6** | 172.7 | 8.7 | 375.7 | level |
| sad_u8 | 153.7 | **119.5** |  | 221.9 | behind |
| blur_u8 | **371.3** | 404.8 |  | 598.4 | ahead |
| fft_q15 | 218.1 | **174.4** |  | 349.9 | behind |
<!-- /table -->

**Table 6. STM32H7: the same kernels against CMSIS-DSP and CMSIS-NN.**

<!-- table: vectors dsp-stm32h7-speed-time -->
| | clanker, LLVM | C, GCC | CMSIS-DSP 1.6.0 / CMSIS-NN, GCC | Rust | Clanker is |
|---|--:|--:|--:|--:|---|
| dot_q15 | **11.9** | 41.2 | 20.8 | 23.4 | ahead |
| fir_q15 | **193.4** | 643.2 | 312.7 | 327.9 | ahead |
| dense_s8 | **68.4** | 167.5 | 77.9 | 92.2 | ahead |
| mix_q15 | **28.3** | 114.2 | 29.2 | 39.7 | ahead |
| sad_u8 | **8.1** | 82.0 |  | 42.7 | ahead |
| blur_u8 | **112.6** | 117.1 |  | 117.5 | ahead |
| fft_q15 | 69.4 | **65.1** |  | 76.5 | behind |
<!-- /table -->

Compiled from plain loops and built for speed, clanker matches or
passes the vendor's hand-written vector code on the S3 where the vendor
has any. It is behind GCC's scalar code on two kernels on the S3
(`sad_u8` and `fft_q15`) and one on the H7 (`fft_q15`). Across all three
boards and both levels this area has more rows behind than ahead
(Table 2). The time rows are ahead more often than behind; the code-size
rows are behind more than twice as often as ahead, because a vectorized
or paired loop is longer than the scalar one.

### 7.3 Microcontrollers: tasks

The task benchmark raises a signal for a more urgent task, lets it run,
and returns: two changes of task.

**Table 7. A signal raised, the other task run, and back: processor
cycles.**

<!-- table: tasks tasks-both-a-signal-raised-the-other-task-run-and-back rows="speed" drop="built for speed" -->
| | clanker | C on FreeRTOS | Rust on Embassy | Clanker is |
|---|--:|--:|--:|---|
| STM32H7 | 326 | 627 | **276** | behind |
| Pico 2 W | **278** | 839 | 337 | ahead |
| ESP32-S3 | **684** | 2,282 | 885 | ahead |
<!-- /table -->

Clanker's scheduler is 1.9 to 3.3 times as fast as FreeRTOS here.
Embassy, whose tasks are futures with no stacks of their own to switch
between, is ahead on the STM32H7.

### 7.4 Microcontrollers: network and TLS

The network stack is measured by itself, with frames that are already
in memory, so that no network device is in the timing: a full TCP
segment arrives, is taken by the program and acknowledged. lwIP and
smoltcp are configured to the same capacity.

**Table 8. A 1,460-byte TCP segment in, taken, answered: processor
cycles.**

<!-- table: network net-tcp-in rows="speed" drop="built for speed" -->
| | clanker | lwIP 2.2.1 | smoltcp 0.14.0 | Clanker is |
|---|--:|--:|--:|---|
| STM32H7 | **3,681** | 11,131 | 14,261 | ahead |
| Pico 2 W | **6,069** | 22,258 | 23,166 | ahead |
| ESP32-S3 | **5,821** | 7,826 | 15,467 | ahead |
<!-- /table -->

**Table 9. RAM of the same firmware, bytes: Ethernet to TCP with four
sockets of each kind.**

<!-- table: network net-ram rows="speed" drop="built for speed" -->
| | clanker | lwIP 2.2.1 | smoltcp 0.14.0 | Clanker is |
|---|--:|--:|--:|---|
| STM32H7 | **49,512** | 54,884 | 60,400 | ahead |
| Pico 2 W | **49,888** | 55,244 | 60,760 | ahead |
| ESP32-S3 | **51,996** | 57,192 | 63,772 | ahead |
<!-- /table -->

Over a real radio the picture is less one-sided. On the Pico 2 W's WiFi,
clanker's TCP throughput is behind the Pico SDK's lwIP in both
directions and ahead of Embassy's.

The TLS client is measured end to end on the Pico 2 W over WiFi, against
mbedTLS on the vendor's SDK and embedded-tls on Embassy.

**Table 10. A TLS 1.3 handshake (AES-128-GCM suite), milliseconds, with
the server's certificate chain checked.**

<!-- table: tls tls-handshake-aes -->
| | clanker | mbedTLS 3.6.6 (TLS 1.3 client, on the Pico SDK's lwIP) | embedded-tls 0.19 (on Embassy), Relaxed flushing | Clanker is |
|---|--:|--:|--:|---|
| Pico 2 W over WiFi, built for speed | **152.1** | 953.6 | 382.7 | ahead |
| Pico 2 W over WiFi, built for size | **168.1** | 952.7 | 415.5 | ahead |
<!-- /table -->

**Table 11. RAM the TLS client adds, bytes.**

<!-- table: tls tls-ram-added -->
| | clanker | mbedTLS 3.6.6 (TLS 1.3 client, on the Pico SDK's lwIP) | embedded-tls 0.19 (on Embassy), Relaxed flushing | Clanker is |
|---|--:|--:|--:|---|
| Pico 2 W, built for speed | 148,016 | 89,484 | **34,480** | behind |
| Pico 2 W, built for size | 89,872 | 89,036 | **34,488** | behind |
<!-- /table -->

The handshake is the fastest of the three. They are not quite the same
handshake: embedded-tls has no X25519, so it is measured with a P-256
key share. The RAM clanker adds is the largest. Part of that is a
choice made for speed on this chip, where clanker runs its code from RAM
and the code is counted; its data is about 41 KB, most of it room for a
whole 16 KB record and the server's handshake messages. Clanker and
embedded-tls use no heap; mbedTLS had about 28 KB on its heap besides.

### 7.5 Microcontrollers: cryptography

**Table 12. One ECDSA P-256 signature checked: processor cycles.**

<!-- table: crypto ecdsa-p256-verify rows="speed" drop="built for speed" -->
| | clanker | mbedTLS 3.6.6 | micro-ecc 1.0.0 (P-256 only) | RustCrypto (p256 0.13, p384 0.13, rsa 0.9) | Clanker is |
|---|--:|--:|--:|--:|---|
| STM32H7 | **3,797,080** | 20,038,485 | 7,342,881 | 7,319,867 | ahead |
| ESP32-S3 | **10,992,610** | 21,972,971 | 13,974,990 | 34,878,661 | ahead |
| Pico 2 W | **5,664,559** | 30,690,380 | 8,970,869 | 10,714,415 | ahead |
<!-- /table -->

**Table 13. Stack used to check a certificate chain, bytes.**

<!-- table: crypto x509-stack rows="speed" drop="built for speed" -->
| | clanker | mbedTLS 3.6.6 | rustls-webpki 0.103 (RustCrypto behind it) | Clanker is |
|---|--:|--:|--:|---|
| STM32H7 | 5,052 | **2,288** | 9,148 | behind |
| ESP32-S3 | 5,184 | **2,640** |  | behind |
| Pico 2 W | 8,260 | **2,280** | 9,184 | behind |
<!-- /table -->

In this area clanker is ahead on more rows than it is behind
(Table 2). The price is stack: with no heap, the big numbers of a
certificate check live on the stack, and clanker's goes two to nearly
four times as deep as mbedTLS's, which keeps them on its heap instead.

### 7.6 Microcontrollers: size, and what the checks cost

**Table 14. A whole benchmark firmware, bytes of flash.**

<!-- table: size firmware-flash-vs-c -->
| | clanker, nothing underneath | C, GCC, nothing underneath | C on the vendor's library | Clanker is |
|---|--:|--:|--:|---|
| STM32H7, built for speed | 12,512 | **5,476** | 8,512 | behind |
| STM32H7, built for size | **5,318** | 5,384 | 8,480 | level |
| Pico 2 W, built for speed | 18,200 | **7,527** | 34,208 | behind |
| Pico 2 W, built for size | **6,845** | 7,485 | 33,396 | ahead |
| ESP32-S3, built for speed | 12,368 | **8,016** | 173,376 | behind |
| ESP32-S3, built for size | **8,116** | 8,252 | 172,384 | level |
<!-- /table -->

On the Pico 2 W and the ESP32-S3 a clanker firmware is smaller than the
same program on the vendor's SDK, by far on the S3, because the SDK is
not there; on the STM32H7, where ST's library adds little, that holds
only when building for size. Against C
written with nothing underneath, clanker built for speed is larger on
every board; built for size it is level or smaller.

**Table 15. Safety checks in each chip's library: how many exist, and
how many the compiler could not prove away.**

<!-- table: size checks-left-in-libraries -->
| | left in the code now | left before the libraries were read again | checks in all, proven or not |
|---|--:|--:|--:|
| STM32H7 | 28 | 66 | 254 |
| Pico 2 W | 30 | 87 | 244 |
| ESP32-S3 | 35 | 100 | 307 |
<!-- /table -->

About nine in ten checks are proven and cost nothing. In the eight
kernels the checks that remain cost under 0.1% of the time on every
board.

### 7.7 The smallest chips

On an 8-bit AVR with 2 KB of RAM and a RISC-V chip with 16 KB of flash,
size is the whole question.

**Table 16. CH32V003: flash of five small firmwares, bytes, against C on
ch32fun.**

<!-- table: small-chips ch32v003-flash rows="-Os" drop="; clanker -Os" -->
| | clanker | C on ch32fun (GCC 15.2.0, -Os -flto) | Clanker is |
|---|--:|--:|---|
| hello: one line on the console | **646** | 736 | ahead |
| blink: a pin every millisecond | 656 | **652** | level |
| pins: outputs, an input with a pull, waits | **887** | 924 | ahead |
| ticks: a timer interrupt, a count printed | **1,120** | 1,772 | ahead |
| arith: 32- and 64-bit multiply and divide, printed | **3,598** | 7,160 | ahead |
<!-- /table -->

**Table 17. ATmega328P (Arduino Uno): the same five against C on
avr-libc.**

<!-- table: small-chips atmega328p-flash rows="-Os" drop="; clanker -Os" -->
| | clanker | C on avr-libc (avr-gcc 7.3.0, -Os) | Clanker is |
|---|--:|--:|---|
| hello: one line on the console | 257 | **252** | level |
| blink: a pin every millisecond | **182** | 196 | ahead |
| pins: outputs, an input with a pull, waits | **347** | 350 | level |
| ticks: a timer interrupt, a count printed | 952 | **670** | behind |
| arith: 32- and 64-bit multiply and divide, printed | 4,038 | **3,782** | behind |
<!-- /table -->

### 7.8 Circuits

Fourteen programs were made into circuits: a blinking LED, a debounced
button, a CRC, a serial line that says hello, a search in a table, a
median of nine, the game of life on 16 cells, an up-and-down counter, one
program that uses many of the language's forms at once, and five integer
square roots that spread the same work over different numbers of clocks.
Each was compared with the same circuit in Verilog:

- **on a Cyclone IV E (EP4CE6),** through Quartus Prime Lite 25.1's own
  synthesis and through yosys 0.33, everything then placed and routed by
  Quartus;
- **on an iCE40 HX8K,** through yosys as it comes and with `-abc9`, all
  placed and routed by nextpnr 0.6.

That Verilog is written by a script from clanker's circuit, so it has the
register widths clanker worked out, which helps the other side. Eight of
the programs were also written by hand in Verilog. Sizes are the placing
tool's count. A clock rate is the tool's reckoning for the slowest case,
with a register on every input: the middle of five seeds.

**Table 18. Cyclone IV E: logic elements, as Quartus counts them.**

<!-- table: fpga fpga-cyclone4-logic -->
| | clanker's own synthesis | Verilog, through Quartus | Verilog, through yosys | Verilog by hand, through Quartus | Clanker is |
|---|--:|--:|--:|--:|---|
| blink | **34** | 46 | 45 | 46 | ahead |
| button | **24** | **24** | 33 | **24** | level |
| crc | **13** | **13** | 14 | **13** | level |
| find | 97 | 109 | 105 | **75** | behind |
| hello | **86** | 107 | 104 | 112 | ahead |
| life | **156** | 175 | 198 | 184 | ahead |
| median | 224 | **201** | 229 | **201** | behind |
| pieces | **386** | 465 | 481 |  | ahead |
| root | **75** | 156 | 100 |  | ahead |
| root_hold | **82** | 172 | 114 |  | ahead |
| root_late | **131** | 212 | 161 |  | ahead |
| root_pipe | **154** | 205 | 163 |  | ahead |
| root_steps | **113** | 142 | 164 |  | ahead |
| updown | 57 | 60 | 77 | **56** | level |
<!-- /table -->

**Table 19. Cyclone IV E: clock rate, MHz, higher is better.**

<!-- table: fpga fpga-cyclone4-clock -->
| | clanker's own synthesis | Verilog, through Quartus | Verilog, through yosys | Verilog by hand, through Quartus | Clanker is |
|---|--:|--:|--:|--:|---|
| blink | 223.7 | 242.4 | 206.4 | **244.3** | behind |
| button | 255.8 | 261.9 | **262.4** | 260.5 | level |
| crc | 400.2 | 416.1 | 458.3 | **493.3** | behind |
| find | 154.6 | 161.8 | 152.1 | **168.4** | level |
| hello | 205.9 | **213.1** | 191.8 | 194.1 | level |
| life | 210.0 | 218.7 | **219.9** | **219.9** | level |
| median | 54.0 | **57.5** | 48.4 | 56.1 | behind |
| pieces | **90.2** | 50.0 | 81.2 |  | ahead |
| root | 63.7 | 58.0 | **67.9** |  | level |
| root_hold | 64.2 | 58.5 | **67.9** |  | behind |
| root_late | 63.1 | 59.1 | **66.3** |  | level |
| root_pipe | 130.2 | 146.0 | **153.6** |  | behind |
| root_steps | 128.7 | **143.6** | 98.8 |  | level |
| updown | 220.8 | 189.9 | **229.7** | 212.6 | level |
<!-- /table -->

On the Cyclone IV, clanker's fourteen circuits take 1,632 logic elements,
22% less than through Quartus's own synthesis (2,087) and 18% less than
through yosys (1,988). Against the *best* of the other sides at each
circuit, clanker is ahead in size on nine, level on three and behind on
two. The square roots gain the most (`root` takes 75 elements to
Quartus's 156), because the proof of equal signals finds what their
remainders never hold. `median` is 11% larger than through Quartus.
`find` is 29% larger than the Verilog by hand, which also keeps two small
tables in a block RAM that this count leaves out; kept in logic, the
hand's takes 85 elements to clanker's 97. Over the eight programs that
were also written by hand, clanker takes 691 elements and the hand 711.

Clock rates are the weaker half: against the best of the others clanker
is ahead on one, level on eight and behind on five, by up to 19% (`crc`).
The search gives size and path length the same weight, and in three of
those five (`blink`, `root_hold`, `root_pipe`) the faster circuit takes
more logic.

**Table 20. iCE40 HX8K: logic cells, as nextpnr counts them.**

<!-- table: fpga fpga-ice40-logic -->
| | clanker's own synthesis | Verilog, through yosys | Verilog, through yosys -abc9 | Verilog by hand, through yosys | Clanker is |
|---|--:|--:|--:|--:|---|
| blink | **36** | 39 | 38 | 39 | ahead |
| button | **26** | 30 | 30 | 30 | ahead |
| crc | **17** | **17** | **17** | **17** | level |
| find | 124 | 129 | 130 | **120** | behind |
| hello | **89** | 96 | 96 | 106 | ahead |
| life | **166** | 278 | 238 | 238 | ahead |
| median | 246 | 256 | **242** | 248 | level |
| pieces | **494** | 739 | 633 |  | ahead |
| root | **86** | 343 | 117 |  | ahead |
| root_hold | **109** | 367 | 137 |  | ahead |
| root_late | **153** | 393 | 167 |  | ahead |
| root_pipe | **174** | 394 | 357 |  | ahead |
| root_steps | 144 | 173 | **133** |  | behind |
| updown | **60** | 78 | 74 | 71 | ahead |
<!-- /table -->

**Table 21. iCE40 HX8K: clock rate, MHz, higher is better.**

<!-- table: fpga fpga-ice40-clock -->
| | clanker's own synthesis | Verilog, through yosys | Verilog, through yosys -abc9 | Verilog by hand, through yosys | Clanker is |
|---|--:|--:|--:|--:|---|
| blink | 156.4 | 149.0 | **157.9** | 143.5 | level |
| button | 161.3 | 160.8 | **164.8** | 161.6 | level |
| crc | **379.9** | 262.9 | 267.3 | 266.8 | ahead |
| find | **138.7** | 109.7 | 114.0 | 121.0 | ahead |
| hello | 135.3 | 130.9 | 141.9 | **143.8** | level |
| life | **181.1** | 122.3 | 159.1 | 135.2 | ahead |
| median | **45.7** | 43.2 | 43.1 | 43.9 | level |
| pieces | **71.1** | 31.2 | 44.7 |  | ahead |
| root | **41.9** | 24.1 | 36.7 |  | ahead |
| root_hold | **41.6** | 24.3 | 35.8 |  | ahead |
| root_late | **45.9** | 24.9 | 36.8 |  | ahead |
| root_pipe | **112.9** | 89.6 | 84.5 |  | ahead |
| root_steps | 115.5 | 90.3 | **115.6** |  | level |
| updown | 135.9 | 140.7 | **149.8** | 135.6 | level |
<!-- /table -->

On the iCE40, clanker takes 42% less logic than yosys as it comes and 20%
less than yosys with `-abc9`. Against the best other side it is ahead in
size on ten circuits, level on two and behind on two; in clock rate it is
ahead on eight, level on six and behind on none.

These fourteen circuits were at hand while the synthesis was written, and
its delays are fitted to them. So the race was run again on 24 programs
made at random, from a seed used for nothing else, and no choice in the
synthesis was made by their results. (A limit on the solver's work was
added before any result was seen, because the largest took too long.) On
the Cyclone IV the median circuit takes 0.73 times the logic of Quartus's
and 0.78 times that of yosys's, with one seed for the clock rates.
Against the best of the two at each, clanker is smaller in 15 and larger
in 8, and quicker in 17 and slower in 7. The worst is 219 elements to
Quartus's 80, at less than half the clock rate. On the iCE40 the median
is 0.59 times `-abc9`'s, and clanker is smaller than both of yosys's ways
in 19 and larger in 3. All 24 were run as Quartus had placed them, in
Intel's models of the cells, and did what the circuit's Verilog does.
Programs made at random are not like written ones: they hold more
products and divisions, and much that no output depends on, which a
range proof is good at removing. They show that the synthesis is not
fitted to fourteen circuits, and not how much a real design would gain.

**Whether the circuits are right** was asked in the four ways of Section
4.3:

- **At every build:** no build of the final version found a difference.
  Earlier in the work this check caught a fault in a new step before
  anything reached a chip.
- **Beside the program:** all fourteen circuits for both chips gave the
  program's outputs at every clock, for 200,000 to 100 million clocks,
  and so did 118 netlists of programs made at random.
- **Proved:** all 28 netlists of the examples, from every state on every
  input. Of 127 netlists of programs made at random, 110 were proved and
  none was found wrong; the solver did not decide 17 in the minute each
  was given, and 7 of those were too slow to be run to the end as well.
  All 168 netlists of the examples that were broken on purpose were
  found.
- **On the chip:** all fourteen matched the copy Quartus made from
  Verilog in an EP4CE6, every output at each of some 200 million clocks.
  Three circuits with one table changed on purpose were reported
  different by the chip itself.

### 7.9 Graphics cards

Ten kernels were each written once in clanker and once in the card maker's
own language, HIP for AMD and CUDA for NVIDIA, as plainly in both. One
runner starts them in turns on the same data, so that a card that warms up
slows both alike. Two rounds warm up and eleven are counted; the time is the
card's own. Every answer is checked against a third implementation, in
numpy, before a time is kept. Clanker runs with its checks, and its source
is the same on all three cards.

**Table 22. AMD BC-250: ten kernels, microseconds.**

<!-- table: gpu gpu-bc250 -->
| | clanker | HIP | Clanker is |
|---|--:|--:|---|
| mandel | 2,444.0 | **2,337.5** | behind |
| sha256 | **1,938.3** | 1,940.1 | level |
| matmul | 8,866.3 | **8,721.9** | level |
| saxpy | 2,052.2 | **2,043.4** | level |
| life | 4,945.1 | **4,665.5** | behind |
| sum_groups | **8,385.8** | 8,483.4 | level |
| blur | **4,573.9** | 4,814.0 | ahead |
| nbody | **7,129.9** | 7,182.3 | level |
| histogram | 9,492.4 | **9,491.8** | level |
| matmul_group | 21,430.4 | **21,405.0** | level |
<!-- /table -->

**Table 23. NVIDIA GTX 1650 SUPER: the same kernels, microseconds.**

<!-- table: gpu gpu-gtx1650s -->
| | clanker | CUDA | Clanker is |
|---|--:|--:|---|
| mandel | **2,952.8** | 2,981.9 | level |
| sha256 | **3,059.7** | 3,063.7 | level |
| matmul | 9,017.0 | **8,887.6** | level |
| saxpy | **4,755.1** | 4,809.2 | level |
| life | **9,450.0** | 9,506.9 | level |
| sum_groups | 7,395.3 | **7,346.7** | level |
| blur | **12,671.5** | 12,702.8 | level |
| nbody | 11,991.7 | **11,750.8** | level |
| histogram | **19,105.2** | 19,125.8 | level |
| matmul_group | 29,554.2 | **29,090.4** | level |
<!-- /table -->

**Table 24. NVIDIA RTX 5060 Laptop: the same kernels, microseconds.**

<!-- table: gpu gpu-rtx5060 -->
| | clanker | CUDA | Clanker is |
|---|--:|--:|---|
| mandel | **1,201.3** | 1,202.7 | level |
| sha256 | **1,493.2** | 1,600.2 | level |
| matmul | **2,378.9** | 2,441.4 | level |
| saxpy | **2,979.6** | 3,091.3 | level |
| life | **3,013.0** | 3,078.0 | level |
| sum_groups | **3,539.5** | 3,695.5 | level |
| blur | 3,700.7 | **3,683.5** | level |
| nbody | **3,981.9** | 4,931.4 | ahead |
| histogram | **10,506.3** | 10,529.5 | level |
| matmul_group | 11,859.4 | **11,698.4** | level |
<!-- /table -->

The result is a draw, which is what was hoped for: the checks are on, one
source serves both makers, and at this size neither costs much. On the
BC-250, where a kernel's rounds agree to within 3%, `life` is 6% behind HIP
and `mandel` 5%, and `blur` is 5% ahead. The NVIDIA cards say less. On the
GTX 1650 the rounds of four kernels fall at two levels 18 to 26% apart, for
both sides together. On the laptop the clocks move, and only `nbody`'s
rounds lie apart from CUDA's. Every other row there says that clanker is not
behind by more than the spread, and no more than that.

A kernel that runs for a few microseconds is another matter:

**Table 25. AMD BC-250: the same kernels at small sizes,
microseconds.**

<!-- table: gpu gpu-bc250-small -->
| | clanker | HIP | Clanker is |
|---|--:|--:|---|
| mandel | 6.3 | **6.0** | behind |
| sha256 | **8.9** | **8.9** | level |
| matmul | 22.7 | **22.2** | level |
| saxpy | 3.3 | **3.0** | level |
| life | 3.3 | **3.0** | behind |
| sum_groups | 4.1 | **3.9** | level |
| blur | 3.5 | **3.2** | behind |
| nbody | 25.0 | **24.5** | level |
| histogram | 3.2 | **2.9** | behind |
| matmul_group | 5.0 | **4.5** | behind |
<!-- /table -->

Clanker's median is 2 to 12% behind HIP's in nine of the ten; the tenth,
`sha256`, scatters too much to be read. Built without its checks clanker is
within 2% in those nine, so this is what the checks cost there.

### 7.10 A language model

The largest program written with these kernels is an inference engine for
language models. It reads the model files that llama.cpp [25] and ollama
[26] use, and all its GPU code is clanker. It was raced with one model,
SmallThinker 3B with weights of 4 bits, against llama.cpp on the same card,
with the same file and the same prompts, the sides taking turns, five rounds
each. llama.cpp was run with its flash attention off and on ("flash" in the tables), and clanker is
judged against the better. llama.cpp is timed by its own clock, which leaves
out its server and its tokenizer, because clanker is timed without either.

These races were run with the kernels started from Python. The engine is
written in clanker as a whole too, as a library for programs on a computer:
it reads the file, splits the text, holds the conversation and starts the
same kernels on an NVIDIA card. Its scores are the same as the first
engine's, bit for bit, and a program with it is one file of 2 MB that needs
the graphics driver and nothing else.

<!-- figure: model "Fig. 6. A language model writes one token at a time, and each reads every weight once." -->

**Table 26. RTX 5060 Laptop: tokens a second, higher is better.**

<!-- table: models models-rtx5060 -->
| | clanker | llama.cpp, flash off | llama.cpp, flash on | Clanker is |
|---|--:|--:|--:|---|
| Reading 512 tokens | **6,294.7** | 4,955.5 | 5,653.4 | ahead |
| Reading 3,500 tokens | **5,075.8** | 3,254.3 | 4,960.4 | ahead |
| Writing, after a short prompt | **134.0** | 126.2 | 131.6 | level |
| Writing, after 512 tokens | **132.2** | 120.7 | 124.5 | ahead |
| Writing, after 3,500 tokens | **120.8** | 108.5 | 111.9 | ahead |
<!-- /table -->

**Table 27. GTX 1650 SUPER: tokens a second, against the llama.cpp
that ollama 0.12.11 ships.**

<!-- table: models models-gtx1650s -->
| | clanker | ollama 0.12.11's llama.cpp, flash off | ollama 0.12.11's llama.cpp, flash on | Clanker is |
|---|--:|--:|--:|---|
| Reading 512 tokens | **850.3** | 297.9 | 318.8 | ahead |
| Reading 3,500 tokens | **647.1** | 229.4 | 278.8 | ahead |
| Writing, after a short prompt | **80.2** | 76.8 | 74.1 | ahead |
| Writing, after 512 tokens | **79.0** | 70.4 | 70.3 | ahead |
| Writing, after 3,500 tokens | **71.5** | 50.5 | 68.2 | ahead |
<!-- /table -->

**Table 28. AMD BC-250: tokens a second. The last of llama.cpp's columns
is the same model in the 4-bit format its prompt kernel is tuned for.**

<!-- table: models models-bc250 -->
| | clanker | llama.cpp, flash off | llama.cpp, flash on | llama.cpp, flash on, graphs | llama.cpp, flash on, graphs, Q4_K file | Clanker is |
|---|--:|--:|--:|--:|--:|---|
| Reading 512 tokens | **1,241.0** | 579.2 | 590.5 | 590.1 | 848.0 | ahead |
| Reading 3,500 tokens | **905.7** | 514.3 | 540.9 | 539.9 | 760.6 | ahead |
| Writing, after a short prompt | **121.2** | 92.6 | 101.9 | 107.4 | 108.6 | ahead |
| Writing, after 512 tokens | **117.6** | 83.5 | 100.9 | 106.5 | 106.9 | ahead |
| Writing, after 3,500 tokens | **100.9** | 58.1 | 91.8 | 97.8 | 97.9 | ahead |
<!-- /table -->

Clanker's median is the highest in every row. Four things belong beside
that. On the RTX 5060 after a short prompt the two sides' rounds overlap,
and the row is level. On the GTX 1650 the two prompt rows are against a
build that lacks the option its own log recommends for such a card, so they
say more about that build than about llama.cpp. On the BC-250 llama.cpp runs
with patches made for that card, without which it is slower or wrong there.
And it is one model, in contexts up to 4,096 tokens.

Speed is worth nothing if the text is wrong. Both sides continued eight
prompts by 64 tokens, always taking the likeliest. Two to four of the eight
were the same to the last token, depending on the card and on llama.cpp's
settings. Where the texts part, a third implementation in numpy, which does
not round, was asked as well. It chose clanker's token at every place, with
scores within 0.022 of clanker's. Most of those places are near ties. Two
prompts part where the tokens are not close; on the GTX 1650 the one of them
that was studied comes from llama.cpp's rounding of its inputs to 8 bits.

### 7.11 Computers

Twenty-four kernels were written once in clanker and once in plain C. The C
was built by gcc and by clang 18 at `-O3` for the processor at hand, with the
same rules for floats and no intrinsics. They ran on four processors, pinned
to one core, the sides taking turns, the median of 15 rounds. Twelve of them
were at hand while the compiler was worked on. The other twelve were written
after that work was settled, to see what it does to code it was not made on.
The two tables have both sets on the AMD processor, whose rounds spread the
least; the other three are in the published data.

**Table 29. AMD Zen 2 (the BC-250's processor): the twelve kernels at
hand, milliseconds.**

<!-- table: cpu cpu-kernels-znver2 -->
| | clanker | C, gcc | C, clang 18 | Clanker is |
|---|--:|--:|--:|---|
| crc32 | **0.610** | 1.824 | 1.916 | ahead |
| heapsort | **5.519** | 5.810 | 6.054 | ahead |
| mandel_f32 | 13.499 | **13.227** | 13.492 | behind |
| matmul_f32 | **0.246** | 0.399 | 5.093 | ahead |
| particles | 1.581 | 2.026 | **1.576** | level |
| fir_i16 | 3.106 | **2.879** | 2.991 | behind |
| xtea | 1.526 | 1.468 | **1.461** | behind |
| sieve | 2.270 | 2.410 | **2.238** | level |
| saxpy | **1.579** | 1.697 | **1.579** | level |
| hist | 1.746 | **1.745** | 1.746 | level |
| nbody_f64 | **0.830** | **0.830** | 3.317 | level |
| mix64 | **1.776** | 2.030 | 1.834 | ahead |
<!-- /table -->

**Table 30. AMD Zen 2: the twelve written afterwards, milliseconds.**

<!-- table: cpu cpu-unseen-znver2 -->
| | clanker | C, gcc | C, clang 18 | Clanker is |
|---|--:|--:|--:|---|
| mvt_f32 | **1.934** | 37.186 | 32.257 | ahead |
| dmatmul_f64 | **0.263** | 0.591 | 2.543 | ahead |
| conv2d_f32 | 0.364 | **0.344** | 0.364 | behind |
| cov_f64 | **1.396** | 8.955 | 9.896 | ahead |
| pdist_f32 | 2.684 | **1.587** | 2.713 | behind |
| jacobi_f32 | 0.356 | **0.283** | 0.441 | behind |
| tri_f64 | 20.237 | 32.048 | **14.999** | behind |
| cond_f32 | **42.307** | 42.994 | 43.988 | level |
| imatmul_i32 | 0.925 | **0.360** | 0.924 | behind |
| recur_f64 | **5.708** | 8.831 | 5.948 | ahead |
| horner_f64 | **0.045** | 0.295 | 0.427 | ahead |
| firf_f32 | **0.077** | 0.813 | 1.725 | ahead |
<!-- /table -->

A chain of float sums may not be reordered, because that changes the answer.
In several kernels of that kind clanker is far ahead of both C compilers and
gives the same answer. It is also behind in places: `imatmul_i32`, a product
of whole-number matrices, takes 2.2 to 4.1 times as long as gcc's on the four
processors, level with clang's. A caution about clang's column: it is LLVM 18
and clanker uses LLVM 21, so a difference between the two can be the three
versions and not clanker.

### 7.12 Where clanker loses

Stated together, so that no table has to be read for them. On
microcontrollers:

- **Drivers against hand-written bare C.** This is the area with the
  most rows behind (Table 2). About a third of them are within 10%.
- **Firmware size built for speed** against bare C (Table 14).
- **Stack depth in certificate checks,** and RAM in the TLS client
  (Tables 11 and 13).
- **Some signal-processing kernels,** and code size in that area
  (Section 7.2).
- **TCP over WiFi** on the Pico 2 W, behind the vendor's lwIP.
- **Software floating point:** double arithmetic on the ESP32-S3 is
  behind GCC's library for add, subtract and compare, and the two float
  kernels on the RP2040, which has no float unit, are 1.4 and 1.6 times
  as slow as C on the Pico SDK.
- **Int8 inference** against ESP-DL, Espressif's library with
  hand-written assembly, on both detection models that were run, and by
  the most on the larger one.
- **Small chips:** two of five firmwares on the Arduino Uno are larger
  than C (Table 17).

On the other three:

- **Circuits on the Cyclone IV:** slower than the best Verilog flow on
  five of fourteen and larger on two (Tables 18 and 19).
- **Short kernels on a graphics card,** by 2 to 12% on the BC-250
  (Table 25), and two of ten at full size there, by 5 and 6% (Table 22).
- **Whole-number matrix products on computers,** by 2.2 to 4.1 times against
  gcc, and several float loops by up to 1.7 times (Section 7.11).
- **A 64-bit hash on the oldest of the four processors,** the Core i7-3770,
  by 1.7 times against gcc.

## 8. Limitations and threats to validity

- **One developer, one set of hardware.** Every number is from one lab,
  with one board, card or computer of each kind. Nobody else has
  reproduced a result. The compiler can be downloaded, and the examples
  built with it. Its source, the benchmarks' scripts and the raw runs are
  not public at the time of writing, so a reader cannot yet repeat a
  measurement.
- **One author wrote both sides.** Clanker and the C, Rust, Verilog,
  CUDA and HIP versions it is measured against were written by the same AI model
  (Section 11), each reviewed against the others. They follow each library's
  documented use, and Rust appears in a safe and a hand-tuned form, but
  an expert in either might do better.
- **Benchmarks shaped the compiler.** Several of its improvements were
  found by studying these kernels. They are general rules, each with its
  own tests, but the kernels are no longer an independent sample.
- **Coverage is uneven.** Only the chips marked supported in Table 1
  pass the full device tests (the ATmega32U4's I2C test without a byte
  read); the others have fewer drivers. WiFi exists
  for one radio, the Pico 2 W's. The network stack's own figures are
  taken with frames in memory, not on a wire.
- **The language is small on purpose, and the tools are young.** No
  generics, lambdas or function pointers; no debugger information; no
  low-power modes; and the compiler stops at the first error. It runs on
  Windows and Linux, and not on a Mac.
- **Circuits have run on one chip, and not at speed.** The examples ran
  in one EP4CE6 on its inner oscillator, at about 17 MHz, and used none
  of the board's pins. Their clock rates are Quartus's and nextpnr's
  reckoning. The examples are small, and were at hand while the synthesis
  was tuned; Section 7.8 has a second set that was not. The iCE40's cells have not been in a chip.
- **Graphics cards: three, each in one computer.** Two were shared with
  other work or a screen, and one is a laptop's. The kernels are small. One
  language model was raced, with one text at a time.
- **Computers: one core, and data that mostly fits in the cache.** The array
  kernels measure code more than memory, and nothing uses a second thread,
  which the language does not offer there. The laptop was in use during its
  race, and its rounds moved by up to half.
- **Emulators are a convenience, not evidence.** Tests run in QEMU,
  Renode and other models first. The repository keeps every run, well
  over a thousand, most of them on a board, and its index says which
  were on an emulator.

## 9. Related work

**One language for several kinds of hardware.** Lime [20] compiled one
Java-like language to processors, graphics cards and FPGAs, and is the
nearest to clanker in aim. OpenCL [21] gives one C dialect to processors,
graphics cards and, through high-level synthesis, FPGAs. Neither is a
language for firmware with nothing under it.

**C with a vendor SDK and an RTOS** (FreeRTOS [8], Zephyr) is the
practice clanker is measured against. Its strength is reach: every chip
and every device has C support on the day it ships. Clanker cannot match
that; adding a chip means writing its drivers.

**Rust** brings memory safety without a collector, and Embassy [9]
brings tasks as futures on one stack. Clanker takes a different
trade: no heap and no lifetimes to write, at the price of the
abstractions (generics, closures, traits) that Rust's libraries are
built from. smoltcp [10], embedded-tls and RustCrypto [11] are the Rust
libraries measured here. RTIC is the closest relative of clanker's
tasks: fixed priorities, with shared resources analysed when the program
is built.

**Languages with the hardware inside.** nesC [12] made tasks and events
part of a C dialect for sensor networks and analysed their races when
the program was compiled. Ada with the Ravenscar profile and SPARK give
static tasks and proofs. Clanker's `registers` blocks resemble the
record representation clauses of Ada and the generated register types of
Rust's svd2rust, as a language form instead of a generator's output.

**Languages for circuits.** Chisel [13], SpinalHDL and Amaranth build a
circuit by running a program in a host language, and Clash [14] gives
Haskell functions a meaning as hardware; all of them write Verilog or
VHDL for another synthesizer. High-level synthesis takes C and picks the clock
each operation falls in. Handel-C gave each assignment a clock, and Kiwi
made circuits of C# threads [15]. Clanker is nearest to the synchronous
languages (Lustre [16], Esterel): a program is a step, and the programmer says
what is in it. What is unusual is the rest of the way down: the same
compiler makes the chip's cells. yosys [7] with ABC [17] is the open
synthesizer that all such work is measured against, and it is here too.

**Languages for graphics cards.** CUDA [22] set the model that clanker's
kernels follow, items in groups with a shared memory, and HIP is AMD's
counterpart. Halide [23] parts what is computed from the order it is
computed in, and Futhark [24] makes kernels from functions over arrays.
Clanker does neither: a kernel is as the programmer wrote it.

**Other compiled languages for microcontrollers** (Zig, TinyGo, Nim)
bring a general language down to small chips and keep C's model of the
hardware. **MicroPython** and its relatives interpret; clanker compiles.

**Libraries compared against:** lwIP [18], mbedTLS [19], CMSIS-DSP and
CMSIS-NN, Espressif's esp-dsp and ESP-DL, Monocypher, micro-ecc.

## 10. Status and availability

Clanker is an alpha. Its compiler is proprietary and free to use,
and its source is not published. It is written in clanker (Section 6.1). Before a release an acceptance run builds
and tests on a PC, in emulators, on the boards and from an installed
package. The documentation site's benchmark pages are generated from the
same data as this paper's tables.

The seven microcontrollers marked supported in Table 1 and the Cyclone IV E
are supported. Graphics cards and computers are previews. The inference
engine of Section 7.10 is not part of clanker's package and is not
published.

## 11. Who made this

Clanker is the work of Nicolas Houghtaling of VoodooMods LLC, who created
the language and led its design. Houghtaling set its goal, a language as
simple as C# that is measured against C and Rust on real boards, and the
engineering rules everything in it had to meet: no change that is slower
than what it replaces, every loss published, no claim that a board has
not shown. The benchmark method is Houghtaling's too: what to compare
against, fixed baselines, and raw runs kept so that a skeptic can check
them.

The design decisions were made the same way. Houghtaling decided what
the language and its libraries should cover, from the `switch`
statement, text without a heap and interrupts by edge to the network
stack, TLS, the camera work and the steps to FPGAs, graphics cards and
computers; chose the hardware; built and ran the lab that the figures here
were measured in; and reviewed the results and what is published about them.

The implementation was written by Claude, an AI model made by Anthropic,
working under that direction: the compiler, the libraries, the
benchmarks on every side, the documentation and this paper.
Where the direction left a technical choice open, Claude made it and
wrote down why. Section 8 says what that means for the measurements:
nearly all of the code compared here has one author. Clanker is not a product of Anthropic and is not
endorsed by it.

## References

1. E. Rescorla, "The Transport Layer Security (TLS) protocol version
   1.3," IETF, RFC 8446, Aug. 2018.
2. Y. Nir and A. Langley, "ChaCha20 and Poly1305 for IETF protocols,"
   IETF, RFC 8439, Jun. 2018.
3. A. Langley, M. Hamburg, and S. Turner, "Elliptic curves for
   security," IETF, RFC 7748, Jan. 2016.
4. H. Krawczyk and P. Eronen, "HMAC-based extract-and-expand key
   derivation function (HKDF)," IETF, RFC 5869, May 2010.
5. M. Thomson, "Example handshake traces for TLS 1.3," IETF, RFC 8448,
   Jan. 2019.
6. C. Lattner and V. Adve, "LLVM: A compilation framework for lifelong
   program analysis & transformation," in *Proc. Int. Symp. Code
   Generation and Optimization (CGO)*, Palo Alto, CA, USA, 2004, pp.
   75–86.
7. D. Shah, E. Hung, C. Wolf, S. Bazanski, D. Gisselquist, and M.
   Milanović, "Yosys+nextpnr: An open source framework from Verilog to
   bitstream for commercial FPGAs," in *Proc. IEEE Int. Symp.
   Field-Programmable Custom Computing Machines (FCCM)*, 2019, pp. 1–4.
8. FreeRTOS, "FreeRTOS: Real-time operating system for
   microcontrollers." [Online]. Available: https://www.freertos.org
9. Embassy contributors, "Embassy: The next-generation framework for
   embedded applications." [Online]. Available: https://embassy.dev
10. smoltcp contributors, "smoltcp: A standalone, event-driven TCP/IP
    stack." [Online]. Available: https://github.com/smoltcp-rs/smoltcp
11. RustCrypto contributors, "RustCrypto: Cryptographic algorithms
    written in pure Rust." [Online]. Available:
    https://github.com/RustCrypto
12. D. Gay, P. Levis, R. von Behren, M. Welsh, E. Brewer, and D. Culler,
    "The nesC language: A holistic approach to networked embedded
    systems," in *Proc. ACM SIGPLAN Conf. Programming Language Design
    and Implementation (PLDI)*, 2003, pp. 1–11.
13. J. Bachrach *et al.*, "Chisel: Constructing hardware in a Scala
    embedded language," in *Proc. 49th Annu. Design Automation Conf.
    (DAC)*, 2012, pp. 1216–1225.
14. C. Baaij, M. Kooijman, J. Kuper, A. Boeijink, and M. Gerards,
    "CλaSH: Structural descriptions of synchronous hardware using
    Haskell," in *Proc. 13th Euromicro Conf. Digital System Design
    (DSD)*, Lille, France, 2010, pp. 714–721.
15. D. Greaves and S. Singh, "Kiwi: Synthesis of FPGA circuits from
    parallel programs," in *Proc. 16th IEEE Int. Symp.
    Field-Programmable Custom Computing Machines (FCCM)*, 2008, pp.
    3–12.
16. N. Halbwachs, P. Caspi, P. Raymond, and D. Pilaud, "The synchronous
    data flow programming language LUSTRE," *Proc. IEEE*, vol. 79, no.
    9, pp. 1305–1320, Sep. 1991.
17. R. Brayton and A. Mishchenko, "ABC: An academic industrial-strength
    verification tool," in *Proc. Int. Conf. Computer Aided Verification
    (CAV)*, LNCS vol. 6174, 2010, pp. 24–40.
18. A. Dunkels and contributors, "lwIP: A lightweight TCP/IP stack."
    [Online]. Available: https://savannah.nongnu.org/projects/lwip/
19. Mbed TLS contributors, "Mbed TLS." [Online]. Available:
    https://github.com/Mbed-TLS/mbedtls
20. J. Auerbach, D. F. Bacon, P. Cheng, and R. Rabbah, "Lime: A
    Java-compatible and synthesizable language for heterogeneous
    architectures," in *Proc. ACM Int. Conf. Object Oriented Programming
    Systems Languages and Applications (OOPSLA)*, 2010, pp. 89–108.
21. J. E. Stone, D. Gohara, and G. Shi, "OpenCL: A parallel programming
    standard for heterogeneous computing systems," *Computing in Science &
    Engineering*, vol. 12, no. 3, pp. 66–73, 2010.
22. J. Nickolls, I. Buck, M. Garland, and K. Skadron, "Scalable parallel
    programming with CUDA," *ACM Queue*, vol. 6, no. 2, pp. 40–53, 2008.
23. J. Ragan-Kelley, C. Barnes, A. Adams, S. Paris, F. Durand, and S.
    Amarasinghe, "Halide: A language and compiler for optimizing
    parallelism, locality, and recomputation in image processing
    pipelines," in *Proc. ACM SIGPLAN Conf. Programming Language Design and
    Implementation (PLDI)*, 2013, pp. 519–530.
24. T. Henriksen, N. G. W. Serup, M. Elsman, F. Henglein, and C. E. Oancea,
    "Futhark: Purely functional GPU-programming with nested parallelism and
    in-place array updates," in *Proc. ACM SIGPLAN Conf. Programming
    Language Design and Implementation (PLDI)*, 2017, pp. 556–571.
25. G. Gerganov and contributors, "llama.cpp: LLM inference in C/C++."
    [Online]. Available: https://github.com/ggml-org/llama.cpp
26. Ollama contributors, "Ollama." [Online]. Available:
    https://github.com/ollama/ollama

## Appendix A. Where a number comes from

Each published number is kept with the line of the write-up it was copied
from, and with the name of the raw run behind it: what it ran on, its
settings, the versions of both sides, and every round. Two scripts hold this
together. The first compares each number with its line, and the site is not
built if they differ; the second compares this paper's tables with the same
data:

```text
python tools/site/check_numbers.py
python tools/paper.py --check
```

The sources of the benchmarks, for every side, are kept with the runs.

## Appendix B. How this paper's tables are made

No table in this paper is typed. Each sits between two comments in the
source, and `tools/paper.py` writes it from the files in
`docs/benchmarks/data/`, which hold each number with the line of the
write-up it came from.
