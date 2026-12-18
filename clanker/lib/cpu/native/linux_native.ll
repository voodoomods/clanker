; ---- calling a library the system has, on Linux (clanker/lib/cpu/native/linux_native.ll) ----
;
; Added after clanker/lib/cpu/linux.ll when a program uses Native, or a
; library written with it. The bodies of native.clank's `extern` functions.
; Such a program is started by the system's dynamic loader, which is what
; loads a .so and sets the C library up for it; the program itself calls
; nothing of the C library but dlopen and dlsym. A function is called with
; twelve 64-bit numbers, whatever it takes: the first go in registers and
; the rest on the stack, where one that takes fewer never looks.

declare ptr @dlopen(ptr, i32) nounwind
declare ptr @dlsym(ptr, ptr) nounwind

; RTLD_NOW | RTLD_GLOBAL
define internal i64 @LibOpen(ptr %name, i32 %len) nounwind {
  %h = call ptr @dlopen(ptr %name, i32 258)
  %r = ptrtoint ptr %h to i64
  ret i64 %r
}

define internal i64 @LibFind(i64 %library, ptr %name, i32 %len) nounwind {
  %h = inttoptr i64 %library to ptr
  %f = call ptr @dlsym(ptr %h, ptr %name)
  %r = ptrtoint ptr %f to i64
  ret i64 %r
}

define internal i64 @LibCall(i64 %function, i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f, i64 %g, i64 %h, i64 %i, i64 %j, i64 %k, i64 %l) nounwind {
  %p = inttoptr i64 %function to ptr
  %r = call i64 %p(i64 %a, i64 %b, i64 %c, i64 %d, i64 %e, i64 %f, i64 %g, i64 %h, i64 %i, i64 %j, i64 %k, i64 %l)
  ret i64 %r
}

define internal i64 @PlaceOf(ptr %a, i32 %len) nounwind {
  %p = ptrtoint ptr %a to i64
  ret i64 %p
}

define internal i64 @PlaceOfShorts(ptr %a, i32 %len) nounwind {
  %p = ptrtoint ptr %a to i64
  ret i64 %p
}

define internal i64 @PlaceOfInts(ptr %a, i32 %len) nounwind {
  %p = ptrtoint ptr %a to i64
  ret i64 %p
}

define internal i64 @PlaceOfLongs(ptr %a, i32 %len) nounwind {
  %p = ptrtoint ptr %a to i64
  ret i64 %p
}

define internal i64 @PlaceOfFloats(ptr %a, i32 %len) nounwind {
  %p = ptrtoint ptr %a to i64
  ret i64 %p
}

define internal i32 @PeekByte(i64 %at) nounwind {
  %p = inttoptr i64 %at to ptr
  %b = load volatile i8, ptr %p, align 1
  %r = zext i8 %b to i32
  ret i32 %r
}
