---
title: Clanker
description: >-
  The language for silicon: one language for MCUs, FPGAs, GPUs and CPUs,
  as simple to write as C#, and measured against C, Rust, Verilog, CUDA
  and HIP.
template: home.html
hide:
  - navigation
  - toc
---

<!-- The home page's layout is overrides/home.html. This file is the
     programs in its tabs, so that tests/docs.py compiles them like every
     other page's. The function Step is the same in all four: tests/docs.py
     checks that too. -->

=== "An MCU"

    <!-- check: chips pico -->
    ```clanker
    // The same Step, as a whole firmware: it checks the bytes that arrive
    // on a serial port. Nothing runs underneath it.

    byte Step(byte crc, byte data) {
        byte c = (byte)(crc ^ data);
        for (int i = 0; i < 8; i++)
            c = (c & 0x80) != 0
                ? (byte)((c << 1) ^ 0x07)
                : (byte)(c << 1);
        return c;
    }

    void Main() {
        UartOn(UART1, 115200);
        byte crc = 0;
        while (true) {
            if (!UartTake(UART1, out byte data)) continue;
            crc = Step(crc, data);
            Print($"{crc:X2}\n");
        }
    }
    ```

=== "An FPGA"

    <!-- check: circuit -->
    ```clanker
    // The same Step, as a circuit in an FPGA. Tick is one clock: the eight
    // rounds are eight pieces of logic, so a byte goes in at every clock.

    public static byte crc;         // a register, and an output

    byte Step(byte crc, byte data) {
        byte c = (byte)(crc ^ data);
        for (int i = 0; i < 8; i++)
            c = (c & 0x80) != 0
                ? (byte)((c << 1) ^ 0x07)
                : (byte)(c << 1);
        return c;
    }

    void Tick(byte data, bool valid) {      // the inputs
        if (valid) crc = Step(crc, data);
    }
    ```

=== "A GPU"

    <!-- check: kernel -->
    ```clanker
    // The same Step, run by a graphics card: one item a message, thousands
    // of messages at once.

    byte Step(byte crc, byte data) {
        byte c = (byte)(crc ^ data);
        for (int i = 0; i < 8; i++)
            c = (c & 0x80) != 0
                ? (byte)((c << 1) ^ 0x07)
                : (byte)(c << 1);
        return c;
    }

    [Kernel(64)]
    void Check(int size, in byte[] messages, ref byte[] crcs)
        requires size > 0 && (long)size * Items() <= messages.Length && crcs.Length >= Items()
    {
        int at = Item() * size;
        byte crc = 0;
        for (int i = 0; i < size; i++) crc = Step(crc, messages[at + i]);
        crcs[Item()] = crc;
    }
    ```

=== "A CPU"

    <!-- check: computer -->
    ```clanker
    // The same Step, for the computer you are sitting at:  crc8 < file

    static byte[65536] buffer;

    byte Step(byte crc, byte data) {
        byte c = (byte)(crc ^ data);
        for (int i = 0; i < 8; i++)
            c = (c & 0x80) != 0
                ? (byte)((c << 1) ^ 0x07)
                : (byte)(c << 1);
        return c;
    }

    void Main() {
        byte crc = 0;
        int n = Read(ref buffer, 0, buffer.Length);
        while (n > 0) {
            for (int i = 0; i < n && i < buffer.Length; i++) crc = Step(crc, buffer[i]);
            n = Read(ref buffer, 0, buffer.Length);
        }
        Print($"{crc:X2}\n");
    }
    ```
