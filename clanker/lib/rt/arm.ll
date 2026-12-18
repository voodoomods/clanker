
; ---- clanker's runtime for ARM: the routines LLVM's ARM code generator
; calls for a copy or a fill it does not write out, and for a 64-bit
; division (clanker/lib/rt/arm.ll).
; Each is in a section of its own, so a firmware carries only the ones it
; calls. "no-builtins" keeps LLVM from turning these loops back into calls
; to themselves.
;
; __aeabi_memcpy(to, from, n), __aeabi_memmove(to, from, n),
; __aeabi_memset(to, n, byte), __aeabi_memclr(to, n), and each with 4 or 8
; at the end of its name, which promises addresses that are multiples of it.
; The routines look at the addresses themselves, so those are other names
; for the same code.

@__aeabi_memcpy4 = alias void (ptr, ptr, i32), ptr @__aeabi_memcpy
@__aeabi_memcpy8 = alias void (ptr, ptr, i32), ptr @__aeabi_memcpy
@__aeabi_memmove4 = alias void (ptr, ptr, i32), ptr @__aeabi_memmove
@__aeabi_memmove8 = alias void (ptr, ptr, i32), ptr @__aeabi_memmove
@__aeabi_memset4 = alias void (ptr, i32, i32), ptr @__aeabi_memset
@__aeabi_memset8 = alias void (ptr, i32, i32), ptr @__aeabi_memset
@__aeabi_memclr4 = alias void (ptr, i32), ptr @__aeabi_memclr
@__aeabi_memclr8 = alias void (ptr, i32), ptr @__aeabi_memclr

; A 64-bit division, as the ARM code generator calls it: the quotient comes
; back in r0 and r1 and the remainder in r2 and r3, which is how two i64
; are returned here. The division itself is clanker/lib/rt/long.clank's.
define { i64, i64 } @__aeabi_uldivmod(i64 %a, i64 %b) nounwind "no-builtins" section ".text.__aeabi_uldivmod" {
  %rem = alloca i64, align 8
  %q = call i64 @__udivmoddi4(i64 %a, i64 %b, ptr %rem)
  %r = load i64, ptr %rem, align 8
  %one = insertvalue { i64, i64 } poison, i64 %q, 0
  %both = insertvalue { i64, i64 } %one, i64 %r, 1
  ret { i64, i64 } %both
}

define { i64, i64 } @__aeabi_ldivmod(i64 %a, i64 %b) nounwind "no-builtins" section ".text.__aeabi_ldivmod" {
  %rem = alloca i64, align 8
  %q = call i64 @__divmoddi4(i64 %a, i64 %b, ptr %rem)
  %r = load i64, ptr %rem, align 8
  %one = insertvalue { i64, i64 } poison, i64 %q, 0
  %both = insertvalue { i64, i64 } %one, i64 %r, 1
  ret { i64, i64 } %both
}

