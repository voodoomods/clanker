; ---- clanker's runtime on a computer: the C library's routines that LLVM's
; code generator calls by name (clanker/lib/cpu/memory.ll) ----
;
; "no-builtins" keeps LLVM from turning their own loops back into calls to
; themselves. A copy or a fill goes by its size: below 16 bytes, two words of
; 8, 4 or 1 byte that may overlap; up to 64, two vectors of 16 or 32 bytes
; that may overlap; beyond, 64 bytes a turn, and the last 64 bytes as one
; more step that may overlap the turns, read before the loop starts. Every
; load of a step comes before its stores, so memcpy is also right for a copy
; to a lower address that overlaps, which memmove leaves to it. From 2048
; bytes on, the architecture's own long copy and fill where it has one
; (@clanker.long.copy, @clanker.long.fill: x86's `rep movsb` and `rep stosb`).

define ptr @memcpy(ptr %d, ptr %s, i64 %n) nounwind "no-builtins" {
entry:
  %lt16 = icmp ult i64 %n, 16
  br i1 %lt16, label %small, label %mid
small:
  %lt8 = icmp ult i64 %n, 8
  br i1 %lt8, label %tiny, label %w8
w8:
  %a8 = load i64, ptr %s, align 1
  %se8 = getelementptr i8, ptr %s, i64 %n
  %st8 = getelementptr i8, ptr %se8, i64 -8
  %b8 = load i64, ptr %st8, align 1
  store i64 %a8, ptr %d, align 1
  %de8 = getelementptr i8, ptr %d, i64 %n
  %dt8 = getelementptr i8, ptr %de8, i64 -8
  store i64 %b8, ptr %dt8, align 1
  ret ptr %d
tiny:
  %lt4 = icmp ult i64 %n, 4
  br i1 %lt4, label %bytes, label %w4
w4:
  %a4 = load i32, ptr %s, align 1
  %se4 = getelementptr i8, ptr %s, i64 %n
  %st4 = getelementptr i8, ptr %se4, i64 -4
  %b4 = load i32, ptr %st4, align 1
  store i32 %a4, ptr %d, align 1
  %de4 = getelementptr i8, ptr %d, i64 %n
  %dt4 = getelementptr i8, ptr %de4, i64 -4
  store i32 %b4, ptr %dt4, align 1
  ret ptr %d
bytes:
  %none = icmp eq i64 %n, 0
  br i1 %none, label %done, label %b1
b1:                                     ; 1 to 3: the first, the middle and the last
  %h = lshr i64 %n, 1
  %l = sub i64 %n, 1
  %x0 = load i8, ptr %s, align 1
  %sh = getelementptr i8, ptr %s, i64 %h
  %xh = load i8, ptr %sh, align 1
  %sl = getelementptr i8, ptr %s, i64 %l
  %xl = load i8, ptr %sl, align 1
  store i8 %x0, ptr %d, align 1
  %dh = getelementptr i8, ptr %d, i64 %h
  store i8 %xh, ptr %dh, align 1
  %dl = getelementptr i8, ptr %d, i64 %l
  store i8 %xl, ptr %dl, align 1
  ret ptr %d
done:
  ret ptr %d
mid:
  %le32 = icmp ule i64 %n, 32
  br i1 %le32, label %v16, label %big
v16:
  %a16 = load <16 x i8>, ptr %s, align 1
  %se16 = getelementptr i8, ptr %s, i64 %n
  %st16 = getelementptr i8, ptr %se16, i64 -16
  %b16 = load <16 x i8>, ptr %st16, align 1
  store <16 x i8> %a16, ptr %d, align 1
  %de16 = getelementptr i8, ptr %d, i64 %n
  %dt16 = getelementptr i8, ptr %de16, i64 -16
  store <16 x i8> %b16, ptr %dt16, align 1
  ret ptr %d
big:
  %le64 = icmp ule i64 %n, 64
  br i1 %le64, label %v32, label %large
v32:
  %a32 = load <32 x i8>, ptr %s, align 1
  %se32 = getelementptr i8, ptr %s, i64 %n
  %st32 = getelementptr i8, ptr %se32, i64 -32
  %b32 = load <32 x i8>, ptr %st32, align 1
  store <32 x i8> %a32, ptr %d, align 1
  %de32 = getelementptr i8, ptr %d, i64 %n
  %dt32 = getelementptr i8, ptr %de32, i64 -32
  store <32 x i8> %b32, ptr %dt32, align 1
  ret ptr %d
large:
  %long = icmp uge i64 %n, 2048
  br i1 %long, label %try, label %turns
try:
  %done.long = call i1 @clanker.long.copy(ptr %d, ptr %s, i64 %n)
  br i1 %done.long, label %done, label %turns
turns:
  %last = sub i64 %n, 64
  %sx = getelementptr i8, ptr %s, i64 %last
  %t0 = load <32 x i8>, ptr %sx, align 1
  %sy = getelementptr i8, ptr %sx, i64 32
  %t1 = load <32 x i8>, ptr %sy, align 1
  br label %loop
loop:
  %i = phi i64 [ 0, %turns ], [ %i1, %loop ]
  %sp = getelementptr i8, ptr %s, i64 %i
  %v0 = load <32 x i8>, ptr %sp, align 1
  %sp1 = getelementptr i8, ptr %sp, i64 32
  %v1 = load <32 x i8>, ptr %sp1, align 1
  %dp = getelementptr i8, ptr %d, i64 %i
  store <32 x i8> %v0, ptr %dp, align 1
  %dp1 = getelementptr i8, ptr %dp, i64 32
  store <32 x i8> %v1, ptr %dp1, align 1
  %i1 = add i64 %i, 64
  %more = icmp ult i64 %i1, %last
  br i1 %more, label %loop, label %tail
tail:
  %dx = getelementptr i8, ptr %d, i64 %last
  store <32 x i8> %t0, ptr %dx, align 1
  %dy = getelementptr i8, ptr %dx, i64 32
  store <32 x i8> %t1, ptr %dy, align 1
  ret ptr %d
}

; Overlapping or not. Where the destination is not above the source within
; n bytes, memcpy is right (see above). Otherwise from the end down, the
; first 64 bytes read before the loop starts and written after it.
define ptr @memmove(ptr %d, ptr %s, i64 %n) nounwind "no-builtins" {
entry:
  %di = ptrtoint ptr %d to i64
  %si = ptrtoint ptr %s to i64
  %gap = sub i64 %di, %si
  %apart = icmp uge i64 %gap, %n
  %short = icmp ule i64 %n, 64
  %forward = or i1 %apart, %short
  br i1 %forward, label %copy, label %back
copy:
  %r = tail call ptr @memcpy(ptr %d, ptr %s, i64 %n)
  ret ptr %d
back:
  %h0 = load <32 x i8>, ptr %s, align 1
  %s32 = getelementptr i8, ptr %s, i64 32
  %h1 = load <32 x i8>, ptr %s32, align 1
  %first = sub i64 %n, 64
  br label %loop
loop:
  %i = phi i64 [ %first, %back ], [ %i1, %loop ]
  %sp = getelementptr i8, ptr %s, i64 %i
  %v0 = load <32 x i8>, ptr %sp, align 1
  %sp1 = getelementptr i8, ptr %sp, i64 32
  %v1 = load <32 x i8>, ptr %sp1, align 1
  %dp = getelementptr i8, ptr %d, i64 %i
  store <32 x i8> %v0, ptr %dp, align 1
  %dp1 = getelementptr i8, ptr %dp, i64 32
  store <32 x i8> %v1, ptr %dp1, align 1
  %more = icmp ugt i64 %i, 64
  %i1 = sub i64 %i, 64
  br i1 %more, label %loop, label %head
head:
  store <32 x i8> %h0, ptr %d, align 1
  %d32 = getelementptr i8, ptr %d, i64 32
  store <32 x i8> %h1, ptr %d32, align 1
  ret ptr %d
}

define ptr @memset(ptr %d, i32 %c, i64 %n) nounwind "no-builtins" {
entry:
  %b = trunc i32 %c to i8
  %bz = zext i8 %b to i64
  %w = mul i64 %bz, 72340172838076673         ; 0x0101010101010101: the byte in each of eight
  %one = insertelement <32 x i8> poison, i8 %b, i64 0
  %v = shufflevector <32 x i8> %one, <32 x i8> poison, <32 x i32> zeroinitializer
  %v16 = shufflevector <32 x i8> %v, <32 x i8> poison, <16 x i32> <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7, i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15>
  %de = getelementptr i8, ptr %d, i64 %n
  %lt16 = icmp ult i64 %n, 16
  br i1 %lt16, label %small, label %mid
small:
  %lt8 = icmp ult i64 %n, 8
  br i1 %lt8, label %tiny, label %w8
w8:
  store i64 %w, ptr %d, align 1
  %dt8 = getelementptr i8, ptr %de, i64 -8
  store i64 %w, ptr %dt8, align 1
  ret ptr %d
tiny:
  %lt4 = icmp ult i64 %n, 4
  br i1 %lt4, label %bytes, label %w4
w4:
  %w32 = trunc i64 %w to i32
  store i32 %w32, ptr %d, align 1
  %dt4 = getelementptr i8, ptr %de, i64 -4
  store i32 %w32, ptr %dt4, align 1
  ret ptr %d
bytes:
  %none = icmp eq i64 %n, 0
  br i1 %none, label %done, label %b1
b1:
  %h = lshr i64 %n, 1
  %l = sub i64 %n, 1
  store i8 %b, ptr %d, align 1
  %dh = getelementptr i8, ptr %d, i64 %h
  store i8 %b, ptr %dh, align 1
  %dl = getelementptr i8, ptr %d, i64 %l
  store i8 %b, ptr %dl, align 1
  ret ptr %d
done:
  ret ptr %d
mid:
  %le32 = icmp ule i64 %n, 32
  br i1 %le32, label %f16, label %big
f16:
  store <16 x i8> %v16, ptr %d, align 1
  %dt16 = getelementptr i8, ptr %de, i64 -16
  store <16 x i8> %v16, ptr %dt16, align 1
  ret ptr %d
big:
  %le64 = icmp ule i64 %n, 64
  br i1 %le64, label %f32, label %large
f32:
  store <32 x i8> %v, ptr %d, align 1
  %dt32 = getelementptr i8, ptr %de, i64 -32
  store <32 x i8> %v, ptr %dt32, align 1
  ret ptr %d
large:
  %long = icmp uge i64 %n, 2048
  br i1 %long, label %try, label %turns
try:
  %done.long = call i1 @clanker.long.fill(ptr %d, i8 %b, i64 %n)
  br i1 %done.long, label %done, label %turns
turns:
  %last = sub i64 %n, 64
  br label %loop
loop:
  %i = phi i64 [ 0, %turns ], [ %i1, %loop ]
  %dp = getelementptr i8, ptr %d, i64 %i
  store <32 x i8> %v, ptr %dp, align 1
  %dp1 = getelementptr i8, ptr %dp, i64 32
  store <32 x i8> %v, ptr %dp1, align 1
  %i1 = add i64 %i, 64
  %more = icmp ult i64 %i1, %last
  br i1 %more, label %loop, label %tail
tail:
  %dx = getelementptr i8, ptr %d, i64 %last
  store <32 x i8> %v, ptr %dx, align 1
  %dy = getelementptr i8, ptr %dx, i64 32
  store <32 x i8> %v, ptr %dy, align 1
  ret ptr %d
}

; The first byte that differs decides, as unsigned numbers: eight at a time,
; turned so that the first byte is the most significant, then one at a time.
define i32 @memcmp(ptr %a, ptr %b, i64 %n) nounwind "no-builtins" {
entry:
  br label %words
words:
  %i = phi i64 [ 0, %entry ], [ %i8, %same ]
  %end8 = add i64 %i, 8
  %fits = icmp ule i64 %end8, %n
  br i1 %fits, label %word, label %bytes
word:
  %pa = getelementptr i8, ptr %a, i64 %i
  %pb = getelementptr i8, ptr %b, i64 %i
  %wa = load i64, ptr %pa, align 1
  %wb = load i64, ptr %pb, align 1
  %eq = icmp eq i64 %wa, %wb
  br i1 %eq, label %same, label %differ
same:
  %i8 = add i64 %i, 8
  br label %words
differ:
  %ba = call i64 @llvm.bswap.i64(i64 %wa)
  %bb = call i64 @llvm.bswap.i64(i64 %wb)
  %lt = icmp ult i64 %ba, %bb
  %r = select i1 %lt, i32 -1, i32 1
  ret i32 %r
bytes:
  %j = phi i64 [ %i, %words ], [ %j1, %next ]
  %more = icmp ult i64 %j, %n
  br i1 %more, label %byte, label %equal
byte:
  %qa = getelementptr i8, ptr %a, i64 %j
  %qb = getelementptr i8, ptr %b, i64 %j
  %ca = load i8, ptr %qa, align 1
  %cb = load i8, ptr %qb, align 1
  %ce = icmp eq i8 %ca, %cb
  br i1 %ce, label %next, label %which
next:
  %j1 = add i64 %j, 1
  br label %bytes
which:
  %za = zext i8 %ca to i32
  %zb = zext i8 %cb to i32
  %d = sub i32 %za, %zb
  ret i32 %d
equal:
  ret i32 0
}

; Whether two runs of bytes differ: 0 if not. memcmp's answer is one.
@bcmp = alias i32 (ptr, ptr, i64), ptr @memcmp

declare i64 @llvm.bswap.i64(i64)

; strlen: the length of a string that ends in a zero byte. clanker's own code
; has no such string; linux.ll's count of an argument's bytes is a loop that
; LLVM 21 makes a call to it. A byte a turn: an argument is short.
define i64 @strlen(ptr %s) nounwind "no-builtins" {
entry:
  br label %loop
loop:
  %n = phi i64 [ 0, %entry ], [ %n1, %loop ]
  %p = getelementptr inbounds i8, ptr %s, i64 %n
  %c = load i8, ptr %p, align 1
  %n1 = add i64 %n, 1
  %end = icmp eq i8 %c, 0
  br i1 %end, label %done, label %loop
done:
  ret i64 %n
}
