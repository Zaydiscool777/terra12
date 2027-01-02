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

-- io.input():setvbuf("no")
-- io.output():setvbuf("no")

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
ram = {}
do
	local i = 0
	for c in io.lines(({...})[1], 1) do
		ram[i] = c:byte()
		i = i + 1
	end
end

trap = ({...})[2]

function drow(x) return x // (1 << 8), x % (1 << 8) end
function word(x, y) return x * (1 << 8) + y end
function dword(x) return x // (1 << 16), x % (1 << 16) end

function nibb(x, y) return x * (1 << 4) + y end
function bbin(x) return x // (1 << 4), x % (1 << 4) end
function regidx(x) return regn[(x >> 4) + 1] end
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

function halfreg(x)
	if x >= 8 then
		return function()
			local a, _ = drow(reg[regn[x - 7]])
			return a
		end, function(s)
			local _, a = drow(reg[regn[x - 7]])
			reg[regn[x - 7]] = word(s, a)
		end
	else
		return function()
			local _, a = drow(reg[regn[x + 1]])
			return a
		end, function(s)
			local a, _ = drow(reg[regn[x + 1]])
			reg[regn[x + 1]] = word(a, s)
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

	if trap then
		print(b0, b1, b2, b3)
		debug.debug()
	end

	-- Register IDs are packed first/high nibble, second/low nibble.
	local r1, r2 = bbin(b1)
	if b0 == 0x00 then -- nop
	elseif b0 == 0x01 then -- mov reg->imm
		ram[word(b2, b3)],
		ram[word(b2, b3) + 1] =
			drow(reg[regn[r1 + 1]])
	elseif b0 == 0x02 then -- mov hreg->imm
		local get, _ = halfreg(r1)
		ram[word(b2, b3)] = get()
	elseif b0 == 0x03 then -- mov imm->reg
		reg[regidx(b3)] = word(
			ram[word(b1, b2)],
			ram[word(b1, b2) + 1]
		)
	elseif b0 == 0x04 then -- mov imm->hreg
		local _, set = halfreg(b3 >> 4)
		set(ram[word(b1, b2)])
	elseif b0 == 0x05 then -- mov dat->reg
		reg[regidx(b3)] = word(b1, b2)
	elseif b0 == 0x06 then -- mov hdat->hreg
		local _, set = halfreg(b2 >> 4)
		set(b1)
	elseif b0 == 0x07 then -- psh reg (push)
		ram[reg.sp],
		ram[reg.sp + 1] =
			drow(reg[regn[r1 + 1]])
		reg.sp = reg.sp + 2
	elseif b0 == 0x08 then -- psh hreg (push)
		local get, _ = halfreg(r1)
		ram[reg.sp] = get()
		reg.sp = reg.sp + 1
	elseif b0 == 0x09 then -- pop reg
		reg.sp = reg.sp - 2
		reg[regn[r1 + 1]] = word(
			ram[reg.sp],
			ram[reg.sp + 1]
		)
	elseif b0 == 0x0A then -- pop hreg
		local _, set = halfreg(r1)
		reg.sp = reg.sp - 1
		set(ram[reg.sp])

	elseif b0 == 0x0B then -- mov reg->reg
		reg[regn[r2 + 1]] = reg[regn[r1 + 1]]
	elseif b0 == 0x0C then -- mov hreg->hreg
		local get, _ = halfreg(r1)
		local _, set = halfreg(r2)
		set(get())
	elseif b0 == 0x0D then -- mov reg->[reg]
		ram[reg[regn[r2 + 1]]],
		ram[reg[regn[r2 + 1]] + 1] =
			drow(reg[regn[r1 + 1]])
	elseif b0 == 0x0E then -- mov hreg->[reg]
		local get, _ = halfreg(r1)
		ram[reg[regn[r2 + 1]]] = get()
	elseif b0 == 0x0F then -- mov [reg]->reg
		reg[regn[r2 + 1]] = word(
			ram[reg[regn[r1 + 1]]],
			ram[reg[regn[r1 + 1]] + 1]
		)
	elseif b0 == 0x10 then -- mov [reg]->hreg
		local _, set = halfreg(r2)
		set(ram[reg[regn[r1 + 1]]])

	elseif b0 == 0x11 then -- add reg, reg
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = (b + a) % (1 << 16)
		reg[regn[r2 + 1]] = aflags(
			res,
			sign(res),
			sign(upabs(a) + upabs(b))
		)
	elseif b0 == 0x12 then -- adc reg, reg
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = (b + a + (reg.fl.c and 1 or 0)) % (1 << 16)
		reg[regn[r2 + 1]] = aflags(
			res,
			sign(res),
			sign(upabs(a) + upabs(b))
		)
	elseif b0 == 0x13 then -- sub reg, reg
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = (b - a) % (1 << 16)
		reg[regn[r2 + 1]] = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)
	elseif b0 == 0x14 then -- sbb reg, reg
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = (b - (a + (reg.fl.c and 1 or 0))) % (1 << 16)
		reg[regn[r2 + 1]] = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)
	elseif b0 == 0x15 then -- mul reg, reg
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = a * b
		reg[regn[r1 + 1]], reg[regn[r2 + 1]] =
			res // (1 << 16), res % (1 << 16)
	elseif b0 == 0x16 then -- div reg
		local x = reg[regn[r1 + 1]]
		local d = reg.ax * (1 << 16) + reg.bx
		reg.bx, reg.ax = tdiv(d, x), d % x
	elseif b0 == 0x17 then -- dfv reg
		local x = reg[regn[r1 + 1]]
		local d = reg.ax * (1 << 16) + reg.bx
		reg.bx, reg.ax = d // x, d % x

	elseif b0 == 0x18 then -- and reg, reg
		reg[regn[r2 + 1]] = bflags(reg[regn[r1 + 1]] & reg[regn[r2 + 1]])
	elseif b0 == 0x19 then -- eor reg, reg (or)
		reg[regn[r2 + 1]] = bflags(reg[regn[r1 + 1]] | reg[regn[r2 + 1]])
	elseif b0 == 0x1A then -- xor reg, reg
		reg[regn[r2 + 1]] = bflags(reg[regn[r1 + 1]] ~ reg[regn[r2 + 1]])
	elseif b0 == 0x1B then -- nnd reg, reg (nand)
		reg[regn[r2 + 1]] = bflags(~(reg[regn[r1 + 1]] & reg[regn[r2 + 1]]))
	elseif b0 == 0x1C then -- nor reg, reg
		reg[regn[r2 + 1]] =
			bflags(~(reg[regn[r1 + 1]] | reg[regn[r2 + 1]]))
	elseif b0 == 0x1D then -- nxr reg, reg
		reg[regn[r2 + 1]] =
			bflags(~(reg[regn[r1 + 1]] ~ reg[regn[r2 + 1]]))
	elseif b0 == 0x1E then -- not reg
		reg[regn[r1 + 1]] =
			bflags(~reg[regn[r1 + 1]])
	elseif b0 == 0x1F then -- shl reg, dat
		reg[regn[r1 + 1]] =
			bflags((reg[regn[r1 + 1]] << b2) % (1 << 16))
	elseif b0 == 0x20 then -- shr reg, dat
		reg[regn[r1 + 1]] =
			bflags((reg[regn[r1 + 1]] >> b2) % (1 << 16))
	elseif b0 == 0x21 then -- sar reg, dat
		-- https://stackoverflow.com/a/62913088
		reg[regn[r1 + 1]] =
			bflags((reg[regn[r1 + 1]] // (1 << b2)) % (1 << 16))

	elseif b0 == 0x22 then -- cnd reg, reg (test)
		_ = bflags(reg[regn[r1 + 1]] & reg[regn[r2 + 1]])
	elseif b0 == 0x23 then -- csb reg, reg (cmp)
		local a, b = reg[regn[r1 + 1]], reg[regn[r2 + 1]]
		local res = (b - a) % (1 << 16)
		_ = aflags(
			res,
			sign(res),
			sign(a) ~= sign(b)
				and sign(a) ~= sign(res)
		)

	elseif b0 == 0x24 then -- jmp dat
		ipc = true
		reg.ip = word(b1, b2)
	elseif b0 == 0x25 then -- jmp reg
		ipc = true
		reg.ip = reg[regn[r1 + 1]]
	elseif b0 == 0x26 then -- jy_ dat (j_)
		if reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = word(b2, b3)
		end
	elseif b0 == 0x27 then -- jy_ reg (j_)
		if reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = reg[regidx(b2)]
		end
	elseif b0 == 0x28 then -- jn_ dat
		if not reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = word(b2, b3)
		end
	elseif b0 == 0x29 then -- jn_ reg
		if not reg.fl[fln[b1 + 1]] then
			ipc = true
			reg.ip = reg[regidx(b2)]
		end
	elseif b0 == 0x2A then -- st_ bool (stcc/clcc)
		reg.fl[fln[b1 + 1]] = b2 == 0

	elseif b0 == 0x2B then -- cal dat (call)
		ipc = true
		ram[reg.sp],
		ram[reg.sp + 1] =
			drow(reg.ip)
		reg.sp = reg.sp + 2
		reg.ip = word(b1, b2)
	elseif b0 == 0x2C then -- cal reg (call)
		ipc = true
		ram[reg.sp],
		ram[reg.sp + 1] =
			drow(reg.ip)
		reg.sp = reg.sp + 2
		reg.ip = reg[regn[r1 + 1]]
	elseif b0 == 0x2D then -- ret
		ipc = true
		reg.sp = reg.sp - 2
		reg.ip = word(
			ram[reg.sp],
			ram[reg.sp + 1]
		)

	elseif b0 == 0x2E then -- int (syscall?)
		int(b1, b2, b3)

	else
		error("don't know instruction: " .. b0)
	end
	if not ipc then reg.ip = reg.ip + 4 end
end

function int(b1, b2, b3)
	if trap then
		print(b1, b2, b3)
		debug.debug()
	end

	if b1 == 0 then
		os.exit(b2)
	elseif b1 == 1 then
		local try = io.read(1):bytes()[1]
		if try then reg.ax = try else reg.fl.z = true end
	elseif b1 == 2 then
		io.write(string.char(reg.ax))
	else
		error("don't know interrupt: " .. b1)
	end
end

repeat
	step()
until false
