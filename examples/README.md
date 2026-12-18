# Examples

Whole programs, each a single file: a firmware with nothing else linked
in (`mcu/`), a circuit (`fpga/`), a kernel for a graphics card (`gpu/`),
or a program for a computer (`cpu/`), among them those that start the
kernels (`cpu/gpu/`). Every one is compiled by `tests/examples.py`,
`tests/gpu/examples.py` or `tests/cpu/examples.py`.

"Ran on" says where each has run and printed what it should: on the
bench boards (2026-12-11, the examples that print and need no wiring),
and in the emulators, Renode for the H7 and QEMU for the S3, which
`tests/examples.py --run` repeats. Neither emulator has CAN, and Renode
has no analog converter and no DMA between memories. A
board run checked the console only: nobody looked at an LED. "Built
only" examples need wiring, or eyes, and have not run yet; no Pico
example has run.

Of the 51 examples added on 2026-12-14 (the six folders for the newer
boards, and the later rows of the others), six ran on the S3 and the
H7, and three of the Uno's (`hello`, `tick`, `morse`) on an Uno R3; its
other four were loaded and start. The other 38 are "built only": written against the libraries and
built, and not yet run on a board or in an emulator.
An example whose build line names more files (a part's driver, the
network library) needs them all: the line in its header is the whole
command.

| Folder | For |
|---|---|
| [`mcu/all-boards/`](mcu/all-boards/) | the same file on all three: the ESP32-S3, the STM32H7 and the Raspberry Pi Pico 2 W |
| [`mcu/esp32-s3/`](mcu/esp32-s3/) | the ESP32-S3-DevKitC-1, the board the tutorials start with |
| [`mcu/stm32h7/`](mcu/stm32h7/) | the DevEBox H743 board (STM32H743), through an ST-Link |
| [`mcu/pico-2-w/`](mcu/pico-2-w/) | the Raspberry Pi Pico 2 W (most also run on a Pico 2) |
| [`mcu/xiao-esp32s3/`](mcu/xiao-esp32s3/) | Seeed's XIAO ESP32-S3 Sense: its camera and its 8 MB of PSRAM |
| [`mcu/esp32/`](mcu/esp32/) | the ESP32: the Freenove ESP32-WROVER board and the NodeMCU-32S |
| [`mcu/rp2040/`](mcu/rp2040/) | the RP2040: the Raspberry Pi Pico and Longan's CANBed Dual |
| [`mcu/arduino-uno/`](mcu/arduino-uno/) | the Arduino Uno R3 and the Nano (ATmega328P) |
| [`mcu/arduino-leonardo/`](mcu/arduino-leonardo/) | the Arduino Leonardo (ATmega32U4), whose console is its own USB |
| [`mcu/ch32v003/`](mcu/ch32v003/) | the CH32V003: 16 KB of flash and 2 KB of RAM |
| [`fpga/`](fpga/) | circuits, for an FPGA: `clanker fpga build` |
| [`gpu/`](gpu/) | kernels, for an AMD or an NVIDIA card |
| [`cpu/`](cpu/) | programs for Windows and Linux: windows and sound ([`gui/`](cpu/gui/)), kernels started from a program ([`gpu/`](cpu/gpu/)), and a language model to talk to ([`llm/`](cpu/llm/)) |

The five files in [`mcu/first/`](mcu/first/) (`hello`, `ticks`, `ticks_esp32s3`, `nesting`,
`tasks`) are the first programs the language ran.

Each file's first comment says what it shows, what to wire, and the
command that builds it. What doesn't work as it should yet is in
[`../LIMITATIONS.md`](../LIMITATIONS.md), and an example that works
round something says so.

## On all three boards

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`clock`](mcu/all-boards/clock.clank) | an interrupt every second, and Main sleeping between them | none | S3, H7; both emulators |
| [`temperature`](mcu/all-boards/temperature.clank) | the chip's own temperature sensor | none | S3, H7; QEMU |
| [`boot-count`](mcu/all-boards/boot-count.clank) | settings kept in flash through a restart | none | S3, H7 |
| [`average`](mcu/all-boards/average.clank) | sharing a total with a handler, and `atomic` | none | S3, H7; both emulators |
| [`traffic-lights`](mcu/all-boards/traffic-lights.clank) | an enum as a state machine, and the alarm ringing once | none | S3, H7; both emulators |
| [`pipeline`](mcu/all-boards/pipeline.clank) | three tasks joined by channels, and a receive with a time limit | none | S3, H7; QEMU |
| [`watchdog`](mcu/all-boards/watchdog.clank) | a task watching another, with a signal | none | S3, H7; both emulators |
| [`crc`](mcu/all-boards/crc.clank) | the language on its own: arrays, checks the compiler proves, timing | none | S3, H7; both emulators |
| [`dma-copy`](mcu/all-boards/dma-copy.clank) | DMA against a loop | none | S3, H7; QEMU |

