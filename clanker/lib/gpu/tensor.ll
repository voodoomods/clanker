define internal void @TensorMulAdd$K(ptr %sum, i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %b0, i32 %b1) #8 {
  %p0 = getelementptr inbounds float, ptr %sum, i64 0
  %s0 = load float, ptr %p0, align 4
  %p1 = getelementptr inbounds float, ptr %sum, i64 1
  %s1 = load float, ptr %p1, align 4
  %p2 = getelementptr inbounds float, ptr %sum, i64 2
  %s2 = load float, ptr %p2, align 4
  %p3 = getelementptr inbounds float, ptr %sum, i64 3
  %s3 = load float, ptr %p3, align 4
  %r = call {float, float, float, float} asm "mma.sync.aligned.m16n8k16.row.col.f32.f16.f16.f32 {$0, $1, $2, $3}, {$4, $5, $6, $7}, {$8, $9}, {$10, $11, $12, $13};", "=f,=f,=f,=f,r,r,r,r,r,r,f,f,f,f"(i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %b0, i32 %b1, float %s0, float %s1, float %s2, float %s3) #8
  %r0 = extractvalue {float, float, float, float} %r, 0
  store float %r0, ptr %p0, align 4
  %r1 = extractvalue {float, float, float, float} %r, 1
  store float %r1, ptr %p1, align 4
  %r2 = extractvalue {float, float, float, float} %r, 2
  store float %r2, ptr %p2, align 4
  %r3 = extractvalue {float, float, float, float} %r, 3
  store float %r3, ptr %p3, align 4
  ret void
}
define internal void @TensorMulAddHalves$K(ptr %sum, i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %b0, i32 %b1) #8 {
  %p0 = getelementptr inbounds i32, ptr %sum, i64 0
  %s0 = load i32, ptr %p0, align 4
  %p1 = getelementptr inbounds i32, ptr %sum, i64 1
  %s1 = load i32, ptr %p1, align 4
  %r = call {i32, i32} asm "mma.sync.aligned.m16n8k16.row.col.f16.f16.f16.f16 {$0, $1}, {$2, $3, $4, $5}, {$6, $7}, {$8, $9};", "=r,=r,r,r,r,r,r,r,r,r"(i32 %a0, i32 %a1, i32 %a2, i32 %a3, i32 %b0, i32 %b1, i32 %s0, i32 %s1) #8
  %r0 = extractvalue {i32, i32} %r, 0
  store i32 %r0, ptr %p0, align 4
  %r1 = extractvalue {i32, i32} %r, 1
  store i32 %r1, ptr %p1, align 4
  ret void
}
