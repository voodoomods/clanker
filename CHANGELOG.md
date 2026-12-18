# Changelog

What changed in the language, the compiler and the libraries, newest
first. [LANGUAGE.md](LANGUAGE.md) says what a version number means. Every
version has the same parts: what is new, what changed for an old program,
what was fixed, what it was tested on, what is known to be wrong.

## 0.1.0rc1

A candidate for the first release, an alpha.

### New

Everything, this being the first version:

- **The language:** whole numbers that wrap, floats, structs with methods,
  enums, arrays with a fixed size, spans, text, `switch` with ranges,
  `requires`, and a check on every index and division that the compiler
  can't prove away.
- **For microcontrollers:** eleven chips, seven of them supported;
  registers, interrupts, tasks and channels in the language; drivers,
  Ethernet, WiFi on the Pico 2 W, TCP/IP, TLS 1.3 and MQTT.
- **For FPGAs:** circuits for the Cyclone IV E, and for the iCE40 as a
  preview.
- **For graphics cards:** kernels for AMD's gfx1013 and NVIDIA's sm_75 and
  sm_120, as a preview.
- **For computers:** programs for Linux on x86-64 and 64-bit Arm and for
  Windows on x86-64, with libraries for windows, sound and files, as a
  preview. On an NVIDIA card such a program starts kernels itself, and runs
  a language model.
- **The compiler** is written in clanker and builds itself. It is a folder
  for Windows or for Linux on x86-64, with nothing to install first. [Installing it](docs/learn/install.md) says what
  each kind of hardware needs beside it.

### Changed

Nothing: there is no earlier version.

### Fixed

Nothing: there is no earlier version.

### What it comes with and was tested with

| | |
|---|---|
| Code generation and linking | LLVM 21.1.3, clanker's build of it, in the package |
| ESP32, ESP32-S3, ESP8266 | linked with Espressif's GNU `ld` for Xtensa, not in the package |
| ATmega328P, ATmega32U4 | linked with GNU `ld` and `libgcc` for AVR, not in the package |
| Cyclone IV E | placed and routed by Quartus Prime Lite 25.1, not in the package |
| The compiler itself | Windows 11; Ubuntu 24.04 |

[Known limitations](LIMITATIONS.md) says on which boards and cards each chip
was tested, and how far.

### Known issues

[Known limitations](LIMITATIONS.md) is the whole list. Those that a first
program may meet:

- Nothing is signed. Windows may warn before `clanker.exe` runs the first
  time, and Smart App Control, where it is on, refuses it.
- The compiler stops at the first error.
- A board is loaded with its maker's tool: there is no `clanker flash`.
- A bare firmware on an ESP32 or ESP32-S3 replaces ESP-IDF's boot loader.
- There is no build for macOS.
