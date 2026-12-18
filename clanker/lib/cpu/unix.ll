; ---- sockets, the environment and files, for the libraries that talk to a server (clanker/lib/cpu/unix.ll) ----
;
; Added after clanker/lib/cpu/linux.ll when a program says `using Gui;` or
; `using Sound;` (the build fills in the system calls'
; numbers). The bodies of unix.clank's `extern` functions, for x11.clank and
; pulse.clank: a socket to a server on this computer, a wait on it, the
; environment, a file, the computer's name. The protocols themselves, X11 and
; PulseAudio's, are spoken in those files; there is no libX11 and no libpulse.

; A unix socket, a stream: its descriptor, or -errno.
define internal i64 @UnixSocket() nounwind {
  ; AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC
  %r = call i64 @clanker.syscall(i64 $SYS_socket, i64 1, i64 524289, i64 0, i64 0, i64 0, i64 0)
  ret i64 %r
}

; Connects fd to the socket of the first n bytes of path (a 0 first: the
; abstract name space): 0, or -errno.
define internal i64 @UnixConnect(i32 %fd, ptr %path, i32 %len, i32 %n) nounwind {
entry:
  %addr = alloca [110 x i8], align 8
  call void @llvm.memset.p0.i64(ptr %addr, i8 0, i64 110, i1 false)
  store i16 1, ptr %addr, align 2                     ; sun_family: AF_UNIX
  %fits = icmp sle i32 %n, 107
  %k = select i1 %fits, i32 %n, i32 107
  %k64 = sext i32 %k to i64
  %to = getelementptr inbounds i8, ptr %addr, i64 2
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %path, i64 %k64, i1 false)
  %size = add i64 %k64, 2
  %fd64 = sext i32 %fd to i64
  %a = ptrtoint ptr %addr to i64
  %r = call i64 @clanker.syscall(i64 $SYS_connect, i64 %fd64, i64 %a, i64 %size, i64 0, i64 0, i64 0)
  ret i64 %r
}

; Sends count bytes of s from s[start] on: how many went, or -errno. With
; MSG_NOSIGNAL: a server that has gone is an error here, not SIGPIPE.
define internal i64 @UnixSend(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
  %at = sext i32 %start to i64
  %p = getelementptr inbounds i8, ptr %s, i64 %at
  %fd64 = sext i32 %fd to i64
  %a = ptrtoint ptr %p to i64
  %n = sext i32 %count to i64
  %r = call i64 @clanker.syscall(i64 $SYS_sendto, i64 %fd64, i64 %a, i64 %n, i64 16384, i64 0, i64 0)
  ret i64 %r
}

; Waits until fd can be read (or has been closed) or ms milliseconds
; have gone (-1: for ever): 1, 0 when the time is up, or -errno.
define internal i64 @UnixPoll(i32 %fd, i32 %ms) nounwind {
entry:
  %pfd = alloca [2 x i32], align 4
  %ts = alloca [2 x i64], align 8
  store i32 %fd, ptr %pfd, align 4
  %ev = getelementptr inbounds i32, ptr %pfd, i64 1
  store i32 1, ptr %ev, align 4                       ; POLLIN; revents 0
  %ever = icmp slt i32 %ms, 0
  br i1 %ever, label %call, label %timed
timed:
  %ms64 = sext i32 %ms to i64
  %s = udiv i64 %ms64, 1000
  %rest = urem i64 %ms64, 1000
  %ns = mul i64 %rest, 1000000
  store i64 %s, ptr %ts, align 8
  %nsp = getelementptr inbounds i64, ptr %ts, i64 1
  store i64 %ns, ptr %nsp, align 8
  br label %call
call:
  %tp = phi ptr [ null, %entry ], [ %ts, %timed ]
  %a = ptrtoint ptr %pfd to i64
  %t = ptrtoint ptr %tp to i64
  %r = call i64 @clanker.syscall(i64 $SYS_ppoll, i64 %a, i64 1, i64 %t, i64 0, i64 8, i64 0)
  ret i64 %r
}

