; ---- what a Windows program that uses Sound asks of Windows (clanker/lib/cpu/sound/windows_sound.ll) ----
;
; Added after clanker/lib/cpu/windows_x86_64.ll when a program says
; `using Sound;`. The bodies of wave.clank's
; `extern` functions: winmm.dll's waveOut, and the buffers it plays from,
; which must stay where they are until it has played them.

declare dllimport i32 @waveOutOpen(ptr, i32, ptr, i64, i64, i32) nounwind
declare dllimport i32 @waveOutClose(ptr) nounwind
declare dllimport i32 @waveOutPrepareHeader(ptr, ptr, i32) nounwind
declare dllimport i32 @waveOutUnprepareHeader(ptr, ptr, i32) nounwind
declare dllimport i32 @waveOutWrite(ptr, ptr, i32) nounwind
declare dllimport i32 @waveOutReset(ptr) nounwind
declare dllimport i32 @waveOutPause(ptr) nounwind
declare dllimport i32 @waveOutRestart(ptr) nounwind
declare dllimport i32 @waveOutGetPosition(ptr, ptr, i32) nounwind

; WAVEHDR, 48 bytes: lpData, dwBufferLength, dwBytesRecorded, dwUser,
; dwFlags (1 WHDR_DONE, 2 WHDR_PREPARED), dwLoops, lpNext, reserved.
%clanker.wavehdr = type { ptr, i32, i32, i64, i32, i32, ptr, i64 }
@clanker.wave = internal global ptr null, align 8
@clanker.wave.hdr = internal global [32 x %clanker.wavehdr] zeroinitializer, align 8
@clanker.wave.data = internal global [32 x [8192 x i8]] zeroinitializer, align 16

define internal i32 @WaveOpen(i32 %rate) nounwind {
  %fmt = alloca [18 x i8], align 4                    ; WAVEFORMATEX
  store i16 1, ptr %fmt, align 4                      ; WAVE_FORMAT_PCM
  %f2 = getelementptr inbounds i8, ptr %fmt, i64 2
  store i16 2, ptr %f2, align 2                       ; channels
  %f4 = getelementptr inbounds i8, ptr %fmt, i64 4
  store i32 %rate, ptr %f4, align 4
  %f8 = getelementptr inbounds i8, ptr %fmt, i64 8
  %avg = mul i32 %rate, 4
  store i32 %avg, ptr %f8, align 4                    ; bytes a second
  %f12 = getelementptr inbounds i8, ptr %fmt, i64 12
  store i16 4, ptr %f12, align 4                      ; bytes a frame
  %f14 = getelementptr inbounds i8, ptr %fmt, i64 14
  store i16 16, ptr %f14, align 2                     ; bits
  %f16 = getelementptr inbounds i8, ptr %fmt, i64 16
  store i16 0, ptr %f16, align 4
  call void @llvm.memset.p0.i64(ptr align 8 @clanker.wave.hdr, i8 0, i64 1536, i1 false)
  ; WAVE_MAPPER: the user's own choice of device; CALLBACK_NULL
  %r = call i32 @waveOutOpen(ptr @clanker.wave, i32 -1, ptr %fmt, i64 0, i64 0, i32 0)
  ret i32 %r
}

