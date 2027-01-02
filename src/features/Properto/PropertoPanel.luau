--!strict

const Selection = game:GetService("Selection")

const Elements = require("@elements") :: any
const propertyRows = require("@elements/Utils/propertyRows")
const textFocus = require("@elements/Utils/textFocus")
const AnchorPosition = require("@features/Properto/AnchorPosition")
const CompareView = require("@features/Properto/CompareView")
const DefaultValuesSheets = require("@features/Properto/DefaultValuesSheets")
const Presets = require("@features/Properto/Presets")
const PropertoSheets = require("@features/Properto/PropertoSheets")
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

const TOOLBAR_HEIGHT = Elements.Constants.ToolbarHeight
const TABS_HEIGHT = 38
const COPY_ICON = "two-stacked-squares"
const PASTE_ICON = { Image = "rbxasset://studio_svg_textures/Shared/Clipboard/Dark/Standard/Paste.png", Tinted = true }
const MIXED_ICON = "four-squares-diamond-grid"

const recent_classes = PluginFramework.Recents.create("recent_classes", 4)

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

const function get_preset_options(first: Instance, apply: (preset: Presets.Preset) -> ()): { any }
	const near: { any } = {}
	const options: { any } = {}
	const similar = Traits.get_similar(first.ClassName)

	for _, preset in Presets.list() do
		const is_near = first.ClassName == preset.class or table.find(similar, preset.class) ~= nil
		table.insert(if is_near then near else options, {
			Text = preset.name,
			Icon = PluginFramework.getClassIcon(preset.class),
			Group = if is_near then "Near" else "Others",
			Value = function()
				apply(preset)
			end,
		})
	end

	table.move(options, 1, #options, #near + 1, near)

	table.insert(near, {
		Text = `New from {first.Name}`,
		Icon = "plus-large",
		Group = "Edit",
		Value = function()
			PropertoSheets.create_preset(first)
		end,
	})

	return near
end

const function get_class_menu(instances: { Instance }, open_classes: () -> (), apply: (preset: Presets.Preset) -> ()): { any }
	const first = instances[1]
	if not first then
		return {}
	end

	const function get_copy(text: string, icon: string, kinds: { any }?): any
		return {
			Text = text,
			Icon = icon,
			Value = function()
				Traits.copy(first, kinds)
			end,
		}
	end

	const options: { any } = {}
	if Traits.can_convert(first) then
		table.insert(options, {
			Text = "Change class...",
			Icon = "two-arrows-left-right",
			Group = "Class",
			Value = open_classes,
		})
	end

	const copies = {
		get_copy("Everything", COPY_ICON),
		get_copy("Properties", "three-sliders-horizontal", { "properties" }),
	}

	if next(first:GetAttributes()) ~= nil then
		table.insert(copies, get_copy("Attributes", "list-bulleted", { "attributes" }))
	end

	if #Traits.get_tags(first) > 0 then
		table.insert(copies, get_copy("Tags", "tag", { "tags" }))
	end

	table.insert(options, { Text = "Copy", Icon = COPY_ICON, Group = "Copy", Options = copies })

	const pasted = get_paste_option(instances)
	if not pasted.Disabled then
		pasted.Value = pasted.Activated
		pasted.Group = "Copy"
		table.insert(options, pasted)
	end

	table.insert(options, {
		Text = "Presets",
		Icon = "star",
		Group = "Presets",
		Options = get_preset_options(first, apply),
	})

	if Traits.can_convert(first) then
		table.insert(options, {
			Text = `Every new {first.ClassName}...`,
			Icon = "circle-plus",
			Group = "Presets",
			Value = function()
				DefaultValuesSheets.editing(first.ClassName)
			end,
		})
	end

	return options
end

const function change_property(instance: Instance, name: string, change: () -> ())
	if name == "AnchorPoint" and instance:IsA("GuiObject") then
		AnchorPosition.change(instance, change)
	else
		change()
	end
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

	const properties = PluginFramework.useInstanceProperties(selected, {
		UndoName = "Change property",
		Change = change_property,
	})
	const shown = fluid.derive(function(): { any }
		const infos: { any } = (properties :: any)()
		if PropertoSheets.shows_read_only() then
			return infos
		end

		const editable = {}
		for _, info in infos do
			if info.Set then
				table.insert(editable, info)
			end
		end

		return editable
	end)

	const tags = PluginFramework.useInstanceTags(selected, { UndoName = "Change tags" })
	const attributes = PluginFramework.useInstanceAttributes(selected, {
		UndoName = "Change attribute",
		Enums = self.enums,
		EnumsChanged = self.enums,
		Notes = self.notes,
	})

	const toasts = Elements.useToasts()
	const menu_open = fluid.source(false)
	const comparing = fluid.source(false)
	const classes_open = fluid.source(false)
	const classes = fluid.source({} :: { any })
	local class_button: GuiObject? = nil

	const function is_comparing(): boolean
		return comparing() and #listed() == 2
	end

	const function apply_preset(preset: Presets.Preset)
		const refused = Presets.apply(preset, fluid.untrack(selected))
		if #refused > 0 then
			toasts.Show({ Kind = "Warning", Text = `Studio refused {table.concat(refused, ", ")}` })
		end
	end

	const applied: any = PropertoSheets.applied:connect(apply_preset)
	fluid.cleanup(function()
		applied:disconnect()
	end)

	const function open_classes()
		const first = selected()[1]
		if first then
			classes(
				recent_classes.arrange(PluginFramework.getClassOptions(Traits.get_similar(first.ClassName), "Similar"))
			)
			classes_open(true)
		end
	end

	const function convert(class_name: string)
		const instances = fluid.untrack(selected)
		recent_classes.add(class_name)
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

	const finder = PluginFramework.Search.create({
		id = self.id,
		other = "every-explora",
		wants = function(is_selected)
			return is_selected
		end,
		opened = function()
			PropertoSheets.configuring(false)
			PropertoSheets.editing(nil)
			DefaultValuesSheets.editing(nil)
			DefaultValuesSheets.choosing(false)
			classes_open(false)
		end,
	})

	const function has_selection(): boolean
		return #selected() > 0
	end

	const select_all = PluginFramework.Studio.plugin:CreatePluginAction(
		`{self.id}-select-all`,
		"Properto: Select all the text",
		"Selects all the text of the field you type in, or opens the one of the selected row",
		"",
		true
	)
	fluid.cleanup(
		select_all.Triggered:Connect(function()
			const window = if class_button
				then class_button:FindFirstAncestorWhichIsA("PluginGui")
				else nil

			if not textFocus.selectAll() and window then
				propertyRows.edit(window :: any)
			end
		end)
	)

	return {
		finder.keys,
		Elements.Toolbar(
			{
				Elements.SearchInput(
					{
						LayoutOrder = 1,
						Size = UDim2.fromOffset(0, 24),
						Icon = "magnifying-glass",
						Placeholder = "Search, modified, >10...",
						Suggest = function(text: string)
							return PluginFramework.completeProperties(text, shown())
						end,
						Clearable = true,
						Ref = finder.set_box,
						Value = search,
						Changed = search,
						create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
					} :: any
				),
				Elements.IconButton({
					LayoutOrder = 2,
					Icon = "gear",
					Tooltip = "Settings",
					Activated = function()
						PropertoSheets.configuring(true)
					end,
				}),
				create("Frame")({
					Name = "Class",
					LayoutOrder = 3,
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
				return if is_comparing()
					then get_tabs.COMPARE
					else focused() or get_tabs.ALL
			end,
			Changed = function(value)
				comparing(value == get_tabs.COMPARE)
				self.focused(if type(value) == "string" then nil else value)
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
			Visible = function()
				return not is_comparing()
			end,
			Elements.PropertyGrid({
				Properties = shown,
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
				Copied = function(text: string)
					toasts.Show({ Kind = "Success", Text = `Copied {text}` })
				end,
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
		create("Frame")({
			Name = "Comparison",
			Position = function()
				return UDim2.fromOffset(0, get_top())
			end,
			Size = function()
				return UDim2.new(1, 0, 1, -get_top())
			end,
			BackgroundTransparency = 1,
			Visible = is_comparing,
			(fluid.for_values :: any)(function()
				return if is_comparing() then { get_tabs.COMPARE } else {}
			end, function()
				return CompareView.create(function()
					const pair = listed()
					return pair[1], pair[2]
				end)
			end),
		}),
		PropertoSheets.create(function()
			return selected()[1]
		end),
		Elements.ContextMenu({
			Open = menu_open,
			Point = function()
				return if class_button
					then class_button.AbsolutePosition + class_button.AbsoluteSize
					else Vector2.zero
			end,
			Options = function()
				return get_class_menu(selected(), open_classes, apply_preset)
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
