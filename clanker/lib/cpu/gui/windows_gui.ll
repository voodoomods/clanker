; ---- what a Windows program that uses Gui asks of Windows (clanker/lib/cpu/gui/windows_gui.ll) ----
;
; Added after clanker/lib/cpu/windows_x86_64.ll when a program says
; `using Gui;`. The bodies of win32.clank's
; `extern` functions, the window procedure, and the program's standard
; handles as a program of the windows subsystem has them.
;
; The messages are taken on a fiber of their own. Win.Wait switches to it;
; it takes messages until there is an event, or the wait's time is up, and
; switches back. Windows runs a loop of its own while the user drags the
; window's frame or its title (the modal loop), and the window procedure is
; called from inside it: it switches back from there too, so the program
; draws its window at each new size while the frame is still being
; dragged, and the loop goes on when the program waits again. One thread
; throughout. the compiler fills in $MESSAGE and $PENDING (win32.clank's
; Win.Message and window.clank's Win.Pending).

declare dllimport ptr @GetModuleHandleW(ptr) nounwind
declare dllimport ptr @ConvertThreadToFiber(ptr) nounwind
declare dllimport ptr @CreateFiber(i64, ptr, ptr) nounwind
declare dllimport void @SwitchToFiber(ptr) nounwind
declare dllimport ptr @CreateWaitableTimerExW(ptr, ptr, i32, i32) nounwind
declare dllimport i32 @SetWaitableTimer(ptr, ptr, i32, ptr, ptr, i32) nounwind
declare dllimport ptr @GlobalAlloc(i32, i64) nounwind
declare dllimport ptr @GlobalLock(ptr) nounwind
declare dllimport i32 @GlobalUnlock(ptr) nounwind
declare dllimport ptr @GlobalFree(ptr) nounwind
declare dllimport i32 @AttachConsole(i32) nounwind
declare dllimport ptr @CreateFileW(ptr, i32, i32, ptr, i32, i32, ptr) nounwind
declare dllimport i32 @MultiByteToWideChar(i32, i32, ptr, i32, ptr, i32) nounwind

declare dllimport ptr @SetProcessDpiAwarenessContext(ptr) nounwind
declare dllimport i16 @RegisterClassExW(ptr) nounwind
declare dllimport ptr @CreateWindowExW(i32, ptr, ptr, i32, i32, i32, i32, i32, ptr, ptr, ptr, ptr) nounwind
declare dllimport i64 @DefWindowProcW(ptr, i32, i64, i64) nounwind
declare dllimport i32 @PeekMessageW(ptr, ptr, i32, i32, i32) nounwind
declare dllimport i32 @TranslateMessage(ptr) nounwind
declare dllimport i64 @DispatchMessageW(ptr) nounwind
declare dllimport i32 @MsgWaitForMultipleObjectsEx(i32, ptr, i32, i32, i32) nounwind
declare dllimport ptr @GetDC(ptr) nounwind
declare dllimport i32 @ReleaseDC(ptr, ptr) nounwind
declare dllimport i32 @ShowWindow(ptr, i32) nounwind
declare dllimport i32 @SetWindowTextW(ptr, ptr) nounwind
declare dllimport i32 @DestroyWindow(ptr) nounwind
declare dllimport ptr @LoadCursorW(ptr, i64) nounwind
declare dllimport ptr @SetCursor(ptr) nounwind
declare dllimport i32 @GetClientRect(ptr, ptr) nounwind
declare dllimport i32 @AdjustWindowRectExForDpi(ptr, i32, i32, i32, i32) nounwind
declare dllimport i32 @GetDpiForWindow(ptr) nounwind
declare dllimport i32 @SetWindowPos(ptr, ptr, i32, i32, i32, i32, i32) nounwind
declare dllimport i64 @SetTimer(ptr, i64, i32, ptr) nounwind
declare dllimport i32 @KillTimer(ptr, i64) nounwind
declare dllimport i32 @MessageBoxW(ptr, ptr, ptr, i32) nounwind
declare dllimport i32 @OpenClipboard(ptr) nounwind
declare dllimport i32 @CloseClipboard() nounwind
declare dllimport i32 @EmptyClipboard() nounwind
declare dllimport ptr @SetClipboardData(i32, ptr) nounwind
declare dllimport ptr @GetClipboardData(i32) nounwind
declare dllimport i32 @TrackMouseEvent(ptr) nounwind
declare dllimport i16 @GetKeyState(i32) nounwind
declare dllimport ptr @SetCapture(ptr) nounwind
declare dllimport i32 @ReleaseCapture() nounwind
declare dllimport i32 @ScreenToClient(ptr, ptr) nounwind
declare dllimport i32 @ValidateRect(ptr, ptr) nounwind
declare dllimport i32 @GetSystemMetrics(i32) nounwind
declare dllimport ptr @MonitorFromWindow(ptr, i32) nounwind
declare dllimport i32 @GetMonitorInfoW(ptr, ptr) nounwind
declare dllimport i32 @PostMessageW(ptr, i32, i64, i64) nounwind
declare dllimport i32 @UpdateLayeredWindowIndirect(ptr, ptr)
declare dllimport i32 @UpdateLayeredWindow(ptr, ptr, ptr, ptr, ptr, ptr, i32, ptr, i32) nounwind
declare dllimport i32 @SetWindowRgn(ptr, ptr, i32) nounwind
declare dllimport ptr @CreateRectRgn(i32, i32, i32, i32) nounwind
declare dllimport i32 @CombineRgn(ptr, ptr, ptr, i32) nounwind
declare dllimport i32 @SetDIBitsToDevice(ptr, i32, i32, i32, i32, i32, i32, i32, i32, ptr, ptr, i32) nounwind

@gui.hwnd = internal global ptr null, align 8
@gui.kind = internal global i32 0, align 4            ; GuiOpen's kind: 0 framed, 1 layered, 2 a region
@gui.main = internal global ptr null, align 8         ; the program's fiber
@gui.pump = internal global ptr null, align 8         ; the fiber that takes the messages
@gui.onpump = internal global i32 0, align 4          ; 1 while the pump fiber runs
@gui.modal = internal global i32 0, align 4           ; 1 inside Windows' loop of a drag or a menu
@gui.deadline = internal global i64 -1, align 8       ; OsClock's nanoseconds when the wait ends, -1: never
@gui.timer = internal global ptr null, align 8        ; what a timed wait sleeps on; null: the tick, 1/64 s
@gui.cursor = internal global ptr null, align 8
@gui.tracking = internal global i32 0, align 4        ; TrackMouseEvent asked for WM_MOUSELEAVE
@gui.none = internal global [3 x i8] zeroinitializer, align 1   ; no standard handle there: written to nowhere
@gui.err = internal global [4096 x i8] zeroinitializer, align 1 ; what standard error was given: a stop's message
@gui.errn = internal global i32 0, align 4
@gui.class = internal constant [8 x i16] [i16 99, i16 108, i16 97, i16 110, i16 107, i16 101, i16 114, i16 0]   ; "clanker"
@gui.conout = internal constant [8 x i16] [i16 67, i16 79, i16 78, i16 79, i16 85, i16 84, i16 36, i16 0]       ; "CONOUT$"
@gui.conin = internal constant [7 x i16] [i16 67, i16 79, i16 78, i16 73, i16 78, i16 36, i16 0]                ; "CONIN$"

; ---- the standard handles of a program of the windows subsystem ----
;
; Started from Explorer it has none; started from a console without
; redirection, none either, and it writes to the console it was started
; from (AttachConsole). A file or a pipe it was given is used as it is.
; Where there is nothing, what is written goes nowhere and reading is at
; its end: it never fails, as a write to a closed pipe would.
define internal void @clanker.gui.std() nounwind {
entry:
  %mode = alloca i32, align 4
  br label %loop
loop:
  %fd = phi i32 [ 0, %entry ], [ %fd1, %next ]
  %tried = phi i1 [ false, %entry ], [ %tried1, %next ]
  %fd64 = zext i32 %fd to i64
  %hp = getelementptr inbounds [3 x ptr], ptr @clanker.handle, i64 0, i64 %fd64
  %h = load ptr, ptr %hp, align 8
  %hi = ptrtoint ptr %h to i64
  %null = icmp eq i64 %hi, 0
  %bad = icmp eq i64 %hi, -1
  %missing = or i1 %null, %bad
  br i1 %missing, label %attach, label %keep
attach:
  br i1 %tried, label %attached, label %try
try:
  %a = call i32 @AttachConsole(i32 -1)               ; ATTACH_PARENT_PROCESS
  br label %attached
attached:
  %isin = icmp eq i32 %fd, 0
  %name = select i1 %isin, ptr @gui.conin, ptr @gui.conout
  ; GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, OPEN_EXISTING
  %c = call ptr @CreateFileW(ptr %name, i32 -1073741824, i32 3, ptr null, i32 3, i32 0, ptr null)
  %ci = ptrtoint ptr %c to i64
  %cbad = icmp eq i64 %ci, -1
  br i1 %cbad, label %nowhere, label %console
console:
  store ptr %c, ptr %hp, align 8
  %isc = call i32 @GetConsoleMode(ptr %c, ptr %mode)
  %cc = icmp ne i32 %isc, 0
  %c8 = zext i1 %cc to i8
  %cp = getelementptr inbounds [3 x i8], ptr @clanker.console, i64 0, i64 %fd64
  store i8 %c8, ptr %cp, align 1
  br label %next
nowhere:
  %np = getelementptr inbounds [3 x i8], ptr @gui.none, i64 0, i64 %fd64
  store i8 1, ptr %np, align 1
  br label %next
keep:
  br label %next
next:
  %tried1 = phi i1 [ true, %console ], [ true, %nowhere ], [ %tried, %keep ]
  %fd1 = add i32 %fd, 1
  %more = icmp ult i32 %fd1, 3
  br i1 %more, label %loop, label %done
done:
  ret void
}

define internal i1 @clanker.gui.nowhere(i32 %fd) nounwind alwaysinline {
  %fd64 = sext i32 %fd to i64
  %np = getelementptr inbounds [3 x i8], ptr @gui.none, i64 0, i64 %fd64
  %n = load i8, ptr %np, align 1
  %r = icmp ne i8 %n, 0
  ret i1 %r
}

; OsWrite as windows_x86_64.ll has it, but to nowhere where there is no
; handle, and what goes to standard error is kept too (4 KB of it), for
; the message box of a stop.
define internal i64 @OsWrite(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
entry:
  %err = icmp eq i32 %fd, 2
  br i1 %err, label %keep, label %write
keep:
  %n0 = load i32, ptr @gui.errn, align 4
  %room = sub i32 4096, %n0
  %less = icmp slt i32 %count, %room
  %k = select i1 %less, i32 %count, i32 %room
  %k64 = sext i32 %k to i64
  %to = getelementptr inbounds [4096 x i8], ptr @gui.err, i64 0, i32 %n0
  %at = sext i32 %start to i64
  %from = getelementptr inbounds i8, ptr %s, i64 %at
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %k64, i1 false)
  %n1 = add i32 %n0, %k
  store i32 %n1, ptr @gui.errn, align 4
  br label %write
write:
  %none = call i1 @clanker.gui.nowhere(i32 %fd)
  br i1 %none, label %dropped, label %real
dropped:
  %c64 = sext i32 %count to i64
  ret i64 %c64
real:
  %r = call i64 @clanker.oswrite.plain(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count)
  ret i64 %r
}

