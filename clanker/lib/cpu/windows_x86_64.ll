; ---- the start of a Windows program on x86-64, and what it asks of Windows (clanker/lib/cpu/windows_x86_64.ll) ----
;
; Everything goes through kernel32.dll, the only DLL the program imports
; (clanker/lib/cpu/kernel32.def lists what it uses). The build
; fills in the functions the start calls ($BOOT, $MAIN, $FINISH) and those
; of clanker/lib/cpu/windows.clank called from here ($CONWRITE, $CONREAD,
; $ARGCOUNT, $ARGCOPY). These are the bodies of the `extern` functions of
; clanker/lib/cpu/cpu.clank and windows.clank.

declare dllimport ptr @GetStdHandle(i32) nounwind
declare dllimport i32 @GetConsoleMode(ptr, ptr) nounwind
declare dllimport i32 @WriteFile(ptr, ptr, i32, ptr, ptr) nounwind
declare dllimport i32 @ReadFile(ptr, ptr, i32, ptr, ptr) nounwind
declare dllimport i32 @WriteConsoleW(ptr, ptr, i32, ptr, ptr) nounwind
declare dllimport i32 @ReadConsoleW(ptr, ptr, i32, ptr, ptr) nounwind
declare dllimport i32 @GetLastError() nounwind
declare dllimport void @ExitProcess(i32) noreturn nounwind
declare dllimport i32 @QueryPerformanceCounter(ptr) nounwind
declare dllimport i32 @QueryPerformanceFrequency(ptr) nounwind
declare dllimport void @Sleep(i32) nounwind
declare dllimport ptr @GetCommandLineW() nounwind

; Standard input, output and error: their handles, and whether each is a console.
@clanker.handle = internal global [3 x ptr] zeroinitializer, align 8
@clanker.console = internal global [3 x i8] zeroinitializer, align 1
@clanker.ticks = internal global i64 1, align 8       ; QueryPerformanceCounter's ticks a second

; A C object that uses floats names this; Microsoft's C library defines it.
@_fltused = global i32 0, align 4

