--!strict

const Selection = game:GetService("Selection")

const Elements = require("@elements") :: any
const get_tabs = require("@features/Properto/get_tabs")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Traits = PluginFramework.Traits
const Undo = PluginFramework.Undo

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
	notes = nil :: any,
}

--[ CONSTANTS ]--

const TOOLBAR_HEIGHT = 32
const TABS_HEIGHT = 38
const COPY_ICON = "two-stacked-squares"
const PASTE_ICON = { Image = "rbxasset://studio_svg_textures/Shared/Clipboard/Dark/Standard/Paste.png", Tinted = true }
const MIXED_ICON = "four-squares-diamond-grid"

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

const function get_class_icon(instances: { Instance }): any
	const first = instances[1]
	for _, instance in instances do
		if instance.ClassName ~= first.ClassName then
			return MIXED_ICON
		end
	end

	return if first
		then PluginFramework.getClassIcon(first.ClassName)
		else nil
end

const function paste(instances: { Instance })
	Undo.run(`Paste {Traits.describe()}`, function()
		const refused = Traits.paste(instances)
		if #refused > 0 then
			warn(`Studio refused {table.concat(refused, ", ")}`)
		end
	end)
end

const function get_paste_option(instances: { Instance }): any
	const copied = Traits.describe()
	return {
		Text = if copied then `Paste {copied}` else "Paste",
		Icon = PASTE_ICON,
		Group = "Traits",
		Disabled = copied == nil,
		Activated = function()
			paste(instances)
		end,
	}
end

const function get_class_menu(instances: { Instance }, open_classes: () -> ()): { any }
	const first = instances[1]
	if not first then
		return {}
	end

	const function get_copy(text: string, icon: string, kinds: { any }?): any
		return {
			Text = text,
			Icon = icon,
			Group = "Copy",
			Value = function()
				Traits.copy(first, kinds)
			end,
		}
	end

	const pasted = get_paste_option(instances)
	pasted.Value = pasted.Activated

	return {
		{
			Text = "Change class...",
			Icon = "two-arrows-left-right",
			Group = "Class",
			Disabled = not Traits.can_convert(first),
			Value = open_classes,
		},
		get_copy("Copy properties", "three-sliders-horizontal", { "properties" }),
		get_copy("Copy attributes", "list-bulleted", { "attributes" }),
		get_copy("Copy tags", "tag", { "tags" }),
		get_copy("Copy everything", COPY_ICON),
		pasted,
	}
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
		Enums = self.enums,
		EnumsChanged = self.enums,
		Notes = self.notes,
	})

	const toasts = Elements.useToasts()
	const menu_open = fluid.source(false)
	const classes_open = fluid.source(false)
	const classes = fluid.source({} :: { any })
	local class_button: GuiObject? = nil

	const function open_classes()
		const first = selected()[1]
		if first then
			classes(PluginFramework.getClassOptions(Traits.get_similar(first.ClassName), "Similar"))
			classes_open(true)
		end
	end

	const function convert(class_name: string)
		const instances = fluid.untrack(selected)
		Undo.run(`Change class to {class_name}`, function()
			const converted, problems = Traits.convert(instances, class_name)
			Selection:Set(converted)

			if #problems > 0 then
				toasts.Show({ Kind = "Warning", Text = table.concat(problems, "\n") })
			end
		end)
	end

	const function get_top(): number
		return TOOLBAR_HEIGHT + if #listed() > 1 then TABS_HEIGHT else 0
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
				create("Frame")({
					Name = "Class",
					LayoutOrder = 2,
					Size = UDim2.fromOffset(24, 24),
					BackgroundTransparency = 1,
					Visible = has_selection,
					fluid.action(function(instance)
						class_button = instance :: GuiObject
					end),
					Elements.IconButton({
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Icon = function()
							return get_class_icon(selected())
						end,
						Tooltip = function()
							return if menu_open() or classes_open()
								then ""
								else describe(selected())
						end,
						Activated = function()
							menu_open(true)
						end,
					}),
				}),
			} :: any
		),
		Elements.NavBar({
			Position = UDim2.fromOffset(0, TOOLBAR_HEIGHT),
			Visible = function()
				return #listed() > 1
			end,
			Tabs = get_tabs(listed),
			Value = function()
				return focused() or get_tabs.ALL
			end,
			Changed = function(value)
				self.focused(if value == get_tabs.ALL then nil else value)
			end,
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
				MenuOptions = function(info)
					const instances = fluid.untrack(selected)
					return {
						{
							Text = "Copy property",
							Icon = "three-sliders-horizontal",
							Group = "Traits",
							Activated = function()
								if instances[1] then
									Traits.copy_property(instances[1], info.Name)
								end
							end,
						},
						get_paste_option(instances),
					}
				end,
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
					MenuOptions = function(attribute)
						const instances = fluid.untrack(selected)
						return {
							{
								Text = "Copy attribute",
								Icon = "list-bulleted",
								Group = "Traits",
								Activated = function()
									if instances[1] then
										Traits.copy_attribute(instances[1], attribute.Name)
									end
								end,
							},
							get_paste_option(instances),
						}
					end,
					Split = self.split,
					SplitChanged = self.split,
				}),
			}),
		}),
		Elements.ContextMenu({
			Open = menu_open,
			Point = function()
				return if class_button
					then class_button.AbsolutePosition + class_button.AbsoluteSize
					else Vector2.zero
			end,
			Options = function()
				return get_class_menu(selected(), open_classes)
			end,
			Activated = function(run: () -> ())
				run()
			end,
			Dismissed = function()
				menu_open(false)
			end,
		}),
		Elements.Command({
			Open = classes_open,
			Options = classes,
			Placeholder = "Change the class to...",
			EmptyText = "No such class",
			Activated = convert,
			Dismissed = function()
				classes_open(false)
			end,
		}),
		Elements.Toaster({ Toasts = toasts }),
	}
end

return PropertoPanel