define internal i64 @OsRead(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count) nounwind {
  %none = call i1 @clanker.gui.nowhere(i32 %fd)
  br i1 %none, label %end, label %real
end:
  ret i64 0
real:
  %r = call i64 @clanker.osread.plain(i32 %fd, ptr %s, i32 %len, i32 %start, i32 %count)
  ret i64 %r
}

; A stop (exit code 3, its message on standard error) shows the message in
; a message box as well: a program of the windows subsystem may have no
; console to show it.
define internal void @OsExit(i32 %code) noreturn nounwind {
entry:
  %w = alloca [4100 x i16], align 2
  %n = load i32, ptr @gui.errn, align 4
  %stop = icmp eq i32 %code, 3
  %some = icmp sgt i32 %n, 0
  %box = and i1 %stop, %some
  br i1 %box, label %show, label %out
show:
  ; Without the empty lines a stop's message starts with.
  %first = phi i32 [ 0, %entry ], [ %first1, %skip ]
  %fp = getelementptr inbounds [4096 x i8], ptr @gui.err, i64 0, i32 %first
  %fc = load i8, ptr %fp, align 1
  %nl = icmp eq i8 %fc, 10
  %first1 = add i32 %first, 1
  %more = icmp slt i32 %first1, %n
  %again = and i1 %nl, %more
  br i1 %again, label %skip, label %convert
skip:
  br label %show
convert:
  %rest = sub i32 %n, %first
  %m = call i32 @MultiByteToWideChar(i32 65001, i32 0, ptr %fp, i32 %rest, ptr %w, i32 4096)
  %m64 = sext i32 %m to i64
  %z = getelementptr inbounds i16, ptr %w, i64 %m64
  store i16 0, ptr %z, align 2
  %owner = load ptr, ptr @gui.hwnd, align 8
  %r = call i32 @MessageBoxW(ptr %owner, ptr %w, ptr @gui.class, i32 16)     ; MB_ICONERROR
  br label %out
out:
  call void @clanker.osexit.plain(i32 %code)
  unreachable
}

