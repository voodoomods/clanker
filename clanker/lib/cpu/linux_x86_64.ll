; ---- the start of a program on x86-64 Linux, and its system calls (clanker/lib/cpu/linux_x86_64.ll) ----

; Linux starts a program here, with argc at the top of the stack and the
; stack on a 16-byte boundary. The System V convention wants that boundary
; at every call, before the return address is pushed: the `and` makes it
; so whatever came, and the `call` pushes the address. %rbp is 0 for the
; outermost frame. clanker_start never returns; ud2 is there if it did.
define void @_start() naked noreturn nounwind {
  call void asm sideeffect "xor %ebp, %ebp\0A\09mov %rsp, %rdi\0A\09and $$-16, %rsp\0A\09call clanker_start\0A\09ud2", ""()
  unreachable
}

; One system call: its number in %rax, up to six arguments in %rdi, %rsi,
; %rdx, %r10, %r8, %r9; the result (or -errno) in %rax. The kernel uses %rcx
; and %r11, and may read or write the memory the arguments point to.
define internal i64 @clanker.syscall(i64 %n, i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f) nounwind alwaysinline {
  %r = call i64 asm sideeffect "syscall", "={rax},{rax},{rdi},{rsi},{rdx},{r10},{r8},{r9},~{rcx},~{r11},~{memory}"(i64 %n, i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f)
  ret i64 %r
}
