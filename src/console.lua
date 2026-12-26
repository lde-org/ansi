--- Whether an output is a terminal. The names are our own, as others may declare the same functions
--- with other types.
const ffi = require("ffi")

const console = {}

if jit.os == "Windows" then
	ffi.cdef [[
		int ansi_isatty(int descriptor) __asm__("_isatty");
		void *ansi_GetStdHandle(uint32_t which) __asm__("GetStdHandle");
		int ansi_GetConsoleMode(void *handle, uint32_t *mode) __asm__("GetConsoleMode");
		int ansi_SetConsoleMode(void *handle, uint32_t mode) __asm__("SetConsoleMode");
	]]
	const kernel32 = ffi.load("kernel32")
	const newMode = ffi.typeof("uint32_t[1]")
	const ENABLE_VIRTUAL_TERMINAL_PROCESSING = 4

	-- Without this the older console shows the codes of styles as text.
	for _, which in ipairs({ 0xFFFFFFF5, 0xFFFFFFF4 }) do -- STD_OUTPUT_HANDLE, STD_ERROR_HANDLE
		const handle, mode = kernel32.ansi_GetStdHandle(which), newMode()
		if kernel32.ansi_GetConsoleMode(handle, mode) ~= 0 then
			kernel32.ansi_SetConsoleMode(handle, bit.bor(mode[0], ENABLE_VIRTUAL_TERMINAL_PROCESSING))
		end
	end
else
	ffi.cdef [[int ansi_isatty(int descriptor) __asm__("isatty");]]
end

---@param descriptor 0|1|2
---@return boolean
function console.isTerminal(descriptor)
	return ffi.C.ansi_isatty(descriptor) ~= 0
end

return console