; ---- the window ----

; Opens the window, w x h points (96 a inch) of client area at the
; monitor's scale: 0, or 1 if Windows refused. kind: 0 a window with the
; system's frame; 1 one with none, layered (its pixels' alpha is its shape,
; with smooth edges); 2 one with none, shaped by a region (SetWindowRgn).
; A window without a frame keeps WS_THICKFRAME, WS_SYSMENU and the
; minimize and maximize boxes, so the taskbar, Alt+Tab, minimizing and
; Snap treat it as any window; WM_NCCALCSIZE gives all of it to the client.
define internal i64 @GuiOpen(ptr %title, i32 %tlen, i32 %w, i32 %h, i32 %kind) nounwind {
entry:
  store i32 %kind, ptr @gui.kind, align 4
  %skinned = icmp ne i32 %kind, 0
  %layered = icmp eq i32 %kind, 1
  %style = select i1 %skinned, i32 -2146500608, i32 13565952    ; WS_POPUP | THICKFRAME | SYSMENU | MIN | MAX
  %exstyle = select i1 %layered, i32 524288, i32 0              ; WS_EX_LAYERED
  %wc = alloca [80 x i8], align 8
  %rect = alloca [4 x i32], align 4
  %old = call ptr @SetProcessDpiAwarenessContext(ptr inttoptr (i64 -4 to ptr))  ; PER_MONITOR_AWARE_V2
  %inst = call ptr @GetModuleHandleW(ptr null)
  %arrow = call ptr @LoadCursorW(ptr null, i64 32512)
  store ptr %arrow, ptr @gui.cursor, align 8
  call void @llvm.memset.p0.i64(ptr %wc, i8 0, i64 80, i1 false)
  store i32 80, ptr %wc, align 4
  %proc = getelementptr inbounds i8, ptr %wc, i64 8
  store ptr @clanker.gui.wndproc, ptr %proc, align 8
  %instp = getelementptr inbounds i8, ptr %wc, i64 24
  store ptr %inst, ptr %instp, align 8
  %namep = getelementptr inbounds i8, ptr %wc, i64 64
  store ptr @gui.class, ptr %namep, align 8
  %atom = call i16 @RegisterClassExW(ptr %wc)
  %noclass = icmp eq i16 %atom, 0
  br i1 %noclass, label %fail, label %create
create:
  ; WS_OVERLAPPEDWINDOW, CW_USEDEFAULT
  %hwnd = call ptr @CreateWindowExW(i32 %exstyle, ptr @gui.class, ptr %title, i32 %style, i32 -2147483648,
                                    i32 -2147483648, i32 -2147483648, i32 -2147483648, ptr null, ptr null,
                                    ptr %inst, ptr null)
  %nowin = icmp eq ptr %hwnd, null
  br i1 %nowin, label %fail, label %size
size:
  store ptr %hwnd, ptr @gui.hwnd, align 8
  %dpi = call i32 @GetDpiForWindow(ptr %hwnd)
  %d0 = icmp eq i32 %dpi, 0
  %dpi1 = select i1 %d0, i32 96, i32 %dpi
  %cw0 = mul i32 %w, %dpi1
  %cw = sdiv i32 %cw0, 96
  %ch0 = mul i32 %h, %dpi1
  %ch = sdiv i32 %ch0, 96
  store i32 0, ptr %rect, align 4
  %r1 = getelementptr inbounds i32, ptr %rect, i64 1
  store i32 0, ptr %r1, align 4
  %r2 = getelementptr inbounds i32, ptr %rect, i64 2
  store i32 %cw, ptr %r2, align 4
  %r3 = getelementptr inbounds i32, ptr %rect, i64 3
  store i32 %ch, ptr %r3, align 4
  br i1 %skinned, label %frameless, label %framed
framed:
  %adj = call i32 @AdjustWindowRectExForDpi(ptr %rect, i32 13565952, i32 0, i32 0, i32 %dpi1)
  %left = load i32, ptr %rect, align 4
  %top = load i32, ptr %r1, align 4
  %right = load i32, ptr %r2, align 4
  %bottom = load i32, ptr %r3, align 4
  %ww = sub i32 %right, %left
  %wh = sub i32 %bottom, %top
  %sp = call i32 @SetWindowPos(ptr %hwnd, ptr null, i32 0, i32 0, i32 %ww, i32 %wh, i32 22)  ; NOMOVE NOZORDER NOACTIVATE
  br label %fibers
frameless:
  ; In the middle of the main screen: a window without a frame gets no place of its own.
  %sw = call i32 @GetSystemMetrics(i32 0)
  %shh = call i32 @GetSystemMetrics(i32 1)
  %fx0 = sub i32 %sw, %cw
  %fx = sdiv i32 %fx0, 2
  %fy0 = sub i32 %shh, %ch
  %fy = sdiv i32 %fy0, 2
  %sp2 = call i32 @SetWindowPos(ptr %hwnd, ptr null, i32 %fx, i32 %fy, i32 %cw, i32 %ch, i32 20)  ; NOZORDER NOACTIVATE
  br label %fibers
fibers:
  %main = call ptr @ConvertThreadToFiber(ptr null)
  store ptr %main, ptr @gui.main, align 8
  %pump = call ptr @CreateFiber(i64 1048576, ptr @clanker.gui.pumping, ptr null)
  store ptr %pump, ptr @gui.pump, align 8
  %nofiber = icmp eq ptr %pump, null
  br i1 %nofiber, label %fail, label %show
show:
  %sh = call i32 @ShowWindow(ptr %hwnd, i32 10)       ; SW_SHOWDEFAULT: as the program was started
  ret i64 0
fail:
  ret i64 1
}

; The client area's size in pixels and the window's dots per inch: into[0], [1], [2].
define internal void @GuiClient(ptr %into, i32 %len) nounwind {
  %rect = alloca [4 x i32], align 4
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %ok = call i32 @GetClientRect(ptr %hwnd, ptr %rect)
  %r2 = getelementptr inbounds i32, ptr %rect, i64 2
  %r3 = getelementptr inbounds i32, ptr %rect, i64 3
  %w = load i32, ptr %r2, align 4
  %h = load i32, ptr %r3, align 4
  store i32 %w, ptr %into, align 4
  %i1 = getelementptr inbounds i32, ptr %into, i64 1
  store i32 %h, ptr %i1, align 4
  %dpi = call i32 @GetDpiForWindow(ptr %hwnd)
  %i2 = getelementptr inbounds i32, ptr %into, i64 2
  store i32 %dpi, ptr %i2, align 4
  ret void
}

