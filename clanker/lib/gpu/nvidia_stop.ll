define internal void @clanker.stop$K(ptr %place, i1 %bad) #6 {
  br i1 %bad, label %try, label %end
try:
  %wide = ptrtoint ptr %place to i64
  %n = trunc i64 %wide to i32
  %was = cmpxchg ptr addrspace(1) @clanker$stopped, i32 0, i32 %n syncscope("device") monotonic monotonic
  %first = extractvalue { i32, i1 } %was, 1
  br i1 %first, label %say, label %end
say:
  %iX = call i32 @ItemX$K()
  store i32 %iX, ptr addrspace(1) getelementptr inbounds ([4 x i32], ptr addrspace(1) @clanker$stopped, i32 0, i32 1), align 4
  %iY = call i32 @ItemY$K()
  store i32 %iY, ptr addrspace(1) getelementptr inbounds ([4 x i32], ptr addrspace(1) @clanker$stopped, i32 0, i32 2), align 4
  %iZ = call i32 @ItemZ$K()
  store i32 %iZ, ptr addrspace(1) getelementptr inbounds ([4 x i32], ptr addrspace(1) @clanker$stopped, i32 0, i32 3), align 4
  br label %end
end:
  call void asm sideeffect "exit;", ""() #9
  unreachable
}
