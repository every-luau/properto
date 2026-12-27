--!strict
--- Runs luau-lsp over the project the same way the editor does.
---
---   embr run typecheck
---
--- luau-lsp needs three things the editor gives it for free: the Roblox API
--- definitions, a fresh sourcemap, and the project's aliases. This fetches the
--- first once, regenerates the second with `rojo sourcemap`, and points at .luaurc for the third.
---
--- Like every other script under lune/, this one is run straight by lune and is
--- never processed by larvae, so it is plain Luau: no `const`, no dialect.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local DEFINITIONS_DIR = ".luau-lsp"
local DEFINITIONS = DEFINITIONS_DIR .. "/globalTypes.d.luau"
local DEFINITIONS_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.PluginSecurity.d.luau"

-- src/framework stays out: it is checked at home.
local CANDIDATES = { "src/init.server.luau", "src/features", "lune" }

local function run(program: string, params: { string })
	local result = process.exec(program, params, { stdio = "forward" })

	if not result.ok then
		process.exit(result.code)
	end
end

local function fetchDefinitions()
	print(`fetching Roblox API definitions into {DEFINITIONS}`)

	local reached, response = pcall(net.request, DEFINITIONS_URL)

	if not reached then
		local message = table.concat(
			{
				`could not reach {DEFINITIONS_URL}: {response}`,
				"If that is a TLS error, an antivirus is intercepting HTTPS. Exclude",
				"raw.githubusercontent.com from its SSL scanning, or download the file",
				`to {DEFINITIONS} by hand.`,
			},
			"\n"
		)

		error(message, 0)
	end

	if not response.ok then
		error(`could not fetch definitions: {response.statusCode} {response.statusMessage}`, 0)
	end

	if not fs.isDir(DEFINITIONS_DIR) then
		fs.writeDir(DEFINITIONS_DIR)
	end

	fs.writeFile(DEFINITIONS, response.body)
end

--- True when `path` holds at least one .luau file, directly or nested.
local function hasLuau(path: string): boolean
	if fs.isFile(path) then
		return string.sub(path, -5) == ".luau"
	end

	if not fs.isDir(path) then
		return false
	end

	for _, entry in fs.readDir(path) do
		if hasLuau(`{path}/{entry}`) then
			return true
		end
	end

	return false
end

if not fs.isFile(DEFINITIONS) then
	fetchDefinitions()
end

-- The lune/ scripts require @lune/*, which .luaurc aliases to the type
-- definitions `lune setup` writes under ~/.lune. An editor has run that; a fresh
-- CI runner has not, so do it here (the defs are bundled in the binary, so this
-- is offline and idempotent).
run("lune", { "setup" })

run("rojo", { "sourcemap", "default.project.json", "-o", "sourcemap.json" })

local params = {
	"analyze",
	"--sourcemap=sourcemap.json",
	`--definitions={DEFINITIONS}`,
	"--base-luaurc=.luaurc",
	"--settings=.vscode/settings.json",
	-- Lest writes its own framework here for the editor; it is not our code.
	"--ignore=**/.lest/**",
	"--ignore=**/framework/**",
}

local targets = 0

for _, candidate in CANDIDATES do
	if hasLuau(candidate) then
		table.insert(params, candidate)
		targets += 1
	end
end

if targets == 0 then
	print("no source directories to check")
	return
end

run("luau-lsp", params)
print("no type errors")
