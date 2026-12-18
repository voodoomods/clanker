; ---- what is the x86-64 processor's own, whatever the system (clanker/lib/cpu/x86_64.ll) ----

; A long copy and a long fill (clanker/lib/cpu/memory.ll): the processor's own
; string instructions, which every x86 since Ivy Bridge does a cache line at
; a time (ERMS). Forward, so a copy to a lower address may overlap.
define internal i1 @clanker.long.copy(ptr %d, ptr %s, i64 %n) nounwind alwaysinline {
  %r = call { ptr, ptr, i64 } asm sideeffect "rep movsb", "={rdi},={rsi},={rcx},0,1,2,~{memory}"(ptr %d, ptr %s, i64 %n)
  ret i1 true
}

define internal i1 @clanker.long.fill(ptr %d, i8 %b, i64 %n) nounwind alwaysinline {
  %r = call { ptr, i64 } asm sideeffect "rep stosb", "={rdi},={rcx},0,1,{al},~{memory}"(ptr %d, i64 %n, i8 %b)
  ret i1 true
}
