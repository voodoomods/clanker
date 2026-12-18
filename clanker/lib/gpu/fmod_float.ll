define internal float @clanker.fmod.float$K(float %x, float %y) #8 {
  %ux = bitcast float %x to i32
  %uy = bitcast float %y to i32
  %sx = and i32 %ux, 2147483648
  %ax = and i32 %ux, 2147483647
  %ay = and i32 %uy, 2147483647
  %yzero = icmp eq i32 %ay, 0
  %xbad = icmp uge i32 %ax, 2139095040
  %ybad = icmp ugt i32 %ay, 2139095040
  %b1 = or i1 %yzero, %xbad
  %bad = or i1 %b1, %ybad
  br i1 %bad, label %none, label %finite
none:
  %p = fmul float %x, %y
  %q = fdiv float %p, %p
  ret float %q
finite:
  %small = icmp ult i32 %ax, %ay
  br i1 %small, label %itself, label %work
itself:
  ret float %x
work:
  %ex0 = lshr i32 %ax, 23
  %ey0 = lshr i32 %ay, 23
  %mx0 = and i32 %ax, 8388607
  %my0 = and i32 %ay, 8388607
  %mx1 = or i32 %mx0, 8388608
  %my1 = or i32 %my0, 8388608
  %lzx = call i32 @llvm.ctlz.i32(i32 %ax, i1 false)
  %lzy = call i32 @llvm.ctlz.i32(i32 %ay, i1 false)
  %shx = sub i32 %lzx, 8
  %shy = sub i32 %lzy, 8
  %mxs = shl i32 %ax, %shx
  %mys = shl i32 %ay, %shy
  %exs = sub i32 1, %shx
  %eys = sub i32 1, %shy
  %xsub = icmp eq i32 %ex0, 0
  %ysub = icmp eq i32 %ey0, 0
  %mx = select i1 %xsub, i32 %mxs, i32 %mx1
  %my = select i1 %ysub, i32 %mys, i32 %my1
  %ex = select i1 %xsub, i32 %exs, i32 %ex0
  %ey = select i1 %ysub, i32 %eys, i32 %ey0
  br label %loop
loop:
  %e = phi i32 [ %ex, %work ], [ %e1, %step ]
  %v = phi i32 [ %mx, %work ], [ %v1, %step ]
  %more = icmp sgt i32 %e, %ey
  %d = sub i32 %v, %my
  %dzero = icmp eq i32 %d, 0
  br i1 %dzero, label %zero, label %go
go:
  %dneg = icmp slt i32 %d, 0
  %k = select i1 %dneg, i32 %v, i32 %d
  br i1 %more, label %step, label %last
step:
  %v1 = shl i32 %k, 1
  %e1 = sub i32 %e, 1
  br label %loop
last:
  %lz = call i32 @llvm.ctlz.i32(i32 %k, i1 false)
  %s = sub i32 %lz, 8
  %n = shl i32 %k, %s
  %en = sub i32 %e, %s
  %normal = icmp sgt i32 %en, 0
  br i1 %normal, label %whole, label %tiny
whole:
  %nm = and i32 %n, 8388607
  %eb = shl i32 %en, 23
  %r1 = or i32 %nm, %eb
  br label %done
tiny:
  %back = sub i32 1, %en
  %r2 = lshr i32 %n, %back
  br label %done
done:
  %r = phi i32 [ %r1, %whole ], [ %r2, %tiny ]
  %rs = or i32 %r, %sx
  %out = bitcast i32 %rs to float
  ret float %out
zero:
  %z = bitcast i32 %sx to float
  ret float %z
}