## ESP32-S3-DevKitC-1

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`rgb-blink`](mcu/esp32-s3/rgb-blink.clank) | the board's colour LED | none | built only |
| [`rainbow`](mcu/esp32-s3/rainbow.clank) | colours, on the board's LED or a strip | none, or a strip on GPIO 5 | built only |
| [`button`](mcu/esp32-s3/button.clank) | a pin's interrupt, and taking out a button's bounce | none: the BOOT button | S3, BOOT pressed from the PC through the serial port |
| [`hold`](mcu/esp32-s3/hold.clank) | one thing on a pin's fall and another on its rise (`PinEdge`): how long a button is held | none: the BOOT button | S3, BOOT pressed from the PC through the serial port |
| [`fade`](mcu/esp32-s3/fade.clank) | PWM | an LED on GPIO 5 | built only |
| [`echo`](mcu/esp32-s3/echo.clank) | reading the console, a queue shared with a handler | none | S3, a line typed to it |
| [`knob`](mcu/esp32-s3/knob.clank) | the analog converter | a potentiometer on GPIO 4 | built only |
| [`encoder`](mcu/esp32-s3/encoder.clank) | a pulse counter following a rotary encoder | an encoder on GPIO 5 and 6 | built only |
| [`frequency`](mcu/esp32-s3/frequency.clank) | counting pulses, measuring the chip's own PWM | none | S3 |
| [`i2c-scan`](mcu/esp32-s3/i2c-scan.clank) | which I2C devices answer | a device on GPIO 8 and 9 | S3, with nothing wired |
| [`motion`](mcu/esp32-s3/motion.clank) | reading a sensor's registers over I2C | an LSM6DS3 on GPIO 8 and 9 | built only |
| [`scale`](mcu/esp32-s3/scale.clank) | sound over I2S, made as it plays | a MAX98357A on GPIO 4, 5 and 6 | built only |
| [`two-cores`](mcu/esp32-s3/two-cores.clank) | a task on each processor, a channel between | none | S3; QEMU |
| [`can-alone`](mcu/esp32-s3/can-alone.clank) | CAN frames sent and heard, with no bus | none | S3 |
| [`aes`](mcu/esp32-s3/aes.clank) | AES-128 in the S3's own AES unit: the standard's test block checked, a message encrypted and decrypted in counter mode, and the unit timed | in its header | S3 |
| [`dot-product`](mcu/esp32-s3/dot-product.clank) | A dot product the compiler gives to the S3's vector unit: 4,096 pairs of 16-bit numbers multiplied and added, timed against the same loop over 32-bit numbers, which it can't | in its header | S3 |
| [`filter`](mcu/esp32-s3/filter.clank) | A low-pass filter on 16-bit samples: a 32-tap FIR that takes the hum out of a signal, done by the S3's vector unit, and timed | in its header | S3 |
| [`signature`](mcu/esp32-s3/signature.clank) | an Ed25519 signature checked: the board holds a public key and takes a message only if it was signed with the private key that goes with it | in its header | S3 |

## STM32H7 (DevEBox H743)

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/stm32h7/blink.clank) | the board's LED, and the console over the probe | none | H7, its console; Renode |
| [`buttons`](mcu/stm32h7/buttons.clank) | two pins' interrupts on the H7's lines | none: K1 and K2 | built only |
| [`fade`](mcu/stm32h7/fade.clank) | PWM from a timer, and alternate functions | an LED on PB0 | built only |
| [`dac-wave`](mcu/stm32h7/dac-wave.clank) | the DAC fed by an interrupt: a 100 Hz sine | an oscilloscope on PA4 | H7, its console; Renode |
| [`knob`](mcu/stm32h7/knob.clank) | the 16-bit analog converter | a potentiometer on PA6 | built only |
| [`encoder`](mcu/stm32h7/encoder.clank) | a timer following a rotary encoder | an encoder on PC6 and PC7 | built only |
| [`strip`](mcu/stm32h7/strip.clank) | an LED strip by timer and DMA | a strip on PB0 | built only |
| [`uart-echo`](mcu/stm32h7/uart-echo.clank) | a UART of its own, by interrupt | a USB-serial adapter on PA9 and PA10 | built only |
| [`can-alone`](mcu/stm32h7/can-alone.clank) | FDCAN in its test mode, with no bus | none | H7 |
| [`filter`](mcu/stm32h7/filter.clank) | A filter over 2,048 samples, written twice, in 16-bit whole numbers and in floats, and each timed to the processor's cycle | none | H7, its console |
| [`wake-up`](mcu/stm32h7/wake-up.clank) | how fast a task wakes: an interrupt raises a signal, and the most urgent task runs in the middle of a less urgent one, measured in the processor's cycles | none | H7, its console |

