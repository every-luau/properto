--!strict

const Elements = require("@elements") :: any
const InstanceTabs = require("@features/Properto/InstanceTabs")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")

const create = fluid.create :: any

--[=[
	@class PropertoPanel

	the properties, the tags and the attributes of what is selected. with several instances,
	a tab picks the one to change, or all of them. the pinned properties
	show at the top, and stay in their own section below
]=]
const PropertoPanel = {
	id = "every-properto",
	title = "Properto",
	tooltip = "Properties, tags and attributes, with the ones you pin at the top",
	size = Vector2.new(340, 520),
	side = Enum.InitialDockState.Right,

	selected = fluid.source({} :: { Instance }),
	focused = fluid.source(nil :: Instance?),
	is_open = nil :: any,
	pins = nil :: any,
	split = nil :: any,
	enums = nil :: any,
}

--[ CONSTANTS ]--

const TOOLBAR_HEIGHT = 32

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
	const search = fluid.source("")

	const listed = fluid.derive(function(): { Instance }
		return if self.is_open() then self.selected() else {}
	end)

	const focused = fluid.derive(function(): Instance?
		const instance = self.focused()
		return if instance and table.find(listed(), instance)
			then instance
			else nil
	end)

	const selected = fluid.derive(function(): { Instance }
		const instance = focused()
		return if instance then { instance } else listed()
	end)

	const properties = PluginFramework.useInstanceProperties(selected, { UndoName = "Change property" })
	const tags = PluginFramework.useInstanceTags(selected, { UndoName = "Change tags" })
	const attributes = PluginFramework.useInstanceAttributes(selected, {
		UndoName = "Change attribute",
		Enums = fluid.untrack(self.enums) :: any,
		EnumsChanged = self.enums,
	})

	const function get_top(): number
		return TOOLBAR_HEIGHT + if #listed() > 1 then InstanceTabs.height else 0
	end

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
			Name = "Instances",
			Position = UDim2.fromOffset(0, TOOLBAR_HEIGHT),
			Size = UDim2.new(1, 0, 0, InstanceTabs.height),
			BackgroundTransparency = 1,
			Visible = function()
				return #listed() > 1
			end,
			InstanceTabs({
				Instances = listed,
				Focused = focused,
				Changed = self.focused,
			}),
		}),
		create("Frame")({
			Name = "Grid",
			Position = function()
				return UDim2.fromOffset(0, get_top())
			end,
			Size = function()
				return UDim2.new(1, 0, 1, -get_top())
			end,
			BackgroundTransparency = 1,
			Elements.PropertyGrid({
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
			}),
		}),
	}
end

return PropertoPanel
