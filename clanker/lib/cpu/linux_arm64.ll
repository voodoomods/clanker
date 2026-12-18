; ---- the start of a program on arm64 Linux, and its system calls (clanker/lib/cpu/linux_arm64.ll) ----

; Linux starts a program here, with argc at the top of the stack and sp on
; a 16-byte boundary, which AAPCS64 keeps everywhere. The frame pointer and
; the link register are 0 for the outermost frame. clanker_start never
; returns; brk is there if it did.
define void @_start() naked noreturn nounwind {
  call void asm sideeffect "mov x29, xzr\0A\09mov x30, xzr\0A\09mov x0, sp\0A\09bl clanker_start\0A\09brk #0", ""()
  unreachable
}

; One system call: its number in x8, up to six arguments in x0 to x5; the
; result (or -errno) in x0. The kernel may read or write the memory the
; arguments point to.
define internal i64 @clanker.syscall(i64 %n, i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f) nounwind alwaysinline {
  %r = call i64 asm sideeffect "svc #0", "={x0},{x8},{x0},{x1},{x2},{x3},{x4},{x5},~{memory}"(i64 %n, i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f)
  ret i64 %r
}