; n numbers of s from s[from] on, copied into a buffer that is not in use, and
; the buffer given to Windows.
define internal i32 @WaveWrite(i32 %slot, ptr %s, i32 %len, i32 %from, i32 %n) nounwind {
entry:
  %w = load ptr, ptr @clanker.wave, align 8
  %slot64 = sext i32 %slot to i64
  %h = getelementptr inbounds [32 x %clanker.wavehdr], ptr @clanker.wave.hdr, i64 0, i64 %slot64
  %d = getelementptr inbounds [32 x [8192 x i8]], ptr @clanker.wave.data, i64 0, i64 %slot64
  %flagsp = getelementptr inbounds i8, ptr %h, i64 24
  %flags = load i32, ptr %flagsp, align 8
  %prepared = and i32 %flags, 2
  %was = icmp ne i32 %prepared, 0
  %bytes = mul i32 %n, 2
  %bytes64 = sext i32 %bytes to i64
  %from64 = sext i32 %from to i64
  %p = getelementptr inbounds i16, ptr %s, i64 %from64
  call void @llvm.memcpy.p0.p0.i64(ptr %d, ptr %p, i64 %bytes64, i1 false)
  %lenp = getelementptr inbounds i8, ptr %h, i64 8
  br i1 %was, label %write, label %prepare
prepare:
  ; once for each buffer, at its whole length; a write then says how much of it
  call void @llvm.memset.p0.i64(ptr align 8 %h, i8 0, i64 48, i1 false)
  store ptr %d, ptr %h, align 8
  store i32 8192, ptr %lenp, align 8
  %r1 = call i32 @waveOutPrepareHeader(ptr %w, ptr %h, i32 48)
  %ok = icmp eq i32 %r1, 0
  br i1 %ok, label %write, label %failed
write:
  store i32 %bytes, ptr %lenp, align 8
  %r2 = call i32 @waveOutWrite(ptr %w, ptr %h, i32 48)
  ret i32 %r2
failed:
  ret i32 %r1
}

; Windows sets WHDR_DONE from a thread of its own: read each time.
define internal i32 @WaveDone(i32 %slot) nounwind {
  %slot64 = sext i32 %slot to i64
  %h = getelementptr inbounds [32 x %clanker.wavehdr], ptr @clanker.wave.hdr, i64 0, i64 %slot64
  %flagsp = getelementptr inbounds i8, ptr %h, i64 24
  %flags = load atomic volatile i32, ptr %flagsp acquire, align 8
  %done = and i32 %flags, 1
  ret i32 %done
}

define internal i32 @WavePosition() nounwind {
  %t = alloca [3 x i32], align 4                      ; MMTIME
  store i32 2, ptr %t, align 4                        ; TIME_SAMPLES
  %v = getelementptr inbounds i32, ptr %t, i64 1
  store i32 0, ptr %v, align 4
  %w = load ptr, ptr @clanker.wave, align 8
  %r = call i32 @waveOutGetPosition(ptr %w, ptr %t, i32 12)
  %n = load i32, ptr %v, align 4
  %kind = load i32, ptr %t, align 4
  ; a driver that has no samples answers in bytes (TIME_BYTES, 4)
  %isbytes = icmp eq i32 %kind, 4
  %frames = lshr i32 %n, 2
  %f = select i1 %isbytes, i32 %frames, i32 %n
  ret i32 %f
}

define internal void @WaveReset() nounwind {
  %w = load ptr, ptr @clanker.wave, align 8
  %r = call i32 @waveOutReset(ptr %w)
  ret void
}

define internal void @WaveHold(i32 %on) nounwind {
entry:
  %w = load ptr, ptr @clanker.wave, align 8
  %hold = icmp ne i32 %on, 0
  br i1 %hold, label %pause, label %go
pause:
  %r1 = call i32 @waveOutPause(ptr %w)
  ret void
go:
  %r2 = call i32 @waveOutRestart(ptr %w)
  ret void
}

; The buffers back, unprepared, and the device closed.
define internal void @WaveEnd() nounwind {
entry:
  %w = load ptr, ptr @clanker.wave, align 8
  %r0 = call i32 @waveOutReset(ptr %w)
  br label %next
next:
  %i = phi i64 [ 0, %entry ], [ %i1, %after ]
  %h = getelementptr inbounds [32 x %clanker.wavehdr], ptr @clanker.wave.hdr, i64 0, i64 %i
  %flagsp = getelementptr inbounds i8, ptr %h, i64 24
  %flags = load i32, ptr %flagsp, align 8
  %prepared = and i32 %flags, 2
  %was = icmp ne i32 %prepared, 0
  br i1 %was, label %undo, label %after
undo:
  %lenp = getelementptr inbounds i8, ptr %h, i64 8
  store i32 8192, ptr %lenp, align 8
  %u = call i32 @waveOutUnprepareHeader(ptr %w, ptr %h, i32 48)
  br label %after
after:
  %i1 = add i64 %i, 1
  %more = icmp ult i64 %i1, 32
  br i1 %more, label %next, label %close
close:
  %r = call i32 @waveOutClose(ptr %w)
  store ptr null, ptr @clanker.wave, align 8
  ret void
}
