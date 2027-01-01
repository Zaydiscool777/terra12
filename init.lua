local io = require("io")
-- note: this isn't 8086, it's its own thing
reg = { -- 2-byte words
	ax = 0; -- acc
	bx = 0; -- base
	cx = 0; -- count
	dx = 0; -- data
	ex = 0; -- extra
	sp = 0; -- stack
	si = 0; -- src
	di = 0; -- dest
	-- (end normal access)
	ip = 0; -- instr
	fl = {
		c = false; -- carry
		z = false; -- zero
		s = false; -- sign
		o = false; -- overflow
	}; -- flags
}

-- sp isn't last so si and di share 11_
-- i guess it makes it so
-- if ex is used as bp they share 10_
regn = {
	"ax", "bx", "cx", "dx",
	"ex", "sp", "si", "di",
}
fln = {"c", "z", "s", "o"}

-- we will assume ram is NOT an array
-- thus allowing it to use [0] as an index
-- basicaly making it 0-indexed
do
	local file = io.open(({...})[1], "rb")
	assert(file)
	ram = file:read("a"):byte()
	file:close()
end

--[[
]]

function unbyte(...)
	local ret = 0
	for _, v in ipairs({...}) do
		ret = ret * (1 << 8) + v
	end
	return ret
end

function drow(x) return x // (1 << 8), x % (1 << 8) end
function word(x, y) return x * (1 << 8) + y end

function nibb(x, y) return x * (1 << 4) + y end
function bbin(x) return x // (1 << 4), x % (1 << 4) end
-- function gbit(x, b) return (x >> b) % 2 == 1 end
function sign(x) return (x >> 16 - 1) % 2 == 1 end

function upsign(x)
	if x >= 1 << 16 - 1 then
		return x - (1 << 16)
	else
		return x
	end
end

function upabs(x)
	if x >= 1 << 16 - 1 then
		return (1 << 16) - x
	else
		return x
	end
end

