define internal i32 @Items$K() #8 {
  %x = call i32 @ItemsX$K()
  %y = call i32 @ItemsY$K()
  %z = call i32 @ItemsZ$K()
  %a = mul nuw nsw i32 %x, %y
  %r = mul nuw nsw i32 %a, %z
  ret i32 %r
}
define internal i32 @Item$K() #8 {
  %x = call i32 @ItemX$K()
  %y = call i32 @ItemY$K()
  %z = call i32 @ItemZ$K()
  %w = call i32 @ItemsX$K()
  %h = call i32 @ItemsY$K()
  %a = mul nuw nsw i32 %z, %h
  %b = add nuw nsw i32 %a, %y
  %c = mul nuw nsw i32 %b, %w
  %r = add nuw nsw i32 %c, %x
  ret i32 %r
}
define internal float @FromHalf$K(i32 %h) #8 {
  %s = trunc i32 %h to i16
  %x = bitcast i16 %s to half
  %r = fpext half %x to float
  ret float %r
}
define internal i32 @ToHalf$K(float %x) #8 {
  %h = fptrunc float %x to half
  %s = bitcast half %h to i16
  %r = zext i16 %s to i32
  ret i32 %r
}
define internal i32 @MulAddHalves$K(i32 %a, i32 %b, i32 %c) #8 {
  %a2 = bitcast i32 %a to <2 x half>
  %b2 = bitcast i32 %b to <2 x half>
  %c2 = bitcast i32 %c to <2 x half>
  %r2 = call <2 x half> @llvm.fma.v2f16(<2 x half> %a2, <2 x half> %b2, <2 x half> %c2)
  %r = bitcast <2 x half> %r2 to i32
  ret i32 %r
}
define internal i32 @MulAddFirst$K(i32 %a, i32 %b, i32 %c) #8 {
  %a2 = bitcast i32 %a to <2 x half>
  %b2 = bitcast i32 %b to <2 x half>
  %c2 = bitcast i32 %c to <2 x half>
  %one = shufflevector <2 x half> %b2, <2 x half> poison, <2 x i32> <i32 0, i32 0>
  %r2 = call <2 x half> @llvm.fma.v2f16(<2 x half> %a2, <2 x half> %one, <2 x half> %c2)
  %r = bitcast <2 x half> %r2 to i32
  ret i32 %r
}
define internal i32 @MulAddSecond$K(i32 %a, i32 %b, i32 %c) #8 {
  %a2 = bitcast i32 %a to <2 x half>
  %b2 = bitcast i32 %b to <2 x half>
  %c2 = bitcast i32 %c to <2 x half>
  %one = shufflevector <2 x half> %b2, <2 x half> poison, <2 x i32> <i32 1, i32 1>
  %r2 = call <2 x half> @llvm.fma.v2f16(<2 x half> %a2, <2 x half> %one, <2 x half> %c2)
  %r = bitcast <2 x half> %r2 to i32
  ret i32 %r
}
define internal float @MulAdd$K(float %a, float %b, float %c) #8 {
  %r = call float @llvm.fma.f32(float %a, float %b, float %c)
  ret float %r
}
define internal i32 @Dot4$K(i32 %a, i32 %b, i32 %sum) #8 {
  %r = call i32 @llvm.nvvm.idp4a.s.u(i32 %a, i32 %b, i32 %sum)
  ret i32 %r
}
define internal i32 @LocalX$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.tid.x(), !range !{i32 0, i32 $SIZEX}
  ret i32 %r
}
define internal i32 @GroupX$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.ctaid.x(), !range !0
  ret i32 %r
}
define internal i32 @ItemsX$K() #8 {
  %g = call i32 @llvm.nvvm.read.ptx.sreg.nctaid.x(), !range !1
  %r = mul nuw nsw i32 %g, $SIZEX
  ret i32 %r
}
define internal i32 @ItemX$K() #8 {
  %g = call i32 @GroupX$K()
  %l = call i32 @LocalX$K()
  %b = mul nuw nsw i32 %g, $SIZEX
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal i32 @LocalY$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.tid.y(), !range !{i32 0, i32 $SIZEY}
  ret i32 %r
}
define internal i32 @GroupY$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.ctaid.y(), !range !0
  ret i32 %r
}
define internal i32 @ItemsY$K() #8 {
  %g = call i32 @llvm.nvvm.read.ptx.sreg.nctaid.y(), !range !1
  %r = mul nuw nsw i32 %g, $SIZEY
  ret i32 %r
}
define internal i32 @ItemY$K() #8 {
  %g = call i32 @GroupY$K()
  %l = call i32 @LocalY$K()
  %b = mul nuw nsw i32 %g, $SIZEY
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal i32 @LocalZ$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.tid.z(), !range !{i32 0, i32 $SIZEZ}
  ret i32 %r
}
define internal i32 @GroupZ$K() #8 {
  %r = call i32 @llvm.nvvm.read.ptx.sreg.ctaid.z(), !range !0
  ret i32 %r
}
define internal i32 @ItemsZ$K() #8 {
  %g = call i32 @llvm.nvvm.read.ptx.sreg.nctaid.z(), !range !1
  %r = mul nuw nsw i32 %g, $SIZEZ
  ret i32 %r
}
define internal i32 @ItemZ$K() #8 {
  %g = call i32 @GroupZ$K()
  %l = call i32 @LocalZ$K()
  %b = mul nuw nsw i32 %g, $SIZEZ
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal void @Barrier$K() #8 {
  call void @llvm.nvvm.barrier0()
  ret void
}
define internal i1 @clanker.any$K(i1 %bad) #8 {
  ret i1 %bad
}
define internal i32 @AtomicAdd$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = add i32 %v, %n
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw add ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicMin$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = call i32 @llvm.umin.i32(i32 %v, i32 %n)
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw umin ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicMax$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = call i32 @llvm.umax.i32(i32 %v, i32 %n)
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw umax ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicOr$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = or i32 %v, %n
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw or ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicSwap$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = add i32 %n, 0
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw xchg ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicAddInt$K(ptr %p, i32 %n) #8 {
  %own = call i1 @llvm.nvvm.isspacep.local(ptr %p)
  br i1 %own, label %plain, label %shared
