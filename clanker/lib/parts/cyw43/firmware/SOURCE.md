# The CYW43439's own files

The Pico 2 W's radio chip, Infineon's CYW43439, runs WiFi on a firmware of
its own, which `clanker/lib/parts/cyw43/cyw43.clank` loads into it at every start. These
files are Infineon's, not clanker's, and none of them is changed here.

| File | Bytes | What it is |
|---|---|---|
| `43439A0.bin` | 231,077 | the radio's firmware (WiFi only) |
| `43439A0_clm.bin` | 984 | its country and power tables (CLM) |
| `nvram_rp2040.bin` | 742 | the board's radio settings, `key=value` with a zero byte after each; `nvram_rp2040.txt` is the same, one to a line |

Where they came from: embassy's repository
(https://github.com/embassy-rs/embassy), folder `cyw43-firmware`, at commit
`7a3c622616fd2d33cbc8e17520dd759746aebd47`, fetched by cargo. Embassy took
the firmware and its tables from Raspberry Pi's distribution of the driver
(georgerobotics/cyw43-driver, `firmware/`), Infineon's version 7.95.61
(the firmware says so itself).

SHA-256:

    5555e0261da2610a500d68c18d895cace0152bbefbf76f4aa683ebce77e3d7eb  43439A0.bin
    e712b3d218e8b1e2747b092e03b8b0afcb8c8c8e355d2a4a0d47b493800f3f89  43439A0_clm.bin
    4904bdbb0c937bd0ac2eb2a1d62f2da4dd90e32082384e02874e8d671b0f330d  nvram_rp2040.bin

The firmware and its tables are under Infineon's Permissive Binary
License 1.0 (`LICENSE-permissive-binary-license-1.0.txt`, here): they may be
given out in binary form, unchanged, with that licence beside them; they may
not be taken apart. Embassy's folder gives the same licence for the
settings file.

None of the C driver that Raspberry Pi ships for this chip
(cyw43-driver, George Robotics) is in clanker: its licence allows
non-commercial use, or use on Raspberry Pi's chips only. Clanker's driver
was written from the bus's description and from embassy's driver (MIT or
Apache 2.0).
