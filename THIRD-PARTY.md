# What came from elsewhere

Everything in this repository that is not clanker's own work, with its
licence. Clanker's own licence is in [LICENSE](LICENSE), and what it covers
in [NOTICE](NOTICE).

## If you give out a program you built

Clanker's library asks nothing of you. These parts of it do, and only if
your program uses them:

| Your program uses | Put with your product |
|---|---|
| WiFi on the Raspberry Pi Pico 2 W | Infineon's licence, [this file](clanker/lib/parts/cyw43/firmware/LICENSE-permissive-binary-license-1.0.txt), and the notices of [Raspberry Pi](#raspberry-pi-bsd-3-clause) and [Embassy](#embassy-mit) |
| an LED strip on the RP2350 | [Raspberry Pi's notice](#raspberry-pi-bsd-3-clause) |
| the OV3660 camera | the [Apache License 2.0](LICENSE) and the words "register tables from Espressif's esp32-camera" |
| TLS, or AES or AES-GCM by themselves | the notice for [AES and GHASH](#aes-and-ghash-mit) |
| the ESP32-S3's PSRAM | the [Apache License 2.0](LICENSE) and the words "timing settings from Espressif's ESP-IDF" |
| the Gui library | the fonts' licence, [this file](clanker/lib/cpu/gui/DEJAVU-LICENSE.txt) |
| the Llm library | [Unicode's notice](#unicode) |

A program for an AVR chip (the Arduino Uno and Leonardo) is also linked with
`libgcc` from your own copy of GCC: see [below](#not-in-this-repository).

## Files that are somebody else's

| Files | What they are | From | Licence |
|---|---|---|---|
| `clanker/lib/parts/cyw43/firmware/43439A0.bin`, `43439A0_clm.bin`, `nvram_rp2040.bin` (and `.txt`, the same settings as text) | the firmware and settings of the Pico 2 W's radio, the CYW43439 | Infineon, through [cyw43-driver](https://github.com/georgerobotics/cyw43-driver) and [Embassy](https://github.com/embassy-rs/embassy); unchanged. [SOURCE.md](clanker/lib/parts/cyw43/firmware/SOURCE.md) has the commit and the checksums | [Permissive Binary License 1.0](clanker/lib/parts/cyw43/firmware/LICENSE-permissive-binary-license-1.0.txt): binary form only, unchanged, not to be taken apart |
| `clanker/lib/parts/ov3660/*.bin` | the OV3660 camera's register tables | Espressif's [esp32-camera](https://github.com/espressif/esp32-camera) 2.2.0, `sensors/private_include/ov3660_settings.h`; changed from C tables to bytes, with the same values | Apache License 2.0 |
| `clanker/lib/cpu/gui/sans.font`, `bold.font`, `mono.font` | the Gui library's letters | [DejaVu Fonts](https://dejavu-fonts.github.io/) 2.37; changed: some of the characters, in another format | Bitstream Vera's licence, and the public domain for DejaVu's changes: [DEJAVU-LICENSE.txt](clanker/lib/cpu/gui/DEJAVU-LICENSE.txt) |

## Parts of files

| Where | What | From | Licence |
|---|---|---|---|
| `clanker/lib/chips/rp2350/strip.clank` | the PIO program of four instructions that makes an LED strip's bits, and its timing | Raspberry Pi's [Pico SDK](https://github.com/raspberrypi/pico-sdk), `ws2812.pio`; changed to send a byte at a time | [BSD-3-Clause](#raspberry-pi-bsd-3-clause) |
| `clanker/lib/parts/cyw43/cyw43.clank` | the PIO program of the radio's bus | the Pico SDK's `cyw43_bus_pio_spi.pio`, as Embassy's `cyw43-pio` has it | [BSD-3-Clause](#raspberry-pi-bsd-3-clause), [MIT](#embassy-mit) |
| `clanker/lib/parts/cyw43/cyw43.clank` | the steps that start the radio and talk to it | written in clanker from Embassy's `cyw43` | [MIT](#embassy-mit) (Embassy also offers Apache-2.0) |
| `clanker/lib/crypto/aes.clank` | AES worked out without tables ("fixsliced"), its S-box step for step | Alexandre Adomnicai's [aes](https://github.com/aadomn/aes), as [RustCrypto](https://github.com/RustCrypto/block-ciphers)'s `aes` has it; written again in clanker | [MIT](#aes-and-ghash-mit) |
| `clanker/lib/crypto/gcm.clank` | GHASH in constant time | Thomas Pornin's, in [BearSSL](https://www.bearssl.org/), as RustCrypto's `polyval` has it; written again in clanker | [MIT](#aes-and-ghash-mit) |
| `clanker/lib/chips/esp32s3/psram.clank` | the 14 timing settings it tries, and which it picks | Espressif's [ESP-IDF](https://github.com/espressif/esp-idf), `mspi_timing_tuning_configs.h`; packed into one number each | Apache-2.0 |
| `clanker/lib/cpu/llm/unicode.clank` | which characters are letters, numbers, punctuation and spaces | the [Unicode Character Database](https://www.unicode.org/ucd/) 15.1.0; put into a table of runs | [Unicode License V3](#unicode) |
| `clanker/lib/crypto/ed25519.clank` | the arithmetic's layout, and the reduction modulo L | written in clanker from ref10 and TweetNaCl, by Daniel J. Bernstein and others | public domain |

## What the drivers and the model engine follow

The drivers are written in clanker. The names and places of a chip's
registers, and the order in which they are written, are its maker's: they
were read in the maker's documentation and in the code below. Each driver's
first comment names the files it follows.

| Followed | For | Its licence |
|---|---|---|
| Espressif's [ESP-IDF](https://github.com/espressif/esp-idf) and esp32-camera | the ESP32, ESP32-S3, ESP32-P4 | Apache-2.0 |
| Espressif's [ESP8266 SDK](https://github.com/espressif/ESP8266_NONOS_SDK) and the [Arduino core](https://github.com/esp8266/Arduino) for it | the ESP8266 | Espressif's MIT licence, for use on that chip; LGPL-2.1 |
| Raspberry Pi's [Pico SDK](https://github.com/raspberrypi/pico-sdk) | the RP2040 and RP2350 | BSD-3-Clause |
| ST's [device header](https://github.com/STMicroelectronics/cmsis_device_h7) and [HAL](https://github.com/STMicroelectronics/stm32h7xx_hal_driver) | the STM32H7 | Apache-2.0; BSD-3-Clause |
| Nordic's [nrfx](https://github.com/NordicSemiconductor/nrfx) | the nRF52840's I2C | BSD-3-Clause |
| Arm's [CMSIS](https://github.com/ARM-software/CMSIS_6) | the Cortex-M7's caches | Apache-2.0 |
| [ch32fun](https://github.com/cnlohr/ch32fun) | the CH32V003 | MIT |
| Longan Labs' [CANBed Dual library](https://github.com/Longan-Labs/CANBedDual_Arduino_Lib) | the commands of that board's CAN chip | MIT |
| Espressif's [ESP-DL](https://github.com/espressif/esp-dl) | how its int8 layers round, which clanker's match | MIT |
| [llama.cpp and ggml](https://github.com/ggml-org/llama.cpp) | the Llm library: the model files' format, how their weights are packed, and the rules that split text into tokens | MIT |

## Not in this repository

- **`libgcc`**, in firmware for AVR chips: multiplication, division and
  floats come from the GCC you have installed. It is under the GPL version 3
  with the [GCC Runtime Library Exception](https://www.gnu.org/licenses/gcc-exception-3.1.html).
- **The website** is built from `docs/` with
  [MkDocs](https://www.mkdocs.org/) (BSD-2-Clause) and
  [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/) (MIT).
  Its letters are IBM Plex and Barlow Condensed, both under the SIL Open
  Font License 1.1.
- **The tools that place circuits**, Quartus and nextpnr, are run by you and
  are not part of clanker.

## The licences' texts

Apache-2.0 is in [LICENSE](LICENSE); the exceptions at its end are for
clanker's own files only. Infineon's and the fonts' licences are beside
their files.

### Raspberry Pi (BSD-3-Clause)

```text
Copyright 2020 (c) 2020 Raspberry Pi (Trading) Ltd.

Redistribution and use in source and binary forms, with or without modification, are permitted provided that the
following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following
   disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following
   disclaimer in the documentation and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products
   derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

### Unicode

```text
UNICODE LICENSE V3

COPYRIGHT AND PERMISSION NOTICE

Copyright © 1991-2023 Unicode, Inc.

NOTICE TO USER: Carefully read the following legal agreement. BY
DOWNLOADING, INSTALLING, COPYING OR OTHERWISE USING DATA FILES, AND/OR
SOFTWARE, YOU UNEQUIVOCALLY ACCEPT, AND AGREE TO BE BOUND BY, ALL OF THE
TERMS AND CONDITIONS OF THIS AGREEMENT. IF YOU DO NOT AGREE, DO NOT
DOWNLOAD, INSTALL, COPY, DISTRIBUTE OR USE THE DATA FILES OR SOFTWARE.

Permission is hereby granted, free of charge, to any person obtaining a
copy of data files and any associated documentation (the "Data Files") or
software and any associated documentation (the "Software") to deal in the
Data Files or Software without restriction, including without limitation
the rights to use, copy, modify, merge, publish, distribute, and/or sell
copies of the Data Files or Software, and to permit persons to whom the
Data Files or Software are furnished to do so, provided that either (a)
this copyright and permission notice appear with all copies of the Data
Files or Software, or (b) this copyright and permission notice appear in
associated Documentation.

THE DATA FILES AND SOFTWARE ARE PROVIDED "AS IS", WITHOUT WARRANTY OF ANY
KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT OF
THIRD PARTY RIGHTS.

IN NO EVENT SHALL THE COPYRIGHT HOLDER OR HOLDERS INCLUDED IN THIS NOTICE
BE LIABLE FOR ANY CLAIM, OR ANY SPECIAL INDIRECT OR CONSEQUENTIAL DAMAGES,
OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS,
WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION,
ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THE DATA
FILES OR SOFTWARE.

Except as contained in this notice, the name of a copyright holder shall
not be used in advertising or otherwise to promote the sale, use or other
dealings in these Data Files or Software without prior written
authorization of the copyright holder.
```

### Embassy (MIT)

```text
Copyright (c) Embassy project contributors

Permission is hereby granted, free of charge, to any
person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the
Software without restriction, including without
limitation the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software
is furnished to do so, subject to the following
conditions:

The above copyright notice and this permission notice
shall be included in all copies or substantial portions
of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF
ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED
TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT
SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR
IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
DEALINGS IN THE SOFTWARE.
```

### AES and GHASH (MIT)

```text
Copyright (c) 2020 Alexandre Adomnicai
Copyright (c) 2018 Artyom Pavlov
Copyright (c) 2019-2026 The RustCrypto Project Developers
Copyright (c) 2016 Thomas Pornin <pornin@bolet.org>

Permission is hereby granted, free of charge, to any
person obtaining a copy of this software and associated
documentation files (the "Software"), to deal in the
Software without restriction, including without
limitation the rights to use, copy, modify, merge,
publish, distribute, sublicense, and/or sell copies of
the Software, and to permit persons to whom the Software
is furnished to do so, subject to the following
conditions:

The above copyright notice and this permission notice
shall be included in all copies or substantial portions
of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF
ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED
TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT
SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR
IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
DEALINGS IN THE SOFTWARE.
```
