# The site's benchmark data

The benchmark pages are drawn from the `.json` files in this folder. They
are not a second copy of the results: each number quotes the line of the
write-up it is from, and `python tools/site/check_numbers.py` fails the
site's build when a quote or a number no longer matches.

One file is one area (`language.json`, `crypto.json`, ...):

```json
{
  "area": "crypto",
  "title": "Cryptography",
  "intro": "One or two plain sentences: what was measured, on what, against what.",
  "groups": [
    {
      "id": "ecdsa-p256-verify",
      "title": "ECDSA P-256: one signature check",
      "metric": "processor cycles for one check",
      "unit": "cycles",
      "better": "lower",
      "sides": [
        {"key": "clanker", "name": "clanker", "kind": "clanker"},
        {"key": "mbedtls", "name": "mbedTLS 3.6.6", "kind": "lib"},
        {"key": "rustcrypto", "name": "RustCrypto", "kind": "rust"}
      ],
      "rows": [
        {
          "label": "STM32H7, built for speed",
          "board": "stm32h7",
          "opt": "speed",
          "values": {
            "clanker": {"v": 4030000, "shown": "4.03M", "quote": "| clanker | **4.03M** | ..."},
            "mbedtls": {"v": 21800000, "shown": "21.8M", "quote": "| mbedTLS | 21.8M | ..."}
          },
          "source": "stage5/README.md",
          "run": "stage5/results/20261213T...",
          "as_of": "2026-12-13",
          "note": ""
        }
      ],
      "caveat": ""
    }
  ]
}
```

- **A group** is one thing measured one way: one chart. Its `sides` are
  what is compared, clanker first. `kind` is `clanker`, `c` (GCC, a
  vendor's SDK, ESP-IDF, avr-libc, ch32fun), `rust` (rustc, Embassy,
  RustCrypto, smoltcp, embedded-tls), `lib` (an open library in C:
  mbedTLS, lwIP, FreeRTOS, micro-ecc, Monocypher, ESP-DL, esp-dsp,
  CMSIS-DSP) or, for a circuit,
  `quartus`, `yosys` (the tool that made the cells) or `hand` (Verilog
  written by hand). Graphics cards and computers add `cuda`, `hip`, `gcc`
  and `clang`; llama.cpp is `lib`. A value may have `lo` and `hi`, the lowest and highest
  of several runs: two sides whose spreads overlap are level.
- **A row** is one board at one build: a set of bars. `board` is
  `stm32h7`, `rp2350`, `esp32s3`, `esp32`, `rp2040`, `atmega328p`,
  `atmega32u4`, `ch32v003`, `fpga` or `host`; `opt` is `speed` (-O2 or
  -O3), `size` (-Os or -Oz) or `n/a`.
- **A value** has the number the bar is drawn from (`v`, in the group's
  unit, with M and K written out: 4.03M is 4030000), the figure as the
  write-up prints it (`shown`), and the whole line of the write-up that
  has it (`quote`, a table row or a sentence, word for word). A row may
  give one `quote` for all its values when they are on one line.
- `source` is the file the quoted line is in, from the top of the
  repository: the run's own `table.md` where the row is one run's, or
  the write-up where the write-up put several runs together or gives
  the figure in a sentence. `run` is the folder of raw output. `as_of`
  is the day the numbers were measured; for a row with a `run` the
  pages take the day from the folder's name. `note` and `caveat` carry what the write-up
  says a reader must know to read the row fairly: a side that does
  something different, a limit of the test set-up, a result an emulator
  gave and not a board.
- A side with no number in a row (it doesn't fit, it has no such
  function) is left out of that row's `values`, and the `note` says why.

A row follows its benchmark's latest run. When a benchmark is run again,
the row is given the new run's line (figures, `quote`, `source`, `run`)
whether clanker's figure got better or worse, and a `note` that spoke of
the earlier run is taken out or corrected. The earlier run stays in its
folder and in the write-up that discusses it.

Two scripts do it, and print what they would change unless given
`--write`:

- `python tools/site/refresh.py`: rows that name a run for which a later
  run of the same kind exists. A row is found in the old run's `table.md`
  by its figures and given the same cells of the latest run's.
- `python tools/site/refresh_unnamed.py`: rows that name no run, looked
  for in the runs kept beside their write-up.

Neither touches a row it can't place for certain (a table put together
from several runs, a figure in no run's table). After either, run
`python tools/site/check_numbers.py`.

`cpu.json`, `gpu.json` and `models.json` are not written by hand:
`python tools/site/from_races.py` makes them, and the write-ups they
quote, from the raw runs. Their rows may have a `spread`, how far one
side's rounds lie apart: a smaller difference than that is level.

Losses go in as they are. A group where clanker loses is as much a part
of the page as one where it wins.