; The environment variable of the first n bytes of name, copied into
; `into` as far as it fits: its whole length, or -1 where there is none.
; The environment's pointers follow argv's and its null.
define internal i32 @UnixEnv(ptr %name, i32 %nlen, i32 %n, ptr %into, i32 %len) nounwind {
entry:
  %argc = load i64, ptr @clanker.argc, align 8
  %argv = load ptr, ptr @clanker.argv, align 8
  %skip = add i64 %argc, 1
  %envp = getelementptr inbounds ptr, ptr %argv, i64 %skip
  %n64 = sext i32 %n to i64
  br label %next
next:
  %i = phi i64 [ 0, %entry ], [ %i1, %differ ]
  %ep = getelementptr inbounds ptr, ptr %envp, i64 %i
  %e = load ptr, ptr %ep, align 8
  %end = icmp eq ptr %e, null
  br i1 %end, label %none, label %compare
compare:
  %j = phi i64 [ 0, %next ], [ %j1, %same ]
  %at = icmp eq i64 %j, %n64
  br i1 %at, label %equals, label %byte
byte:
  %cp = getelementptr inbounds i8, ptr %e, i64 %j
  %c = load i8, ptr %cp, align 1
  %np = getelementptr inbounds i8, ptr %name, i64 %j
  %m = load i8, ptr %np, align 1
  %eq = icmp eq i8 %c, %m
  %j1 = add i64 %j, 1
  br i1 %eq, label %same, label %differ
same:
  br label %compare
equals:
  %qp = getelementptr inbounds i8, ptr %e, i64 %n64
  %q = load i8, ptr %qp, align 1
  %isq = icmp eq i8 %q, 61                            ; '='
  br i1 %isq, label %found, label %differ
differ:
  %i1 = add i64 %i, 1
  br label %next
found:
  %v0 = add i64 %n64, 1
  %v = getelementptr inbounds i8, ptr %e, i64 %v0
  br label %count
count:
  %k = phi i64 [ 0, %found ], [ %k1, %more ]
  %vp = getelementptr inbounds i8, ptr %v, i64 %k
  %vc = load i8, ptr %vp, align 1
  %stop = icmp eq i8 %vc, 0
  %k1 = add i64 %k, 1
  br i1 %stop, label %copy, label %more
more:
  br label %count
copy:
  %room = zext i32 %len to i64
  %less = icmp ult i64 %k, %room
  %c64 = select i1 %less, i64 %k, i64 %room
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %v, i64 %c64, i1 false)
  %big = icmp ugt i64 %k, 2147483647
  %k32 = trunc i64 %k to i32
  %r = select i1 %big, i32 2147483647, i32 %k32
  ret i32 %r
none:
  ret i32 -1
}

; Opens the file of the first n bytes of path to read: a descriptor, or -errno.
define internal i64 @UnixOpenFile(ptr %path, i32 %len, i32 %n) nounwind {
entry:
  %z = alloca [4096 x i8], align 1
  %fits = icmp slt i32 %n, 4096
  br i1 %fits, label %go, label %long
go:
  %n64 = sext i32 %n to i64
  call void @llvm.memcpy.p0.p0.i64(ptr %z, ptr %path, i64 %n64, i1 false)
  %e = getelementptr inbounds i8, ptr %z, i64 %n64
  store i8 0, ptr %e, align 1
  %a = ptrtoint ptr %z to i64
  ; AT_FDCWD, O_RDONLY | O_CLOEXEC
  %r = call i64 @clanker.syscall(i64 $SYS_openat, i64 -100, i64 %a, i64 524288, i64 0, i64 0, i64 0)
  ret i64 %r
long:
  ret i64 -36                                         ; -ENAMETOOLONG
}

define internal i64 @UnixClose(i32 %fd) nounwind {
  %fd64 = sext i32 %fd to i64
  %r = call i64 @clanker.syscall(i64 $SYS_close, i64 %fd64, i64 0, i64 0, i64 0, i64 0, i64 0)
  ret i64 %r
}

; The computer's name (uname's nodename) into `into`: its length, as much as fits.
define internal i32 @UnixHost(ptr %into, i32 %len) nounwind {
entry:
  %u = alloca [390 x i8], align 1
  call void @llvm.memset.p0.i64(ptr %u, i8 0, i64 390, i1 false)
  %a = ptrtoint ptr %u to i64
  %r = call i64 @clanker.syscall(i64 $SYS_uname, i64 %a, i64 0, i64 0, i64 0, i64 0, i64 0)
  %node = getelementptr inbounds i8, ptr %u, i64 65
  br label %count
count:
  %k = phi i32 [ 0, %entry ], [ %k1, %more ]
  %cp = getelementptr inbounds i8, ptr %node, i32 %k
  %c = load i8, ptr %cp, align 1
  %end = icmp eq i8 %c, 0
  %most = icmp sge i32 %k, 64
  %stop = or i1 %end, %most
  %k1 = add i32 %k, 1
  br i1 %stop, label %copy, label %more
more:
  br label %count
copy:
  %less = icmp slt i32 %k, %len
  %n = select i1 %less, i32 %k, i32 %len
  %n64 = sext i32 %n to i64
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %node, i64 %n64, i1 false)
  ret i32 %n
}
