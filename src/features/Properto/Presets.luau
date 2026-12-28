--!strict

const HttpService = game:GetService("HttpService")

const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Settings = PluginFramework.Settings
const Traits = PluginFramework.Traits
const Undo = PluginFramework.Undo
const valueCodec = PluginFramework.valueCodec

--[=[
	@class Presets

	properties, attributes and tags saved under a name, to give them to other instances in one
	click. they are saved with the settings of the plugin, so every place has them
]=]
const Presets = {}

--[ TYPES ]--

--[=[
	@within Presets
	@interface Set
	.properties { [string]: any }
	.attributes { [string]: any }
	.tags { string }
]=]
export type Set = {
	properties: { [string]: any },
	attributes: { [string]: any },
	tags: { string },
}

export type Preset = {
	id: string,
	name: string,
	class: string,
	properties: { [string]: any },
	attributes: { [string]: any },
	tags: { string },
}

--[ LIST ]--

Presets.list = Settings.value("presets", {} :: { Preset })

const function encode_all(values: { [string]: any }): { [string]: any }
	const encoded = {}
	for name, value in values do
		encoded[name] = valueCodec.encode(value)
	end

	return encoded
end

const function decode_all(saved: { [string]: any }): { [string]: any }
	const values = {}
	for name, value in saved do
		values[name] = valueCodec.decode(value)
	end

	return values
end

--[=[
	@within Presets
	@function get_savable
	@param instance Instance
	@return Set -- what is not the default, without what cannot be saved
]=]
function Presets.get_savable(instance: Instance): Set
	const set: Set = Traits.get_changed(instance)
	for name, value in table.clone(set.properties) do
		if valueCodec.encode(value) == nil then
			set.properties[name] = nil
		end
	end

	return set
end

--[=[
	@within Presets
	@function add
	@param name string
	@param class_name string
	@param set Set
]=]
function Presets.add(name: string, class_name: string, set: Set)
	const list: { Preset } = table.clone(fluid.untrack(Presets.list) :: any)
	const preset: Preset = {
		id = HttpService:GenerateGUID(false),
		name = name,
		class = class_name,
		properties = encode_all(set.properties),
		attributes = encode_all(set.attributes),
		tags = set.tags,
	}

	table.insert(list, preset)
	Presets.list(list)
end

--[=[
	@within Presets
	@function rename
	@param id string
	@param name string
]=]
function Presets.rename(id: string, name: string)
	const list = {}
	for index, preset in fluid.untrack(Presets.list) do
		const copy = table.clone(preset)
		copy.name = if copy.id == id then name else copy.name
		list[index] = copy
	end

	Presets.list(list)
end

--[=[
	@within Presets
	@function remove
	@param id string
]=]
function Presets.remove(id: string)
	const list = {}
	for _, preset in fluid.untrack(Presets.list) do
		if preset.id ~= id then
			table.insert(list, preset)
		end
	end

	Presets.list(list)
end

--[=[
	@within Presets
	@function apply
	@param preset Preset
	@param instances { Instance }
	@return { string } -- the names of what Studio refused
]=]
function Presets.apply(preset: Preset, instances: { Instance }): { string }
	local refused: { string } = {}
	Undo.run(`Apply {preset.name}`, function()
		refused = Traits.apply(instances, {
			properties = decode_all(preset.properties),
			attributes = decode_all(preset.attributes),
			tags = preset.tags,
		})
	end)

	return refused
end

return Presets