; Waits for an event or ms milliseconds (-1: for ever), on the pump fiber.
define internal void @GuiWait(i32 %ms) nounwind {
entry:
  %ever = icmp slt i32 %ms, 0
  br i1 %ever, label %go, label %timed
timed:
  %now = call i64 @OsClock(i32 0)
  %ms64 = sext i32 %ms to i64
  %ns = mul i64 %ms64, 1000000
  %until = add i64 %now, %ns
  br label %go
go:
  %d = phi i64 [ -1, %entry ], [ %until, %timed ]
  store i64 %d, ptr @gui.deadline, align 8
  store i32 1, ptr @gui.onpump, align 4
  %pump = load ptr, ptr @gui.pump, align 8
  call void @SwitchToFiber(ptr %pump)
  store i32 0, ptr @gui.onpump, align 4
  ret void
}

; Whether the pump should give the program its turn: an event waits, or
; the wait's time is up.
define internal i1 @clanker.gui.due() nounwind {
entry:
  %n = call i32 @$PENDING()
  %some = icmp sgt i32 %n, 0
  br i1 %some, label %yes, label %time
time:
  %d = load i64, ptr @gui.deadline, align 8
  %ever = icmp slt i64 %d, 0
  br i1 %ever, label %no, label %clock
clock:
  %now = call i64 @OsClock(i32 0)
  %up = icmp uge i64 %now, %d
  ret i1 %up
yes:
  ret i1 true
no:
  ret i1 false
}

; The pump fiber: takes the messages, and gives the program its turn when
; one is due. It sleeps in MsgWaitForMultipleObjectsEx: an idle window
; costs nothing. A timed wait is on a timer of its own, which ends within
; about half a millisecond (Windows 10 1803 and later); without one, on the
; function's own time-out, which ends on a tick of 1/64 s.
define internal void @clanker.gui.pumping(ptr %unused) nounwind {
entry:
  %msg = alloca [48 x i8], align 8
  %rel = alloca i64, align 8
  ; CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS
  %made = call ptr @CreateWaitableTimerExW(ptr null, ptr null, i32 2, i32 2031619)
  store ptr %made, ptr @gui.timer, align 8
  br label %take
take:
  %got = call i32 @PeekMessageW(ptr %msg, ptr null, i32 0, i32 0, i32 1)      ; PM_REMOVE
  %any = icmp ne i32 %got, 0
  br i1 %any, label %dispatch, label %check
dispatch:
  %t = call i32 @TranslateMessage(ptr %msg)
  %r = call i64 @DispatchMessageW(ptr %msg)
  br label %take
check:
  %due = call i1 @clanker.gui.due()
  br i1 %due, label %back, label %sleep
back:
  %main = load ptr, ptr @gui.main, align 8
  call void @SwitchToFiber(ptr %main)
  br label %take
sleep:
  %d = load i64, ptr @gui.deadline, align 8
  %ever = icmp slt i64 %d, 0
  br i1 %ever, label %wait, label %left
left:
  %now = call i64 @OsClock(i32 0)
  %rest = sub i64 %d, %now
  %timer = load ptr, ptr @gui.timer, align 8
  %has = icmp ne ptr %timer, null
  br i1 %has, label %set, label %ticks
set:
  ; a time from now is negative, in 100 ns
  %h = sdiv i64 %rest, -100
  %soon = icmp sgt i64 %h, -1
  %h1 = select i1 %soon, i64 -1, i64 %h
  store i64 %h1, ptr %rel, align 8
  %ok = call i32 @SetWaitableTimer(ptr %timer, ptr %rel, i32 0, ptr null, ptr null, i32 0)
  %isset = icmp ne i32 %ok, 0
  br i1 %isset, label %wait, label %ticks
ticks:
  %up = add i64 %rest, 999999
  %ms64 = sdiv i64 %up, 1000000
  %neg = icmp slt i64 %ms64, 0
  %ms0 = select i1 %neg, i64 0, i64 %ms64
  %rest32 = trunc i64 %ms0 to i32
  br label %wait
wait:
  %ms = phi i32 [ -1, %sleep ], [ -1, %set ], [ %rest32, %ticks ]         ; -1: INFINITE
  %n = phi i32 [ 0, %sleep ], [ 1, %set ], [ 0, %ticks ]
  ; QS_ALLINPUT, MWMO_INPUTAVAILABLE
  %w = call i32 @MsgWaitForMultipleObjectsEx(i32 %n, ptr @gui.timer, i32 %ms, i32 1279, i32 4)
  br label %take
}

