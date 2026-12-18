# Known limitations

What clanker does not do, has not been shown to do, or does worse than
the alternatives, as of 2026-12-17 (version 0.1.0rc1). Each line here
is something measured or checked; where a number is given, the run that
gave it is named in the benchmarks' write-ups.

This is an alpha. The language may change between 0.x versions in ways
that stop a program compiling; each such change is listed in
`CHANGELOG.md`. It does not silently change what a program means.

## What runs where

| Chip | Standing | Shown on |
|---|---|---|
| ESP32-S3 | supported | the board: every test suite and benchmark |
| STM32H7 (H743) | supported | the board: every test suite and benchmark |
| RP2350 (Pico 2 W) | supported | the board: every test suite and benchmark |
| ESP32 (WROVER) | supported | one board, a Freenove ESP32-WROVER: the language's tests, every on-chip suite the chip has, external RAM, the comparison with C |
| RP2040 | supported | two boards. One whose make is not known: the language's tests, every on-chip suite the chip has, the comparison with C. The CANBed Dual: console, pins, time, alarm, tasks, I2C and its CAN bridge |
| ATmega328P | preview | an Arduino Uno R3: console, time, an interrupt, a pin. In simavr only: the clock and the alarm, pin interrupts, tasks, settings in the EEPROM, I2C and SPI with nothing on their wires |
| ATmega32U4 | supported, with one thing not shown: a byte read over I2C | two boards. An Arduino Leonardo: USB console, time, an interrupt, a pin. A CANBed (Longan Labs' board with the chip): the language's tests, and a passing test for each device a supported chip has, I2C's with no byte read |
| CH32V003 | experimental | **a software model of the chip only; no board has run it** |
| ESP32-P4 | preview | one board (revision 3.2 of the chip): the language's tests, every on-chip suite the chip has, the comparison with C. A preview still: the board's make is not known, so it has no board file |
| ESP8266 | preview | one board (an ESP8266MOD module): console, clock, pins, alarm, tasks; the language's tests |
| nRF52840 | supported | one board (a nice!nano's copy): the language's tests, every on-chip suite the chip has, the comparison with C |

What the three words mean: **supported**, all of this on a board: the
language's tests pass; the console, pins and their interrupt, time, the
alarm, tasks, UART, I2C, SPI, PWM, ADC and settings in flash each have
a test that passes; a board file's pins were tried and the chip's
first-program page was followed on it; the chip was measured against C;
and the acceptance run has the board's steps. One supported chip has a
test that is short of that: the ATmega32U4's I2C test checks writes on
the chip and no read (below). DMA, I2S, LED strips, CAN
and radios are extras a supported chip may not have: the list below
says which has what. **preview**, startup, console, pins, time and interrupts
have run on a board, and the language's tests on a board or in a model
of the chip; **experimental**, a model of the chip only.

- **Not every chip has every device.** The CH32V003 has pins and time.
  UART, SPI, I2C, PWM, ADC and settings kept on the chip are on the
  seven supported chips, the ESP32-P4 and the ATmega328P (which has no
  UART beyond its console; the ATmegas keep settings in their EEPROM); DMA, LED strips and I2S on the ESP32-S3, the STM32H7 and the
  RP2350, not the RP2040, the ESP32 or the nRF52840.
  CAN is on the S3 and the H7 (one controller, tested alone).
- **The ATmega32U4 is supported with one thing not shown: no byte has
  been read over I2C on a chip.** It was labelled supported on
  2026-12-15 with that known. On a CANBed
  with the chip and nothing wired (2026-12-15), at `-O 2` and `-O s`:
  the language's cases 105 of 105, the clock and the alarm 22 checks,
  pin interrupts 35, tasks 36 and a stack found too small, PWM 55, the
  analog inputs 14, settings in the EEPROM 38 and kept across a load,
  SPI 20 and 11 more with the board's CAN controller answering, the
  UART 24, I2C 14 and 44 more against a device the program plays.
  What those did not show:
    - **I2C has read no byte on a chip.** The other chips' I2C tests
      play the device themselves, on pins nothing is wired to: the
      program pulls the data wire low when a device would. An ATmega's
      I2C takes its pins from the port and the chip has no pull down,
      so a program there can only stop holding the wire up, and a wire
      the chip has just driven low then stays low. That is enough to
      acknowledge a byte that ends in a 0, so writes are checked on
      the chip (the address, every bit of each byte, a byte
      acknowledged and one refused, a second start, the stop, 44
      checks). It can't acknowledge the address of a read, which ends
      in a 1, so no byte was read. Reads have run in simavr only (30
      checks, with a memory and a device that refuses), and there
      against a model of the chip's I2C written for the test from the
      datasheet's tables, as the driver was, because simavr's own
      reports states the chip doesn't. The first read from a device on
      a board's wires is still to be seen: if yours fails, that is
      where to look.
    - **The UART's two halves were checked apart,** no wire joining
      them: the sender's pin read back bit by bit, and the receiver
      hearing nine byte values made on its own pin, with its handler, a
      missing stop bit, a break and a wrong check bit. A byte lost for
      want of room has run nowhere (simavr's UART loses none).
    - **SPI's input** was read from the CAN controller only, at 125 kHz
      to 8 MHz in modes 0 and 3; with no device the input reads its
      pull. There is no CAN driver for that controller: the test talks
      to it and no more.
    - **The analog inputs' full scale is the supply.** The chip's own
      2.56 V reference is not offered (on the CANBed it read the same
      as the supply) and neither is its temperature sensor.
    - **PWM:** two pins on a counter with five frequencies (61 Hz to
      62.5 kHz) and one pin on a 16-bit counter with any frequency from
      1 Hz. The chip's other counters are the clock's and not used.
    - **Tasks:** 7 at most, each stack from 96 bytes (192 where a task
      gives none), a channel of 8 numbers. Handlers run on the stack of
      the task they interrupt. A program with tasks has no `TickEvery`.
    - **A pin's change as an interrupt** is for port B's pins, PD0 to
      PD3 and PE6; the chip's other pins can't ask.
    - **7 of the language's cases don't fit** in the chip's 28 KB at one
      level or both, and 4 use floats, which the AVRs don't have.
    - **The Arduino Leonardo's board file** ran on a Leonardo on
      2026-12-13, before these drivers. The CANBed has no board file:
      of its pins only the CAN controller's select is known (PB0, found
      by trying on the board).
- **The ATmega328P shares the ATmega32U4's code and has run less of
  it.** In simavr, an emulator of the chip: the language's cases 105 of
  105, the clock and the alarm, pin interrupts, tasks, settings in the
  EEPROM, SPI with its output wired to its input, and I2C as on the
  ATmega32U4. Not run for this
  chip at all: PWM and the analog inputs. None of it has run on an Uno,
  which was not connected. It has no 16-bit PWM pin (its 16-bit counter
  is the clock) and no UART beyond the console.
- **The ESP32 became supported on 2026-12-14, on one day's evidence.**
  Its devices' tests ran on one Freenove ESP32-WROVER board with nothing
  wired to it: each device hears or reads itself inside the chip, so no
  signal was checked on a wire, and none was compared with ESP-IDF's
  drivers. Not checked: `AdcTemperature`'s conversion to degrees (the
  sensor's reading moves the right way; its scale is taken from other
  people's code), and settings in flash while external RAM is in use,
  which was tried once by hand and has no suite. A program runs on one
  of the chip's two cores, and the radio has no driver. The NodeMCU-32S
  board file has not met its board. Against C on ESP-IDF the two sides
  are not on equal ground: the C runs from flash on the second core,
  clanker from RAM on the first ([benchmarks](https://clankerlang.dev/benchmarks/language/)).
- **Half of a WROVER's external RAM is out of reach.** The module's part
  holds 8 MB; the ESP32 shows a program 4 MB of external RAM at a time,
  and clanker gives a program that first 4 MB. Switching which part is
  shown (ESP-IDF's himem) is not there. An ESP32-S3 module's 8 MB is all
  there at once.
- **The RP2040 became supported on 2026-12-14, on one day's evidence.**
  Its devices' tests ran on one board with nothing wired to it: each
  device hears or reads itself inside the chip (a UART looped back, an
  SPI's loop and a pin's pull, the converter on a pull and on the
  chip's temperature sensor), so no signal was checked on a wire, and
  none of them was compared with the Pico SDK's drivers. They have not
  run in the model of the chip. The Raspberry Pi Pico's board file has
  not met a Pico.
- **Floats on the RP2040 are software, and slower than the Pico SDK's.**
  The chip has no float unit. clanker's float routines are written in
  clanker; the SDK's are hand-written assembly in the chip's ROM, and
  the two float kernels measured take clanker 1.4 and 1.6 times as long
  ([benchmarks](https://clankerlang.dev/benchmarks/language/)). The ESP8266 has the same routines; they
  were not timed there. The C programs of that page's size table were
  built and not run: nothing reads their console on the bench, and they
  stop in the model of the chip.
- **An RP2040 program runs from RAM**, so its code counts against the
  chip's 264 KB, and four of five small programs built for size use
  more RAM than the same in C on the Pico SDK, which runs from flash.
- **Settings in flash on the RP2040 are at a fixed place**, the 8 KB
  below the console's at 0x1EE000 of a 2 MB flash chip. A board with a
  smaller flash chip can't keep settings, and nothing stops a program
  larger than 1.9 MB from overlapping them.
- **A pin's change as an interrupt** (`PinWatch`, `PinEdge`) is on the
  S3, the ESP32, the H7, the RP2350, the RP2040, the ESP32-P4, the
  nRF52840, the ESP8266 (not its GPIO 16) and the two ATmegas (on the
  ATmega328P in simavr only). The CH32V003 has no pin
  interrupts yet. On the Pico 2 W `PinEdge` has run
  in the emulator only (the board was not connected when it was added);
  the RP2040 shares its code and ran it on the board.
- **Board files not tried on a board:** the Arduino Nano and the
  NodeMCU-32S. Their pins are from the boards' papers. A board file's
  `tried` line says what was.
- **Tasks run on one CPU** on the ESP32 and the ESP32-P4. Both cores
  are used on the S3 and the RP2350 only.
- **No floats and no tasks on the CH32V003.**
- **The ESP32-P4 and the ESP8266 were ported in a day (2026-12-14) and
  have run on one board each.** Neither has an emulator here: every
  test of theirs is on the board. Neither has a board file (the boards'
  makes are not known, so no pin has a name: a program gives GPIO
  numbers) or an example. The ESP8266 has pins, time, an alarm and
  tasks, none of the other devices, and no comparison with C.
- **The ESP32-P4 has its devices and is still a preview.** UART, I2C,
  SPI, PWM, the ADC and settings in flash each pass a test on the one
  board, with nothing wired (each device hears or reads itself, on a pin
  the test finds free), and the chip was measured against C on ESP-IDF
  ([benchmarks](https://clankerlang.dev/benchmarks/language/)). What it lacks of "supported" is a board
  file with tried pins. Unexplained on that board: once, one of its
  timers stopped counting, so that every program that waits hung,
  until a test program turned the timer's clock on and reset it; the
  cause was not found and it could not be made to happen again. Nothing
  checked the ADC's readings beyond a pin pulled up and down. In time
  C on ESP-IDF is ahead in five of eight kernels, because of the clock
  (next).
- **The ESP32-P4 runs at 200 MHz, not its 400,** on one of its two
  cores, with its code and data in the upper 512 KB of the chip's RAM.
  Not there: the step to 400 MHz (which needs the core's supply set from
  the chip's fuses first), the second core, PSRAM, code run from flash,
  the chip's loop and vector instructions, MIPI, Ethernet and USB
  beyond the console. For revision 3 of the chip and later; earlier
  ones have another memory map. `console_wait=open` does not help after
  a load by esptool: esptool still has the port open when it restarts
  the chip, the wait ends at once, and a line printed at the start is
  gone before a terminal is there. The page for the chip restarts it
  from the terminal. The console on UART 0 has not been
  tried (the board's socket is the chip's own USB).
- **The ESP8266 has no WiFi.** Its radio needs Espressif's libraries,
  which are not linked. Also not there: SPI, I2C, the ADC, PWM, deep
  sleep, writing to flash, and its watchdog (turned off). A `float` is
  software and slow: each operation goes through the `double` routines
  (a Mandelbrot kernel that takes 6.3 s here). Code runs from 32 KB of
  RAM where it fits and from flash otherwise, where the first megabyte
  of flash is the most it can be and one function can be 256 KB at
  most. Constants and texts are in the 80 KB of data RAM either way: the
  chip reads flash a word at a time only. The console is at 74,880
  baud, the speed of the ROM's own messages with the module's 26 MHz
  crystal.
- **The nRF52840 was ported in a day too (2026-12-14), on one board,**
  with no emulator here, and became supported the same day on that
  one board's evidence. Its radio is not driven: no Bluetooth, no
  Thread. Its devices' tests ran with nothing wired: each device hears
  or reads itself inside the chip, so no signal was checked on a wire.
  Not tried at all: UART parity and two stop bits, UART 0, SPI 0 and 1,
  the second I2C, PWM channels after the first. A byte arriving on the
  UART is counted when the chip says it came, which the chip's manual
  says can be a moment before the byte is in memory; no test showed a
  wrong byte and none looked for one. A pin watched for one change
  also runs its handler at the other (the handler is told which). Timers 3
  and 4 belong to the library (the UARTs' counts, the pulse counter).
  Its three small firmwares are larger than the least C that does the
  same ([benchmarks](https://clankerlang.dev/benchmarks/language/)); that C is not Nordic's SDK, which
  was not on the computer. Also not there: the chip's low-power modes. A
  firmware needs Adafruit's UF2 boot loader and Nordic's radio code
  (the "SoftDevice") on the board, as these boards are sold: it starts
  at 0x26000 and leaves both alone, and a chip with neither is not
  handled. The USB console is turned on at the program's start if the
  socket has power then: a board plugged into a computer later has no
  console until its next restart. A program with neither the USB
  console nor a `Guard` that hangs leaves the board needing its reset
  pin touched to ground twice. The library uses all five of the chip's
  timers (the clock two, the alarm, tasks' sleeps, the guard) and two of
  its PPI channels: none is left for a program's own use, or for PWM
  made from a timer. The board file names the pins of the maker's
  pinout page, of which one has been tried; the LED's pin is not on
  that page and has no name.
- **WiFi is on the Pico 2 W only.** The S3's and the ESP32's radios are
  not driven. The H7 has no radio.
- **The CANBed Dual's CAN buses** pass frames between each other at
  20,000 and 50,000 bits a second, and not reliably above (none at
  500,000 in the acceptance run of 2026-12-14). The cause is not known;
  the board's termination has not been looked at.
- **The JSON and REST libraries have run on the PC only:** against a
  scripted network and over a Linux link with curl and Python. They
  build for the Pico 2 W and have not run on a chip.
- **Of the 96 examples, 38 have not run anywhere.** Those written on
  2026-12-14 for the XIAO, the ESP32, the RP2040, the Arduinos, the
  CH32V003 and the Pico 2 W's network were built and not run;
  `examples/README.md` says of each where it ran.
- **The camera and the int8 inference layers** are on the XIAO ESP32-S3
  Sense only, and Espressif's ESP-DL is 1.56 times faster on the
  pedestrian model.

## FPGAs

The Cyclone IV E is supported and the iCE40 is a preview.
[Clanker for FPGAs](docs/fpga/index.md) says what those words cover.
What is missing or not shown:

- **No program has driven a board's own pins.** Every example has run in
  an EP4CE6E22, on the chip's inner oscillator at about 17 MHz, with its
  outputs compared inside the chip. There is no board file in the
  repository: yours has to be written from your board's papers.
- **One chip of one family.** Nothing has run in another Cyclone IV E,
  and nothing for the iCE40 has been loaded into a chip at all.
- **`clanker fpga build` is for the Cyclone IV E only.** For an iCE40,
  `clanker fpga netlist` writes the cells and you run nextpnr yourself.
- **Clock rates are the placing tools' reckoning** (Quartus's and
  nextpnr's) and not measured by running a circuit that fast.
- **The chip's larger parts are not used.** An array is registers and not
  block RAM, a product is sums and not a multiplier, and there is no PLL
  and no pin that is both in and out.
- **One clock.** The whole circuit runs from the board's crystal.
- **Nothing moves a register through logic.** How work is spread over
  clocks is as the program has it
  ([Work over several clocks](docs/fpga/timing.md)).
- **A circuit is gone when the power is.** Clanker doesn't write a
  board's start-up flash.
- **Not everything is a circuit:** no floats, text, recursion, or loops
  whose end can't be shown. Some integer programs are refused as too
  large.
- **A register that no output depends on is kept** in the netlist.
  Quartus takes it out; nextpnr doesn't, so on an iCE40 it costs logic.
- **Making the cells is slower than Quartus's own synthesis:** from a
  second to almost two minutes for the examples, and more for a program
  with large products in it.
- **Placing needs the maker's tool.** Quartus Prime Lite for a Cyclone;
  the builds were made with version 25.1 on Windows.

## GPUs

New on 2026-12-16, and a preview. [Clanker on a GPU](docs/gpu/index.md)
says what it does. What is missing or not shown:

- **Three cards.** An AMD BC-250 (gfx1013) and, from NVIDIA, a GTX 1650
  SUPER and an RTX 5060 Laptop. The code for sm_75 should run on later
  NVIDIA cards, as NVIDIA says PTX does; no other card has been tried.
- **AMD on Linux only.** NVIDIA runs on Linux and Windows.
- **Races between items are not found.** Two items that use one element
  without a `Barrier()` or an atomic compile, and can give wrong numbers
  on one card and right ones on another: it happened in our own kernels.
- **A kernel that doesn't end** is stopped by the driver at best. On a
  card that also drives a screen, keep each run well under a second.
- **No textures, no graphics, no type for half floats** (they are read,
  written, and multiplied and added two at a time in a `uint`, by
  built-in functions), and one GPU at a time.
- **Short kernels cost more.** A kernel that runs for a few microseconds
  took 2 to 12% longer than HIP's on the BC-250, which is what the checks
  at its start cost there.
- **A clanker program starts kernels on NVIDIA cards only.** For an AMD
  card `clanker gpu build` writes the kernels' file (`.co`, with a `.json`
  beside it), and your own program has to load and start it through ROCm's
  HSA runtime.
- **The `Gpu` library does not check `Beside`.** A kernel added with it
  that writes what a later step reads, or reads what one writes, is not
  refused, and its results depend on timing.
- **The language model** ([what it runs](docs/gpu/language-model.md)) takes two
  families of model, one text at a time, and the whole model has to fit in the
  card's memory. The race against llama.cpp ran one model, in contexts up to
  4,096 tokens.

## Computers

New on 2026-12-16, and a preview. [Clanker on a computer](docs/cpu/index.md)
says what it does. What is missing or not shown:

- **Linux on x86-64 and 64-bit Arm, Windows on x86-64.** Windows on Arm is
  refused. Four computers have run it: a BC-250 (Zen 2), an i7-3770, a Core
  7 240H and a Raspberry Pi 5.
- **A `.exe` is not signed.** SmartScreen may warn before it runs on another
  PC, and Smart App Control, where it is on, may refuse it.
- **One thread, no heap, no environment variables and no network.** Files are
  read, written and listed, and not deleted or renamed.
- **It is slower than the better of clang and gcc in places,** by up to 1.71
  times on the twelve kernels and by more on integer matrix products:
  [the measurements](https://clankerlang.dev/benchmarks/cpu/).
- **No debug information and no unwind tables.**
- **The Gui library** draws its own widgets: no screen reader can read them,
  and right-to-left text and scripts that join their letters are not drawn
  right. Windows 10 version 1703 or later. On Linux it speaks X11,
  tried under WSLg only: not under a desktop of its own, and moving and
  resizing a window there by hand has not been tried. On Windows, dragging,
  resizing, snapping and copying to other programs by hand have not been
  tried either.
- **The Sound library plays, and does not record:** two channels of 16 bits.
  On Linux it needs PipeWire or PulseAudio on the same computer.

## Where clanker loses

Published as measured; the write-ups have the tables.

- **Arithmetic the chip has no instruction for.** On the ESP32-S3,
  `long / long` takes 1.5 times as long as GCC's library routine, a
  64-bit number from a float or double about 1.7 times, and
  `float / float` 1.6 times. On the H7, `long / long` is 13% slower.
- **Bare firmware built for speed is larger than C's:** 2.3 times on the
  H7, 54% on the S3. Built for size it is smaller on both.
- **Stack in the crypto code:** 4.7 to 5.6 KB for a signature or a
  certificate check, against about 2 KB for mbedTLS (which also takes a
  heap, which clanker doesn't) and under 1 KB for micro-ecc.
- **Ed25519 and X25519 built for size:** Monocypher is faster, by 10%
  to 20% for an X25519 shared secret on the S3 and the H7 and by 6% to
  14% for an Ed25519 check on all three boards. On the Pico 2 its
  X25519 is faster at both levels (6% built for speed, 26% for size).
  Built for speed, clanker is the faster on the S3 and the H7.
- **AES-GCM in software:** mbedTLS's table version is faster on the
  Pico 2. Clanker's is constant-time; the table version is not.
- **TLS built for speed adds the most flash** of the three clients
  measured on the Pico 2 W (110 KB against 74 KB and 84 KB). Built for
  size it adds the least.
- **TCP over WiFi** was about 11% behind the Pico SDK's lwIP when last
  measured.
- **On the Arduino Uno,** two of five programs are larger than avr-libc
  C's: one with a timer interrupt by 42%, one of 64-bit arithmetic by
  6%.
- **A task woken on the same core,** built for size on the S3, is 3%
  behind Embassy.
- **PWM on the S3** is a tie with bare C in time and larger in flash
  (7,260 bytes against 5,568 built for speed).

## The language

- **No heap, no classes, no `new`.** Everything is static or on the
  stack. This is on purpose.
- **A `string` never changes, and never grows.** It is a text from the
  program's source, as a value. There is no `+` on strings and no
  string that is built on a heap: a text put together while the program
  runs goes in an array the program declares, filled with `Text.Add`,
  which refuses what doesn't fit.
- **`$"..."` is not a value.** It is written out piece by piece by the
  function it is given to, so it can't be kept in a variable or
  returned. It takes whole numbers, bools, characters and text: no
  floats, no lowercase hexadecimal, and an enum only as its number.
- **On the AVRs and the CH32V003, `PrintInt` and `PrintLong` are two
  routines.** A program that calls both, or prints a `long` in a
  `$"..."` beside an `int`, carries both. On the 32-bit chips every
  whole number goes through the one routine.
- **A `char` is one byte.** Text is bytes; UTF-8 passes through, and
  nothing counts or splits it by letter.
- **A string's index keeps its run-time check** unless the string is a
  constant: the bounds prover does not follow a string's length yet.
- **No generics, exceptions, properties, lambdas, `foreach` or `goto`.**
- **Floats can't be printed** except as a fixed-point number worked out
  by the program.
- **No maths functions** beyond `Min`, `Max` and `Abs`: no sine, cosine
  or square root.
- **Waiting for a handler needs its block.** The wait that can't miss
  its interrupt is `atomic { while (!flag) Wait(); }`. The same loop
  without the block still compiles, and sleeps for good if the interrupt
  comes between the test and the sleep and no other follows: the
  compiler does not refuse it. In a program whose tasks run on both
  cores, `Wait()` in a block is refused: a task waits with a `Signal`.
  The block's sleep has run on the ESP32-S3, STM32H7, RP2040 and
  ATmega32U4 boards and in every emulator; on the ESP32, the Pico 2 W, the ATmega328P
  and the CH32V003 only in the emulator or model (on the AVRs a `nop`
  follows the sleep for simavr's sake, which answers an interrupt an
  instruction later than the chip).
- **A channel between tasks carries one `uint`.**
- **The bounds prover does not follow** static variables or a struct's
  fields, so an index read from one keeps its run-time check.
- **A safety check that fails stops the program** with a report on the
  console. There is no way to catch it.

## The tools

- **The compiler runs on Linux and Windows, x86-64.** A package has
  everything it needs inside: Windows 10 or later, or Linux with glibc
  2.38 or later. It is not signed. Nothing has been
  built for or tried on macOS.
- **The compiler is proprietary.** Its source is not published.
- **Firmware for the ESP32, ESP32-S3, ESP8266 and the ATmegas needs GNU's
  linker** beside either: Espressif's or PlatformIO's toolchain, or avr-gcc.
- **No debugger information.** The compiler writes no DWARF, so a
  debugger shows addresses and function names but no source lines or
  variables. A failed check does say its file and line on the console.
- **`-O 0` is for reading the code it makes.** A firmware built with it
  is several times the size, and even a small one does not fit an
  ATmega328P, an ATmega32U4 or a CH32V003.
- **On Windows a build reserves 2.3 GB of memory** (RAM and page file
  together) while it runs, and uses a small part of it. Many builds at
  once need a page file for that; without it the compiler does not start.
- **One error at a time.** The compiler stops at the first error it
  finds and reports that one.
- **The compiler's tables have fixed sizes.** A program too large for one
  is refused with `this program is larger than the compiler takes`, and
  the message names what there was too much of. One thing inside another
  (brackets, operations in a row, statements, an array's braces) goes
  10,000 deep.
- **For an FPGA the tables hold a circuit that fills the chips tried,**
  an EP4CE6 or an iCE40 HX8K, and some that are twice that. A larger
  one, such as two 64-bit divisions in one clock or 2,000 registers, is
  refused with `this is more than clanker takes` and what there was too
  much of. The Cyclone IV E family has chips up to 18 times an EP4CE6:
  a circuit that needs one of those may be refused.
- **No `clanker flash` or `clanker run`.** A board is loaded with its
  maker's tool: esptool, a UF2 drive or picotool, OpenOCD, avrdude.
- **A bare firmware on an ESP32 or ESP32-S3 replaces ESP-IDF's boot
  loader** in flash. Write ESP-IDF's back before using ESP-IDF again.
- **A Pico program that never ends** can only be replaced by holding
  BOOTSEL while plugging in.
- **AVR firmwares link avr-gcc's libgcc,** so avr-gcc must be installed.
- **The emulators don't model everything.** QEMU has no model of some S3
  vector behaviour: its 40-bit sum `ACCX` does not come back as it was
  when it is read and written back, as a change of task does, so the
  two tests of vector work with an interrupt or a task in its middle
  report that check in QEMU and count it only on the board (where it
  passes). Renode has no cycle counter for the H7; the
  CH32V003's model counts instructions, not time, and was written for
  this project.
- **Three on-chip test sets run on boards only.** In picoem (the Pico 2 W
  and the RP2040) the SysTick counts only while a core runs, so a task's
  `Sleep` never ends there: the Pico's tasks and task-stack sets. And
  the H7's test of a handler that uses the float unit, 20,000 times a
  second, never ends in Renode, where the handler's work takes more of
  the emulator's counted time than a tick (it passes on the board; how
  much room it has there was not measured).
- **Updates over the network (OTA) are not in this release.**

## What has not been checked

- **No one else has installed it.** Every result here is from one
  developer's PC and one set of boards.
- **Builds are not shown to be byte-for-byte reproducible** across
  machines.
- **Three of the language's 122 case firmwares don't fit the
  ESP8266:** `soft_double` at both levels and `soft_long` at `-O s`
  are one function of 340 KB each, written by a script, and the
  processor reaches a function's constants 256 KB back. Their routines
  are the ones the other cases use there.
- **Four X25519 key exchanges in one program** (the test case
  `x25519_either_frame`) are not run on the CH32V003's model: 682
  million instructions is past the suite's time there. Left to finish
  once, it gave the right answer.
- **The site's benchmark rows** follow each benchmark's latest run where
  a row is one run's line: 820 of the 1,399 rows. Not matched to a
  latest run: 191 rows that name a run with a later one of its kind,
  but whose figures the write-up put together from more than one run,
  and 286 that name no run and were found in no run's table. They show
  the write-up's figure with the write-up's date. (Another 102 are from
  benchmarks whose runs are kept as single files, not folders; the
  pass that matched rows to runs did not look at them.)
- **The benchmarks' older runs** do not all record which commit and
  compiler made them; `bench/index.json` says which do.
- **The TLS client** has been tested against OpenSSL, Python's `ssl` and
  a rule-breaking test server. It has had no outside security review.
  Session resumption, key exchange other than X25519, and ALPN are not
  there.
- **The certificate checker** does not do name constraints, P-521,
  revocation, or IP addresses as names.
