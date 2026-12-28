--!strict

const HttpService = game:GetService("HttpService")

const Sets = require("@features/Properto/Sets")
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
	const preset: any = Sets.read(instance)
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
	Presets.update(id, Sets.read(instance) :: any)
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
		refused = Traits.apply(instances, Sets.decode(preset))
	end)

	return refused
end

return Presets
