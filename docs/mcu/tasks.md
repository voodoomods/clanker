---
title: Tasks
description: Clanker's tasks, their priorities, channels and signals between them, sleeping, and tasks on a second core.
---

# Tasks

A [task](../glossary.md#task) is a function marked `[Task(n)]` that runs
on a stack of its own, written as if it had the processor to itself.
Clanker schedules tasks itself, with no RTOS underneath.

## Two tasks and a channel

<!-- check: chips h7 pico s3; run h7 "25" -->
```clanker
static Channel squares;

[Task(2)]
void Printer() {
    while (true) {
        uint n = squares.Receive();     // waits for a number
        PrintUInt(n);
        Print("\n");
    }
}

[Task(1)]
void Counter() {
    for (uint n = 1; n <= 5; n++) {
        Sleep(1000000);                 // one second
        squares.Send(n * n);
    }
}

void Main() { }                         // tasks start when it returns
```

```text
1
4
9
16
25
```

The number in `[Task(n)]` is the task's
[priority](../glossary.md#priority): the larger, the more urgent. The
most urgent task that can run is the one that runs. When `Counter`
sends a number, `Printer` wakes and runs at once, in the middle of
`Counter`.

A task waits by calling `Sleep` (in microseconds), a channel's
`Receive` or `Send`, or a signal's `Wait`. While no task can run, the
processor sleeps. A [channel](../glossary.md#channel) carries `uint`s
in order and holds eight; `Send` waits while it is full.

## From a handler to a task

A handler can't wait, but it can wake a task. `TrySend` and
`TryReceive` never wait, so a handler can use them; a
[signal](../glossary.md#signal)'s `Raise` wakes the task that waits on
it:

```clanker
static Signal tick;
static uint seconds;

[Interrupt(IrqAlarm)]
void OnAlarm() {
    if (AlarmRang()) tick.Raise();
}

[Task(1)]
void Clock() {
    while (true) {
        tick.Wait();
        seconds++;
        PrintUInt(seconds);
        Print(" s\n");
    }
}

void Main() {
    AlarmEvery(1000000);
}
```

Nothing is locked around these calls: a channel's and a signal's
methods are `atomic` themselves.

Only a task can wait. `Main` runs before the tasks start, so a wait in
`Main` is refused:

<!-- check: refuse "only a task can wait" -->
```clanker
[Task(1)]
void Blink() {
    Sleep(1000);
}

void Main() {
    Sleep(1000);
}
```

```text
error: this waits for something (it reaches `SwitchNow()`), and it is
reached from `Main`: only a task can wait. Before `Main` returns no task
runs; `Delay` waits by counting
```

Before the tasks start, `Delay` and `DelayMs` wait by counting the
clock, as step 9's `Main` did.

## Both cores

> **Works on:** Pico 2 W, ESP32-S3

The Pico 2 W and the ESP32-S3 have two [cores](../glossary.md#core).
A task runs on the first unless it says `[Core(1)]`. A channel works
across the two as it does on one:

<!-- check: chips pico s3 -->
```clanker
static Channel found;

static bool Prime(uint n) {
    if (n < 2) return false;
    for (uint d = 2; d * d <= n; d++) {
        if (n % d == 0) return false;
    }
    return true;
}

[Task(2)] [Core(1)]
void Search() {
    for (uint n = 2; n < 50; n++) {
        if (Prime(n)) found.Send(n);
    }
}

[Task(1)]
void Report() {
    while (true) {
        PrintUInt(found.Receive());
        Print(" ");
    }
}

void Main() { }
```

On two cores, `atomic` also takes the program's one lock, so what is
inside runs alone on both cores at once.

The full rules are in [Tasks](../reference/tasks.md).

Next: [Memory](memory.md).
