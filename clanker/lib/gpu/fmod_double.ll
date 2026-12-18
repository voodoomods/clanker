define internal double @clanker.fmod.double$K(double %x, double %y) #8 {
  %ux = bitcast double %x to i64
  %uy = bitcast double %y to i64
  %sx = and i64 %ux, 9223372036854775808
  %ax = and i64 %ux, 9223372036854775807
  %ay = and i64 %uy, 9223372036854775807
  %yzero = icmp eq i64 %ay, 0
  %xbad = icmp uge i64 %ax, 9218868437227405312
  %ybad = icmp ugt i64 %ay, 9218868437227405312
  %b1 = or i1 %yzero, %xbad
  %bad = or i1 %b1, %ybad
  br i1 %bad, label %none, label %finite
none:
  %p = fmul double %x, %y
  %q = fdiv double %p, %p
  ret double %q
finite:
  %small = icmp ult i64 %ax, %ay
  br i1 %small, label %itself, label %work
itself:
  ret double %x
work:
  %ex0 = lshr i64 %ax, 52
  %ey0 = lshr i64 %ay, 52
  %mx0 = and i64 %ax, 4503599627370495
  %my0 = and i64 %ay, 4503599627370495
  %mx1 = or i64 %mx0, 4503599627370496
  %my1 = or i64 %my0, 4503599627370496
  %lzx = call i64 @llvm.ctlz.i64(i64 %ax, i1 false)
  %lzy = call i64 @llvm.ctlz.i64(i64 %ay, i1 false)
  %shx = sub i64 %lzx, 11
  %shy = sub i64 %lzy, 11
  %mxs = shl i64 %ax, %shx
  %mys = shl i64 %ay, %shy
  %exs = sub i64 1, %shx
  %eys = sub i64 1, %shy
  %xsub = icmp eq i64 %ex0, 0
  %ysub = icmp eq i64 %ey0, 0
  %mx = select i1 %xsub, i64 %mxs, i64 %mx1
  %my = select i1 %ysub, i64 %mys, i64 %my1
  %ex = select i1 %xsub, i64 %exs, i64 %ex0
  %ey = select i1 %ysub, i64 %eys, i64 %ey0
  br label %loop
loop:
  %e = phi i64 [ %ex, %work ], [ %e1, %step ]
  %v = phi i64 [ %mx, %work ], [ %v1, %step ]
  %more = icmp sgt i64 %e, %ey
  %d = sub i64 %v, %my
  %dzero = icmp eq i64 %d, 0
  br i1 %dzero, label %zero, label %go
go:
  %dneg = icmp slt i64 %d, 0
  %k = select i1 %dneg, i64 %v, i64 %d
  br i1 %more, label %step, label %last
step:
  %v1 = shl i64 %k, 1
  %e1 = sub i64 %e, 1
  br label %loop
last:
  %lz = call i64 @llvm.ctlz.i64(i64 %k, i1 false)
  %s = sub i64 %lz, 11
  %n = shl i64 %k, %s
  %en = sub i64 %e, %s
  %normal = icmp sgt i64 %en, 0
  br i1 %normal, label %whole, label %tiny
whole:
  %nm = and i64 %n, 4503599627370495
  %eb = shl i64 %en, 52
  %r1 = or i64 %nm, %eb
  br label %done
tiny:
  %back = sub i64 1, %en
  %r2 = lshr i64 %n, %back
  br label %done
done:
  %r = phi i64 [ %r1, %whole ], [ %r2, %tiny ]
  %rs = or i64 %r, %sx
  %out = bitcast i64 %rs to double
  ret double %out
zero:
  %z = bitcast i64 %sx to double
  ret double %z
}
