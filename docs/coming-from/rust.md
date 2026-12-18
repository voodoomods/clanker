---
title: Clanker for Rust programmers
description: Clanker's checks compared with Rust's ownership and borrowing, its tasks with Embassy and RTIC, and what Rust has that clanker does not.
---

# Clanker for Rust programmers

This page is for engineers who write embedded Rust. It compares how
each language keeps a program from going wrong, compares clanker's
tasks with Embassy and RTIC, and says what Rust gives you that clanker
does not.

Clanker does not have Rust's guarantees by another route. It has a
smaller language, and checks fitted to it. This page says what is
checked, how, and where the gaps are.

## Two ways to the same questions

Rust answers "who may change this memory, and when" with ownership,
borrowing and lifetimes, all in the types. Clanker answers it by taking
features away and checking what is left:

- **No heap, no stored references.** Everything is static or on the
  stack. A reference (`ref`, `in`, `out`, or an array parameter) can be
  passed down to a call, but never stored in a variable, a field or a
  static. With nothing stored, nothing outlives what it points to, and
  there are no lifetimes to write.
- **No two names for one memory in a call.** A call that would give a
  function two references to the same memory, one of them to change,
  is refused. So is a reference to memory the function also reaches by
  a static's name.
- **Shared state is found, not declared.** The compiler works out which
  variables an interrupt handler or a task shares with other code, and
  refuses the uses that would be unsafe outside `atomic { }`.
- **Checks the compiler proves away.** An index outside its array, a
  division by zero and a broken `requires` stop the program. The
  compiler proves most of these can't happen and leaves the test out.

Where the two compare directly:

| | Rust | Clanker |
|---|---|---|
| Aliasing | the borrow checker, through lifetimes | references are never stored; a call that gives one memory two names is refused |
| Data shared with an interrupt | `Mutex<RefCell<..>>` and `critical_section`, or RTIC's resources | found by the compiler; unsafe uses refused outside `atomic` |
| An index outside the slice | a panic; LLVM removes the test when it can | a stop; clanker's own prover removes the test when it can |
| Whole-number overflow | a panic in a debug build, wraps in a release build by default | always wraps |
| A precondition | an `assert!` in the function | `requires`: proven, tested at the call, or refused |
| A failure at run time | a panic, with a handler you choose | a stop: the console says the file and line, and the program halts; it can't be caught |
| An escape hatch | `unsafe` | none in the language; C linked in and register writes are not checked |
| The heap | `alloc`, if you bring an allocator | none |

### Aliasing

The call below gives `Copy` the same array to read and to change. Rust's
borrow checker refuses the same thing in `copy(&a, &mut a)`. Clanker
refuses it by looking at the call:

<!-- check: refuse "twice" -->
```clanker
static int[4] a;

static void Copy(in int[] from, ref int[] to) {
    for (int i = 0; i < to.Length; i++) to[i] = from[i];
}

void Main() {
    Copy(a, ref a);
}
```

```text
error: this call gives `Copy` `a` twice, and at least once to be changed:
inside, its two parameters would be one variable. Copy one into a local first
```

Because no two references alias, the compiler tells the optimizer so, as rustc
does with `&mut`. The price is expressiveness: a struct can't hold a
reference, so a linked list of references can't be built. See
[References and aliasing](../reference/references.md).

### Sharing with an interrupt

In Rust on bare metal, a counter shared with a handler is usually
written like this:

```rust
static COUNT: Mutex<Cell<u32>> = Mutex::new(Cell::new(0));

#[interrupt]
fn TIM2() {
    critical_section::with(|cs| {
        let c = COUNT.borrow(cs);
        c.set(c.get() + 1);
    });
}
```

In clanker nothing marks the variable. The compiler sees that the
handler and `Main` both use `ticks`, reads it from memory each time,
and refuses what could go wrong:

<!-- check: run h7 "ticks" -->
```clanker
static uint ticks;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) ticks++;   // Main can't run in the middle of this
}

void Main() {
    AlarmEvery(1000);
    DelayMs(100);
    uint seen;
    atomic {
        seen = ticks;           // read and reset as one step
        ticks = 0;
    }
    PrintUInt(seen);
    Print(" ticks\n");
}
```

Without the `atomic` block, `ticks -= 10;` in `Main` is refused: the
handler could run between the read and the write. So is a 64-bit shared
value read outside `atomic`, a shared array passed by reference, and a
shared struct used whole. An `atomic` block turns every interrupt off,
not only the ones that share the data, as RTIC's priority ceilings
would; on two cores it also holds the program's one lock. See
[Interrupts and sharing](../reference/interrupts.md) and
[Atomic](../reference/atomic.md).

One gap that Rust's types don't close: a loop that tests a flag and
then sleeps (`wfi`) can sleep for good if the interrupt comes between
the test and the sleep. In clanker the two go in one block,
`atomic { while (!flag) Wait(); }`: the sleep lets interrupts in as it
begins, so the interrupt can't be missed. Inside a task, `Signal.Wait`
does the same.

