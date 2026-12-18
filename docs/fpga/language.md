---
title: A program as a circuit
description: "What a variable, an if, a loop, a call, an array and a struct turn into in an FPGA, and what clanker refuses to make a circuit of."
---

# A program as a circuit

Everything in `Tick` happens in one clock. It still reads from top to
bottom: a line sees what the lines above it did, as on a computer. What
changes is the cost. Nothing takes time one after another; it takes
logic, and the longest chain of logic decides how fast the clock can be.

## What each piece becomes

| In the program | In the circuit |
|---|---|
| a `static` variable | a register: as many flip-flops as bits it needs |
| a `public static` one | the same, and an output of the circuit |
| its starting value | what the register holds at power-up |
| a parameter of `Tick` | an input |
| a local | a wire: it costs nothing by itself |
| `+`, `-`, `<` | a chain of cells, one for each bit |
| `&`, `\|`, `^`, `!` | tables, several operations to one where they fit |
| `* 8`, `/ 4`, `<< 3` by a number | nothing: the same wires, moved over |
| `if`, `?:`, `switch` | both sides, and a choice between them |
| a call | the function's own logic, put in place |
| a loop | its body as many times as it goes round |
| an array | a register for each element, and a choice between them |
| a `const` array | tables: a small ROM |

## Loops are copies

This goes round eight times, so it is eight copies of its body, one
behind the other, all in one clock:

<!-- check: circuit; same examples/fpga/crc.clank -->
```clanker
public static byte crc;

byte Step(byte crc, byte data) {
    byte c = (byte)(crc ^ data);
    for (int i = 0; i < 8; i++) {
        if ((c & 0x80) != 0) c = (byte)((c << 1) ^ 0x07);
        else c = (byte)(c << 1);
    }
    return c;
}

void Tick(byte data, bool valid) {
    if (valid) crc = Step(crc, data);
}
```

That sounds dear, and here it isn't: the eight copies come down to 13
logic elements, and the circuit takes a byte at every clock.

A loop may be left early, with `break` or `return`. All its rounds are
still there, and each happens only if none before it left. The build has
to be able to show how many rounds there can be at most; a loop that may
never end is refused.

## Registers are as wide as they need to be

You write `uint`, and the build works out the most the variable can ever
hold, from the program:

<!-- check: circuit -->
```clanker
public static byte digit;       // 4 bits: never over 9
static uint wait;               // 26 bits: never over 49,999,999

void Tick() {
    wait++;
    if (wait < Clock) return;
    wait = 0;
    digit = digit == 9 ? (byte)0 : (byte)(digit + 1);
}
```

Each build prints what it found. `--wide` turns this off, and every
register is then as wide as its type.

## Checks

On a microcontroller, an index outside its array stops the program. A
circuit has nowhere to stop. So a build shows as many as it can never to
go wrong, and says how many of them it couldn't:

<!-- check: circuit -->
```clanker
static byte[5] last;
static byte at;
public static byte oldest;

void Tick(byte data) {
    last[at] = data;
    at = at == 4 ? (byte)0 : (byte)(at + 1);
    oldest = last[at];          // `at` is 0 to 4: shown, so no check is left
}
```

An index it can't show to be inside gives some element of the array, and
writing with one changes nothing outside it.

## Structs and `ref`

A struct is its fields, side by side. A method is logic that works on
them. So one piece of hardware, used twice, is one struct and two
variables:

<!-- check: circuit -->
```clanker
struct Button {
    bool held;
    ushort other;

    // One clock of the pin. True on the clock it counts as pressed.
    public bool Pressed(bool pin) {
        if (pin == held) { other = 0; return false; }
        other++;
        if (other < 50000) return false;
        other = 0;
        held = pin;
        return held;
    }
}

static Button up;
static Button down;
public static byte level;

void Tick(bool upKey, bool downKey) {
    if (up.Pressed(upKey) && level < 9) level++;
    if (down.Pressed(downKey) && level > 0) level--;
}
```

## What is refused

The build stops, and says where, at:

- `float` and `double`, and text (`Print`, strings);
- a function that calls itself, and a loop not shown to end;
- `Main`, pins, interrupts, tasks and drivers: those are a
  microcontroller's. A circuit's pins are its board file's.

Not there yet: a chip's block RAM (an array is registers, so a large one
is a large circuit), its multipliers (a product is made of sums), a PLL
(the clock is the board's crystal), and pins that are both in and out.

## Testing a circuit

A circuit's program is also its simulator. `Tick` is an ordinary
function, so on a computer or a microcontroller a program can call it in
a loop with any inputs you like and look at its variables. What it does
there is what the circuit does, clock for clock: that is how every
example here [is tested](checked.md#how-it-is-checked).
