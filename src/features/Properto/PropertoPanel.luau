--!strict

const Elements = require("@elements") :: any
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")

const create = fluid.create :: any

--[=[
	@class PropertoPanel

	the properties, the tags and the attributes of what is selected. the pinned properties
	show at the top, and stay in their own section below
]=]
const PropertoPanel = {
	id = "every-properto",
	title = "Properto",
	tooltip = "Properties, tags and attributes, with the ones you pin at the top",
	size = Vector2.new(340, 520),
	side = Enum.InitialDockState.Right,

	selected = fluid.source({} :: { Instance }),
	pins = nil :: any,
	split = nil :: any,
	enums = nil :: any,
}

--[ INTERNAL ]--

const function describe(instances: { Instance }): string
	if #instances == 0 then
		return "Nothing selected"
	end

	const class_name = instances[1].ClassName
	if #instances == 1 then
		return class_name
	end

	for _, instance in instances do
		if instance.ClassName ~= class_name then
			return `{#instances} instances`
		end
	end

	return `{#instances} x {class_name}`
end

--[ PANEL ]--

function PropertoPanel.render(self: any)
	const selected = self.selected
	const search = fluid.source("")

	const properties = PluginFramework.useInstanceProperties(selected, { UndoName = "Change property" })
	const tags = PluginFramework.useInstanceTags(selected, { UndoName = "Change tags" })
	const attributes = PluginFramework.useInstanceAttributes(selected, {
		UndoName = "Change attribute",
		Enums = fluid.untrack(self.enums) :: any,
		EnumsChanged = self.enums,
	})

	const function has_selection(): boolean
		return #selected() > 0
	end

	return {
		Elements.Toolbar(
			{
				Elements.Input(
					{
						LayoutOrder = 1,
						Size = UDim2.fromOffset(0, 24),
						Icon = "magnifying-glass",
						Placeholder = "Search, modified, >10...",
						Clearable = true,
						Value = search,
						Changed = search,
						create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
					} :: any
				),
				Elements.Label({
					LayoutOrder = 2,
					Text = function()
						return describe(selected())
					end,
					TextColor = "Muted",
				}),
			} :: any
		),
		create("Frame")({
			Name = "Grid",
			Position = UDim2.fromOffset(0, 32),
			Size = UDim2.new(1, 0, 1, -32),
			BackgroundTransparency = 1,
			Elements.PropertyGrid(
				{
					Properties = properties,
					Query = search,
					EmptyText = "Select an instance",
					Pinned = fluid.untrack(self.pins),
					PinnedChanged = self.pins,
					Split = self.split,
					SplitChanged = self.split,
					Elements.TagEditor({
						LayoutOrder = 1,
						Visible = has_selection,
						Tags = tags.Items,
						Suggestions = tags.Suggestions,
						Added = tags.Add,
						Removed = tags.Remove,
					}),
					Elements.AttributeEditor({
						LayoutOrder = 2,
						Visible = has_selection,
						Attributes = attributes.Items,
						Saved = attributes.Save,
						Removed = attributes.Remove,
						Split = self.split,
						SplitChanged = self.split,
					}),
				} :: any
			),
		}),
	}
end

return PropertoPanel