; The window procedure. What needs Windows' structures is done here; the
; rest is win32.clank's Win.Message, which makes events of the messages
; and says what to answer: 0 DefWindowProcW's answer, 1 the answer 0, 2
; the answer 1. Inside the modal loop, an event that is due switches to the
; program from here (see the top of the file).
define internal i64 @clanker.gui.wndproc(ptr %hwnd, i32 %msg, i64 %wp, i64 %lp) nounwind {
entry:
  %pt = alloca [2 x i32], align 4
  %tme = alloca [24 x i8], align 8
  switch i32 %msg, label %clanker [
    i32 32, label %setcursor            ; WM_SETCURSOR
    i32 736, label %dpichanged          ; WM_DPICHANGED
    i32 522, label %wheel               ; WM_MOUSEWHEEL
    i32 526, label %wheel               ; WM_MOUSEHWHEEL
    i32 561, label %entermodal          ; WM_ENTERSIZEMOVE
    i32 529, label %entermodal          ; WM_ENTERMENULOOP
    i32 562, label %exitmodal           ; WM_EXITSIZEMOVE
    i32 530, label %exitmodal           ; WM_EXITMENULOOP
    i32 275, label %timer               ; WM_TIMER
    i32 15, label %paint                ; WM_PAINT
    i32 20, label %erase                ; WM_ERASEBKGND
    i32 512, label %move                ; WM_MOUSEMOVE
    i32 675, label %leave               ; WM_MOUSELEAVE
    i32 513, label %press               ; WM_LBUTTONDOWN
    i32 516, label %press               ; WM_RBUTTONDOWN
    i32 519, label %press               ; WM_MBUTTONDOWN
    i32 514, label %release             ; WM_LBUTTONUP
    i32 517, label %release             ; WM_RBUTTONUP
    i32 520, label %release             ; WM_MBUTTONUP
    i32 131, label %nccalcsize          ; WM_NCCALCSIZE
    i32 132, label %nchittest           ; WM_NCHITTEST
    i32 36, label %minmax               ; WM_GETMINMAXINFO
  ]
nccalcsize:
  ; A window without a frame: all of it is the client's.
  %k1 = load i32, ptr @gui.kind, align 4
  %frameless1 = icmp ne i32 %k1, 0
  %calc = icmp ne i64 %wp, 0
  %none1 = and i1 %frameless1, %calc
  br i1 %none1, label %zero, label %default
nchittest:
  ; ... and the program says where it is dragged or resized (Win.Drag, Win.Resize).
  %k2 = load i32, ptr @gui.kind, align 4
  %frameless2 = icmp ne i32 %k2, 0
  br i1 %frameless2, label %one, label %default
minmax:
  ; ... and maximized, it covers the monitor's work area, not its edges and the taskbar.
  %k3 = load i32, ptr @gui.kind, align 4
  %frameless3 = icmp ne i32 %k3, 0
  br i1 %frameless3, label %workarea, label %default
workarea:
  %mi = alloca [40 x i8], align 4
  %mon = call ptr @MonitorFromWindow(ptr %hwnd, i32 2)        ; MONITOR_DEFAULTTONEAREST
  store i32 40, ptr %mi, align 4
  %gm = call i32 @GetMonitorInfoW(ptr %mon, ptr %mi)
  %ml = getelementptr inbounds i8, ptr %mi, i64 4
  %mt = getelementptr inbounds i8, ptr %mi, i64 8
  %wl = getelementptr inbounds i8, ptr %mi, i64 20
  %wt = getelementptr inbounds i8, ptr %mi, i64 24
  %wr = getelementptr inbounds i8, ptr %mi, i64 28
  %wb = getelementptr inbounds i8, ptr %mi, i64 32
  %mlv = load i32, ptr %ml, align 4
  %mtv = load i32, ptr %mt, align 4
  %wlv = load i32, ptr %wl, align 4
  %wtv = load i32, ptr %wt, align 4
  %wrv = load i32, ptr %wr, align 4
  %wbv = load i32, ptr %wb, align 4
  %mmi = inttoptr i64 %lp to ptr
  %maxw = sub i32 %wrv, %wlv
  %maxh = sub i32 %wbv, %wtv
  %posx = sub i32 %wlv, %mlv
  %posy = sub i32 %wtv, %mtv
  %ms = getelementptr inbounds i8, ptr %mmi, i64 8
  store i32 %maxw, ptr %ms, align 4
  %ms1 = getelementptr inbounds i8, ptr %mmi, i64 12
  store i32 %maxh, ptr %ms1, align 4
  %mp = getelementptr inbounds i8, ptr %mmi, i64 16
  store i32 %posx, ptr %mp, align 4
  %mp1 = getelementptr inbounds i8, ptr %mmi, i64 20
  store i32 %posy, ptr %mp1, align 4
  ret i64 0
setcursor:
  %hit = and i64 %lp, 65535
  %client = icmp eq i64 %hit, 1                   ; HTCLIENT
  br i1 %client, label %ours, label %default
ours:
  %cur = load ptr, ptr @gui.cursor, align 8
  %old = call ptr @SetCursor(ptr %cur)
  ret i64 1
dpichanged:
  ; lp: the rectangle Windows suggests at the new scale.
  %lpp = inttoptr i64 %lp to ptr
  %l = load i32, ptr %lpp, align 4
  %tp = getelementptr inbounds i32, ptr %lpp, i64 1
  %t = load i32, ptr %tp, align 4
  %rp = getelementptr inbounds i32, ptr %lpp, i64 2
  %r = load i32, ptr %rp, align 4
  %bp = getelementptr inbounds i32, ptr %lpp, i64 3
  %b = load i32, ptr %bp, align 4
  %ww = sub i32 %r, %l
  %wh = sub i32 %b, %t
  %sp = call i32 @SetWindowPos(ptr %hwnd, ptr null, i32 %l, i32 %t, i32 %ww, i32 %wh, i32 20)  ; NOZORDER NOACTIVATE
  br label %clanker
wheel:
  ; The pointer is in the screen's coordinates: made the window's.
  %wx16 = trunc i64 %lp to i16
  %wx = sext i16 %wx16 to i32
  %wy64 = lshr i64 %lp, 16
  %wy16 = trunc i64 %wy64 to i16
  %wy = sext i16 %wy16 to i32
  store i32 %wx, ptr %pt, align 4
  %pty = getelementptr inbounds i32, ptr %pt, i64 1
  store i32 %wy, ptr %pty, align 4
  %sc = call i32 @ScreenToClient(ptr %hwnd, ptr %pt)
  %cx = load i32, ptr %pt, align 4
  %cy = load i32, ptr %pty, align 4
  %cx16 = and i32 %cx, 65535
  %cy16 = shl i32 %cy, 16
  %cxy = or i32 %cx16, %cy16
  %lp2 = zext i32 %cxy to i64
  br label %clanker.lp
entermodal:
  store i32 1, ptr @gui.modal, align 4
  %tm = call i64 @SetTimer(ptr %hwnd, i64 1, i32 10, ptr null)
  br label %default
exitmodal:
  store i32 0, ptr @gui.modal, align 4
  %km = call i32 @KillTimer(ptr %hwnd, i64 1)
  br label %default
timer:
  %ours.t = icmp eq i64 %wp, 1
  br i1 %ours.t, label %turn0, label %default
turn0:
  call void @clanker.gui.turn()
  ret i64 0
paint:
  %v = call i32 @ValidateRect(ptr %hwnd, ptr null)
  br label %clanker
erase:
  ret i64 1
move:
  %tracking = load i32, ptr @gui.tracking, align 4
  %tracked = icmp ne i32 %tracking, 0
  br i1 %tracked, label %clanker, label %track
track:
  store i32 24, ptr %tme, align 4
  %fl = getelementptr inbounds i8, ptr %tme, i64 4
  store i32 2, ptr %fl, align 4                   ; TME_LEAVE
  %hw = getelementptr inbounds i8, ptr %tme, i64 8
  store ptr %hwnd, ptr %hw, align 8
  %ho = getelementptr inbounds i8, ptr %tme, i64 16
  store i32 0, ptr %ho, align 4
  %tr = call i32 @TrackMouseEvent(ptr %tme)
  store i32 1, ptr @gui.tracking, align 4
  br label %clanker
leave:
  store i32 0, ptr @gui.tracking, align 4
  br label %clanker
press:
  %cap = call ptr @SetCapture(ptr %hwnd)
  br label %clanker
release:
  %rel = call i32 @ReleaseCapture()
  br label %clanker
clanker:
  br label %clanker.lp
clanker.lp:
  %lpx = phi i64 [ %lp, %clanker ], [ %lp2, %wheel ]
  %what = call i32 @$MESSAGE(i32 %msg, i64 %wp, i64 %lpx)
  call void @clanker.gui.turn()
  switch i32 %what, label %default [
    i32 1, label %zero
    i32 2, label %one
  ]
zero:
  ret i64 0
one:
  ret i64 1
default:
  %d = call i64 @DefWindowProcW(ptr %hwnd, i32 %msg, i64 %wp, i64 %lp)
  ret i64 %d
}

