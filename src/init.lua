--- Colours and styles for text in a terminal, and how wide such text is. It prints nothing by itself
--- but for `printf` and `eprintf`.
const console = require("ansi.console")

const ansi = {}

---@alias ansi.Style
--- | "reset"
--- | "bold"
--- | "dim"
--- | "underline"
--- | "red"
--- | "green"
--- | "yellow"
--- | "orange"
--- | "blue"
--- | "brightBlue"
--- | "magenta"
--- | "cyan"
--- | "white"
--- | "gray"

---@type table<ansi.Style, string>
const CODES = {
	reset = "\27[0m",
	bold = "\27[1m",
	dim = "\27[2m",
	underline = "\27[4m",
	red = "\27[31m",
	green = "\27[32m",
	yellow = "\27[33m",
	blue = "\27[34m",
	-- The other one is hard to read on black in many terminals.
	brightBlue = "\27[94m",
	magenta = "\27[35m",
	cyan = "\27[36m",
	white = "\27[37m",
	gray = "\27[90m",
	orange = "\27[38;5;208m",
}

--- Whether text gets styles: decided by the environment, and by whether the output is a terminal.
---@param getEnv fun(name: string): string?
---@param isTerminal boolean
function ansi.wantsColor(getEnv, isTerminal)
	const force, no = getEnv("CLICOLOR_FORCE"), getEnv("NO_COLOR")
	if force and force ~= "0" then return true end
	if no and no ~= "" and no ~= "0" then return false end
	-- The pages which show these logs know styles, though there is no terminal.
	if getEnv("GITHUB_ACTIONS") == "true" or getEnv("GITLAB_CI") == "true" then return true end
	if not isTerminal then return false end
	const term = getEnv("TERM")
	return jit.os == "Windows" or term ~= nil and term ~= "dumb"
end

--- May be set. A program which prints what a child wrote to a pipe passes this on as CLICOLOR_FORCE.
ansi.isColored = ansi.wantsColor(os.getenv, console.isTerminal(1))

---@param style ansi.Style
---@param text string
---@return string
function ansi.colorize(style, text)
	if not ansi.isColored then return text end
	return (CODES[style] or error("no such style: " .. tostring(style), 2)) .. text .. CODES.reset
end

--- `string.format` with styles: `ansi.format("{red}%s{reset} is gone", name)`. What the arguments say
--- is never taken for a style.
---@param template string
---@param ... string | number | boolean | nil
---@return string
function ansi.format(template, ...)
	const styled, count = template:gsub("{(%a+)}", function(name)
		const code = CODES[name --[[@as ansi.Style]]]
		return code and (ansi.isColored and code or "") or nil
	end)
	const text = string.format(styled, ...)
	return ansi.isColored and count > 0 and text .. CODES.reset or text
end

---@param template string
---@param ... string | number | boolean | nil
function ansi.printf(template, ...)
	print(ansi.format(template, ...))
end

---@param template string
---@param ... string | number | boolean | nil
function ansi.eprintf(template, ...)
	io.stderr:write(ansi.format(template, ...), "\n")
end

const ESCAPE = "\27%[[%d;?]*%a"

--- The text without styles.
---@param text string
---@return string
function ansi.strip(text)
	return (text:gsub(ESCAPE, ""))
end

--- Columns which one character takes. This knows the common wide ones, not all of Unicode.
---@param character string
local function widthOf(character)
	const first = character:byte()
	if first < 0xE1 then return 1 end
	local code = first < 0xF0 and first - 0xE0 or first - 0xF0
	for index = 2, #character do code = code * 64 + character:byte(index) - 0x80 end
	-- Joins what is before and after it, and asks for a variant.
	if code == 0x200D or code >= 0xFE00 and code <= 0xFE0F then return 0 end
	const isWide = code >= 0x1100 and code <= 0x115F
		or code >= 0x2E80 and code <= 0xA4CF
		or code >= 0xAC00 and code <= 0xD7A3
		or code >= 0xF900 and code <= 0xFAFF
		or code >= 0xFE30 and code <= 0xFE6F
		or code >= 0xFF00 and code <= 0xFF60
		or code >= 0x1F300 and code <= 0x1FAFF
		or code >= 0x20000
	return isWide and 2 or 1
end

const CHARACTER = "[%z\1-\127\192-\255][\128-\191]*"

--- How many columns the text takes in a terminal.
---@param text string
---@return integer
function ansi.width(text)
	const plain = ansi.strip(text)
	if not plain:find("[\128-\255]") then return #plain end
	local width = 0
	for character in plain:gmatch(CHARACTER) do width = width + widthOf(character) end
	return width
end

--- The text, at most this wide. If something had to go, it ends in "…".
---@param text string
---@param columns integer
---@return string
function ansi.cut(text, columns)
	if ansi.width(text) <= columns then return text end
	if columns < 1 then return "" end
	const out = {} ---@type string[]
	local width, at = 0, 1 ---@type integer, integer
	local hasStyle = false
	while at <= #text do
		const from, to = text:find("^" .. ESCAPE, at)
		if from and to then
			out[#out + 1] = text:sub(from, to)
			hasStyle = true
			at = to + 1
		else
			const character = (text:match("^" .. CHARACTER, at) or text:sub(at, at)) --[[@as string]]
			const taken = widthOf(character)
			if width + taken > columns - 1 then break end
			out[#out + 1] = character
			width = width + taken
			at = at + #character
		end
	end
	return table.concat(out) .. "…" .. (hasStyle and CODES.reset or "")
end

--- The text with spaces after it, up to this width.
---@param text string
---@param columns integer
---@return string
function ansi.pad(text, columns)
	return text .. (" "):rep(columns - ansi.width(text))
end

return ansi
