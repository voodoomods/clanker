# The library

Everything here is written in clanker and comes with the compiler. A
firmware gets its chip's part without asking (`--chip`, `--board`); the
rest a program names on the command line, a file at a time.

```
lib/
  core/        what every chip's library has: print, queue, settings, tasks
  rt/          what the code generator calls: 64-bit division, software floats, memcpy
  arch/        a family's own: the Cortex-M's vectors, faults, task switch; the Xtensa chips' tasks; the RP2 chips' I2C
  chips/       one folder a chip, with its boards inside
  parts/       what is soldered beside a chip: a WiFi radio, a camera sensor
  net/         IP, UDP, TCP, DHCP, DNS
  crypto/      hashes, ciphers, signatures, certificates, random bytes
  tls/         TLS 1.3, and the stream MQTT and HTTP run on when they use it
  services/    MQTT, HTTP, WebSocket, SNTP, mDNS
  ai/          int8 network layers
```

## Where a new file goes

Ask what it is tied to, and stop at the first yes.

1. **One chip's registers?** `chips/CHIP/`, named for the device:
   `uart.clank`, `spi.clank`. The same device has the same file name and
   the same functions on every chip, which is what lets one program
   build for all of them.
2. **One processor family, any chip of it?** `arch/FAMILY/`.
3. **A part outside the chip,** reached over SPI, I2C or a camera port?
   `parts/PART/`, with its tables and firmware beside it. It calls the
   chip's devices and names no register.
4. **A protocol or an algorithm?** `net/`, `crypto/`, `tls/`,
   `services/`, `ai/`. It names no chip. Where a chip has a unit that
   does the job (the S3's AES), the version on it is a second file
   beside the first, named for the chip: `crypto/aes_esp32s3.clank`.
5. **Needed by every firmware, whatever the chip?** `core/`.

A file's namespace says what it is, not where it is: a chip's files are
all `namespace Chip;`, so `PinOut(Led)` is the same line on every board.

A firmware names a library file from here when it stops in one:
`stopped at core/queue.clank line 40`. A program's own files have no
folder in their names.

## A chip is a folder

```
chips/esp32s3/
  chip.toml        the processor, the memory, the files of its library
  chip.clank       registers, clock, console: Boot, Fault, Finish
  pins.clank  time.clank  uart.clank  spi.clank  i2c.clank  ...
  boards/
    esp32-s3-devkitc-1.toml
    xiao-esp32s3-sense.toml
```

[chips/README.md](chips/README.md) says what goes in each file.

## How this grows

Three things are not built yet. The layout leaves their places open.

- **Chips that share devices.** An ESP32-C3's UART is the S3's; an
  RP2040 is most of an RP2350. When the second chip of a line arrives,
  the drivers the two share move to a folder both name in their
  `chip.toml`, the way every chip names `core/` and the ARM ones name
  `arch/cortex_m/` now. Until there are two, a chip keeps its own: one
  copy that is measured beats a shared one that is guessed. The first
  case came with the ESP32 beside the ESP32-S3: the file their tasks
  need is the same, and is `arch/xtensa/tasks.clank` now. Their UARTs,
  pins and timers are not the same registers (the S3's are a later
  design), so each still has its own. The second came with the RP2040
  beside the RP2350: the I2C is one block at two addresses, so the
  driver is `arch/rp2/i2c.clank` and each chip's `i2c.clank` is the
  two lines that say where its I2Cs are.
- **Naming the library from a program.** Today a program that uses MQTT
  gives the build `clanker/lib/services/mqtt.clank` and every file under
  it. The folders follow the namespaces so that `using Mqtt;` can find
  the files by itself.
- **Libraries that are not clanker's own.** A driver someone else writes
  for a part is a folder like the ones in `parts/`, outside this
  repository. Finding it is the same step as the one above.
