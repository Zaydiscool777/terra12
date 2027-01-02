regn = {
	"ax", "bx", "cx", "dx",
	"ex", "sp", "si", "di",
}
hregn = {
	"a", "b", "c", "d",
	"e", "p", "s", "t",
}
fln = {"c", "z", "s", "o"}

--[[
1 = unused nibble = 1 nibble
2 = unused byte = 2 nibbles
3 = unused word = 4 nibbles
4 = nibble = 1 nibble
5 = byte = 2 nibbles
6 = word = 4 nibbles
7 = normal register index = 2 nibbles
8 = half register nibble = 1 nibble

r1 and r2 are #6 when used
>> 4 indicates #6 then #1
usage of word func is #4
if not filled to 12 nibbles,
will be padded with #1
]]

instn = {
	nop = {}, -- 0x00

	movri = {8, 1, 6},
	movhri = {8, 1, 6},
	movir = {6, 7},
	movhir = {6, 8, 1},
	movdr = {6, 7},
	movhdr = {5, 8, 1},
	psh = {8, 1},
	pshh = {8, 1}, -- 0x08
	pop = {8, 1},
	poph = {8, 1},

	movrr = {8, 8},
	movhrr = {8, 8},
	movrp = {8, 8},
	movhrp = {8, 8},
	movpr = {8, 8},
	movhpr = {8, 8}, -- 0x10

	add = {8, 8},
	adc = {8, 8},
	sub = {8, 8},
	sbb = {8, 8},
	mul = {8, 8},
	div = {8, 1},
	dfv = {8, 1},

	["and"] = {8, 8}, -- 0x18
	eor = {8, 8},
	xor = {8, 8},
	nnd = {8, 8},
	nor = {8, 8},
	nxr = {8, 8},
	["not"] = {8, 1},
	shl = {8, 1, 5},
	shr = {8, 1, 5}, -- 0x20
	sar = {8, 1, 5},

	cnd = {8, 8},
	csb = {8, 8},

	jmpd = {6},
	jmpr = {8, 1},
	jyd = {5, 6},
	jyr = {5, 7},
	jnd = {5, 6}, -- 0x28
	jnr = {5, 7},
	st = {5, 5},

	cald = {6},
	calr = {8, 1},
	ret = {},

	int = {5, 5, 5}, -- 0x2E
}

function case()

end
