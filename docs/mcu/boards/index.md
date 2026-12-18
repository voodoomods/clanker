---
title: Boards and chips
description: The boards clanker knows, what each needs to get a first program running, and the page that takes you there.
---

# Boards and chips

Each page below takes you from an empty file to a program running on
your board: a blinking LED, then a line on the console. Pick the row of
the board you have.

The status is the chip's: **supported** chips have run every test suite
and benchmark on a board; **preview** chips have run a few devices on one
board; **experimental** has not run on a chip. A board marked "not
tried" has a board file that no board has run yet, and "no board file"
means a program names its pins by number.

| Board | Chip | Status | What you need besides the board | Page |
|---|---|---|---|---|
| Espressif ESP32-S3-DevKitC-1 | ESP32-S3 | supported | a USB cable, esptool | [ESP32-S3](esp32-s3.md) |
| Seeed Studio XIAO ESP32-S3 Sense | ESP32-S3 | supported | a USB-C cable, esptool | [ESP32-S3](esp32-s3.md#on-a-xiao-esp32-s3-sense) |
| DevEBox STM32H743VIT6 | STM32H743 | supported | an ST-Link probe, four wires, OpenOCD | [STM32H7](stm32h7.md) |
| Raspberry Pi Pico 2 W | RP2350 | supported | a USB cable, an LED and a resistor; picotool for the console | [Pico 2 W](pico-2-w.md) |
| Raspberry Pi Pico 2 | RP2350 | supported, board not tried | a USB cable; picotool for the console | [Pico 2 W](pico-2-w.md) |
| Freenove ESP32-WROVER | ESP32 | supported | a USB cable, esptool | [ESP32](esp32.md) |
| NodeMCU-32S (ESP32-WROOM-32) | ESP32 | supported, board not tried | a USB cable, esptool | [ESP32](esp32.md) |
| CANBed Dual | RP2040 | supported | a USB cable, picotool | [RP2040](rp2040.md) |
| Raspberry Pi Pico | RP2040 | supported, board not tried | a USB cable, picotool | [RP2040](rp2040.md) |
| nice!nano, and the Pro Micro nRF52840 boards that copy it | nRF52840 | supported | a USB cable | [nRF52840](nrf52840.md) |
| an ESP32-P4 board (no board file) | ESP32-P4 | preview | a USB cable, esptool | [ESP32-P4](esp32-p4.md) |
| an ESP8266 board: NodeMCU, D1 mini (no board file) | ESP8266 | preview | a USB cable, esptool | [ESP8266](esp8266.md) |
| another RP2040 board (no board file) | RP2040 | supported | a USB cable, picotool | [RP2040](rp2040.md#a-board-with-no-file) |
| Arduino Uno | ATmega328P | preview | a USB cable, avrdude, avr-gcc | [Arduino Uno](arduino-uno.md) |
| Arduino Nano | ATmega328P | preview, board not tried | a USB cable, avrdude, avr-gcc | [Arduino Uno](arduino-uno.md) |
| Arduino Leonardo | ATmega32U4 | supported | a USB cable, avrdude, avr-gcc | [Arduino Leonardo](arduino-leonardo.md) |
| another ATmega32U4 board, such as a CANBed (no board file) | ATmega32U4 | supported | a USB cable, avrdude, avr-gcc | [Arduino Leonardo](arduino-leonardo.md#another-board-with-the-chip) |
| a CH32V003 board (no board file) | CH32V003 | experimental: a software model only | a WCH-LinkE, minichlink: untested | [CH32V003](ch32v003.md) |

Every page needs clanker installed first: see [Install](../../learn/install.md).
`clanker boards` lists the board files, with each board's pins and what
of it has been tried.

No board yet? [No board? Start here](../no-board.md) says what you can
do with only a computer.

## Your board isn't listed

A board with one of the chips above needs only a small file: [add your
own board](../your-board.md). A chip that isn't there needs the compiler.

