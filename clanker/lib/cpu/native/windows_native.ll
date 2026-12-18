; ---- calling a library the system has, on Windows (clanker/lib/cpu/native/windows_native.ll) ----
;
; Added after clanker/lib/cpu/windows_x86_64.ll when a program uses Native,
; or a library written with it. The bodies of native.clank's `extern`
; functions. A function is called with twelve 64-bit numbers, whatever it
; takes: in Microsoft's x64 convention the first four go in registers and
; the rest on the stack, where one that takes fewer never looks.

declare dllimport ptr @LoadLibraryExA(ptr, ptr, i32) nounwind
declare dllimport ptr @GetProcAddress(ptr, ptr) nounwind

; LOAD_LIBRARY_SEARCH_SYSTEM32: a DLL of that name beside the program, or
; in the folder it was started from, is not looked at.
define internal i64 @LibOpen(ptr %name, i32 %len) nounwind {
  %h = call ptr @LoadLibraryExA(ptr %name, ptr null, i32 2048)
  %r = ptrtoint ptr %h to i64
  ret i64 %r
}

define internal i64 @LibFind(i64 %library, ptr %name, i32 %len) nounwind {
  %h = inttoptr i64 %library to ptr
  %f = call ptr @GetProcAddress(ptr %h, ptr %name)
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
