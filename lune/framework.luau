--!strict
--- Copies plugin-framework into src/framework, built, with its packages.
---
---   embr run framework
---
--- It is taken from the folder beside this one, or cloned from GitHub when there
--- is none, and built there.

local fs = require("@lune/fs")
local process = require("@lune/process")

local BESIDE = "../plugin-framework"
local CLONE = ".larvae/plugin-framework"
local REPOSITORY = "https://github.com/every-luau/plugin-framework.git"
local TARGET = "src/framework"

local function run(program: string, params: { string }, where: string?)
	local result = process.exec(program, params, { stdio = "forward", cwd = where })
	if not result.ok then
		error(`{program} {table.concat(params, " ")} failed`, 0)
	end
end

local function find(): string
	if fs.isDir(`{BESIDE}/src`) then
		return BESIDE
	end

	if not fs.isDir(CLONE) then
		run("git", { "clone", "--depth", "1", REPOSITORY, CLONE })
	end

	return CLONE
end

local framework = find()
if not fs.isDir(`{framework}/src/packages`) then
	run("embr", { "install" }, framework)
end

run("embr", { "build" }, framework)

if fs.isDir(TARGET) then
	fs.removeDir(TARGET)
end

fs.copy(`{framework}/dist`, TARGET)
print(`copied the framework from {framework}`)