; Inside the modal loop, on the pump fiber: the program's turn, if one is due.
define internal void @clanker.gui.turn() nounwind {
entry:
  %m = load i32, ptr @gui.modal, align 4
  %p = load i32, ptr @gui.onpump, align 4
  %both = and i32 %m, %p
  %in = icmp ne i32 %both, 0
  br i1 %in, label %check, label %done
check:
  %due = call i1 @clanker.gui.due()
  br i1 %due, label %back, label %done
back:
  %main = load ptr, ptr @gui.main, align 8
  call void @SwitchToFiber(ptr %main)
  br label %done
done:
  ret void
}

; px's rows y to y + h - 1, columns x to x + w - 1, to the same place in
; the window: 0x00RRGGBB is the bytes B, G, R and one Windows ignores of a
; 32-bit DIB. win32.clank has tested the rectangle against the array.
define internal void @GuiShow(ptr %px, i32 %len, i32 %stride, i32 %x, i32 %y, i32 %w, i32 %h) nounwind {
  %bmi = alloca [44 x i8], align 4
  call void @llvm.memset.p0.i64(ptr %bmi, i8 0, i64 44, i1 false)
  store i32 40, ptr %bmi, align 4
  %bw = getelementptr inbounds i8, ptr %bmi, i64 4
  store i32 %stride, ptr %bw, align 4
  %bh = getelementptr inbounds i8, ptr %bmi, i64 8
  %neg = sub i32 0, %h
  store i32 %neg, ptr %bh, align 4                ; top-down
  %bp = getelementptr inbounds i8, ptr %bmi, i64 12
  store i16 1, ptr %bp, align 2
  %bb = getelementptr inbounds i8, ptr %bmi, i64 14
  store i16 32, ptr %bb, align 2
  %row = mul i32 %y, %stride
  %row64 = sext i32 %row to i64
  %bits = getelementptr inbounds i32, ptr %px, i64 %row64
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %dc = call ptr @GetDC(ptr %hwnd)
  %n = call i32 @SetDIBitsToDevice(ptr %dc, i32 %x, i32 %y, i32 %w, i32 %h, i32 %x, i32 0, i32 0, i32 %h,
                                   ptr %bits, ptr %bmi, i32 0)
  %r = call i32 @ReleaseDC(ptr %hwnd, ptr %dc)
  ret void
}

; The title, as UTF-16 ending in a 0.
define internal void @GuiTitle(ptr %t, i32 %len) nounwind {
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %r = call i32 @SetWindowTextW(ptr %hwnd, ptr %t)
  ret void
}

; Windows' cursor `id` (IDC_...), set now if the mouse is over the window.
define internal void @GuiCursor(i32 %id, i32 %now) nounwind {
entry:
  %id64 = sext i32 %id to i64
  %c = call ptr @LoadCursorW(ptr null, i64 %id64)
  store ptr %c, ptr @gui.cursor, align 8
  %set = icmp ne i32 %now, 0
  br i1 %set, label %go, label %done
go:
  %old = call ptr @SetCursor(ptr %c)
  br label %done
done:
  ret void
}

define internal void @GuiEnd() nounwind {
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %r = call i32 @DestroyWindow(ptr %hwnd)
  store ptr null, ptr @gui.hwnd, align 8
  ret void
}

; Whether the key (a virtual key) is down: GetKeyState's high bit.
define internal i32 @GuiKeyDown(i32 %vk) nounwind {
  %s = call i16 @GetKeyState(i32 %vk)
  %down = icmp slt i16 %s, 0
  %r = zext i1 %down to i32
  ret i32 %r
}

; ---- the clipboard, as CF_UNICODETEXT ----

define internal i32 @clanker.gui.openclip() nounwind {
entry:
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  br label %try
try:
  ; Another program may hold it a moment: ten tries, 10 ms apart.
  %i = phi i32 [ 0, %entry ], [ %i1, %again ]
  %ok = call i32 @OpenClipboard(ptr %hwnd)
  %good = icmp ne i32 %ok, 0
  br i1 %good, label %done, label %again
again:
  call void @Sleep(i32 10)
  %i1 = add i32 %i, 1
  %more = icmp slt i32 %i1, 10
  br i1 %more, label %try, label %failed
done:
  ret i32 1
failed:
  ret i32 0
}

; The first n units of w, and a 0 after them, put on the clipboard: 0, or -1.
define internal i32 @GuiCopy(ptr %w, i32 %len, i32 %n) nounwind {
entry:
  %open = call i32 @clanker.gui.openclip()
  %isopen = icmp ne i32 %open, 0
  br i1 %isopen, label %alloc, label %failed
alloc:
  %e = call i32 @EmptyClipboard()
  %n1 = add i32 %n, 1
  %n64 = sext i32 %n1 to i64
  %bytes = mul i64 %n64, 2
  %g = call ptr @GlobalAlloc(i32 2, i64 %bytes)          ; GMEM_MOVEABLE
  %nog = icmp eq ptr %g, null
  br i1 %nog, label %close, label %fill
fill:
  %p = call ptr @GlobalLock(ptr %g)
  %nop = icmp eq ptr %p, null
  br i1 %nop, label %free, label %copy
copy:
  %body = sub i64 %bytes, 2
  call void @llvm.memcpy.p0.p0.i64(ptr %p, ptr %w, i64 %body, i1 false)
  %z = getelementptr inbounds i8, ptr %p, i64 %body
  store i16 0, ptr %z, align 2
  %u = call i32 @GlobalUnlock(ptr %g)
  %set = call ptr @SetClipboardData(i32 13, ptr %g)
  %noset = icmp eq ptr %set, null
  br i1 %noset, label %free, label %ok
free:
  %f = call ptr @GlobalFree(ptr %g)
  br label %close
close:
  %c = call i32 @CloseClipboard()
  ret i32 -1
ok:
  %c2 = call i32 @CloseClipboard()
  ret i32 0
failed:
  ret i32 -1
}

; The clipboard's text into w, as much as fits: its whole length in
; units, 0 where there is none, -1 where it couldn't be opened.
define internal i32 @GuiPaste(ptr %w, i32 %len) nounwind {
entry:
  %open = call i32 @clanker.gui.openclip()
  %isopen = icmp ne i32 %open, 0
  br i1 %isopen, label %get, label %failed
get:
  %g = call ptr @GetClipboardData(i32 13)
  %nog = icmp eq ptr %g, null
  br i1 %nog, label %none, label %lock
lock:
  %p = call ptr @GlobalLock(ptr %g)
  %nop = icmp eq ptr %p, null
  br i1 %nop, label %none, label %count
count:
  %i = phi i32 [ 0, %lock ], [ %i1, %skip ]
  %up = getelementptr inbounds i16, ptr %p, i32 %i
  %u = load i16, ptr %up, align 2
  %end = icmp eq i16 %u, 0
  %most = icmp sge i32 %i, 2147483646
  %stop = or i1 %end, %most
  br i1 %stop, label %copy, label %step
step:
  %fits = icmp slt i32 %i, %len
  br i1 %fits, label %put, label %skip
put:
  %wp = getelementptr inbounds i16, ptr %w, i32 %i
  store i16 %u, ptr %wp, align 2
  br label %skip
skip:
  %i1 = add i32 %i, 1
  br label %count
copy:
  %un = call i32 @GlobalUnlock(ptr %g)
  %c = call i32 @CloseClipboard()
  ret i32 %i
none:
  %c2 = call i32 @CloseClipboard()
  ret i32 0
failed:
  ret i32 -1
}

