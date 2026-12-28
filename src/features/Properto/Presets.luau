--!strict

const HttpService = game:GetService("HttpService")

const Elements = require("@elements") :: any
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

--[=[
	@within Presets
	@prop defaults Source<{ Preset }>

	what every new instance of a class gets, one for each class. see [NewInstances]
]=]
Presets.defaults = Settings.value("new_instances", {} :: { Preset })

const WORDS = 6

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

const function make(name: string, class_name: string, set: Set): Preset
	return {
		id = HttpService:GenerateGUID(false),
		name = name,
		class = class_name,
		properties = encode_all(set.properties),
		attributes = encode_all(set.attributes),
		tags = set.tags,
	}
end

const function get_set(preset: Preset): Set
	return {
		properties = decode_all(preset.properties),
		attributes = decode_all(preset.attributes),
		tags = preset.tags,
	}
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

	for name, value in table.clone(set.attributes) do
		if valueCodec.encode(value) == nil then
			set.attributes[name] = nil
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
	table.insert(list, make(name, class_name, set))
	Presets.list(list)
end

--[=[
	@within Presets
	@function remove_default
	@param class_name string
]=]
function Presets.remove_default(class_name: string)
	const list = {}
	for _, preset in fluid.untrack(Presets.defaults) do
		if preset.class ~= class_name then
			table.insert(list, preset)
		end
	end

	Presets.defaults(list)
end

--[=[
	@within Presets
	@function set_default
	@param class_name string
	@param set Set

	takes the place of the one this class had
]=]
function Presets.set_default(class_name: string, set: Set)
	Presets.remove_default(class_name)

	const list: { Preset } = table.clone(fluid.untrack(Presets.defaults) :: any)
	table.insert(list, make(class_name, class_name, set))
	table.sort(list, function(first: Preset, second: Preset): boolean
		return first.class < second.class
	end)

	Presets.defaults(list)
end

--[=[
	@within Presets
	@function get_default
	@param class_name string
	@return Preset?
]=]
function Presets.get_default(class_name: string): Preset?
	for _, preset in fluid.untrack(Presets.defaults) do
		if preset.class == class_name then
			return preset
		end
	end

	return nil
end

--[=[
	@within Presets
	@function describe
	@param preset Preset
	@return string -- such as `Material Neon, Transparency 0.5`
]=]
function Presets.describe(preset: Preset): string
	const words: { string } = {}
	for _, values in { preset.properties, preset.attributes } do
		for name, value in decode_all(values) do
			table.insert(words, `{name} {Elements.describeValue(value)}`)
		end
	end

	table.sort(words)

	for _, tag in preset.tags do
		table.insert(words, `tag {tag}`)
	end

	if #words > WORDS then
		const others = #words - WORDS
		return `{table.concat(words, ", ", 1, WORDS)} and {others} more`
	end

	return if #words == 0 then "Nothing" else table.concat(words, ", ")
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
		refused = Traits.apply(instances, get_set(preset))
	end)

	return refused
end

--[=[
	@within Presets
	@function complete
	@param instances { Instance }

	gives each new instance what its class starts with, in the same undo as its creation
]=]
function Presets.complete(instances: { Instance })
	Undo.append("New instance", function()
		for _, instance in instances do
			const preset = Presets.get_default(instance.ClassName)
			if preset then
				Traits.apply({ instance }, get_set(preset))
			end
		end
	end)
end

return Presets