## Raspberry Pi Pico 2 W

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/pico-2-w/blink.clank) | a pin as an output | an LED on GP15 | built only |
| [`button`](mcu/pico-2-w/button.clank) | a pin's interrupt, and taking out a button's bounce | a button on GP14, the LED on GP15 | built only |
| [`fade`](mcu/pico-2-w/fade.clank) | PWM on any pin | the LED on GP15 | built only |
| [`knob`](mcu/pico-2-w/knob.clank) | the analog converter | a potentiometer on GP26, the LED on GP15 | built only |
| [`strip`](mcu/pico-2-w/strip.clank) | an LED strip by PIO | a strip on GP2 | built only |
| [`echo`](mcu/pico-2-w/echo.clank) | reading the console, a queue shared with a handler | a USB-serial adapter on GP0 and GP1 | built only |
| [`guard`](mcu/pico-2-w/guard.clank) | the watchdog, and the Pico's way back from a hung program | none | built only |
| [`two-cores`](mcu/pico-2-w/two-cores.clank) | a task on each processor, a channel between | none | built only |
| [`http-get`](mcu/pico-2-w/http-get.clank) | A web page fetched over WiFi: an HTTP GET to a server found by its name, and the page's status, length and title printed | none | built only |
| [`https-get`](mcu/pico-2-w/https-get.clank) | A web page fetched over TLS: the time asked of a time server, then an HTTPS GET whose server's certificate chain is checked against a root the program trusts | none | built only |
| [`mqtt`](mcu/pico-2-w/mqtt.clank) | MQTT over WiFi: a broker found by its name, a topic subscribed to, a message published there, and the same message heard back | none | built only |
| [`rest-api`](mcu/pico-2-w/rest-api.clank) | A JSON API on the Pico 2 W: the board's LED and its temperature, asked and set over WiFi with curl or from a web page | none | built only |
| [`time`](mcu/pico-2-w/time.clank) | the time of day from the internet: a WiFi network joined, a time server found by its name, and the date and time asked of it by SNTP | none | built only |
| [`wifi-join`](mcu/pico-2-w/wifi-join.clank) | joining a WiFi network: the Pico 2 W's radio started, a WPA2 network joined, an address from DHCP, and the gateway pinged | none | built only |
| [`wifi-scan`](mcu/pico-2-w/wifi-scan.clank) | the WiFi networks around: the Pico 2 W's radio started, every channel scanned, and each network's name, strength and channel printed | none | built only |

## Seeed XIAO ESP32-S3 Sense

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/xiao-esp32s3/blink.clank) | blink: the board's orange LED, on for half a second and off for half a second, and a count on the console | in its header | built only |
| [`button`](mcu/xiao-esp32s3/button.clank) | the BOOT button: each press changes the LED, lit or not, and is counted on the console | in its header | built only |
| [`camera`](mcu/xiao-esp32s3/camera.clank) | the camera: frames from the XIAO's OV3660 into the PSRAM, and what can be said of each without sending it anywhere: its size, a checksum, its average colour, and how many frames a second the camera sends | in its header | built only |
| [`hello`](mcu/xiao-esp32s3/hello.clank) | hello: the board says what it is and how long it has been on, once a second, on its USB console | in its header | built only |
| [`psram`](mcu/xiao-esp32s3/psram.clank) | the external RAM: 4 MB in the XIAO's PSRAM, written and read back, and a camera frame's worth copied out of it and into it, each timed | in its header | built only |