; ---- the window read back, for tests: PrintWindow of the client area ----

declare dllimport i32 @PrintWindow(ptr, ptr, i32) nounwind
declare dllimport ptr @CreateCompatibleDC(ptr) nounwind
declare dllimport ptr @CreateDIBSection(ptr, ptr, i32, ptr, ptr, i32) nounwind
declare dllimport ptr @SelectObject(ptr, ptr) nounwind
declare dllimport i32 @DeleteObject(ptr) nounwind
declare dllimport i32 @DeleteDC(ptr) nounwind
declare dllimport i32 @GdiFlush() nounwind

; The client area's w x h pixels into px, rows of stride, 0x00RRGGBB: 1, or 0.
; win32.clank has tested the sizes against the array.
define internal i32 @GuiGrab(ptr %px, i32 %len, i32 %stride, i32 %w, i32 %h) nounwind {
entry:
  %bmi = alloca [44 x i8], align 4
  %bitsp = alloca ptr, align 8
  call void @llvm.memset.p0.i64(ptr %bmi, i8 0, i64 44, i1 false)
  store i32 40, ptr %bmi, align 4
  %bw = getelementptr inbounds i8, ptr %bmi, i64 4
  store i32 %w, ptr %bw, align 4
  %bh = getelementptr inbounds i8, ptr %bmi, i64 8
  %neg = sub i32 0, %h
  store i32 %neg, ptr %bh, align 4
  %bp = getelementptr inbounds i8, ptr %bmi, i64 12
  store i16 1, ptr %bp, align 2
  %bb = getelementptr inbounds i8, ptr %bmi, i64 14
  store i16 32, ptr %bb, align 2
  store ptr null, ptr %bitsp, align 8
  %dc = call ptr @CreateCompatibleDC(ptr null)
  %bm = call ptr @CreateDIBSection(ptr %dc, ptr %bmi, i32 0, ptr %bitsp, ptr null, i32 0)
  %bits = load ptr, ptr %bitsp, align 8
  %nobits = icmp eq ptr %bits, null
  br i1 %nobits, label %fail, label %print
print:
  %old = call ptr @SelectObject(ptr %dc, ptr %bm)
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %ok = call i32 @PrintWindow(ptr %hwnd, ptr %dc, i32 3)     ; PW_CLIENTONLY | PW_RENDERFULLCONTENT
  %f = call i32 @GdiFlush()
  br label %row
row:
  %y = phi i32 [ 0, %print ], [ %y1, %rowdone ]
  %more = icmp slt i32 %y, %h
  br i1 %more, label %col, label %done
col:
  %x = phi i32 [ 0, %row ], [ %x1, %col ]
  %si = mul i32 %y, %w
  %si2 = add i32 %si, %x
  %sp = getelementptr inbounds i32, ptr %bits, i32 %si2
  %v = load i32, ptr %sp, align 4
  %v24 = and i32 %v, 16777215
  %di = mul i32 %y, %stride
  %di2 = add i32 %di, %x
  %dp = getelementptr inbounds i32, ptr %px, i32 %di2
  store i32 %v24, ptr %dp, align 4
  %x1 = add i32 %x, 1
  %xm = icmp slt i32 %x1, %w
  br i1 %xm, label %col, label %rowdone
rowdone:
  %y1 = add i32 %y, 1
  br label %row
done:
  %d1 = call i32 @DeleteObject(ptr %bm)
  %d2 = call i32 @DeleteDC(ptr %dc)
  %good = icmp ne i32 %ok, 0
  %res = select i1 %good, i32 1, i32 0
  ret i32 %res
fail:
  %d3 = call i32 @DeleteDC(ptr %dc)
  ret i32 0
}

; ---- the window without a frame ----

@gui.ldc = internal global ptr null, align 8          ; the layered window's picture: a DC
@gui.lbm = internal global ptr null, align 8          ; ... its DIB section
@gui.lbits = internal global ptr null, align 8       ; ... its pixels
@gui.lw = internal global i32 0, align 4
@gui.lh = internal global i32 0, align 4
@gui.rgn = internal global ptr null, align 8          ; a region being made

