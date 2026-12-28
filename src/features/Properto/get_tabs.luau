--!strict

const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")

--[=[
	@class get_tabs

	the tabs of the selected instances, for a `NavBar`: one for all of them, then one each, and
	with two of them one that compares them
]=]
const get_tabs = {
	ALL = "All",
	COMPARE = "Compare",
}

--[ CONSTANTS ]--

const MAX_TABS = 40

--[ INTERNAL ]--

const function make_tab(instance: Instance): any
	const name = fluid.source(instance.Name)

	fluid.cleanup(
		instance:GetPropertyChangedSignal("Name"):Connect(function()
			name(instance.Name)
		end)
	)

	return { Value = instance, Text = name, Icon = PluginFramework.getClassIcon(instance.ClassName) }
end

--[ TABS ]--

return setmetatable(get_tabs, {
	__call = function(_self, instances: () -> { Instance }): () -> { any }
		const all = {
			Value = get_tabs.ALL,
			Text = function()
				return `All ({#instances()})`
			end,
			Icon = "four-squares-diamond-grid",
		}

		const compare: any = { Value = get_tabs.COMPARE, Text = "Compare", Icon = "two-arrows-left-right" }

		return fluid.derive(function(): { any }
			const list = { all }
			const selected = instances()

			if #selected == 2 then
				table.insert(list, compare)
			end

			for index = 1, if #selected > 1 then math.min(#selected, MAX_TABS) else 0 do
				table.insert(list, make_tab(selected[index]))
			end

			return list
		end)
	end,
})
