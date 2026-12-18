---
title: Clanker for Verilog programmers
description: "Always blocks, non-blocking assignments, modules, parameters and test benches next to clanker's Tick, variables, structs and loops, and what Verilog has that clanker doesn't."
---

# Clanker for Verilog programmers

This page is for people who write Verilog or SystemVerilog for an FPGA.
It puts a module next to the clanker program that is the same circuit,
says the one thing that will catch you out, and lists plainly what is
missing.

## One always block becomes Tick

A debounced button that turns an LED, in Verilog:

```verilog
module button(input wire clk, input wire key, output wire led);
    reg [15:0] other = 0;
    reg held = 0;
    reg on = 0;
    always @(posedge clk)
        if (key == held)
            other <= 0;
        else if (other != 16'd49999)
            other <= other + 1'b1;
        else begin
            other <= 0;
            held <= key;
            if (key) on <= ~on;
        end
    assign led = on;
endmodule
```

And in clanker:

<!-- check: circuit; same examples/fpga/button.clank -->
```clanker
const uint Settle = Clock / 1000;

public static bool led;

static bool held;       // the button, settled
static uint other;      // clocks on end the pin has read the other way

void Tick(bool key) {
    if (key == held) {
        other = 0;
        return;
    }
    other++;
    if (other < Settle) return;
    other = 0;
    held = key;
    if (held) led = !led;
}
```

There is one clock, so nothing names it. `other` is a `uint` and still 16
flip-flops: the build works out that it never passes 49,999.

| Verilog | Clanker |
|---|---|
| `always @(posedge clk)` | `void Tick(...)` |
| `input wire [7:0] data` | a parameter: `Tick(byte data)` |
| `output reg led` | `public static bool led;` |
| `reg [15:0] n = 0;` | `static uint n;`, and the build finds the width |
| `wire [7:0] sum = a + b;` | a local: `byte sum = (byte)(a + b);` |
| `<=` | `=`, with the rule below |
| `parameter`, `localparam` | `const` |
| `case` | `switch` |
| `{a[6:0], b}` | `(byte)((a << 1) \| b)` |
| a `generate` loop, or a `for` in an `always` | `for` |
| a `function` | a function |
| a module used twice | a struct with a method, and two variables |
| `initial` values | a variable's starting value |
| a reset | nothing by itself: power-up sets the starting values; write one as an `if` |

## The one that catches you out: lines run in order

In an `always` block with `<=`, every right-hand side reads what the
registers held *before* the clock, in whatever order you write the lines.
In `Tick`, a line sees what the lines above it did, as with Verilog's
`=`. So a shift register is written from its far end:

<!-- check: circuit -->
```clanker
public static bool third;
static bool second;
static bool first;

void Tick(bool pin) {
    third = second;     // what `second` held before this clock
    second = first;
    first = pin;
}
```

Written the other way round, `first = pin; second = first; third =
second;` puts the pin in all three at once: one register's worth of
delay, and not three. The same goes for the stages of
[a pipeline](../fpga/timing.md#a-pipeline).

What you get for it: the program is an ordinary program, and the circuit
does exactly what it does when you call `Tick` in a loop.

## Widths

You don't write them. You write `byte`, `ushort`, `uint` or `ulong`,
arithmetic wraps as C#'s does, and each register keeps the bits it is
shown to need. No assignment cuts bits off without saying so: a larger
type goes into a smaller one only with a cast.

## Simulation

There is no separate test bench language. `Tick` is a function, so a
clanker program that calls it in a loop, on your computer, is the test
bench, and it runs as compiled code.

At every build clanker also compares the netlist it made with the
circuit. [How it is checked](../fpga/checked.md#how-it-is-checked).

## What Verilog has and clanker doesn't

- **More than one clock**, a falling edge, or an asynchronous reset.
- **Block RAM and multipliers.** An array is registers and a product is
  sums.
- **The chip's own blocks:** a PLL, a vendor's core, an instance of a
  module you already have. A clanker circuit can't hold Verilog.
- **High impedance.** A pin is an input or an output, not both.
- **`x` and `z`.** Every register has a value from power-up.
- **Registers moved for you** (retiming).
- **Reach.** Two families of FPGA, one of them a preview, against every
  chip there is.

## And is it as good?

[Against Verilog](https://clankerlang.dev/benchmarks/fpga/) has fourteen circuits, each as
clanker's cells and as the same circuit in Verilog, through Quartus and
through yosys, and eight of them written by hand, with the sizes, the
clock rates and the circuits where clanker loses.

Start with [your first circuit](../fpga/first-circuit.md).