### Checks, proofs and requires

A function says what it asks of its callers, and the compiler holds
every call to it:

```clanker
static int[8] table;

static int Get(in int[] from, int i)
    requires 0 <= i && i < from.Length
{
    return from[i];     // no test: every call keeps the promise
}

void Main() {
    table[6] = 66;
    PrintInt(Get(table, 6));    // proven at the call: no test at all
    Print("\n");
}
```

A call it can prove keeps the promise has no test; one it can't prove
is tested at the call; one that never can is refused. `clanker
checks` lists the tests left in a program and where they are. The
prover doesn't yet follow statics or a struct's fields, so an index read
from one keeps its test. See [Checks and requires](../reference/checks.md).

## Tasks, Embassy and RTIC

Embassy's tasks are `async` functions: they share one stack, and an
executor polls them at each `.await`.

```rust
#[embassy_executor::task]
async fn counter(tx: Sender<'static, NoopRawMutex, u32, 8>) {
    for n in 1..=5u32 {
        Timer::after_millis(1000).await;
        tx.send(n * n).await;
    }
}
```

A clanker task is a function marked `[Task(priority)]`. Each has a stack
of its own, and the most urgent task that can run is the one that runs:
when a handler or a task wakes a more urgent one, it runs at once, in
the middle of the less urgent one. There is no `async` and no `.await`;
a task waits by calling `Sleep`, a channel's `Send` or `Receive`, or a
signal's `Wait`.

<!-- check: chips h7 pico s3; run h7 "got 25" -->
```clanker
static Channel squares;

[Task(2)]           // the more urgent: runs when a number comes
void Printer() {
    while (true) {
        uint n = squares.Receive();
        Print("got ");
        PrintUInt(n);
        Print("\n");
    }
}

[Task(1)]
void Counter() {
    for (uint n = 1; n <= 5; n++) {
        Sleep(1000000);         // microseconds
        squares.Send(n * n);
    }
}

void Main() { }             // the tasks start when Main returns
```

- **Closer to RTIC than to Embassy** in how it runs: priorities decide,
  and a more urgent task takes the processor at once. Each task has a
  stack of its own, sized by `[Task(priority, bytes)]` where the usual
  size isn't right.
- **Both cores:** `[Core(1)]` puts a task on the second core of the
  ESP32-S3 and the RP2350. A channel or a signal works across the two.
- **A channel carries one `uint`.** There are no generics, so a channel
  of structs or of other types doesn't exist.
- **What tasks share** is checked as what handlers share is.

The numbers against FreeRTOS and Embassy are in the
[tasks benchmarks](https://clankerlang.dev/benchmarks/tasks/). One loss is in the known
limitations: a task woken on the same core, built for size on the S3, is
3% behind Embassy. See [Tasks](../reference/tasks.md).

## What Rust gives that clanker does not

- **The type system.** Traits, generics, enums that carry data, `Option`
  and `Result`, closures. Clanker's enums are named numbers, and a
  failure is reported through an `out` parameter or a returned `bool`.
- **Ownership in the types.** Rust's rules let a program store
  references and build data structures safely. Clanker gets its checks
  by not allowing those things.
- **Crates.** Rust has PACs and HALs for hundreds of chips, and drivers
  for thousands of parts. Clanker has its own library for eleven chips,
  seven of them supported, and no package manager.
- **Tooling.** Cargo, rust-analyzer, probe-rs, `defmt`, and debuggers
  that step through source. Clanker writes no debugger information
  (DWARF) yet, and its compiler stops at the first error.
- **A heap,** when you want one, through `alloc`.
- **Maturity.** Embedded Rust has years of production use and many
  contributors. Clanker is an alpha, built and tested by one developer
  on one set of boards. See [Known limitations](https://clankerlang.dev/resources/limitations/).

## What clanker aims at instead

- **Reading like C#.** Structs with methods, enums, attributes,
  `PascalCase`. A reader who knows C# or C reads a clanker program
  without learning lifetimes or `async`.
- **The whole firmware in one language.** The clock, the console, the
  scheduler and the drivers are clanker source, compiled with the
  program. What can't be written in clanker, such as the
  code that stores one task's registers and loads another's, the
  compiler writes itself. There is no SDK, RTOS or C library
  underneath.
- **The cost of each feature, measured.** Each feature is timed against
  C, and against Rust where there is a Rust to compare with, on the
  boards. Losses are published. The
  [benchmarks](https://clankerlang.dev/benchmarks/) have the results, among them
  [the language's kernels](https://clankerlang.dev/benchmarks/language/),
  [tasks](https://clankerlang.dev/benchmarks/tasks/) and [crypto](https://clankerlang.dev/benchmarks/crypto/).
  One loss from the known limitations: in the crypto code, a signature
  or a certificate check takes 4.7 to 5.6 KB of stack, against about
  2 KB for mbedTLS (which also takes a heap) and under 1 KB for
  micro-ecc.