## ESP32 (Freenove ESP32-WROVER, NodeMCU-32S)

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`alarm`](mcu/esp32/alarm.clank) | the alarm: an interrupt four times a second blinks the LED, and Main sleeps between them, waking once a second to print | in its header | built only |
| [`blink`](mcu/esp32/blink.clank) | blink: the board's LED, on for half a second and off for half a second, and a count on the console | in its header | built only |
| [`button`](mcu/esp32/button.clank) | the BOOT button: the LED is lit while it is held, and each press is counted on the console with how long it lasted | in its header | built only |
| [`hello`](mcu/esp32/hello.clank) | hello: the board says what it is, and how long it has been on, once a second | in its header | built only |
| [`psram`](mcu/esp32/psram.clank) | A big array in the WROVER's external RAM: the primes below three million, found with a sieve of 3 MB, far more than the chip's own RAM | in its header | built only |
| [`stopwatch`](mcu/esp32/stopwatch.clank) | A stopwatch for code: the same 2,000 numbers sorted two ways, each timed with Micros, to see what the choice of algorithm costs on the chip | in its header | built only |
| [`tasks`](mcu/esp32/tasks.clank) | tasks woken by interrupts: each press of BOOT goes to a task through a channel and flashes the LED, and the alarm wakes another task through a signal once a second to report | in its header | built only |

## RP2040 (Raspberry Pi Pico, CANBed Dual)

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`alarm`](mcu/rp2040/alarm.clank) | the alarm: an interrupt four times a second blinks the LED, and Main sleeps until each second is up | none | built only |
| [`blink`](mcu/rp2040/blink.clank) | blink: the board's own LED, on and off every half second | none | built only |
| [`can`](mcu/rp2040/can.clank) | CAN frames on the CANBed Dual: one sent on its first bus every second, and whatever its second bus hears, printed | in its header | built only |
| [`hello`](mcu/rp2040/hello.clank) | hello from an RP2040: a few lines on the console, then the board waits for the next program | in its header | built only |
| [`hold`](mcu/rp2040/hold.clank) | how long a button is held: one thing when it goes down, another when it comes up | in its header | built only |
| [`i2c-scan`](mcu/rp2040/i2c-scan.clank) | which devices answer on an I2C bus: the first thing to run when wiring a sensor, to see it is there and at which address | in its header | built only |
| [`tasks`](mcu/rp2040/tasks.clank) | three tasks at three priorities: how late a woken task runs, measured while a less urgent one keeps the processor busy | none | built only |

## Arduino Uno and Nano

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/arduino-uno/blink.clank) | blink: the board's LED, on for half a second and off for half a second | in its header | Uno, loaded; nobody looked at the LED |
| [`button`](mcu/arduino-uno/button.clank) | A button: the LED is lit while it is held, and each press is counted on the console | in its header | Uno, to its first line; no button wired |
| [`debounce`](mcu/arduino-uno/debounce.clank) | A debounced button driven by the timer tick: each press toggles the LED, and the console says how long it was held | in its header | Uno, to its first line; no button wired |
| [`hello`](mcu/arduino-uno/hello.clank) | hello: the board says what it is, and counts to five | in its header | Uno |
| [`morse`](mcu/arduino-uno/morse.clank) | morse code: a message from a `string`, flashed on the LED and spelled out on the console as it goes | in its header | Uno, its console; nobody looked at the LED |
| [`reaction`](mcu/arduino-uno/reaction.clank) | A reaction timer: the LED lights after a wait nobody can guess, and the console says how many milliseconds the button took to answer it | in its header | Uno, to its first line; no button wired |
| [`tick`](mcu/arduino-uno/tick.clank) | A timer tick: an interrupt every millisecond, counted, and the time the board has been on printed each second | in its header | Uno |

## Arduino Leonardo

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/arduino-leonardo/blink.clank) | blink, three times over: the LED marked L, and the two marked RX and TX, lit one after another | in its header | built only |
| [`button`](mcu/arduino-leonardo/button.clank) | A button: the LED is lit while it is held, and each press is counted on the console | in its header | built only |
| [`dice`](mcu/arduino-leonardo/dice.clank) | dice: each press of a button throws two dice a hundred times, and the console draws how often each total came up, as a bar of #s | in its header | built only |
| [`hello`](mcu/arduino-leonardo/hello.clank) | hello over the Leonardo's own USB: the board says what it is, and counts to five | in its header | built only |
| [`servo`](mcu/arduino-leonardo/servo.clank) | A hobby servo, driven by pulses timed in microseconds: the arm sweeps from one end to the other and back | in its header | built only |
| [`tick`](mcu/arduino-leonardo/tick.clank) | A timer tick: a heartbeat on the LED, beaten by the timer's handler, and the seconds since the board started on the console | in its header | built only |

## CH32V003

