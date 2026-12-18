
; ---- clanker's runtime, for every target: the internet check sum
; (clanker/lib/rt/sum.ll). A program gets it by naming it, as
; clanker/lib/net/net.clank does:
;
;     extern uint clanker_sum(in byte[] b, int at, int count);
;
; The sum of the sixteen-bit words of `count` bytes from b[at], the first
; byte of each the high one, folded to sixteen bits and not yet turned
; over (RFC 1071). It is here because it reads memory a word at a time,
; four bytes in one load where the address is a multiple of four, which a
; clanker program can't ask for: it doesn't see addresses. The ESP32-S3
; can't load a word from any other address, so the sum first takes a
; byte (if the address is odd) and a pair of bytes (if it is then two
; past a multiple of four).
;
; It adds the words as they lie in memory, the first byte the low one,
; into 32 bits: two halves of each word, at most 65,535 each, so up to
; 131,070 bytes can't overflow it. More than 127 bytes go to
; clanker_sum_big, below, and from there more than 65,536 to
; clanker_sum_long, in pieces. Folded to sixteen bits, that sum is the
; check sum's with its two bytes swapped, when the bytes started at an
; even address; from an odd one the first byte was taken as the high one
; of its pair, which swaps them back.
;
; The caller has checked the bytes are in b (net.clank's Sum asks it of
; its own callers): `len` is not looked at.
define i32 @clanker_sum(ptr %b, i32 %len, i32 %at, i32 %count) nounwind section ".text.clanker_sum" {
entry:
  %long = icmp sgt i32 %count, 127
  br i1 %long, label %pieces, label %start

pieces:
  %all = tail call i32 @clanker_sum_big(ptr %b, i32 %len, i32 %at, i32 %count)
  ret i32 %all

start:
  %p0 = getelementptr inbounds i8, ptr %b, i32 %at
  %a0 = ptrtoint ptr %p0 to i32
  %odd = and i32 %a0, 1
  %isodd = icmp ne i32 %odd, 0
  %some = icmp sgt i32 %count, 0
  %lead = and i1 %isodd, %some
  br i1 %lead, label %first, label %pair

; An odd address: its byte is the high one of the pair it ends.
first:
  %fb = load i8, ptr %p0, align 1
  %fw = zext i8 %fb to i32
  %fs = shl i32 %fw, 8
  %p1 = getelementptr inbounds i8, ptr %p0, i32 1
  %n1 = sub i32 %count, 1
  br label %pair

; An even address two past a multiple of four: one pair, to reach one.
pair:
  %p = phi ptr [ %p0, %start ], [ %p1, %first ]
  %n = phi i32 [ %count, %start ], [ %n1, %first ]
  %s = phi i32 [ 0, %start ], [ %fs, %first ]
  %a = ptrtoint ptr %p to i32
  %two = and i32 %a, 2
  %off = icmp ne i32 %two, 0
  %has2 = icmp sgt i32 %n, 1
  %dopair = and i1 %off, %has2
  br i1 %dopair, label %pair1, label %words

pair1:
  %pv = load i16, ptr %p, align 2
  %pw = zext i16 %pv to i32
  %ps = add i32 %s, %pw
  %pp = getelementptr inbounds i8, ptr %p, i32 2
  %pn = sub i32 %n, 2
  br label %words

; Whole words: the address is a multiple of four whenever four bytes are
; left (fewer than two left after the odd byte, and nothing was aligned,
; but then this loop doesn't run).
words:
  %q = phi ptr [ %p, %pair ], [ %pp, %pair1 ]
  %m = phi i32 [ %n, %pair ], [ %pn, %pair1 ]
  %t = phi i32 [ %s, %pair ], [ %ps, %pair1 ]
  br label %wtest

wtest:
  %wq = phi ptr [ %q, %words ], [ %wq4, %word ]
  %wm = phi i32 [ %m, %words ], [ %wm4, %word ]
  %wt = phi i32 [ %t, %words ], [ %wt2, %word ]
  %more = icmp sgt i32 %wm, 3
  br i1 %more, label %word, label %tail

word:
  %w = load i32, ptr %wq, align 4
  %lo = and i32 %w, 65535
  %hi = lshr i32 %w, 16
  %wt1 = add i32 %wt, %lo
  %wt2 = add i32 %wt1, %hi
  %wq4 = getelementptr inbounds i8, ptr %wq, i32 4
  %wm4 = sub i32 %wm, 4
  br label %wtest

; Then a pair and a byte, if they are left: the byte is the low one of
; its pair.
tail:
  %tpair = icmp sgt i32 %wm, 1
  br i1 %tpair, label %tail2, label %last

tail2:
  %tv = load i16, ptr %wq, align 2
  %tw = zext i16 %tv to i32
  %ts = add i32 %wt, %tw
  %tq = getelementptr inbounds i8, ptr %wq, i32 2
  %tm = sub i32 %wm, 2
  br label %last

last:
  %lq = phi ptr [ %wq, %tail ], [ %tq, %tail2 ]
  %lm = phi i32 [ %wm, %tail ], [ %tm, %tail2 ]
  %ls = phi i32 [ %wt, %tail ], [ %ts, %tail2 ]
  %lone = icmp sgt i32 %lm, 0
  br i1 %lone, label %last1, label %fold

last1:
  %lb = load i8, ptr %lq, align 1
  %lw = zext i8 %lb to i32
  %ls1 = add i32 %ls, %lw
  br label %fold

fold:
  %sum = phi i32 [ %ls, %last ], [ %ls1, %last1 ]
  %f1l = and i32 %sum, 65535
  %f1h = lshr i32 %sum, 16
  %f1 = add i32 %f1l, %f1h
  %f2l = and i32 %f1, 65535
  %f2h = lshr i32 %f1, 16
  %f2 = add i32 %f2l, %f2h
  ; From an even address the two bytes are swapped; from an odd one they
  ; were swapped once more.
  %sl = shl i32 %f2, 8
  %sr = lshr i32 %f2, 8
  %sw = or i32 %sl, %sr
  %swapped = and i32 %sw, 65535
  %r = select i1 %lead, i32 %f2, i32 %swapped
  ret i32 %r
}

; More than 127 bytes: the same sum, sixteen bytes a turn, a pointer
; walked and the turns counted down, each turn's four words read before
; they are added so that no add waits on the load just before it; what is
; left under sixteen bytes without a loop. Apart from clanker_sum, which
; stays small enough for LLVM to put where it is called, with the count
; known there: a header of 20 bytes then costs a few cycles, not a call.
; More than 65,536 bytes go to clanker_sum_long.
define i32 @clanker_sum_big(ptr %b, i32 %len, i32 %at, i32 %count) nounwind noinline section ".text.clanker_sum_big" {
entry:
  %long = icmp sgt i32 %count, 65536
  br i1 %long, label %pieces, label %start

pieces:
  %all = tail call i32 @clanker_sum_long(ptr %b, i32 %len, i32 %at, i32 %count)
  ret i32 %all

start:
  %p0 = getelementptr inbounds i8, ptr %b, i32 %at
  %a0 = ptrtoint ptr %p0 to i32
  %odd = and i32 %a0, 1
  %isodd = icmp ne i32 %odd, 0
  %some = icmp sgt i32 %count, 0
  %lead = and i1 %isodd, %some
  br i1 %lead, label %first, label %pair

; An odd address: its byte is the high one of the pair it ends.
first:
  %fb = load i8, ptr %p0, align 1
  %fw = zext i8 %fb to i32
  %fs = shl i32 %fw, 8
  %p1 = getelementptr inbounds i8, ptr %p0, i32 1
  %n1 = sub i32 %count, 1
  br label %pair

; An even address two past a multiple of four: one pair, to reach one.
pair:
  %p = phi ptr [ %p0, %start ], [ %p1, %first ]
  %n = phi i32 [ %count, %start ], [ %n1, %first ]
  %s = phi i32 [ 0, %start ], [ %fs, %first ]
  %a = ptrtoint ptr %p to i32
  %two = and i32 %a, 2
  %off = icmp ne i32 %two, 0
  %has2 = icmp sgt i32 %n, 1
  %dopair = and i1 %off, %has2
  br i1 %dopair, label %pair1, label %words

pair1:
  %pv = load i16, ptr %p, align 2
  %pw = zext i16 %pv to i32
  %ps = add i32 %s, %pw
  %pp = getelementptr inbounds i8, ptr %p, i32 2
  %pn = sub i32 %n, 2
  br label %words

; Whole words: the address is a multiple of four whenever four bytes are
; left (fewer than two left after the odd byte, and nothing was aligned,
; but then this loop doesn't run).
words:
  %q = phi ptr [ %p, %pair ], [ %pp, %pair1 ]
  %m = phi i32 [ %n, %pair ], [ %pn, %pair1 ]
  %t = phi i32 [ %s, %pair ], [ %ps, %pair1 ]
  %quads = lshr i32 %m, 4
  %noquads = icmp eq i32 %quads, 0
  br i1 %noquads, label %wtail, label %quad

; Sixteen bytes a turn, a pointer walked and the turns counted down:
; the four words read, then added, so that no add waits on the load
; just before it.
quad:
  %qq = phi ptr [ %q, %words ], [ %qq16, %quad ]
  %qc = phi i32 [ %quads, %words ], [ %qc1, %quad ]
  %qt = phi i32 [ %t, %words ], [ %qa3, %quad ]
  %qp0 = getelementptr inbounds i8, ptr %qq, i32 0
  %qw0 = load i32, ptr %qp0, align 4
  %qp1 = getelementptr inbounds i8, ptr %qq, i32 4
  %qw1 = load i32, ptr %qp1, align 4
  %qp2 = getelementptr inbounds i8, ptr %qq, i32 8
  %qw2 = load i32, ptr %qp2, align 4
  %qp3 = getelementptr inbounds i8, ptr %qq, i32 12
  %qw3 = load i32, ptr %qp3, align 4
  %ql0 = and i32 %qw0, 65535
  %qh0 = lshr i32 %qw0, 16
  %qs0 = add i32 %ql0, %qh0
  %qa0 = add i32 %qt, %qs0
  %ql1 = and i32 %qw1, 65535
  %qh1 = lshr i32 %qw1, 16
  %qs1 = add i32 %ql1, %qh1
  %qa1 = add i32 %qa0, %qs1
  %ql2 = and i32 %qw2, 65535
  %qh2 = lshr i32 %qw2, 16
  %qs2 = add i32 %ql2, %qh2
  %qa2 = add i32 %qa1, %qs2
  %ql3 = and i32 %qw3, 65535
  %qh3 = lshr i32 %qw3, 16
  %qs3 = add i32 %ql3, %qh3
  %qa3 = add i32 %qa2, %qs3
  %qq16 = getelementptr inbounds i8, ptr %qq, i32 16
  %qc1 = sub i32 %qc, 1
  %qagain = icmp ne i32 %qc1, 0
  br i1 %qagain, label %quad, label %wtail

; Under sixteen bytes left: two words if there are eight, one if four,
; without a loop (LLVM would unroll one, with a test at every step).
wtail:
  %eq = phi ptr [ %q, %words ], [ %qq16, %quad ]
  %et = phi i32 [ %t, %words ], [ %qa3, %quad ]
  %r8 = and i32 %m, 8
  %has8 = icmp ne i32 %r8, 0
  br i1 %has8, label %eight, label %four8
eight:
  %ew0 = load i32, ptr %eq, align 4
  %ep1 = getelementptr inbounds i8, ptr %eq, i32 4
  %ew1 = load i32, ptr %ep1, align 4
  %el0 = and i32 %ew0, 65535
  %eh0 = lshr i32 %ew0, 16
  %es0 = add i32 %el0, %eh0
  %el1 = and i32 %ew1, 65535
  %eh1 = lshr i32 %ew1, 16
  %es1 = add i32 %el1, %eh1
  %ea0 = add i32 %et, %es0
  %ea1 = add i32 %ea0, %es1
  %eq8 = getelementptr inbounds i8, ptr %eq, i32 8
  br label %four8
four8:
  %fq = phi ptr [ %eq, %wtail ], [ %eq8, %eight ]
  %ft = phi i32 [ %et, %wtail ], [ %ea1, %eight ]
  %r4 = and i32 %m, 4
  %has4 = icmp ne i32 %r4, 0
  br i1 %has4, label %four, label %rest
four:
  %w = load i32, ptr %fq, align 4
  %lo = and i32 %w, 65535
  %hi = lshr i32 %w, 16
  %wt1 = add i32 %ft, %lo
  %wt2 = add i32 %wt1, %hi
  %fq4 = getelementptr inbounds i8, ptr %fq, i32 4
  br label %rest
rest:
  %wq = phi ptr [ %fq, %four8 ], [ %fq4, %four ]
  %wt = phi i32 [ %ft, %four8 ], [ %wt2, %four ]
  %wm = and i32 %m, 3
  br label %tail

; Then a pair and a byte, if they are left: the byte is the low one of
; its pair.
tail:
  %tpair = icmp ugt i32 %wm, 1
  br i1 %tpair, label %tail2, label %last

tail2:
  %tv = load i16, ptr %wq, align 2
  %tw = zext i16 %tv to i32
  %ts = add i32 %wt, %tw
  %tq = getelementptr inbounds i8, ptr %wq, i32 2
  %tm = sub i32 %wm, 2
  br label %last

last:
  %lq = phi ptr [ %wq, %tail ], [ %tq, %tail2 ]
  %lm = phi i32 [ %wm, %tail ], [ %tm, %tail2 ]
  %ls = phi i32 [ %wt, %tail ], [ %ts, %tail2 ]
  %lone = icmp sgt i32 %lm, 0
  br i1 %lone, label %last1, label %fold

last1:
  %lb = load i8, ptr %lq, align 1
  %lw = zext i8 %lb to i32
  %ls1 = add i32 %ls, %lw
  br label %fold

fold:
  %sum = phi i32 [ %ls, %last ], [ %ls1, %last1 ]
  %f1l = and i32 %sum, 65535
  %f1h = lshr i32 %sum, 16
  %f1 = add i32 %f1l, %f1h
  %f2l = and i32 %f1, 65535
  %f2h = lshr i32 %f1, 16
  %f2 = add i32 %f2l, %f2h
  ; From an even address the two bytes are swapped; from an odd one they
  ; were swapped once more.
  %sl = shl i32 %f2, 8
  %sr = lshr i32 %f2, 8
  %sw = or i32 %sl, %sr
  %swapped = and i32 %sw, 65535
  %r = select i1 %lead, i32 %f2, i32 %swapped
  ret i32 %r
}

; More than 65,536 bytes: 65,536 at a time (an even number, so the pairs
; stay pairs), the pieces' sums (each folded, at most 65,535) added and
; folded. Apart, so that clanker_sum stays small where it is put.
define i32 @clanker_sum_long(ptr %b, i32 %len, i32 %at, i32 %count) nounwind noinline cold section ".text.clanker_sum_long" {
entry:
  br label %test
test:
  %a = phi i32 [ %at, %entry ], [ %a1, %piece ]
  %n = phi i32 [ %count, %entry ], [ %n1, %piece ]
  %s = phi i32 [ 0, %entry ], [ %s1, %piece ]
  %more = icmp sgt i32 %n, 65536
  br i1 %more, label %piece, label %end
piece:
  %one = call i32 @clanker_sum(ptr %b, i32 %len, i32 %a, i32 65536)
  %s1 = add i32 %s, %one
  %a1 = add i32 %a, 65536
  %n1 = sub i32 %n, 65536
  br label %test
end:
  %rest = call i32 @clanker_sum(ptr %b, i32 %len, i32 %a, i32 %n)
  %s2 = add i32 %s, %rest
  %f1l = and i32 %s2, 65535
  %f1h = lshr i32 %s2, 16
  %f1 = add i32 %f1l, %f1h
  %f2l = and i32 %f1, 65535
  %f2h = lshr i32 %f1, 16
  %f2 = add i32 %f2l, %f2h
  ret i32 %f2
}
