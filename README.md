# ansi

Colours and styles for text in a terminal, for [lde](https://lde.sh).

```lua
local ansi = require("ansi")

ansi.printf("{green}%s{reset} is {bold}done{reset}", name) -- to stdout
ansi.eprintf("{red}failed")                                 -- to stderr
local text = ansi.format("{dim}%d files", count)
local word = ansi.colorize("cyan", "word")
```

Styles are `bold`, `dim`, `underline`, `red`, `green`, `yellow`, `orange`, `blue`, `brightBlue`, `magenta`, `cyan`,
`white`, `gray` and `reset`. Only the template is searched for them, so the arguments may hold anything.

| Function | |
|---|---|
| `ansi.strip(text)` | The text without styles |
| `ansi.width(text)` | Its width in columns: `日本` is 4 |
| `ansi.cut(text, columns)` | At most that wide, with `…` where it was cut |
| `ansi.pad(text, columns)` | With spaces up to that width |

`ansi.isColored` says whether styles are used, and may be set. It follows `NO_COLOR`, `CLICOLOR_FORCE`,
`TERM`, the CI of GitHub and GitLab, and whether stdout is a terminal.

For progress bars, prompts and keys there is `tui`.
