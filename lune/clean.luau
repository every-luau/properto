--!strict
--- Deletes dist/, which larvae never prunes.

local fs = require("@lune/fs")

if fs.isDir("dist") then
	fs.removeDir("dist")
end