; A layered window's pixels: rows y to y + h - 1, columns x to x + w - 1
; of px copied into its picture of ww x wh (made again when the window's
; size changes), and UpdateLayeredWindowIndirect told that only that rectangle changed, with
; per-pixel alpha (premultiplied, as Windows wants it). win32.clank has
; tested the rectangle against the array and the window.
define internal void @GuiLayered(ptr %px, i32 %len, i32 %stride, i32 %x, i32 %y, i32 %w, i32 %h, i32 %ww, i32 %wh) nounwind {
entry:
  %bmi = alloca [44 x i8], align 4
  %bitsp = alloca ptr, align 8
  %size = alloca [2 x i32], align 4
  %src = alloca [2 x i32], align 4
  %blend = alloca i32, align 4
  %info = alloca [80 x i8], align 8
  %dirty = alloca [4 x i32], align 4
  %whole = alloca i1, align 1
  store i1 false, ptr %whole, align 1
  %lw = load i32, ptr @gui.lw, align 4
  %lh = load i32, ptr @gui.lh, align 4
  %samew = icmp eq i32 %lw, %ww
  %sameh = icmp eq i32 %lh, %wh
  %same = and i1 %samew, %sameh
  br i1 %same, label %copy, label %remake
remake:
  %dc0 = load ptr, ptr @gui.ldc, align 8
  %havedc = icmp ne ptr %dc0, null
  br i1 %havedc, label %freeold, label %newdc
freeold:
  %bm0 = load ptr, ptr @gui.lbm, align 8
  %d0 = call i32 @DeleteDC(ptr %dc0)
  %o0 = call i32 @DeleteObject(ptr %bm0)
  br label %newdc
newdc:
  %dc = call ptr @CreateCompatibleDC(ptr null)
  call void @llvm.memset.p0.i64(ptr %bmi, i8 0, i64 44, i1 false)
  store i32 40, ptr %bmi, align 4
  %bw = getelementptr inbounds i8, ptr %bmi, i64 4
  store i32 %ww, ptr %bw, align 4
  %bh = getelementptr inbounds i8, ptr %bmi, i64 8
  %negh = sub i32 0, %wh
  store i32 %negh, ptr %bh, align 4
  %bp = getelementptr inbounds i8, ptr %bmi, i64 12
  store i16 1, ptr %bp, align 2
  %bb = getelementptr inbounds i8, ptr %bmi, i64 14
  store i16 32, ptr %bb, align 2
  store ptr null, ptr %bitsp, align 8
  %bm = call ptr @CreateDIBSection(ptr %dc, ptr %bmi, i32 0, ptr %bitsp, ptr null, i32 0)
  %bits = load ptr, ptr %bitsp, align 8
  %old = call ptr @SelectObject(ptr %dc, ptr %bm)
  store ptr %dc, ptr @gui.ldc, align 8
  store ptr %bm, ptr @gui.lbm, align 8
  store ptr %bits, ptr @gui.lbits, align 8
  store i1 true, ptr %whole, align 1
  %nobits = icmp eq ptr %bits, null
  %ww1 = select i1 %nobits, i32 0, i32 %ww
  %wh1 = select i1 %nobits, i32 0, i32 %wh
  store i32 %ww1, ptr @gui.lw, align 4
  store i32 %wh1, ptr @gui.lh, align 4
  br i1 %nobits, label %done, label %copy
copy:
  %to = load ptr, ptr @gui.lbits, align 8
  %row64 = sext i32 %w to i64
  %rowbytes = mul i64 %row64, 4
  br label %rows
rows:
  %r = phi i32 [ 0, %copy ], [ %r1, %row ]
  %more = icmp slt i32 %r, %h
  br i1 %more, label %row, label %update
row:
  %yy = add i32 %y, %r
  %si0 = mul i32 %yy, %stride
  %si = add i32 %si0, %x
  %di0 = mul i32 %yy, %ww
  %di = add i32 %di0, %x
  %sp = getelementptr inbounds i32, ptr %px, i32 %si
  %dp = getelementptr inbounds i32, ptr %to, i32 %di
  call void @llvm.memcpy.p0.p0.i64(ptr %dp, ptr %sp, i64 %rowbytes, i1 false)
  %r1 = add i32 %r, 1
  br label %rows
update:
  %f = call i32 @GdiFlush()
  store i32 %ww, ptr %size, align 4
  %s1 = getelementptr inbounds i32, ptr %size, i64 1
  store i32 %wh, ptr %s1, align 4
  store i32 0, ptr %src, align 4
  %p1 = getelementptr inbounds i32, ptr %src, i64 1
  store i32 0, ptr %p1, align 4
  store i32 33488896, ptr %blend, align 4             ; AC_SRC_OVER, 0, 255, AC_SRC_ALPHA
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %ldc = load ptr, ptr @gui.ldc, align 8
  ; Only the rectangle is given as changed (prcDirty), unless the picture
  ; was just made, when the whole of it is.
  %wh0 = load i1, ptr %whole, align 1
  %dx0 = select i1 %wh0, i32 0, i32 %x
  %dy0 = select i1 %wh0, i32 0, i32 %y
  %xw = add i32 %x, %w
  %yh = add i32 %y, %h
  %dx1 = select i1 %wh0, i32 %ww, i32 %xw
  %dy1 = select i1 %wh0, i32 %wh, i32 %yh
  store i32 %dx0, ptr %dirty, align 4
  %d1 = getelementptr inbounds i32, ptr %dirty, i64 1
  store i32 %dy0, ptr %d1, align 4
  %d2 = getelementptr inbounds i32, ptr %dirty, i64 2
  store i32 %dx1, ptr %d2, align 4
  %d3 = getelementptr inbounds i32, ptr %dirty, i64 3
  store i32 %dy1, ptr %d3, align 4
  call void @llvm.memset.p0.i64(ptr %info, i8 0, i64 80, i1 false)
  store i32 80, ptr %info, align 8                                     ; cbSize
  %i24 = getelementptr inbounds i8, ptr %info, i64 24
  store ptr %size, ptr %i24, align 8                                   ; psize
  %i32 = getelementptr inbounds i8, ptr %info, i64 32
  store ptr %ldc, ptr %i32, align 8                                    ; hdcSrc
  %i40 = getelementptr inbounds i8, ptr %info, i64 40
  store ptr %src, ptr %i40, align 8                                    ; pptSrc
  %i56 = getelementptr inbounds i8, ptr %info, i64 56
  store ptr %blend, ptr %i56, align 8                                  ; pblend
  %i64 = getelementptr inbounds i8, ptr %info, i64 64
  store i32 2, ptr %i64, align 8                                       ; ULW_ALPHA
  %i72 = getelementptr inbounds i8, ptr %info, i64 72
  store ptr %dirty, ptr %i72, align 8                                  ; prcDirty
  %u = call i32 @UpdateLayeredWindowIndirect(ptr %hwnd, ptr %info)
  br label %done
done:
  ret void
}

; A region made of rows' runs, then given to the window (SetWindowRgn).
define internal void @GuiRegionStart() nounwind {
  %r = call ptr @CreateRectRgn(i32 0, i32 0, i32 0, i32 0)
  store ptr %r, ptr @gui.rgn, align 8
  ret void
}

define internal void @GuiRegionAdd(i32 %x0, i32 %y, i32 %x1) nounwind {
  %y1 = add i32 %y, 1
  %r = call ptr @CreateRectRgn(i32 %x0, i32 %y, i32 %x1, i32 %y1)
  %all = load ptr, ptr @gui.rgn, align 8
  %c = call i32 @CombineRgn(ptr %all, ptr %all, ptr %r, i32 2)      ; RGN_OR
  %d = call i32 @DeleteObject(ptr %r)
  ret void
}

define internal void @GuiRegionSet() nounwind {
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %all = load ptr, ptr @gui.rgn, align 8
  %s = call i32 @SetWindowRgn(ptr %hwnd, ptr %all, i32 1)            ; Windows owns it now
  store ptr null, ptr @gui.rgn, align 8
  ret void
}

; WM_SYSCOMMAND posted: SC_MOVE by the mouse, or SC_SIZE and a side. Taken
; when the program waits, on the pump fiber, so that the program gets its
; turns in the modal loop as when the frame is dragged.
define internal void @GuiSysCommand(i32 %sc) nounwind {
  %rel = call i32 @ReleaseCapture()
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %sc64 = zext i32 %sc to i64
  %p = call i32 @PostMessageW(ptr %hwnd, i32 274, i64 %sc64, i64 0)
  ret void
}

define internal void @GuiShowWindow(i32 %cmd) nounwind {
  %hwnd = load ptr, ptr @gui.hwnd, align 8
  %r = call i32 @ShowWindow(ptr %hwnd, i32 %cmd)
  ret void
}