plain:
  %v = load i32, ptr %p, align 4
  %w = add i32 %v, %n
  store i32 %w, ptr %p, align 4
  ret i32 %v
shared:
  %r = atomicrmw add ptr %p, i32 %n syncscope("device") monotonic, align 4
  ret i32 %r
}
define internal float @Sqrt$K(float %x) #8 {
  %r = call contract float @llvm.sqrt.f32(float %x)
  ret float %r
}
define internal float @Floor$K(float %x) #8 {
  %r = call contract float @llvm.floor.f32(float %x)
  ret float %r
}
define internal float @InverseSqrt$K(float %x) #8 {
  %r = call contract float @llvm.nvvm.rsqrt.approx.f(float %x)
  ret float %r
}
define internal float @Sin$K(float %x) #8 {
  %k = fmul float %x, 0x3FC45F3060000000
  %n = call float @llvm.rint.f32(float %k)
  %m = fneg float %n
  %r1 = call float @llvm.fma.f32(float %m, float 0x401921FB60000000, float %x)
  %r2 = call float @llvm.fma.f32(float %m, float 0xBE8777A5C0000000, float %r1)
  %r3 = call float @llvm.fma.f32(float %m, float 0xBCFEE59DA0000000, float %r2)
  %r = call contract float @llvm.nvvm.sin.approx.f(float %r3)
  ret float %r
}
define internal float @Cos$K(float %x) #8 {
  %k = fmul float %x, 0x3FC45F3060000000
  %n = call float @llvm.rint.f32(float %k)
  %m = fneg float %n
  %r1 = call float @llvm.fma.f32(float %m, float 0x401921FB60000000, float %x)
  %r2 = call float @llvm.fma.f32(float %m, float 0xBE8777A5C0000000, float %r1)
  %r3 = call float @llvm.fma.f32(float %m, float 0xBCFEE59DA0000000, float %r2)
  %r = call contract float @llvm.nvvm.cos.approx.f(float %r3)
  ret float %r
}
define internal float @Exp$K(float %x) #8 {
  %t = fmul float %x, 0x3FF7154760000000
  %m = fneg float %t
  %a = call float @llvm.fma.f32(float %x, float 0x3FF7154760000000, float %m)
  %b = call float @llvm.fma.f32(float %x, float 0x3E54AE0C00000000, float %a)
  %c = fmul float %b, 0x3FE62E4300000000
  %p = call float @llvm.nvvm.ex2.approx.f(float %t)
  %q = call float @llvm.fma.f32(float %p, float %c, float %p)
  %s = call float @llvm.fabs.f32(float %x)
  %small = fcmp olt float %s, 1.04e+02
  %finite = fcmp olt float %p, 0x7FF0000000000000
  %in = and i1 %small, %finite
  %r = select i1 %in, float %q, float %p
  ret float %r
}
define internal float @Log$K(float %x) #8 {
  %t = call float @llvm.nvvm.lg2.approx.f(float %x)
  %r = fmul float %t, 0x3FE62E4300000000
  ret float %r
}