function tdiv(a, b)
	if (a < 0) ~= (b < 0) then
		return -((math.abs(a) // math.abs(b)))
	else
		return a // b
	end
end

function aflags(x, c, o)
	reg.fl.c = c
	reg.fl.z = x == 0
	reg.fl.s = sign(x)
	reg.fl.o = o
	return x
end

function bflags(x) return aflags(x, reg.fl.c, reg.fl.o) end

function ones(x)
	local ret = 0
	while x ~= 0 do
		ret = ret + (x & 1)
		x = x >> 1
	end
	return ret
end

function halfreg(x)
	if x > 8 then
		return function()
			local a, _ = bbin(reg[regn[x - 7]])
			return a
		end, function(s)
			local _, a = bbin(reg[regn[x - 7]])
			reg[regn[x - 7]] = nibb(s, a)
		end
	else
		return function()
			local _, a = bbin(reg[regn[x + 1]])
			return a
		end, function(s)
			local a, _ = bbin(reg[regn[x + 1]])
			reg[regn[x + 1]] = nibb(a, s)
		end
	end
end

-- src then dest (yeah my bad)
function step()
	local b0, b1, b2, b3 = table.unpack(ram, reg.ip, reg.ip + 3)
	local ipc = false -- ip changed
	if not b0 then
		os.exit()
	elseif not (b1 and b2 and b3) then
		error("partial instructions")
	end
	if b0 == 0x00 then -- nop
	elseif b0 == 0x01 then -- mov reg->imm
		ram[nibb(b2, b3)],
		ram[nibb(b2, b3) + 1] =
			bbin(reg[regn[b1 + 1]])
	elseif b0 == 0x02 then -- mov hreg->imm
		local get, _ = halfreg(b1)
		ram[nibb(b2, b3)] = get()
	elseif b0 == 0x03 then -- mov imm->reg
		reg[regn[b3 + 1]] = nibb(
			ram[nibb(b1, b2)],
			ram[nibb(b1, b2) + 1]
		)
	elseif b0 == 0x04 then -- mov imm->hreg
		local _, set = halfreg(b3)
		set(ram[nibb(b1, b2)])
	elseif b0 == 0x05 then -- mov dat->reg
		reg[regn[b3 + 1]] = nibb(b1, b2)
	elseif b0 == 0x06 then -- mov hdat->hreg
		local _, set = halfreg(b2)
		set(b1)
	elseif b0 == 0x07 then -- psh reg (push)
		ram[reg.sp],
		ram[reg.sp + 1] =
			bbin(reg[regn[b1 + 1]])
		reg.sp = reg.sp + 2
	elseif b0 == 0x08 then -- psh hreg (push)
		local get, _ = halfreg(b1)
		ram[reg.sp] = get()
		reg.sp = reg.sp + 1
	elseif b0 == 0x09 then -- pop reg
		reg.sp = reg.sp - 2
		reg[regn[b1 + 1]] = nibb(
			ram[reg.sp],
			ram[reg.sp + 1]
		)
	elseif b0 == 0x0A then -- pop hreg
		local _, set = halfreg(b1)
		reg.sp = reg.sp - 1
		set(nibb(ram[reg.sp]))

	elseif b0 == 0x0B then -- mov reg->reg
		reg[regn[b2 + 1]] = reg[regn[b1 + 1]]
	elseif b0 == 0x0C then -- mov hreg->hreg
		local get, _ = halfreg(b1)
		local _, set = halfreg(b2)
		set(get())
	elseif b0 == 0x0D then -- mov reg->[reg]
		ram[reg[regn[b2 + 1]]],
		ram[reg[regn[b2 + 1]] + 1] =
			bbin(reg[regn[b1 + 1]])
	elseif b0 == 0x0E then -- mov hreg->[reg]
		local get, _ = halfreg(b1)
		ram[reg[regn[b2 + 1]]] = get()
	elseif b0 == 0x0F then -- mov [reg]->reg
		reg[regn[b2 + 1]] = nibb(
			ram[reg[regn[b1 + 1]]],
			ram[reg[regn[b1 + 1]] + 1]
		)
	elseif b0 == 0x10 then -- mov [reg]->hreg
		local _, set = halfreg(b2)
		set(ram[reg[regn[b1 + 1]]])

	elseif b0 == 0x11 then -- add reg, reg
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = (b + a) % (1 << 16)
		reg[regn[b2 + 1]] = aflags(
			res,
			sign(res),
			sign(upabs(a) + upabs(b))
		)
	elseif b0 == 0x12 then -- adc reg, reg
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = (b + a + (reg.fl.c and 1 or 0)) % (1 << 16)
		reg[regn[b2 + 1]] = aflags(
			res,
			sign(res),
			sign(upabs(a) + upabs(b))
		)
	elseif b0 == 0x13 then -- sub reg, reg
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = (b - a) % (1 << 16)
		reg[regn[b2 + 1]] = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)
	elseif b0 == 0x14 then -- sbb reg, reg
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = (b - (a + (reg.fl.c and 1 or 0))) % (1 << 16)
		reg[regn[b2 + 1]] = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)
	elseif b0 == 0x15 then -- mul reg, reg
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = a * b
		reg[regn[b1 + 1]], reg[regn[b2 + 1]] = bbin(res)
	elseif b0 == 0x16 then -- div reg
		local x = reg[regn[b1 + 1]]
		local d = reg.ax * (1 << 16) + reg.bx
		reg.bx, reg.ax = tdiv(d, x), d % x
	elseif b0 == 0x17 then -- dfv reg
		local x = reg[regn[b1 + 1]]
		local d = reg.ax * (1 << 16) + reg.bx
		reg.bx, reg.ax = d // x, d % x

	elseif b0 == 0x18 then -- and reg, reg
		reg[regn[b2 + 1]] = bflags(reg[regn[b1 + 1]] & reg[regn[b2 + 1]])
	elseif b0 == 0x19 then -- eor reg, reg (or)
		reg[regn[b2 + 1]] = bflags(reg[regn[b1 + 1]] | reg[regn[b2 + 1]])
	elseif b0 == 0x1A then -- xor reg, reg
		reg[regn[b2 + 1]] = bflags(reg[regn[b1 + 1]] ~ reg[regn[b2 + 1]])
	elseif b0 == 0x1B then -- nnd reg, reg (nand)
		reg[regn[b2 + 1]] = bflags(~(reg[regn[b1 + 1]] & reg[regn[b2 + 1]]))
	elseif b0 == 0x1C then -- nor reg, reg
		reg[regn[b2 + 1]] =
			bflags(~(reg[regn[b1 + 1]] | reg[regn[b2 + 1]]))
	elseif b0 == 0x1D then -- nxr reg, reg
		reg[regn[b2 + 1]] =
			bflags(~(reg[regn[b1 + 1]] ~ reg[regn[b2 + 1]]))
	elseif b0 == 0x1E then -- not reg
		reg[regn[b1 + 1]] =
			bflags(~reg[regn[b1 + 1]])
	elseif b0 == 0x1F then -- shl reg, dat
		reg[regn[b1 + 1]] =
			bflags((reg[regn[b1 + 1]] << b2) % (1 << 16))
	elseif b0 == 0x20 then -- shr reg, dat
		reg[regn[b1 + 1]] =
			bflags((reg[regn[b1 + 1]] >> b2) % (1 << 16))
	elseif b0 == 0x21 then -- sar reg, dat
		-- https://stackoverflow.com/a/62913088
		reg[regn[b1 + 1]] =
			bflags((reg[regn[b1 + 1]] // (1 << b2)) % (1 << 16))

	elseif b0 == 0x22 then -- cnd reg, reg (test)
		_ = bflags(reg[regn[b1 + 1]] & reg[regn[b2 + 1]])
	elseif b0 == 0x23 then -- csb reg, reg (cmp)
		local a, b = reg[regn[b1 + 1]], reg[regn[b2 + 1]]
		local res = (b - a) % (1 << 16)
		_ = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)

	elseif b0 == 0x24 then -- jmp dat
		ipc = true
		reg.ip = nibb(b1, b2)
	elseif b0 == 0x25 then -- jmp reg
		ipc = true
		reg.ip = reg[regn[b1 + 1]]
	elseif b0 == 0x26 then -- jy_ dat (j_)
		if reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = nibb(b2, b3)
		end
	elseif b0 == 0x27 then -- jy_ reg (j_)
		if reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = reg[regn[b2 + 1]]
		end
	elseif b0 == 0x28 then -- jn_ dat
		if not reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = nibb(b2, b3)
		end
	elseif b0 == 0x29 then -- jn_ reg
		if not reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = reg[regn[b2 + 1]]
		end
	elseif b0 == 0x2A then -- st_ bool (stcc/clcc)
		reg.fl[fln[b1 + 1]] = b2 == 0

	elseif b0 == 0x2B then -- cal dat (call)
		ipc = true
		ram[reg.sp],
		ram[reg.sp + 1] =
			bbin(reg.ip)
		reg.sp = reg.sp + 2
		reg.ip = word(b1, b2)
	elseif b0 == 0x2C then -- cal reg (call)
		ipc = true
		ram[reg.sp],
		ram[reg.sp + 1] =
			bbin(reg.ip)
		reg.sp = reg.sp + 2
		reg.ip = reg[regn[b1 + 1]]
	elseif b0 == 0x2D then -- ret
		ipc = true
		reg.sp = reg.sp - 2
		reg.ip = nibb(
			ram[reg.sp],
			ram[reg.sp + 1]
		)

	elseif b0 == 0x2E then -- int (syscall?)
		int(b1)

	else
		error("don't know instruction: " .. b0)
	end
	if not ipc then reg.ip = reg.ip + 4 end
end

function int(x)
	
end