; Windows starts a program here (lld-link's /entry), called as any function
; is: the stack on a 16-byte boundary before the return address was pushed.
define void @clanker_start() noreturn nounwind {
entry:
  %mode = alloca i32, align 4
  br label %std
std:
  %fd = phi i32 [ 0, %entry ], [ %fd1, %std ]
  %which = sub i32 -10, %fd                  ; STD_INPUT_HANDLE -10, OUTPUT -11, ERROR -12
  %h = call ptr @GetStdHandle(i32 %which)
  %fd64 = zext i32 %fd to i64
  %hp = getelementptr inbounds [3 x ptr], ptr @clanker.handle, i64 0, i64 %fd64
  store ptr %h, ptr %hp, align 8
  %isc = call i32 @GetConsoleMode(ptr %h, ptr %mode)
  %c = icmp ne i32 %isc, 0
  %c8 = zext i1 %c to i8
  %cp = getelementptr inbounds [3 x i8], ptr @clanker.console, i64 0, i64 %fd64
  store i8 %c8, ptr %cp, align 1
  %fd1 = add i32 %fd, 1
  %more = icmp ult i32 %fd1, 3
  br i1 %more, label %std, label %go
go:
  %q = call i32 @QueryPerformanceFrequency(ptr @clanker.ticks)
  call void @$BOOT()
  call void @$MAIN()
  call void @$FINISH()
  unreachable
}

define internal ptr @clanker.handle.of(i32 %fd) nounwind alwaysinline {
  %fd64 = sext i32 %fd to i64
  %hp = getelementptr inbounds [3 x ptr], ptr @clanker.handle, i64 0, i64 %fd64
  %h = load ptr, ptr %hp, align 8
  ret ptr %h
}

define internal i1 @clanker.is.console(i32 %fd) nounwind alwaysinline {
  %fd64 = sext i32 %fd to i64
  %cp = getelementptr inbounds [3 x i8], ptr @clanker.console, i64 0, i64 %fd64
  %c = load i8, ptr %cp, align 1
  %r = icmp ne i8 %c, 0
  ret i1 %r
}

; The pointer and the length a clanker array comes as, from s[start] on: the
; library's code has tested both against the length. A console is written
; through windows.clank's ConWrite, UTF-8 made UTF-16; anything else as it
; is. A failure is -5 (EIO): cpu.clank's WriteAll then ends the program
; with exit code 1, as on Linux when SIGPIPE is ignored. Windows has no
; SIGPIPE, so a closed pipe is such a failure.
define internal i64 @OsWrite(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
entry:
  %con = call i1 @clanker.is.console(i32 %fd)
  br i1 %con, label %console, label %file
console:
  %r = call i64 @$CONWRITE(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count)
  ret i64 %r
file:
  %h = call ptr @clanker.handle.of(i32 %fd)
  %at = sext i32 %start to i64
  %p = getelementptr inbounds i8, ptr %s, i64 %at
  %done = alloca i32, align 4
  store i32 0, ptr %done, align 4
  %ok = call i32 @WriteFile(ptr %h, ptr %p, i32 %count, ptr %done, ptr null)
  %good = icmp ne i32 %ok, 0
  br i1 %good, label %wrote, label %failed
wrote:
  %n = load i32, ptr %done, align 4
  %n64 = zext i32 %n to i64
  ret i64 %n64
failed:
  ret i64 -5
}

; Reads from s[start] on: how many bytes came, 0 at the end, or -5. A pipe
; whose writer has gone ends as a file does.
define internal i64 @OsRead(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
entry:
  %con = call i1 @clanker.is.console(i32 %fd)
  br i1 %con, label %console, label %file
console:
  %r = call i64 @$CONREAD(ptr %s, i32 %len, i32 %start, i32 %count)
  ret i64 %r
file:
  %h = call ptr @clanker.handle.of(i32 %fd)
  %at = sext i32 %start to i64
  %p = getelementptr inbounds i8, ptr %s, i64 %at
  %got = alloca i32, align 4
  store i32 0, ptr %got, align 4
  %ok = call i32 @ReadFile(ptr %h, ptr %p, i32 %count, ptr %got, ptr null)
  %good = icmp ne i32 %ok, 0
  br i1 %good, label %read, label %failed
read:
  %n = load i32, ptr %got, align 4
  %n64 = zext i32 %n to i64
  ret i64 %n64
failed:
  %e = call i32 @GetLastError()
  %pipe = icmp eq i32 %e, 109                ; ERROR_BROKEN_PIPE
  %eof = icmp eq i32 %e, 38                  ; ERROR_HANDLE_EOF
  %end = or i1 %pipe, %eof
  %v = select i1 %end, i64 0, i64 -5
  ret i64 %v
}

define internal void @OsExit(i32 %code) noreturn nounwind {
  call void @ExitProcess(i32 %code)
  unreachable
}

; Nanoseconds from QueryPerformanceCounter, whatever the clock asked for:
; Windows' one monotonic clock. Whole seconds and the rest apart, so that
; the product can't overflow.
define internal i64 @OsClock(i32 %clock) nounwind {
  %c = alloca i64, align 8
  %q = call i32 @QueryPerformanceCounter(ptr %c)
  %t = load i64, ptr %c, align 8
  %f = load i64, ptr @clanker.ticks, align 8
  %s = udiv i64 %t, %f
  %rest = urem i64 %t, %f
  %sn = mul i64 %s, 1000000000
  %rn = mul i64 %rest, 1000000000
  %rn2 = udiv i64 %rn, %f
  %ns = add i64 %sn, %rn2
  ret i64 %ns
}

; Sleeps the whole time: Sleep can end a tick early, so the clock says when
; it is done.
define internal i64 @OsSleep(i64 %ns) nounwind {
entry:
  %now0 = call i64 @OsClock(i32 1)
  %until = add i64 %now0, %ns
  br label %loop
loop:
  %now = call i64 @OsClock(i32 1)
  %left = sub i64 %until, %now
  %done = icmp sle i64 %left, 0
  br i1 %done, label %out, label %wait
wait:
  %up = add i64 %left, 999999
  %ms = udiv i64 %up, 1000000
  %big = icmp ugt i64 %ms, 2147483647
  %ms1 = select i1 %big, i64 2147483647, i64 %ms
  %ms32 = trunc i64 %ms1 to i32
  call void @Sleep(i32 %ms32)
  br label %loop
out:
  ret i64 0
}

define internal i1 @OsTerminal(i32 %fd) nounwind {
  %c = call i1 @clanker.is.console(i32 %fd)
  ret i1 %c
}

define internal i32 @ArgCount() nounwind {
  %n = call i32 @$ARGCOUNT()
  ret i32 %n
}

define internal i32 @ArgCopy(i32 %i, ptr %into, i32 %len) nounwind {
  %n = call i32 @$ARGCOPY(i32 %i, ptr %into, i32 %len)
  ret i32 %n
}

@clanker.cmd = internal global ptr null, align 8
@clanker.cmd.n = internal global i32 -1, align 4

define internal i32 @CmdLength() nounwind {
entry:
  %known = load i32, ptr @clanker.cmd.n, align 4
  %have = icmp sge i32 %known, 0
  br i1 %have, label %done, label %count
count:
  %p = call ptr @GetCommandLineW()
  store ptr %p, ptr @clanker.cmd, align 8
  %null = icmp eq ptr %p, null
  br i1 %null, label %store, label %loop
loop:
  %n = phi i32 [ 0, %count ], [ %n1, %step ]
  %up = getelementptr inbounds i16, ptr %p, i32 %n
  %u = load i16, ptr %up, align 2
  %end = icmp eq i16 %u, 0
  %most = icmp sge i32 %n, 32767
  %stop = or i1 %end, %most
  br i1 %stop, label %store, label %step
step:
  %n1 = add i32 %n, 1
  br label %loop
store:
  %len = phi i32 [ 0, %count ], [ %n, %loop ]
  store i32 %len, ptr @clanker.cmd.n, align 4
  ret i32 %len
done:
  ret i32 %known
}

; windows.clank asks only for units below CmdLength().
define internal i32 @CmdUnit(i32 %i) nounwind {
  %p = load ptr, ptr @clanker.cmd, align 8
  %up = getelementptr inbounds i16, ptr %p, i32 %i
  %u = load i16, ptr %up, align 2
  %r = zext i16 %u to i32
  ret i32 %r
}

; The first count units of w to the console fd is: 0, or -1 if it refused them.
define internal i64 @WriteUnits(i32 %fd, ptr %w, i32 %len, i32 %count) nounwind {
entry:
  %h = call ptr @clanker.handle.of(i32 %fd)
  %done = alloca i32, align 4
  br label %loop
loop:
  %at = phi i32 [ 0, %entry ], [ %at1, %wrote ]
  %left = sub i32 %count, %at
  %end = icmp sle i32 %left, 0
  br i1 %end, label %ok, label %write
write:
  %p = getelementptr inbounds i16, ptr %w, i32 %at
  store i32 0, ptr %done, align 4
  %r = call i32 @WriteConsoleW(ptr %h, ptr %p, i32 %left, ptr %done, ptr null)
  %n = load i32, ptr %done, align 4
  %good = icmp ne i32 %r, 0
  %some = icmp sgt i32 %n, 0
  %go = and i1 %good, %some
  br i1 %go, label %wrote, label %failed
wrote:
  %at1 = add i32 %at, %n
  br label %loop
ok:
  ret i64 0
failed:
  ret i64 -1
}

; Up to `most` units from the console into w: how many, or -1.
define internal i64 @ReadUnits(ptr %w, i32 %len, i32 %most) nounwind {
  %h = call ptr @clanker.handle.of(i32 0)
  %got = alloca i32, align 4
  store i32 0, ptr %got, align 4
  %r = call i32 @ReadConsoleW(ptr %h, ptr %w, i32 %most, ptr %got, ptr null)
  %good = icmp ne i32 %r, 0
  %n = load i32, ptr %got, align 4
  %n64 = zext i32 %n to i64
  %v = select i1 %good, i64 %n64, i64 -1
  ret i64 %v
}

; __chkstk: LLVM calls it before a frame of more than a page is made, with
; the frame's size in %rax. Windows commits a thread's stack a page at a
; time, as each guard page is touched, so each page from the top of the
; stack down to the frame's end is touched in order. Only the flags change;
; the caller then moves %rsp itself.
module asm ".text"
module asm ".globl __chkstk"
module asm "__chkstk:"
module asm "  push %rcx"
module asm "  push %rax"
module asm "  lea 24(%rsp), %rcx"
module asm "1:"
module asm "  cmp $0x1000, %rax"
module asm "  jb 2f"
module asm "  sub $0x1000, %rcx"
module asm "  test %rcx, (%rcx)"
module asm "  sub $0x1000, %rax"
module asm "  jmp 1b"
module asm "2:"
module asm "  sub %rax, %rcx"
module asm "  test %rcx, (%rcx)"
module asm "  pop %rax"
module asm "  pop %rcx"
module asm "  ret"

declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)
declare void @llvm.memset.p0.i64(ptr, i8, i64, i1)
