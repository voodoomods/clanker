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
  %l0 = shl i32 %a, 24
  %x0 = ashr i32 %l0, 24
  %m0 = lshr i32 %b, 0
  %y0 = and i32 %m0, 255
  %p0 = mul nsw i32 %x0, %y0
  %s1 = add i32 %sum, %p0
  %l1 = shl i32 %a, 16
  %x1 = ashr i32 %l1, 24
  %m1 = lshr i32 %b, 8
  %y1 = and i32 %m1, 255
  %p1 = mul nsw i32 %x1, %y1
  %s2 = add i32 %s1, %p1
  %l2 = shl i32 %a, 8
  %x2 = ashr i32 %l2, 24
  %m2 = lshr i32 %b, 16
  %y2 = and i32 %m2, 255
  %p2 = mul nsw i32 %x2, %y2
  %s3 = add i32 %s2, %p2
  %l3 = shl i32 %a, 0
  %x3 = ashr i32 %l3, 24
  %m3 = lshr i32 %b, 24
  %y3 = and i32 %m3, 255
  %p3 = mul nsw i32 %x3, %y3
  %s4 = add i32 %s3, %p3
  ret i32 %s4
}
define internal i32 @LocalX$K() #8 {
  %r = call range(i32 0, $SIZEX) i32 @llvm.amdgcn.workitem.id.x()
  ret i32 %r
}
define internal i32 @GroupX$K() #8 {
  %r = call i32 @llvm.amdgcn.workgroup.id.x()
  ret i32 %r
}
define internal i32 @ItemsX$K() #8 {
  %p = call ptr addrspace(4) @llvm.amdgcn.dispatch.ptr()
  %a = getelementptr inbounds i8, ptr addrspace(4) %p, i64 12
  %r = load i32, ptr addrspace(4) %a, align 4, !invariant.load !0, !range !1
  ret i32 %r
}
define internal i32 @ItemX$K() #8 {
  %g = call i32 @llvm.amdgcn.workgroup.id.x()
  %l = call i32 @LocalX$K()
  %b = mul nuw nsw i32 %g, $SIZEX
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal i32 @LocalY$K() #8 {
  %r = call range(i32 0, $SIZEY) i32 @llvm.amdgcn.workitem.id.y()
  ret i32 %r
}
define internal i32 @GroupY$K() #8 {
  %r = call i32 @llvm.amdgcn.workgroup.id.y()
  ret i32 %r
}
define internal i32 @ItemsY$K() #8 {
  %p = call ptr addrspace(4) @llvm.amdgcn.dispatch.ptr()
  %a = getelementptr inbounds i8, ptr addrspace(4) %p, i64 16
  %r = load i32, ptr addrspace(4) %a, align 4, !invariant.load !0, !range !1
  ret i32 %r
}
define internal i32 @ItemY$K() #8 {
  %g = call i32 @llvm.amdgcn.workgroup.id.y()
  %l = call i32 @LocalY$K()
  %b = mul nuw nsw i32 %g, $SIZEY
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal i32 @LocalZ$K() #8 {
  %r = call range(i32 0, $SIZEZ) i32 @llvm.amdgcn.workitem.id.z()
  ret i32 %r
}
define internal i32 @GroupZ$K() #8 {
  %r = call i32 @llvm.amdgcn.workgroup.id.z()
  ret i32 %r
}
define internal i32 @ItemsZ$K() #8 {
  %p = call ptr addrspace(4) @llvm.amdgcn.dispatch.ptr()
  %a = getelementptr inbounds i8, ptr addrspace(4) %p, i64 20
  %r = load i32, ptr addrspace(4) %a, align 4, !invariant.load !0, !range !1
  ret i32 %r
}
define internal i32 @ItemZ$K() #8 {
  %g = call i32 @llvm.amdgcn.workgroup.id.z()
  %l = call i32 @LocalZ$K()
  %b = mul nuw nsw i32 %g, $SIZEZ
  %r = add nuw nsw i32 %b, %l
  ret i32 %r
}
define internal void @Barrier$K() #8 {
  fence syncscope("workgroup") release
  call void @llvm.amdgcn.s.barrier()
  fence syncscope("workgroup") acquire
  ret void
}
define internal i1 @clanker.any$K(i1 %bad) #8 {
  %m = call i32 @llvm.amdgcn.ballot.i32(i1 %bad)
  %r = icmp ne i32 %m, 0
  ret i1 %r
}
define internal i32 @AtomicAdd$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw add ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicMin$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw umin ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicMax$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw umax ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicOr$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw or ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicSwap$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw xchg ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal i32 @AtomicAddInt$K(ptr %p, i32 %n) #8 {
  %r = atomicrmw add ptr %p, i32 %n syncscope("agent-one-as") monotonic, align 4
  ret i32 %r
}
define internal float @Sqrt$K(float %x) #8 {
  %r = call contract float @llvm.sqrt.f32(float %x)
  ret float %r
}
define internal float @InverseSqrt$K(float %x) #8 {
  %r = call contract float @llvm.amdgcn.rsq.f32(float %x)
  ret float %r
}
define internal float @Sin$K(float %x) #8 {
  %k = fmul float %x, 0x3FC45F3060000000
  %n = call float @llvm.rint.f32(float %k)
  %m = fneg float %n
  %r1 = call float @llvm.fma.f32(float %m, float 0x401921FB60000000, float %x)
  %r2 = call float @llvm.fma.f32(float %m, float 0xBE8777A5C0000000, float %r1)
  %r3 = call float @llvm.fma.f32(float %m, float 0xBCFEE59DA0000000, float %r2)
  %r = call contract float @llvm.sin.f32(float %r3)
  ret float %r
}
define internal float @Cos$K(float %x) #8 {
  %k = fmul float %x, 0x3FC45F3060000000
  %n = call float @llvm.rint.f32(float %k)
  %m = fneg float %n
  %r1 = call float @llvm.fma.f32(float %m, float 0x401921FB60000000, float %x)
  %r2 = call float @llvm.fma.f32(float %m, float 0xBE8777A5C0000000, float %r1)
  %r3 = call float @llvm.fma.f32(float %m, float 0xBCFEE59DA0000000, float %r2)
  %r = call contract float @llvm.cos.f32(float %r3)
  ret float %r
}
define internal float @Exp$K(float %x) #8 {
  %r = call contract float @llvm.exp.f32(float %x)
  ret float %r
}
define internal float @Log$K(float %x) #8 {
  %r = call contract float @llvm.log.f32(float %x)
  ret float %r
}
define internal float @Floor$K(float %x) #8 {
  %r = call contract float @llvm.floor.f32(float %x)
  ret float %r
}
