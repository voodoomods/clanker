
; ---- clanker's runtime for AVR: the routines LLVM's code generator calls
; for a copy or a fill it does not write out (clanker/lib/rt/avr.ll). They are
; riscv.ll's with 16-bit counts, which is what a size is on this processor.
; Each is in a section of its own, so a firmware carries only the ones it
; calls. Multiplication, division and floats are avr-gcc's libgcc's.

define ptr @memcpy(ptr %d, ptr %s, i16 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memcpy" {
entry:
  br label %loop
loop:
  %i = phi i16 [ 0, %entry ], [ %i1, %body ]
  %more = icmp ult i16 %i, %n
  br i1 %more, label %body, label %done
body:
  %sp = getelementptr i8, ptr %s, i16 %i
  %b = load i8, ptr %sp, align 1
  %dp = getelementptr i8, ptr %d, i16 %i
  store i8 %b, ptr %dp, align 1
  %i1 = add i16 %i, 1
  br label %loop
done:
  ret ptr %d
}

; Overlapping too: from the end down when the destination is the higher.
define ptr @memmove(ptr %d, ptr %s, i16 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memmove" {
entry:
  %up = icmp ule ptr %d, %s
  br i1 %up, label %forward, label %back
forward:
  %r = tail call ptr @memcpy(ptr %d, ptr %s, i16 %n)
  ret ptr %d
back:
  %i = phi i16 [ %n, %entry ], [ %i1, %body ]
  %more = icmp ne i16 %i, 0
  br i1 %more, label %body, label %done
body:
  %i1 = sub i16 %i, 1
  %sp = getelementptr i8, ptr %s, i16 %i1
  %b = load i8, ptr %sp, align 1
  %dp = getelementptr i8, ptr %d, i16 %i1
  store i8 %b, ptr %dp, align 1
  br label %back
done:
  ret ptr %d
}

define ptr @memset(ptr %d, i16 %c, i16 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memset" {
entry:
  %b = trunc i16 %c to i8
  br label %loop
loop:
  %i = phi i16 [ 0, %entry ], [ %i1, %body ]
  %more = icmp ult i16 %i, %n
  br i1 %more, label %body, label %done
body:
  %dp = getelementptr i8, ptr %d, i16 %i
  store i8 %b, ptr %dp, align 1
  %i1 = add i16 %i, 1
  br label %loop
done:
  ret ptr %d
}
