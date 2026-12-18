---
title: Clanker for microcontrollers
description: "The whole firmware from one compiler, with no SDK and no RTOS underneath: registers, interrupts and tasks in the language, eleven chips, and a first program for each board."
---

# Clanker for microcontrollers

The compiler writes the image your chip starts from: the startup code, the
clock, the drivers, your program. There is no vendor SDK to install, no
RTOS to configure and no C library linked in.

This is a whole program. For a Raspberry Pi Pico 2 W it is a whole firmware
of about 3 KB:

<!-- check: chips pico -->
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

<div class="ck-cards" markdown>

<a class="ck-card" href="boards/">
<span class="ck-card__title">Your first program</span>
<span class="ck-card__text">Pick your board: a page each, from an empty file to a blinking LED and a line on the console.</span>
</a>

<a class="ck-card" href="no-board/">
<span class="ck-card__title">No board?</span>
<span class="ck-card__text">Write a program, see which checks were proven, build the firmware and read its size.</span>
</a>

<a class="ck-card" href="registers/">
<span class="ck-card__title">The hardware in the language</span>
<span class="ck-card__text">Registers with names, interrupt handlers, tasks on one core or two, and where data lives.</span>
</a>

<a class="ck-card" href="../examples/mcu/">
<span class="ck-card__title">Examples</span>
<span class="ck-card__text">Whole programs, board by board: buttons, sensors, LED strips, CAN, a camera.</span>
</a>

<a class="ck-card" href="../benchmarks/#mcus">
<span class="ck-card__title">Against C and Rust</span>
<span class="ck-card__text">Speed, size, memory, drivers, tasks, networking and TLS, on the boards.</span>
</a>

</div>

## What is there

- **Eleven chips,** seven of them supported: [boards and
  chips](boards/index.md).
- **Drivers:** pins, time, UART, SPI, I2C, PWM and ADC on every supported
  chip; DMA, LED strips, I2S and CAN on some.
- **Tasks** with priorities, channels and signals, on one core or both.
- **A network:** Ethernet on the STM32H7, WiFi on the Pico 2 W, TCP/IP,
  TLS 1.3, MQTT, HTTP.

## The commands

| Command | What it does |
|---|---|
| `clanker build blink.clank --board NAME --elf blink.elf` | Compiles a program, all its files together, into the firmware for a board. `--uf2` and `--bin` write the forms that boards' loaders take. |
| `clanker checks blink.clank --board NAME --firmware` | Lists the checks the compiler could not prove away, each with its line. |
| `clanker boards` | The boards clanker knows, with their pins. |
| `clanker toolchain` | The linkers this install found: the first thing to run when a build fails. |

## What doesn't work yet

- **Loading a program uses each vendor's own tool** (esptool, picotool,
  OpenOCD, avrdude). There is no `clanker flash`. Each board's page gives
  the exact command.
- **No debugger.** A failed check says its file and line on the console.
- **WiFi is on the Pico 2 W only,** and no chip has Bluetooth.
- **Not every chip has every device.** [Known
  limitations](https://clankerlang.dev/resources/limitations/) has the whole list.
