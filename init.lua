local io = require("io")

reg = { -- 2-byte words
	ax = 0; -- acc
	bx = 0; -- base
	cx = 0; -- count
	dx = 0; -- data
	ex = 0; -- extra
	si = 0; -- src
	di = 0; -- dest
	sp = 0; -- stack
	-- (end normal access)
	ip = 1; -- instr
	fl = {
		c = false; -- carry
		p = false; -- parity
		z = false; -- zero
		s = false; -- sign
		o = false; -- overflow
	}; -- flags
}

regn = {
	"ax", "bx", "cx", "dx",
	"ex", "si", "di", "sp",
}

--[[(src then dest ( _ to _ ))
nop

+ l h
mov imm, reg
mov reg, imm
mov dat, reg
psh reg
pop reg

+ ll lh hl hh
mov reg, reg
+ l h ([] is 16)
mov reg, [reg]
mov [reg], reg

add reg, reg
sub reg, reg

mul reg, reg (mods src too)
div reg, reg (mods src too) (to zero)
dfv reg, reg (mods src too) (to -inf)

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

+ reg
jmp dat
+ c p z s o
jy_ dat
jy_ reg
jn_ dat 
jn_ reg

cal dat
ret dat

int dat
]]

do
	local file = io.open(({...})[1], "rb")
	assert(file)
	ram = file:read("a"):byte()
	file:close()
end

function unbyte(...)
	local ret = 0
	for _, v in ipairs({...}) do
		ret = ret * (1 << 8) + v
	end
	return ret
end

function nibb(x) return x // (1 << 4), x % (1 << 4) end
function bit(x, b) return (x >> b) % 2 == 1 end

-- returns get1, set1, get2, set2
--[[function nibb2(byte1, byte2, part1, part2)
	local get1, set1, get2, set2

	if part1 then
		get1, set1 = function()
			return (select(2, nibb(ram[byte1])))
		end, function(s)
			local a = nibb(ram[byte1])
			ram[byte1] = unbyte(a, s)
		end
	else
		get1, set1 = function()
			return (select(1, nibb(ram[byte1])))
		end, function(s)
			local _, a = nibb(ram[byte1])
			ram[byte1] = unbyte(s, a)
		end
	end

	if part2 then
		get2, set2 = function()
			return (select(2, nibb(ram[byte2])))
		end, function(s)
			local a = nibb(ram[byte2])
			ram[byte2] = unbyte(a, s)
		end
	else
		get2, set2 = function()
			return (select(1, nibb(ram[byte2])))
		end, function(s)
			local _, a = nibb(ram[byte2])
			ram[byte2] = unbyte(s, a)
		end
	end

	return get1, set1, get2, set2
end]]

function step()
	local b0, b1, b2, b3 = table.unpack(ram, reg.ip, reg.ip + 3)
	if not b0 then
		os.exit()
	elseif not (b1 and b2 and b3) then
		error("partial instructions")
	end
	if b0 == 0 then
		-- nop
	elseif b0 == 1 then
		
	end
end
