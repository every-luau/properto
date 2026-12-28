--!strict

const Presets = require("@features/Properto/Presets")
const Sets = require("@features/Properto/Sets")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Defaults = PluginFramework.Defaults
const Settings = PluginFramework.Settings
const Traits = PluginFramework.Traits
const Undo = PluginFramework.Undo

--[=[
	@class DefaultValues

	the values that every new instance of a class starts with, chosen by the user. they are
	changed on a model: an instance of the class that is in no place. only what is not the
	value of Studio is saved, with the settings of the plugin
]=]
const DefaultValues = {
	saved = Settings.value("default_values", {} :: { [string]: Sets.Set }),
}

--[ LIST ]--

--[=[
	@within DefaultValues
	@function get
	@param class_name string
	@return Set? -- as it is saved
]=]
function DefaultValues.get(class_name: string): Sets.Set?
	return (DefaultValues.saved :: any)()[class_name]
end

--[=[
	@within DefaultValues
	@function set
	@param class_name string
	@param set Set? -- `nil`, or an empty one, gives the values of Studio back
]=]
function DefaultValues.set(class_name: string, set: Sets.Set?)
	const all: { [string]: Sets.Set } = table.clone(fluid.untrack(DefaultValues.saved) :: any)
	all[class_name] = if set and not Sets.is_empty(set) then set else nil :: any
	DefaultValues.saved(all)
end

--[=[
	@within DefaultValues
	@function get_classes
	@return { string } -- the ones that have values, sorted
]=]
function DefaultValues.get_classes(): { string }
	const names: { string } = {}
	for name in DefaultValues.saved() do
		table.insert(names, name)
	end

	table.sort(names)

	return names
end

--[ MODELS ]--

--[=[
	@within DefaultValues
	@function make_model
	@param class_name string
	@return Instance -- without a parent, with the values a new one gets
]=]
function DefaultValues.make_model(class_name: string): Instance
	const model = Defaults.create(class_name)
	const saved = fluid.untrack(function()
		return DefaultValues.get(class_name)
	end)

	if saved then
		Traits.apply({ model }, Sets.decode(saved))
	end

	return model
end

--[=[
	@within DefaultValues
	@function copy_into
	@param model Instance
	@param instance Instance -- of the same class

	gives the model the values of `instance`, and nothing else
]=]
function DefaultValues.copy_into(model: Instance, instance: Instance)
	const old = Traits.get_changed(model)
	for name in old.properties do
		const ok, why = pcall(Defaults.reset, model, name)
		if not ok then
			warn(why)
		end
	end

	for name in old.attributes do
		model:SetAttribute(name, nil)
	end

	for _, tag in old.tags do
		model:RemoveTag(tag)
	end

	Traits.apply({ model }, Sets.decode(Sets.read(instance)))
end

--[ GIVING ]--

--[=[
	@within DefaultValues
	@function complete
	@param instances { Instance }

	gives each new instance the values of its class, in the same undo as its creation. it
	is marked, so that its copies are not taken for new ones
]=]
function DefaultValues.complete(instances: { Instance })
	Undo.append("New instance", function()
		for _, instance in instances do
			const saved = fluid.untrack(function()
				return DefaultValues.get(instance.ClassName)
			end)

			if saved then
				Traits.apply({ instance }, Sets.decode(saved))
				instance:AddTag(Traits.MARK)
			end
		end
	end)
end

--[ OLDER VERSIONS ]--

for _, preset in fluid.untrack(Presets.list) :: { any } do
	if preset.is_default then
		DefaultValues.set(preset.class, {
			properties = preset.properties,
			attributes = preset.attributes,
			tags = preset.tags,
		})
		Presets.remove(preset.id)
	end
end

return DefaultValues
