
(src then dest ( _ to _ ) (yeah my bad))
```
nop

mov reg, imm
mov hreg, imm
mov imm, reg
mov imm, hreg
mov dat, reg
mov hdat, hreg
psh reg
psh hreg
pop reg
pop hreg

mov reg, reg
mov hreg, hreg

mov reg, [reg]
mov hreg, [reg]
mov [reg], reg
mov [reg], hreg

add reg, reg
adc reg, reg
sub reg, reg
sbb reg, reg
mul reg, reg (mods src too)
div reg (mods src too) (to zero)
dfv reg (mods src too) (to -inf)

and reg, reg
eor reg, reg
xor reg, reg
nnd reg, reg
nor reg, reg
nxr reg, reg
not reg
shl reg, dat
shr reg, dat
sar reg, dat

cnd reg, reg
csb reg, reg

jmp dat
jmp reg
= c z s o
jy_ dat
jy_ reg
jn_ dat 
jn_ reg
st_ bool

cal dat
cal reg
ret

int dat
```

`1+(2*5)+2+(2*2)+7+10+2+2+5+3+1`
= **47** maybe