| Example | Shows | Wiring | Ran on |
|---|---|---|---|
| [`blink`](mcu/ch32v003/blink.clank) | blink: an LED on PD4, on for half a second and off for half a second | in its header | built only |
| [`button`](mcu/ch32v003/button.clank) | A button: the LED is lit while it is held, and each press is counted on the console | in its header | built only |
| [`crossing`](mcu/ch32v003/crossing.clank) | A pedestrian crossing: the cars' lights stay green until someone presses the button, then go amber and red, the walk light comes on, and it all goes back | in its header | built only |
| [`hello`](mcu/ch32v003/hello.clank) | hello: the chip says what it is, and whether its clock came up | in its header | built only |
| [`soft-serial`](mcu/ch32v003/soft-serial.clank) | A second serial port made by hand: bytes sent on PC4 at 9,600 baud, a bit at a time, timed to the clock's cycle, and `$"..."` texts going to it as they go to Print | in its header | built only |
| [`tick`](mcu/ch32v003/tick.clank) | A timer tick: an interrupt every millisecond, counted, and the count printed each second | in its header | built only |

## Circuits for an FPGA

Each has run in a Cyclone IV E (an EP4CE6), beside a copy of it made
from Verilog by Quartus, with every output the same at every clock. None
has driven a board's own pins.

| Program | What it is |
|---|---|
| [`blink`](fpga/blink.clank) | an LED, turned every half second |
| [`button`](fpga/button.clank) | a button that turns an LED on and off, its bounce taken out |
| [`crc`](fpga/crc.clank) | a CRC-8 of a byte at every clock |
| [`find`](fpga/find.clank) | whether a number was among the last eight, with loops left early |
| [`hello`](fpga/hello.clank) | a text on a serial line, once a second |
| [`life`](fpga/life.clank) | Conway's Life on 4 by 4 cells, a generation at every clock |
| [`median`](fpga/median.clank) | the middle one of the last five bytes |
| [`pieces`](fpga/pieces.clank) | the rest of the language as hardware, each piece once |
| [`root`](fpga/root.clank) | a square root, all in one clock |
| [`root_hold`](fpga/root_hold.clank) | the same, its answer looked at three clocks later |
| [`root_late`](fpga/root_late.clank) | the same, with two registers behind it |
| [`root_pipe`](fpga/root_pipe.clank) | the same, as a pipeline |
| [`root_steps`](fpga/root_steps.clank) | the same, a round at each clock |
| [`updown`](fpga/updown.clank) | two buttons and a level from 0 to 9, with one struct used twice |

## Building, loading, and seeing the console

Building is the same for every board (in WSL or Linux, where clanker's
LLVM is):

    clanker build examples/mcu/esp32-s3/rgb-blink.clank --chip esp32s3 --elf rgb-blink.elf

Loading the firmware and reading what it prints is different on each
(there is no `clanker flash` yet):

- **ESP32-S3**: the build writes `rgb-blink.bin` next to the ELF. Plug
  into the port marked UART, then

        esptool --chip esp32s3 --port COM5 write-flash 0x0 rgb-blink.bin

  and open that port at 115,200 in any serial terminal. A clanker
  firmware replaces the board's boot loader: an upload from Arduino,
  ESP-IDF or PlatformIO puts theirs back.
- **STM32H7**: through an ST-Link, with OpenOCD (PlatformIO brings one):

        openocd -f interface/stlink.cfg -c "transport select dapdirect_swd" -f target/stm32h7x.cfg -c "init; program blink.elf verify; reset run; rtt setup 0x20000000 64 \"SEGGER RTT\"; rtt start; rtt server start 19021 0"

  then connect a terminal to `localhost:19021` (PuTTY, raw) for the
  console.
- **Pico 2 W**: add `--uf2 blink.uf2` to the build, hold BOOTSEL while
  plugging the board in, and copy `blink.uf2` to the drive that appears.
  Or with picotool:

        llvm-objcopy -O binary blink.elf blink.bin
        picotool load -v -x blink.bin -t bin -o 0x10000000

  The console is UART 0 on GP0 and GP1, at 115,200. A program that ends
  (or calls `Finish`) also keeps what it printed in flash and goes back
  to USB mode, where `picotool save -r 0x101f0000 0x101f2000 console.bin`
  reads it. A program that runs for ever needs BOOTSEL again to load the
  next one.

## Checking them

    python tests/examples.py                    every example, compiled for its chips
    python tests/examples.py --build            and built, in WSL
    python tests/examples.py --run              and run in the emulators: Renode for the H7, QEMU for the S3

An example's header says what a run must print, in the words of the
docs' checks (docs/contributing/style.md):

    // check: run h7 "00:00:03"; run s3 "00:00:02"; seconds 40

A run waits for nobody: it doesn't start while another emulator run is
going, and says so. No Pico example runs in an emulator yet: in picoem a
task's `Sleep` never ends (it counts the SysTick only while a core
runs), and it needs `CLANKER_PICOEM` set to a build of it.
