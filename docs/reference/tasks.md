---
title: Tasks
description: Clanker's tasks, their priorities, Sleep, Channel and Signal, and tasks on both cores.
---

# Tasks

<!-- check: chips h7 pico s3; run h7 "got 25" -->
```clanker
static Channel squares;

[Task(2)]                   // the more urgent: runs as soon as a number comes
void Printer() {
    while (true) {
        uint n = squares.Receive();
        Print("got ");
        PrintLong(n);
        Print("\n");
    }
}

[Task(1)]
void Counter() {
    for (uint n = 1; n <= 5; n++) {
        Sleep(1000);
        squares.Send(n * n);
    }
}

void Main() { }             // the tasks start when Main returns
```

```text
got 1
got 4
got 9
got 16
got 25
```

Tasks run on every chip clanker builds for but the CH32V003.

## Declaring a task

`[Task(priority)]` or `[Task(priority, bytes)]` makes a function a task:
it runs on a stack of its own, as if it had the processor to itself.

- A task is `void Name()`, with a body: "`A` is a task: it is started
  with nothing and gives nothing back, so it must be `void A()`, with a
  body, and not exported".
- The priority is a constant from 0 to 255; the larger, the more
  urgent.
- The second number is the bytes of its stack: from 256 to a megabyte,
  a multiple of 16, and 512 at least on the ESP32s, the ESP32-P4 and
  the ESP8266. Without it, a task's stack is 1024 bytes on the ARM
  chips and 2048 on the ESP32s, the ESP32-P4 and the ESP8266.
- A program never calls a task: "`A` is a task: it starts by itself
  when `Main` returns, and a program can't call it".
- A task is not `atomic`, nor a handler.

## Which task runs

- Tasks start when `Main` returns. Until then none runs.
- The most urgent task that can run is the one that runs. When a more
  urgent one is woken, by a handler or by another task, it runs at once,
  in the middle of the less urgent one.
- Two tasks of one priority run in the order they are written.
- When no task can run, the processor sleeps.
- A task whose function returns ends. When the last one has ended, the
  program ends as it does when `Main` returns in a program without
  tasks ([A firmware's life](program.md)).
- Interrupt handlers run in the middle of any task. Once tasks run, the
  handlers have a stack of their own (2048 bytes), except on the
  ATmegas.

## Waiting

A task waits with one of these. Only a task may: a handler or `Main`
that reaches one, directly or through a call, is refused ("only a task
can wait").

| Call | Waits |
|---|---|
| `Sleep(us)` | for that many microseconds at least, and as much more as more urgent tasks and handlers take |
| `channel.Send(n)` | while the channel is full |
| `channel.Receive()` | until a number comes; gives it |
| `channel.ReceiveWithin(out n, us)` | for a number, for `us` microseconds at most; false when none came |
| `signal.Wait()` | until the signal is raised |
| `signal.WaitWithin(us)` | for `us` microseconds at most; false when it wasn't raised |

These never wait, and may be called from anywhere, a handler included:

| Call | Does |
|---|---|
| `channel.TrySend(n)` | sends, or gives false when the channel is full |
| `channel.TryReceive(out n)` | takes a number, or gives false when there is none |
| `channel.Count()` | how many numbers the channel holds |
| `signal.Raise()` | raises it: the most urgent task that waits for it goes on |

- A `Channel` carries `uint`s, in order, and holds 8.
- A `Signal` doesn't count: raised twice before a task waits, it is
  raised once.
- Their methods are `atomic`, so a channel or a signal that a handler
  and a task share needs no block around a call.
- Before `Main` returns, `Delay(ms)` waits by counting.

<!-- check: chips h7 pico s3 -->
```clanker
static Signal pressed;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) pressed.Raise();
}

[Task(3)]
void Button() {
    for (int i = 0; i < 3; i++) {
        pressed.Wait();
        Print("raised\n");
    }
}

void Main() {
    AlarmEvery(500000);
}
```

## Sharing

What tasks share with each other and with handlers is checked as
handlers' is: see [Interrupts and sharing](interrupts.md#shared-variables).
A change made with a read and a write, of a variable a more urgent task
also writes, goes in an [`atomic`](atomic.md) block: "this reads
`count`, works out the new value and writes it, and the task `Urgent`,
which also writes `count`, can run in between".

## Stacks

Each time tasks change, the library looks at the low end of the task
that stops: if its stack was too small, the program stops there.

```text
stopped: the stack of task 1 (0 is the most urgent) was too small
```

A task's locals and the calls it makes are on its stack. Big arrays
are kept as statics, not locals, so that the stacks stay small.

## Both cores

> **Works on:** Pico 2 W (RP2350), ESP32-S3

`[Core(1)]` puts a task on the second core; `[Core(0)]`, or none, on the
first. One task that names its core makes the program one for both
cores.

- Each core runs the most urgent of its own tasks that can run. A task
  stays on its core.
- `Main` and the interrupt handlers are the first core's.
- A channel or a signal works across the two cores.
- `atomic` is then a lock as well as interrupts off: one for the whole
  program, so that no `atomic` code runs on both cores at once. `Wait()`
  in an `atomic` block is refused; a task waits with a `Signal`.
- What a task on one core shares with code on the other is checked as
  if a handler shared it.

<!-- check: chips pico s3 -->
```clanker
static Channel work;

[Task(2)] [Core(1)]
void Squarer() {
    while (true) {
        uint n = work.Receive();
        Print($"{n * n}\n");
    }
}

[Task(1)]
void Feeder() {
    for (uint n = 1; n <= 4; n++) work.Send(n);
}

void Main() { }
```

On another chip `[Core]` is refused: "a task names its core ([Core]),
and on stm32h7 clanker runs tasks on one core: it runs them on two on
esp32s3, rp2350".

## On the ATmegas

The ATmega328P and the ATmega32U4 have 2 KB and 2.5 KB of RAM:

- 7 tasks at most.
- A stack is any number of bytes from 96, and 192 where the task gives
  none.
- A channel holds 8 numbers.
- Handlers run on the stack of the task they interrupt, so each stack
  has room for the deepest handler.
- A program with tasks has no `TickEvery`: tasks' sleeps use that
  timer's interrupt.

## In the emulators

Renode runs the STM32H7's tasks and QEMU the ESP32-S3's. picoem, the
Pico 2 W's emulator, runs no tasks: a Pico program with tasks is built
there, not run.
