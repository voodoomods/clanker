; ---- a Linux program's start and its system calls (clanker/lib/cpu/linux.ll) ----
;
; The same for every architecture: the architecture's own file
; (linux_x86_64.ll, linux_arm64.ll) has _start, which comes here with the
; stack as Linux left it, and @clanker.syscall, one system call.
; The build fills in the calls' numbers ($SYS_...) and the
; functions the start calls ($BOOT, $MAIN, $FINISH). These are the bodies
; of the `extern` functions of clanker/lib/cpu/cpu.clank.

@clanker.argc = internal global i64 0, align 8
@clanker.argv = internal global ptr null, align 8

; From _start: the stack holds argc, then argv's pointers, a null, the
; environment's, a null, and the auxiliary vector.
define void @clanker_start(ptr %sp) noreturn nounwind {
  %argc = load i64, ptr %sp, align 8
  %argv = getelementptr inbounds i8, ptr %sp, i64 8
  store i64 %argc, ptr @clanker.argc, align 8
  store ptr %argv, ptr @clanker.argv, align 8
  call void @clanker.stack()
  call void @$BOOT()
  call void @$MAIN()
  call void @$FINISH()
  unreachable
}

; The stack may grow to the hard limit, not the soft one (8 MB as most
; systems set it): a local array of 40 MB then works. How far it can grow
; was fixed when the program was loaded, below where Linux maps what it maps
; (128 MB at least, from the soft limit then); past that, as past any limit,
; the program ends with SIGSEGV.
define internal void @clanker.stack() nounwind {
  %old = alloca [2 x i64], align 8
  %new = alloca [2 x i64], align 8
  %o = ptrtoint ptr %old to i64
  %r = call i64 @clanker.syscall(i64 $SYS_prlimit64, i64 0, i64 3, i64 0, i64 %o, i64 0, i64 0)
  %ok = icmp eq i64 %r, 0
  br i1 %ok, label %raise, label %done
raise:
  %hp = getelementptr inbounds i64, ptr %old, i64 1
  %hard = load i64, ptr %hp, align 8
  store i64 %hard, ptr %new, align 8
  %np = getelementptr inbounds i64, ptr %new, i64 1
  store i64 %hard, ptr %np, align 8
  %n = ptrtoint ptr %new to i64
  %r2 = call i64 @clanker.syscall(i64 $SYS_prlimit64, i64 0, i64 3, i64 %n, i64 0, i64 0, i64 0)
  br label %done
done:
  ret void
}

