@ The RP2040's second boot stage, as clanker writes it: the 252 bytes (and
@ a checksum after them) at the start of flash that the chip's boot ROM
@ copies to RAM and runs before anything else. Its job is to make flash
@ readable as memory at 0x10000000 and to start the program there.
@
@ It asks the ROM itself to do the first: the ROM's routine 'CX' sets the
@ flash's interface to the plain read (03h) every serial flash knows, so
@ this stage names no flash chip. That read is slow, and a clanker firmware
@ runs from RAM: flash is read once, when the reset code copies the program
@ there.
@
@ The ROM enters with lr = 0. A program that has written flash enters with
@ a call, to make flash readable again, and gets its return.
@
@ clanker/lib/chips/rp2040/chip.toml holds these bytes (boot2); tests/rp2040.py
@ assembles this file and checks they are the same.
        .syntax unified
        .cpu cortex-m0plus
        .thumb
        .section .boot2, "ax"
        .global boot2
        .thumb_func
boot2:
        push    {lr}
        movs    r0, #0x14
        ldrh    r0, [r0]                @ the ROM's table of routines
        movs    r2, #0x18
        ldrh    r2, [r2]                @ its routine that looks one up
        ldr     r1, =0x5843             @ 'C', 'X'
        blx     r2
        blx     r0                      @ flash as memory, by the 03h read
        pop     {r0}
        cmp     r0, #0
        beq     1f
        bx      r0                      @ called: back to the caller
1:      ldr     r0, =0x10000100         @ the program's vector table
        ldr     r1, =0xE000ED08         @ the core's VTOR
        str     r0, [r1]
        ldmia   r0, {r0, r1}            @ its stack's first address, its reset code
        msr     msp, r0
        bx      r1
        .pool