; From the first byte up: bytes until the destination's address is a
; multiple of four; then words, sixteen bytes a turn, read from multiples
; of four only: where the source isn't at one, each word written is put
; together from two read, with a fixed shift for each of the three ways it
; can sit. Each turn reads before it writes, so a copy to a lower address
; that overlaps (memmove's) comes out right. Written by
; a script of the compiler's: a change here is lost.
define void @__aeabi_memcpy(ptr %d, ptr %s, i32 %n) nounwind noinline "no-builtins" section ".text.__aeabi_memcpy" {
entry:
  %small = icmp ult i32 %n, 8
  br i1 %small, label %bytes, label %head

; Bytes until the destination is at a multiple of four.
head:
  %di = ptrtoint ptr %d to i32
  %neg = sub i32 0, %di
  %h = and i32 %neg, 3
  %h1 = icmp uge i32 %h, 1
  br i1 %h1, label %hb0, label %which
hb0:
  %hv0 = load i8, ptr %s, align 1
  store i8 %hv0, ptr %d, align 1
  %h2 = icmp uge i32 %h, 2
  br i1 %h2, label %hb1, label %which
hb1:
  %hs1 = getelementptr inbounds i8, ptr %s, i32 1
  %hv1 = load i8, ptr %hs1, align 1
  %hd1 = getelementptr inbounds i8, ptr %d, i32 1
  store i8 %hv1, ptr %hd1, align 1
  %h3 = icmp uge i32 %h, 3
  br i1 %h3, label %hb2, label %which
hb2:
  %hs2 = getelementptr inbounds i8, ptr %s, i32 2
  %hv2 = load i8, ptr %hs2, align 1
  %hd2 = getelementptr inbounds i8, ptr %d, i32 2
  store i8 %hv2, ptr %hd2, align 1
  br label %which
which:
  %d1 = getelementptr inbounds i8, ptr %d, i32 %h
  %s1 = getelementptr inbounds i8, ptr %s, i32 %h
  %left = sub i32 %n, %h
  %si = ptrtoint ptr %s1 to i32
  %off = and i32 %si, 3
  %aligned = icmp eq i32 %off, 0
  br i1 %aligned, label %counts, label %shifted
shifted:
  tail call void @clanker_memcpy_shifted(ptr %d1, ptr %s1, i32 %left)
  ret void
counts:
  %quads = lshr i32 %left, 4
  %noquads = icmp eq i32 %quads, 0
  %r8 = and i32 %left, 8
  %has8 = icmp ne i32 %r8, 0
  %r4 = and i32 %left, 4
  %has4 = icmp ne i32 %r4, 0
  %rest3 = and i32 %left, 3
  br label %go
go:
  br label %al

; Both at multiples of four.

al:
  %als0 = getelementptr inbounds i8, ptr %s1, i32 0
  br i1 %noquads, label %altail, label %alloop
alloop:
  %aldp = phi ptr [ %d1, %al ], [ %aldp16, %alloop ]
  %alsp = phi ptr [ %als0, %al ], [ %alsp16, %alloop ]
  %alc = phi i32 [ %quads, %al ], [ %alc1, %alloop ]
  %alqa0 = getelementptr inbounds i8, ptr %alsp, i32 0
  %alqv0 = load i32, ptr %alqa0, align 4
  %alqa1 = getelementptr inbounds i8, ptr %alsp, i32 4
  %alqv1 = load i32, ptr %alqa1, align 4
  %alqa2 = getelementptr inbounds i8, ptr %alsp, i32 8
  %alqv2 = load i32, ptr %alqa2, align 4
  %alqa3 = getelementptr inbounds i8, ptr %alsp, i32 12
  %alqv3 = load i32, ptr %alqa3, align 4
  %alqd0 = getelementptr inbounds i8, ptr %aldp, i32 0
  store i32 %alqv0, ptr %alqd0, align 4
  %alqd1 = getelementptr inbounds i8, ptr %aldp, i32 4
  store i32 %alqv1, ptr %alqd1, align 4
  %alqd2 = getelementptr inbounds i8, ptr %aldp, i32 8
  store i32 %alqv2, ptr %alqd2, align 4
  %alqd3 = getelementptr inbounds i8, ptr %aldp, i32 12
  store i32 %alqv3, ptr %alqd3, align 4
  %aldp16 = getelementptr inbounds i8, ptr %aldp, i32 16
  %alsp16 = getelementptr inbounds i8, ptr %alsp, i32 16
  %alc1 = sub i32 %alc, 1
  %alagain = icmp ne i32 %alc1, 0
  br i1 %alagain, label %alloop, label %altail

altail:
  %altd = phi ptr [ %d1, %al ], [ %aldp16, %alloop ]
  %alts = phi ptr [ %als0, %al ], [ %alsp16, %alloop ]
  br i1 %has8, label %aleight, label %alfour8
aleight:
  %alea0 = getelementptr inbounds i8, ptr %alts, i32 0
  %alev0 = load i32, ptr %alea0, align 4
  %alea1 = getelementptr inbounds i8, ptr %alts, i32 4
  %alev1 = load i32, ptr %alea1, align 4
  %aled0 = getelementptr inbounds i8, ptr %altd, i32 0
  store i32 %alev0, ptr %aled0, align 4
  %aled1 = getelementptr inbounds i8, ptr %altd, i32 4
  store i32 %alev1, ptr %aled1, align 4
  %aled = getelementptr inbounds i8, ptr %altd, i32 8
  %ales = getelementptr inbounds i8, ptr %alts, i32 8
  br label %alfour8
alfour8:
  %alfd = phi ptr [ %altd, %altail ], [ %aled, %aleight ]
  %alfs = phi ptr [ %alts, %altail ], [ %ales, %aleight ]
  br i1 %has4, label %alfour, label %alend
alfour:
  %alfa0 = getelementptr inbounds i8, ptr %alfs, i32 0
  %alfv0 = load i32, ptr %alfa0, align 4
  %alfd0 = getelementptr inbounds i8, ptr %alfd, i32 0
  store i32 %alfv0, ptr %alfd0, align 4
  %algd = getelementptr inbounds i8, ptr %alfd, i32 4
  %algs = getelementptr inbounds i8, ptr %alfs, i32 4
  br label %alend
alend:
  %albd = phi ptr [ %alfd, %alfour8 ], [ %algd, %alfour ]
  %albw = phi ptr [ %alfs, %alfour8 ], [ %algs, %alfour ]
  %albs = getelementptr inbounds i8, ptr %albw, i32 0
  br label %bytes

; The bytes left, or all of a copy under eight bytes.
bytes:
  %bd = phi ptr [ %d, %entry ], [ %albd, %alend ]
  %bs = phi ptr [ %s, %entry ], [ %albs, %alend ]
  %bn = phi i32 [ %n, %entry ], [ %rest3, %alend ]
  %none = icmp eq i32 %bn, 0
  br i1 %none, label %done, label %byte
byte:
  %j = phi i32 [ 0, %bytes ], [ %j1, %byte ]
  %sbp = getelementptr inbounds i8, ptr %bs, i32 %j
  %b = load i8, ptr %sbp, align 1
  %dbp = getelementptr inbounds i8, ptr %bd, i32 %j
  store i8 %b, ptr %dbp, align 1
  %j1 = add i32 %j, 1
  %bmore = icmp ult i32 %j1, %bn
  br i1 %bmore, label %byte, label %done
done:
  ret void
}

define internal void @clanker_memcpy_shifted(ptr %d1, ptr %s1, i32 %left) nounwind noinline "no-builtins" section ".text.clanker_memcpy_shifted" {
entry:
  %si = ptrtoint ptr %s1 to i32
  %off = and i32 %si, 3
  br label %counts
counts:
  %quads = lshr i32 %left, 4
  %noquads = icmp eq i32 %quads, 0
  %r8 = and i32 %left, 8
  %has8 = icmp ne i32 %r8, 0
  %r4 = and i32 %left, 4
  %has4 = icmp ne i32 %r4, 0
  %rest3 = and i32 %left, 3
  br label %go
go:
  switch i32 %off, label %sb [ i32 1, label %sa i32 3, label %sc ]

; The source 1 past a multiple of four: each word written is the
; last one read's top 3 bytes and the next one's bottom 1.

sa:
  %sas0 = getelementptr inbounds i8, ptr %s1, i32 -1
  %safirst = load i32, ptr %sas0, align 4
  br i1 %noquads, label %satail, label %saloop
saloop:
  %sadp = phi ptr [ %d1, %sa ], [ %sadp16, %saloop ]
  %sasp = phi ptr [ %sas0, %sa ], [ %sasp16, %saloop ]
  %sac = phi i32 [ %quads, %sa ], [ %sac1, %saloop ]
  %saprev = phi i32 [ %safirst, %sa ], [ %saqn3, %saloop ]
  %saqa0 = getelementptr inbounds i8, ptr %sasp, i32 4
  %saqn0 = load i32, ptr %saqa0, align 4
  %saqa1 = getelementptr inbounds i8, ptr %sasp, i32 8
  %saqn1 = load i32, ptr %saqa1, align 4
  %saqa2 = getelementptr inbounds i8, ptr %sasp, i32 12
  %saqn2 = load i32, ptr %saqa2, align 4
  %saqa3 = getelementptr inbounds i8, ptr %sasp, i32 16
  %saqn3 = load i32, ptr %saqa3, align 4
  %saql0 = lshr i32 %saprev, 8
  %saqh0 = shl i32 %saqn0, 24
  %saqv0 = or i32 %saql0, %saqh0
  %saql1 = lshr i32 %saqn0, 8
  %saqh1 = shl i32 %saqn1, 24
  %saqv1 = or i32 %saql1, %saqh1
  %saql2 = lshr i32 %saqn1, 8
  %saqh2 = shl i32 %saqn2, 24
  %saqv2 = or i32 %saql2, %saqh2
  %saql3 = lshr i32 %saqn2, 8
  %saqh3 = shl i32 %saqn3, 24
  %saqv3 = or i32 %saql3, %saqh3
  %saqd0 = getelementptr inbounds i8, ptr %sadp, i32 0
  store i32 %saqv0, ptr %saqd0, align 4
  %saqd1 = getelementptr inbounds i8, ptr %sadp, i32 4
  store i32 %saqv1, ptr %saqd1, align 4
  %saqd2 = getelementptr inbounds i8, ptr %sadp, i32 8
  store i32 %saqv2, ptr %saqd2, align 4
  %saqd3 = getelementptr inbounds i8, ptr %sadp, i32 12
  store i32 %saqv3, ptr %saqd3, align 4
  %sadp16 = getelementptr inbounds i8, ptr %sadp, i32 16
  %sasp16 = getelementptr inbounds i8, ptr %sasp, i32 16
  %sac1 = sub i32 %sac, 1
  %saagain = icmp ne i32 %sac1, 0
  br i1 %saagain, label %saloop, label %satail

satail:
  %satd = phi ptr [ %d1, %sa ], [ %sadp16, %saloop ]
  %sats = phi ptr [ %sas0, %sa ], [ %sasp16, %saloop ]
  %satp = phi i32 [ %safirst, %sa ], [ %saqn3, %saloop ]
  br i1 %has8, label %saeight, label %safour8
saeight:
  %saea0 = getelementptr inbounds i8, ptr %sats, i32 4
  %saen0 = load i32, ptr %saea0, align 4
  %saea1 = getelementptr inbounds i8, ptr %sats, i32 8
  %saen1 = load i32, ptr %saea1, align 4
  %sael0 = lshr i32 %satp, 8
  %saeh0 = shl i32 %saen0, 24
  %saev0 = or i32 %sael0, %saeh0
  %sael1 = lshr i32 %saen0, 8
  %saeh1 = shl i32 %saen1, 24
  %saev1 = or i32 %sael1, %saeh1
  %saed0 = getelementptr inbounds i8, ptr %satd, i32 0
  store i32 %saev0, ptr %saed0, align 4
  %saed1 = getelementptr inbounds i8, ptr %satd, i32 4
  store i32 %saev1, ptr %saed1, align 4
  %saed = getelementptr inbounds i8, ptr %satd, i32 8
  %saes = getelementptr inbounds i8, ptr %sats, i32 8
  br label %safour8
safour8:
  %safd = phi ptr [ %satd, %satail ], [ %saed, %saeight ]
  %safs = phi ptr [ %sats, %satail ], [ %saes, %saeight ]
  %safp = phi i32 [ %satp, %satail ], [ %saen1, %saeight ]
  br i1 %has4, label %safour, label %saend
safour:
  %safa0 = getelementptr inbounds i8, ptr %safs, i32 4
  %safn0 = load i32, ptr %safa0, align 4
  %safl0 = lshr i32 %safp, 8
  %safh0 = shl i32 %safn0, 24
  %safv0 = or i32 %safl0, %safh0
  %safd0 = getelementptr inbounds i8, ptr %safd, i32 0
  store i32 %safv0, ptr %safd0, align 4
  %sagd = getelementptr inbounds i8, ptr %safd, i32 4
  %sags = getelementptr inbounds i8, ptr %safs, i32 4
  br label %saend
saend:
  %sabd = phi ptr [ %safd, %safour8 ], [ %sagd, %safour ]
  %sabw = phi ptr [ %safs, %safour8 ], [ %sags, %safour ]
  %sabs = getelementptr inbounds i8, ptr %sabw, i32 1
  br label %bytes

; The source 2 past a multiple of four: each word written is the
; last one read's top 2 bytes and the next one's bottom 2.

sb:
  %sbs0 = getelementptr inbounds i8, ptr %s1, i32 -2
  %sbfirst = load i32, ptr %sbs0, align 4
  br i1 %noquads, label %sbtail, label %sbloop
sbloop:
  %sbdp = phi ptr [ %d1, %sb ], [ %sbdp16, %sbloop ]
  %sbsp = phi ptr [ %sbs0, %sb ], [ %sbsp16, %sbloop ]
  %sbc = phi i32 [ %quads, %sb ], [ %sbc1, %sbloop ]
  %sbprev = phi i32 [ %sbfirst, %sb ], [ %sbqn3, %sbloop ]
  %sbqa0 = getelementptr inbounds i8, ptr %sbsp, i32 4
  %sbqn0 = load i32, ptr %sbqa0, align 4
  %sbqa1 = getelementptr inbounds i8, ptr %sbsp, i32 8
  %sbqn1 = load i32, ptr %sbqa1, align 4
  %sbqa2 = getelementptr inbounds i8, ptr %sbsp, i32 12
  %sbqn2 = load i32, ptr %sbqa2, align 4
  %sbqa3 = getelementptr inbounds i8, ptr %sbsp, i32 16
  %sbqn3 = load i32, ptr %sbqa3, align 4
  %sbql0 = lshr i32 %sbprev, 16
  %sbqh0 = shl i32 %sbqn0, 16
  %sbqv0 = or i32 %sbql0, %sbqh0
  %sbql1 = lshr i32 %sbqn0, 16
  %sbqh1 = shl i32 %sbqn1, 16
  %sbqv1 = or i32 %sbql1, %sbqh1
  %sbql2 = lshr i32 %sbqn1, 16
  %sbqh2 = shl i32 %sbqn2, 16
  %sbqv2 = or i32 %sbql2, %sbqh2
  %sbql3 = lshr i32 %sbqn2, 16
  %sbqh3 = shl i32 %sbqn3, 16
  %sbqv3 = or i32 %sbql3, %sbqh3
  %sbqd0 = getelementptr inbounds i8, ptr %sbdp, i32 0
  store i32 %sbqv0, ptr %sbqd0, align 4
  %sbqd1 = getelementptr inbounds i8, ptr %sbdp, i32 4
  store i32 %sbqv1, ptr %sbqd1, align 4
  %sbqd2 = getelementptr inbounds i8, ptr %sbdp, i32 8
  store i32 %sbqv2, ptr %sbqd2, align 4
  %sbqd3 = getelementptr inbounds i8, ptr %sbdp, i32 12
  store i32 %sbqv3, ptr %sbqd3, align 4
  %sbdp16 = getelementptr inbounds i8, ptr %sbdp, i32 16
  %sbsp16 = getelementptr inbounds i8, ptr %sbsp, i32 16
  %sbc1 = sub i32 %sbc, 1
  %sbagain = icmp ne i32 %sbc1, 0
  br i1 %sbagain, label %sbloop, label %sbtail

sbtail:
  %sbtd = phi ptr [ %d1, %sb ], [ %sbdp16, %sbloop ]
  %sbts = phi ptr [ %sbs0, %sb ], [ %sbsp16, %sbloop ]
  %sbtp = phi i32 [ %sbfirst, %sb ], [ %sbqn3, %sbloop ]
  br i1 %has8, label %sbeight, label %sbfour8
sbeight:
  %sbea0 = getelementptr inbounds i8, ptr %sbts, i32 4
  %sben0 = load i32, ptr %sbea0, align 4
  %sbea1 = getelementptr inbounds i8, ptr %sbts, i32 8
  %sben1 = load i32, ptr %sbea1, align 4
  %sbel0 = lshr i32 %sbtp, 16
  %sbeh0 = shl i32 %sben0, 16
  %sbev0 = or i32 %sbel0, %sbeh0
  %sbel1 = lshr i32 %sben0, 16
  %sbeh1 = shl i32 %sben1, 16
  %sbev1 = or i32 %sbel1, %sbeh1
  %sbed0 = getelementptr inbounds i8, ptr %sbtd, i32 0
  store i32 %sbev0, ptr %sbed0, align 4
  %sbed1 = getelementptr inbounds i8, ptr %sbtd, i32 4
  store i32 %sbev1, ptr %sbed1, align 4
  %sbed = getelementptr inbounds i8, ptr %sbtd, i32 8
  %sbes = getelementptr inbounds i8, ptr %sbts, i32 8
  br label %sbfour8
sbfour8:
  %sbfd = phi ptr [ %sbtd, %sbtail ], [ %sbed, %sbeight ]
  %sbfs = phi ptr [ %sbts, %sbtail ], [ %sbes, %sbeight ]
  %sbfp = phi i32 [ %sbtp, %sbtail ], [ %sben1, %sbeight ]
  br i1 %has4, label %sbfour, label %sbend
sbfour:
  %sbfa0 = getelementptr inbounds i8, ptr %sbfs, i32 4
  %sbfn0 = load i32, ptr %sbfa0, align 4
  %sbfl0 = lshr i32 %sbfp, 16
  %sbfh0 = shl i32 %sbfn0, 16
  %sbfv0 = or i32 %sbfl0, %sbfh0
  %sbfd0 = getelementptr inbounds i8, ptr %sbfd, i32 0
  store i32 %sbfv0, ptr %sbfd0, align 4
  %sbgd = getelementptr inbounds i8, ptr %sbfd, i32 4
  %sbgs = getelementptr inbounds i8, ptr %sbfs, i32 4
  br label %sbend
sbend:
  %sbbd = phi ptr [ %sbfd, %sbfour8 ], [ %sbgd, %sbfour ]
  %sbbw = phi ptr [ %sbfs, %sbfour8 ], [ %sbgs, %sbfour ]
  %sbbs = getelementptr inbounds i8, ptr %sbbw, i32 2
  br label %bytes

; The source 3 past a multiple of four: each word written is the
; last one read's top 1 bytes and the next one's bottom 3.

sc:
  %scs0 = getelementptr inbounds i8, ptr %s1, i32 -3
  %scfirst = load i32, ptr %scs0, align 4
  br i1 %noquads, label %sctail, label %scloop
scloop:
  %scdp = phi ptr [ %d1, %sc ], [ %scdp16, %scloop ]
  %scsp = phi ptr [ %scs0, %sc ], [ %scsp16, %scloop ]
  %scc = phi i32 [ %quads, %sc ], [ %scc1, %scloop ]
  %scprev = phi i32 [ %scfirst, %sc ], [ %scqn3, %scloop ]
  %scqa0 = getelementptr inbounds i8, ptr %scsp, i32 4
  %scqn0 = load i32, ptr %scqa0, align 4
  %scqa1 = getelementptr inbounds i8, ptr %scsp, i32 8
  %scqn1 = load i32, ptr %scqa1, align 4
  %scqa2 = getelementptr inbounds i8, ptr %scsp, i32 12
  %scqn2 = load i32, ptr %scqa2, align 4
  %scqa3 = getelementptr inbounds i8, ptr %scsp, i32 16
  %scqn3 = load i32, ptr %scqa3, align 4
  %scql0 = lshr i32 %scprev, 24
  %scqh0 = shl i32 %scqn0, 8
  %scqv0 = or i32 %scql0, %scqh0
  %scql1 = lshr i32 %scqn0, 24
  %scqh1 = shl i32 %scqn1, 8
  %scqv1 = or i32 %scql1, %scqh1
  %scql2 = lshr i32 %scqn1, 24
  %scqh2 = shl i32 %scqn2, 8
  %scqv2 = or i32 %scql2, %scqh2
  %scql3 = lshr i32 %scqn2, 24
  %scqh3 = shl i32 %scqn3, 8
  %scqv3 = or i32 %scql3, %scqh3
  %scqd0 = getelementptr inbounds i8, ptr %scdp, i32 0
  store i32 %scqv0, ptr %scqd0, align 4
  %scqd1 = getelementptr inbounds i8, ptr %scdp, i32 4
  store i32 %scqv1, ptr %scqd1, align 4
  %scqd2 = getelementptr inbounds i8, ptr %scdp, i32 8
  store i32 %scqv2, ptr %scqd2, align 4
  %scqd3 = getelementptr inbounds i8, ptr %scdp, i32 12
  store i32 %scqv3, ptr %scqd3, align 4
  %scdp16 = getelementptr inbounds i8, ptr %scdp, i32 16
  %scsp16 = getelementptr inbounds i8, ptr %scsp, i32 16
  %scc1 = sub i32 %scc, 1
  %scagain = icmp ne i32 %scc1, 0
  br i1 %scagain, label %scloop, label %sctail

sctail:
  %sctd = phi ptr [ %d1, %sc ], [ %scdp16, %scloop ]
  %scts = phi ptr [ %scs0, %sc ], [ %scsp16, %scloop ]
  %sctp = phi i32 [ %scfirst, %sc ], [ %scqn3, %scloop ]
  br i1 %has8, label %sceight, label %scfour8
sceight:
  %scea0 = getelementptr inbounds i8, ptr %scts, i32 4
  %scen0 = load i32, ptr %scea0, align 4
  %scea1 = getelementptr inbounds i8, ptr %scts, i32 8
  %scen1 = load i32, ptr %scea1, align 4
  %scel0 = lshr i32 %sctp, 24
  %sceh0 = shl i32 %scen0, 8
  %scev0 = or i32 %scel0, %sceh0
  %scel1 = lshr i32 %scen0, 24
  %sceh1 = shl i32 %scen1, 8
  %scev1 = or i32 %scel1, %sceh1
  %sced0 = getelementptr inbounds i8, ptr %sctd, i32 0
  store i32 %scev0, ptr %sced0, align 4
  %sced1 = getelementptr inbounds i8, ptr %sctd, i32 4
  store i32 %scev1, ptr %sced1, align 4
  %sced = getelementptr inbounds i8, ptr %sctd, i32 8
  %sces = getelementptr inbounds i8, ptr %scts, i32 8
  br label %scfour8
scfour8:
  %scfd = phi ptr [ %sctd, %sctail ], [ %sced, %sceight ]
  %scfs = phi ptr [ %scts, %sctail ], [ %sces, %sceight ]
  %scfp = phi i32 [ %sctp, %sctail ], [ %scen1, %sceight ]
  br i1 %has4, label %scfour, label %scend
scfour:
  %scfa0 = getelementptr inbounds i8, ptr %scfs, i32 4
  %scfn0 = load i32, ptr %scfa0, align 4
  %scfl0 = lshr i32 %scfp, 24
  %scfh0 = shl i32 %scfn0, 8
  %scfv0 = or i32 %scfl0, %scfh0
  %scfd0 = getelementptr inbounds i8, ptr %scfd, i32 0
  store i32 %scfv0, ptr %scfd0, align 4
  %scgd = getelementptr inbounds i8, ptr %scfd, i32 4
  %scgs = getelementptr inbounds i8, ptr %scfs, i32 4
  br label %scend
scend:
  %scbd = phi ptr [ %scfd, %scfour8 ], [ %scgd, %scfour ]
  %scbw = phi ptr [ %scfs, %scfour8 ], [ %scgs, %scfour ]
  %scbs = getelementptr inbounds i8, ptr %scbw, i32 3
  br label %bytes

; The bytes left.
bytes:
  %bd = phi ptr [ %sabd, %saend ], [ %sbbd, %sbend ], [ %scbd, %scend ]
  %bs = phi ptr [ %sabs, %saend ], [ %sbbs, %sbend ], [ %scbs, %scend ]
  %bn = phi i32 [ %rest3, %saend ], [ %rest3, %sbend ], [ %rest3, %scend ]
  %none = icmp eq i32 %bn, 0
  br i1 %none, label %done, label %byte
byte:
  %j = phi i32 [ 0, %bytes ], [ %j1, %byte ]
  %sbp = getelementptr inbounds i8, ptr %bs, i32 %j
  %b = load i8, ptr %sbp, align 1
  %dbp = getelementptr inbounds i8, ptr %bd, i32 %j
  store i8 %b, ptr %dbp, align 1
  %j1 = add i32 %j, 1
  %bmore = icmp ult i32 %j1, %bn
  br i1 %bmore, label %byte, label %done
done:
  ret void
}

; The two ranges may overlap. Copying up is right unless the destination
; starts inside the source; then it goes from the last byte down.
define void @__aeabi_memmove(ptr %d, ptr %s, i32 %n) nounwind noinline "no-builtins" section ".text.__aeabi_memmove" {
entry:
  %di = ptrtoint ptr %d to i32
  %si = ptrtoint ptr %s to i32
  %ahead = sub i32 %di, %si
  %up = icmp uge i32 %ahead, %n
  br i1 %up, label %forward, label %bcheck
forward:
  tail call void @__aeabi_memcpy(ptr %d, ptr %s, i32 %n)
  ret void
bcheck:
  %j = phi i32 [ %n, %entry ], [ %j1, %byte ]
  %more = icmp ne i32 %j, 0
  br i1 %more, label %byte, label %done
byte:
  %j1 = sub i32 %j, 1
  %sb = getelementptr inbounds i8, ptr %s, i32 %j1
  %b = load i8, ptr %sb, align 1
  %db = getelementptr inbounds i8, ptr %d, i32 %j1
  store i8 %b, ptr %db, align 1
  br label %bcheck
done:
  ret void
}

; Bytes up to a word boundary, sixteen bytes a turn while there are that
; many, words, then the bytes left over.
define void @__aeabi_memset(ptr %d, i32 %n, i32 %c) nounwind noinline "no-builtins" section ".text.__aeabi_memset" {
entry:
  %byte = trunc i32 %c to i8
  %c8 = and i32 %c, 255
  %word = mul i32 %c8, 16843009
  br label %head
head:
  %i = phi i32 [ 0, %entry ], [ %i1, %head1 ]
  %p = getelementptr inbounds i8, ptr %d, i32 %i
  %pi = ptrtoint ptr %p to i32
  %low = and i32 %pi, 3
  %unaligned = icmp ne i32 %low, 0
  %some = icmp ult i32 %i, %n
  %go = and i1 %unaligned, %some
  br i1 %go, label %head1, label %q
head1:
  store i8 %byte, ptr %p, align 1
  %i1 = add i32 %i, 1
  br label %head
q:
  %k = phi i32 [ %i, %head ], [ %k16, %q1 ]
  %qleft = sub i32 %n, %k
  %qmore = icmp uge i32 %qleft, 16
  br i1 %qmore, label %q1, label %w
q1:
  %q0 = getelementptr inbounds i8, ptr %d, i32 %k
  store i32 %word, ptr %q0, align 4
  %q4 = getelementptr inbounds i8, ptr %q0, i32 4
  store i32 %word, ptr %q4, align 4
  %q8 = getelementptr inbounds i8, ptr %q0, i32 8
  store i32 %word, ptr %q8, align 4
  %q12 = getelementptr inbounds i8, ptr %q0, i32 12
  store i32 %word, ptr %q12, align 4
  %k16 = add i32 %k, 16
  br label %q
w:
  %m = phi i32 [ %k, %q ], [ %m4, %w1 ]
  %wleft = sub i32 %n, %m
  %wmore = icmp uge i32 %wleft, 4
  br i1 %wmore, label %w1, label %tail
w1:
  %wp = getelementptr inbounds i8, ptr %d, i32 %m
  store i32 %word, ptr %wp, align 4
  %m4 = add i32 %m, 4
  br label %w
tail:
  %t = phi i32 [ %m, %w ], [ %t1, %tail1 ]
  %tmore = icmp ult i32 %t, %n
  br i1 %tmore, label %tail1, label %done
tail1:
  %tp = getelementptr inbounds i8, ptr %d, i32 %t
  store i8 %byte, ptr %tp, align 1
  %t1 = add i32 %t, 1
  br label %tail
done:
  ret void
}

define void @__aeabi_memclr(ptr %d, i32 %n) nounwind noinline "no-builtins" section ".text.__aeabi_memclr" {
  tail call void @__aeabi_memset(ptr %d, i32 %n, i32 0)
  ret void
}
