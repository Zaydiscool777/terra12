global reg = {
	rax = 0;
	rbx = 0;
	rcx = 0;
	rdx = 0;
	rsi = 0;
	rdi = 0;
	rsp = 0;
	rbp = 0;
	rip = 1;
}

do
	local file = assert((io.open(({...})[1], "rb")))
	global inp = file:read("a")
	file:close()
end

function unbytes(...)
	local ret = 0
	for _, v in ipairs({...}) do
		ret = ret * 8 + v
	end
	return ret
end

function step()
	local b0, b1, b2, b3 = table.unpack(inp, reg.rip, reg.rip + 1)
	if not b0 then
		os.exit()
	elseif not (b1 and b2 and b3) then
		error("partial instructions")
	end
end
