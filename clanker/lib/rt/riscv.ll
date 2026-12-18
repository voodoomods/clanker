
; ---- clanker's runtime for RISC-V: the routines LLVM's code generator
; calls for a copy or a fill it does not write out (clanker/lib/rt/riscv.ll).
; Each is in a section of its own, so a firmware carries only the ones it
; calls. "no-builtins" keeps LLVM from turning these loops back into calls
; to themselves. They go a byte at a time: the first chip they are for has
; 16 KB of flash, and nothing on it copies much.

define ptr @memcpy(ptr %d, ptr %s, i32 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memcpy" {
entry:
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %i1, %body ]
  %more = icmp ult i32 %i, %n
  br i1 %more, label %body, label %done
body:
  %sp = getelementptr i8, ptr %s, i32 %i
  %b = load i8, ptr %sp, align 1
  %dp = getelementptr i8, ptr %d, i32 %i
  store i8 %b, ptr %dp, align 1
  %i1 = add i32 %i, 1
  br label %loop
done:
  ret ptr %d
}

; Overlapping too: from the end down when the destination is the higher.
define ptr @memmove(ptr %d, ptr %s, i32 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memmove" {
entry:
  %up = icmp ule ptr %d, %s
  br i1 %up, label %forward, label %back
forward:
  %r = tail call ptr @memcpy(ptr %d, ptr %s, i32 %n)
  ret ptr %d
back:
  %i = phi i32 [ %n, %entry ], [ %i1, %body ]
  %more = icmp ne i32 %i, 0
  br i1 %more, label %body, label %done
body:
  %i1 = sub i32 %i, 1
  %sp = getelementptr i8, ptr %s, i32 %i1
  %b = load i8, ptr %sp, align 1
  %dp = getelementptr i8, ptr %d, i32 %i1
  store i8 %b, ptr %dp, align 1
  br label %back
done:
  ret ptr %d
}

define ptr @memset(ptr %d, i32 %c, i32 %n) nounwind noinline minsize optsize "no-builtins" section ".text.memset" {
entry:
  %b = trunc i32 %c to i8
  br label %loop
loop:
  %i = phi i32 [ 0, %entry ], [ %i1, %body ]
  %more = icmp ult i32 %i, %n
  br i1 %more, label %body, label %done
body:
  %dp = getelementptr i8, ptr %d, i32 %i
  store i8 %b, ptr %dp, align 1
  %i1 = add i32 %i, 1
  br label %loop
done:
  ret ptr %d
}
