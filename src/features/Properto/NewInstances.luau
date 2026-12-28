--!strict

const ChangeHistoryService = game:GetService("ChangeHistoryService")
const RunService = game:GetService("RunService")

const DefaultValues = require("@features/Properto/DefaultValues")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Studio = PluginFramework.Studio
const Traits = PluginFramework.Traits

--[=[
	@class NewInstances

	gives an instance the values chosen for its class when somebody creates it, with Studio
	or with Explora. both select what they insert, and that is how it is told apart from what
	a script, Rojo or a teammate adds. an instance that already has something of its own,
	such as a copy, is left alone
]=]
const NewInstances = {}

--[ CONSTANTS ]--

const RECENT = 1
const HISTORY = 0.5

--[ INTERNAL ]--

const added: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local restored_at = 0

const function is_fresh(instance: Instance): boolean
	const added_at = added[instance]
	if not added_at or os.clock() - added_at > RECENT then
		return false
	end

	if instance:HasTag(Traits.MARK) or instance.Name ~= instance.ClassName or #instance:GetChildren() > 0 then
		return false
	end

	const changed = Traits.get_changed(instance)
	return next(changed.properties) == nil and next(changed.attributes) == nil and #changed.tags == 0
end

const function has_values(class_name: string): boolean
	return fluid.untrack(function()
		return DefaultValues.get(class_name) ~= nil
	end)
end

--[ WATCHING ]--

--[=[
	@within NewInstances
	@function check
	@param instances { Instance } -- what is selected now
]=]
function NewInstances.check(instances: { Instance })
	if next(added) == nil or os.clock() - restored_at < HISTORY then
		return
	end

	const fresh: { Instance } = {}
	for _, instance in instances do
		if has_values(instance.ClassName) and is_fresh(instance) then
			added[instance] = nil
			table.insert(fresh, instance)
		end
	end

	if #fresh > 0 then
		DefaultValues.complete(fresh)
	end
end

--[=[
	@within NewInstances
	@function start
]=]
function NewInstances.start()
	if not RunService:IsEdit() then
		return
	end

	const function restored()
		restored_at = os.clock()
	end

	Studio.void:add(ChangeHistoryService.OnUndo:Connect(restored))
	Studio.void:add(ChangeHistoryService.OnRedo:Connect(restored))
	Studio.void:add(
		game.DescendantAdded:Connect(function(instance)
			if has_values(instance.ClassName) then
				added[instance] = os.clock()
			end
		end)
	)
end

return NewInstances
