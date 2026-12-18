; ---- a program's files on Linux (clanker/lib/cpu/files/linux_files.ll) ----
;
; Added after clanker/lib/cpu/unix.ll when a program says `using Files;`. The
; bodies of files_linux.clank's `extern` functions, a system call each: the
; build fills in their numbers.

define internal i64 @FileOpened(ptr %path, i32 %len, i1 %write) nounwind {
  %a = ptrtoint ptr %path to i64
  ; O_CLOEXEC; to write, O_WRONLY | O_CREAT | O_TRUNC as well, mode 0666
  %flags = select i1 %write, i64 524865, i64 524288
  %r = call i64 @clanker.syscall(i64 $SYS_openat, i64 -100, i64 %a, i64 %flags, i64 438, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @FileShut(i32 %fd) nounwind {
  %fd64 = sext i32 %fd to i64
  %r = call i64 @clanker.syscall(i64 $SYS_close, i64 %fd64, i64 0, i64 0, i64 0, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @FileGot(i32 %fd, i64 %from, ptr %into, i32 %len, i32 %at, i32 %count) nounwind {
  %fd64 = sext i32 %fd to i64
  %at64 = sext i32 %at to i64
  %p = getelementptr inbounds i8, ptr %into, i64 %at64
  %a = ptrtoint ptr %p to i64
  %n = sext i32 %count to i64
  %r = call i64 @clanker.syscall(i64 $SYS_pread64, i64 %fd64, i64 %a, i64 %n, i64 %from, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @FileGave(i32 %fd, ptr %from, i32 %len, i32 %at, i32 %count) nounwind {
  %fd64 = sext i32 %fd to i64
  %at64 = sext i32 %at to i64
  %p = getelementptr inbounds i8, ptr %from, i64 %at64
  %a = ptrtoint ptr %p to i64
  %n = sext i32 %count to i64
  %r = call i64 @clanker.syscall(i64 $SYS_write, i64 %fd64, i64 %a, i64 %n, i64 0, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @FileEnd(i32 %fd) nounwind {
  %fd64 = sext i32 %fd to i64
  %r = call i64 @clanker.syscall(i64 $SYS_lseek, i64 %fd64, i64 0, i64 2, i64 0, i64 0, i64 0)
  ret i64 %r
}

define internal i64 @FileNames(i32 %fd, ptr %into, i32 %len) nounwind {
  %fd64 = sext i32 %fd to i64
  %a = ptrtoint ptr %into to i64
  %n = sext i32 %len to i64
  %r = call i64 @clanker.syscall(i64 $SYS_getdents64, i64 %fd64, i64 %a, i64 %n, i64 0, i64 0, i64 0)
  ret i64 %r
}
