; ---- what is the arm64 processor's own, whatever the system (clanker/lib/cpu/arm64.ll) ----

; No long copy or fill of its own (clanker/lib/cpu/memory.ll): the loop of
; vector loads and stores is what there is.
define internal i1 @clanker.long.copy(ptr %d, ptr %s, i64 %n) nounwind alwaysinline {
  ret i1 false
}

define internal i1 @clanker.long.fill(ptr %d, i8 %b, i64 %n) nounwind alwaysinline {
  ret i1 false
}
