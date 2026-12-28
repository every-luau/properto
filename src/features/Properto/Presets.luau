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
	click, or to every new instance of a class. they are saved with the settings of the plugin, so every place has them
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
	is_default: boolean?,
}

--[ LIST ]--

Presets.list = Settings.value("presets", {} :: { Preset })
Presets.starting = Settings.value("new_instances", {} :: { Preset })

const WORDS = 6

if #fluid.untrack(Presets.starting) > 0 then
	const list: { Preset } = table.clone(fluid.untrack(Presets.list) :: any)
	for _, preset in fluid.untrack(Presets.starting) do
		const moved = table.clone(preset)
		moved.is_default = true
		table.insert(list, moved)
	end

	Presets.list(list)
	Presets.starting({})
end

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

const function make(set: Set): any
	return {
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
	@function get
	@param id string
	@return Preset?
]=]
function Presets.get(id: string): Preset?
	for _, preset in Presets.list() do
		if preset.id == id then
			return preset
		end
	end

	return nil
end

--[=[
	@within Presets
	@function update
	@param id string
	@param changes { [string]: any }
]=]
function Presets.update(id: string, changes: { [string]: any })
	const list = {}
	for index, preset in fluid.untrack(Presets.list) do
		if preset.id ~= id then
			list[index] = preset
			continue
		end

		const changed: any = table.clone(preset)
		for key, value in changes do
			changed[key] = value
		end

		list[index] = changed
	end

	Presets.list(list)
end

--[=[
	@within Presets
	@function add
	@param instance Instance
	@return string -- the id of the preset, which has what is not the default in `instance`
]=]
function Presets.add(instance: Instance): string
	const preset: Preset = make(Presets.get_savable(instance))
	preset.id = HttpService:GenerateGUID(false)
	preset.name = instance.Name
	preset.class = instance.ClassName

	const list: { Preset } = table.clone(fluid.untrack(Presets.list) :: any)
	table.insert(list, preset)
	Presets.list(list)

	return preset.id
end

--[=[
	@within Presets
	@function copy_from
	@param id string
	@param instance Instance

	takes the values of `instance` instead of the ones it has
]=]
function Presets.copy_from(id: string, instance: Instance)
	Presets.update(id, make(Presets.get_savable(instance)))
end

--[=[
	@within Presets
	@function get_value
	@param id string
	@param kind "properties" | "attributes"
	@param name string
	@return any
]=]
function Presets.get_value(id: string, kind: "properties" | "attributes", name: string): any
	const preset: any = Presets.get(id)
	const saved = if preset then preset[kind][name] else nil
	return if saved ~= nil then valueCodec.decode(saved) else nil
end

--[=[
	@within Presets
	@function set_value
	@param id string
	@param kind "properties" | "attributes"
	@param name string
	@param value any -- `nil` takes it out of the preset
]=]
function Presets.set_value(id: string, kind: "properties" | "attributes", name: string, value: any)
	const preset: any = fluid.untrack(function()
		return Presets.get(id)
	end)

	if preset then
		const values = table.clone(preset[kind])
		values[name] = if value ~= nil then valueCodec.encode(value) else nil
		Presets.update(id, { [kind] = values })
	end
end

--[=[
	@within Presets
	@function set_default
	@param id string
	@param is_default boolean -- whether every new instance of its class gets it. a class has one at most
]=]
function Presets.set_default(id: string, is_default: boolean)
	fluid.untrack(function()
		const preset = Presets.get(id)
		for _, other in Presets.list() do
			if preset and other.class == preset.class and other.is_default then
				Presets.update(other.id, { is_default = false })
			end
		end

		Presets.update(id, { is_default = is_default })

		return nil
	end)
end

--[=[
	@within Presets
	@function get_default
	@param class_name string
	@return Preset?
]=]
function Presets.get_default(class_name: string): Preset?
	for _, preset in fluid.untrack(Presets.list) do
		if preset.is_default and preset.class == class_name then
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
