--!strict

const UserInputService = game:GetService("UserInputService")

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

const PADDING = 6
const SEARCH_HEIGHT = 32

--[ INTERNAL ]--

const function is_control_down(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
end

--[ PANEL ]--

function PropertoPanel.render(self: any)
	const search = fluid.source("")
	local search_box: TextBox? = nil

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

	const bind_keys = Elements.useKeys(function(key)
		if key == Enum.KeyCode.K and is_control_down() and search_box then
			search_box:CaptureFocus()
		end
	end)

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
		bind_keys,
		InstanceTabs({
			Instances = listed,
			Focused = focused,
			Changed = self.focused,
		}),
		create("Frame")({
			Name = "Search",
			Position = UDim2.fromOffset(0, InstanceTabs.height),
			Size = UDim2.new(1, 0, 0, SEARCH_HEIGHT),
			BackgroundTransparency = 1,
			Elements.Input({
				Position = UDim2.fromOffset(PADDING, PADDING),
				Size = UDim2.new(1, -PADDING * 2, 1, -PADDING),
				Icon = "magnifying-glass",
				Placeholder = "Search properties",
				Clearable = true,
				Value = search,
				Changed = search,
				Ref = function(box)
					search_box = box
				end,
				Trailing = Elements.Badge({
					LayoutOrder = 100,
					Text = "Ctrl K",
					Visible = function()
						return search() == ""
					end,
				}),
			}),
		}),
		create("Frame")({
			Name = "Grid",
			Position = UDim2.fromOffset(0, InstanceTabs.height + SEARCH_HEIGHT),
			Size = UDim2.new(1, 0, 1, -InstanceTabs.height - SEARCH_HEIGHT),
			BackgroundTransparency = 1,
			Elements.PropertyGrid({
				Properties = properties,
				Query = search,
				EmptyText = "Select an instance",
				Pinned = fluid.untrack(self.pins),
				PinnedChanged = self.pins,
				Split = self.split,
				SplitChanged = self.split,
				Elements.AttributeEditor({
					LayoutOrder = 1,
					Card = true,
					Visible = has_selection,
					Attributes = attributes.Items,
					Saved = attributes.Save,
					Removed = attributes.Remove,
					Split = self.split,
					SplitChanged = self.split,
				}),
				Elements.TagEditor({
					LayoutOrder = 2,
					Card = true,
					Visible = has_selection,
					Tags = tags.Items,
					Suggestions = tags.Suggestions,
					Added = tags.Add,
					Removed = tags.Remove,
				}),
			}),
		}),
	}
end

return PropertoPanel
