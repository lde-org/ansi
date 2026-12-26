const test = require("lde-test")
const ansi = require("ansi")

---@param env table<string, string>
---@param isTerminal boolean
local function wantsColor(env, isTerminal)
	return ansi.wantsColor(|name| -> env[name], isTerminal)
end

test.it("a terminal gets color, a pipe does not", function()
	test.equal(wantsColor({ TERM = "xterm" }, true), true)
	test.equal(wantsColor({ TERM = "xterm" }, false), false)
end)

test.skipIf(jit.os == "Windows")("a dumb terminal gets no color", function()
	test.equal(wantsColor({ TERM = "dumb" }, true), false)
	test.equal(wantsColor({}, true), false)
end)

test.it("the environment decides over the terminal", function()
	test.equal(wantsColor({ TERM = "xterm", NO_COLOR = "1" }, true), false)
	test.equal(wantsColor({ TERM = "xterm", NO_COLOR = "" }, true), true, "an empty NO_COLOR is none")
	test.equal(wantsColor({ GITHUB_ACTIONS = "true" }, false), true)
	test.equal(wantsColor({ GITHUB_ACTIONS = "true", NO_COLOR = "1" }, false), false)
	test.equal(wantsColor({ CLICOLOR_FORCE = "1", NO_COLOR = "1" }, false), true)
	test.equal(wantsColor({ CLICOLOR_FORCE = "0" }, false), false)
end)

---@param isColored boolean
---@param run fun()
local function with(isColored, run)
	const before = ansi.isColored
	ansi.isColored = isColored
	const ok, err = pcall(run)
	ansi.isColored = before
	if not ok then error(err, 0) end
end

test.it("format replaces styles, but not those in arguments", function()
	with(true, function()
		test.equal(ansi.format("{red}%s{reset} {x} {1}", "{bold}"), "\27[31m{bold}\27[0m {x} {1}\27[0m")
		test.equal(ansi.format("plain %d%%", 5), "plain 5%")
		test.equal(ansi.colorize("green", "ok"), "\27[32mok\27[0m")
	end)
	with(false, function()
		test.equal(ansi.format("{red}%s{reset}!", "no"), "no!")
		test.equal(ansi.colorize("green", "ok"), "ok")
	end)
end)

test.it("width counts columns, not bytes or styles", function()
	test.equal(ansi.width("abc"), 3)
	test.equal(ansi.width("\27[1;31mabc\27[0m"), 3)
	test.equal(ansi.width("é✓…"), 3)
	test.equal(ansi.width("日本"), 4)
	test.equal(ansi.width("🔧"), 2)
end)

test.it("cut keeps to the width and closes styles", function()
	test.equal(ansi.cut("abcdef", 6), "abcdef")
	test.equal(ansi.cut("abcdef", 4), "abc…")
	test.equal(ansi.cut("日本語", 4), "日…")
	test.equal(ansi.cut("\27[31mabcdef\27[0m", 4), "\27[31mabc…\27[0m")
	test.equal(ansi.cut("abc", 0), "")
end)

test.it("pad fills up to a width", function()
	test.equal(ansi.pad("é", 3), "é  ")
	test.equal(ansi.pad("long", 2), "long")
end)