; The pointer and the length a clanker array comes as, from s[start] on: the
; library's code has tested both against the length.
define internal i64 @OsWrite(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
  %at = sext i32 %start to i64
  %p = getelementptr inbounds i8, ptr %s, i64 %at
  %fd64 = sext i32 %fd to i64
  %a = ptrtoint ptr %p to i64
  %n = sext i32 %count to i64
  %r = call i64 @clanker.syscall(i64 $SYS_write, i64 %fd64, i64 %a, i64 %n, i64 0, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @OsRead(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
  %at = sext i32 %start to i64
  %p = getelementptr inbounds i8, ptr %s, i64 %at
  %fd64 = sext i32 %fd to i64
  %a = ptrtoint ptr %p to i64
  %n = sext i32 %count to i64
  %r = call i64 @clanker.syscall(i64 $SYS_read, i64 %fd64, i64 %a, i64 %n, i64 0, i64 0, i64 0)
  ret i64 %r
}

define internal void @OsExit(i32 %code) noreturn nounwind {
  %c = sext i32 %code to i64
  %r = call i64 @clanker.syscall(i64 $SYS_exit_group, i64 %c, i64 0, i64 0, i64 0, i64 0, i64 0)
  unreachable
}

; clock_gettime: { seconds, nanoseconds }, as nanoseconds.
define internal i64 @OsClock(i32 %clock) nounwind {
  %ts = alloca [2 x i64], align 8
  %c = sext i32 %clock to i64
  %a = ptrtoint ptr %ts to i64
  %r = call i64 @clanker.syscall(i64 $SYS_clock_gettime, i64 %c, i64 %a, i64 0, i64 0, i64 0, i64 0)
  %s = load i64, ptr %ts, align 8
  %np = getelementptr inbounds i64, ptr %ts, i64 1
  %ns = load i64, ptr %np, align 8
  %m = mul i64 %s, 1000000000
  %t = add i64 %m, %ns
  ret i64 %t
}

; nanosleep for the whole time: a signal that comes in the middle (EINTR)
; leaves what remains in the second record, and the sleep goes on with it.
define internal i64 @OsSleep(i64 %ns) nounwind {
entry:
  %want = alloca [2 x i64], align 8
  %left = alloca [2 x i64], align 8
  %pos = icmp sgt i64 %ns, 0
  br i1 %pos, label %go, label %done
go:
  %s = udiv i64 %ns, 1000000000
  %n = urem i64 %ns, 1000000000
  store i64 %s, ptr %want, align 8
  %wn = getelementptr inbounds i64, ptr %want, i64 1
  store i64 %n, ptr %wn, align 8
  br label %again
again:
  %a = ptrtoint ptr %want to i64
  %b = ptrtoint ptr %left to i64
  %r = call i64 @clanker.syscall(i64 $SYS_nanosleep, i64 %a, i64 %b, i64 0, i64 0, i64 0, i64 0)
  %intr = icmp eq i64 %r, -4
  br i1 %intr, label %more, label %out
more:
  %ls = load i64, ptr %left, align 8
  %lnp = getelementptr inbounds i64, ptr %left, i64 1
  %ln = load i64, ptr %lnp, align 8
  store i64 %ls, ptr %want, align 8
  store i64 %ln, ptr %wn, align 8
  br label %again
out:
  ret i64 %r
done:
  ret i64 0
}

; ioctl TCGETS, which only a terminal answers: its 60 bytes of settings
; (struct termios, the kernel's) are not looked at.
define internal zeroext i1 @OsTerminal(i32 %fd) nounwind {
  %t = alloca [64 x i8], align 8
  %f = sext i32 %fd to i64
  %a = ptrtoint ptr %t to i64
  %r = call i64 @clanker.syscall(i64 $SYS_ioctl, i64 %f, i64 21505, i64 %a, i64 0, i64 0, i64 0)
  %yes = icmp eq i64 %r, 0
  ret i1 %yes
}

define internal i32 @ArgCount() nounwind {
  %n = load i64, ptr @clanker.argc, align 8
  %r = trunc i64 %n to i32
  ret i32 %r
}

; Argument i, copied into the array as far as it fits: its whole length, or
; -1 where there is none.
define internal i32 @ArgCopy(i32 %i, ptr %into, i32 %len) nounwind {
entry:
  %argc = load i64, ptr @clanker.argc, align 8
  %i64 = sext i32 %i to i64
  %neg = icmp slt i64 %i64, 0
  %past = icmp sge i64 %i64, %argc
  %none = or i1 %neg, %past
  br i1 %none, label %nothing, label %find
nothing:
  ret i32 -1
find:
  %argv = load ptr, ptr @clanker.argv, align 8
  %pp = getelementptr inbounds ptr, ptr %argv, i64 %i64
  %s = load ptr, ptr %pp, align 8
  br label %count
count:
  %n = phi i64 [ 0, %find ], [ %n1, %step ]
  %cp = getelementptr inbounds i8, ptr %s, i64 %n
  %c = load i8, ptr %cp, align 1
  %end = icmp eq i8 %c, 0
  br i1 %end, label %copy, label %step
step:
  %n1 = add i64 %n, 1
  br label %count
copy:
  %room = zext i32 %len to i64
  %less = icmp ult i64 %n, %room
  %k = select i1 %less, i64 %n, i64 %room
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %s, i64 %k, i1 false)
  %most = icmp ugt i64 %n, 2147483647
  %n32 = trunc i64 %n to i32
  %r = select i1 %most, i32 2147483647, i32 %n32
  ret i32 %r
}

declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)
declare void @llvm.memset.p0.i64(ptr, i8, i64, i1)
