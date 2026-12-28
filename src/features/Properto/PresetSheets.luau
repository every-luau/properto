--!strict

const Elements = require("@elements") :: any
const Presets = require("@features/Properto/Presets")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Signal = require("@pkg/signal")

const create = fluid.create :: any

--[=[
	@class PresetSheets

	the settings: what new instances start with, and the presets. another page says what to
	keep of an instance, for either of them
]=]
const PresetSheets = {
	saved = fluid.source(nil :: Instance?),
	is_default = fluid.source(false),
	configuring = fluid.source(false),
	applied = Signal.new() :: any,
}

--[ CONSTANTS ]--

const PADDING = 8
const ROW_HEIGHT = 48
const ICON_LEFT = 12
const TEXT_LEFT = 38
const BUTTONS = 62

--[ PAGES ]--

const function SavePage(instance: Instance, is_default: boolean)
	const set = Presets.get_savable(instance)
	const name = fluid.source(instance.Name)
	const kept: { [string]: any } = {}

	const order: { [string]: number } = { Preset = 1, Properties = 2, Attributes = 3, Tags = 4 }
	const infos: { any } = {}
	if not is_default then
		table.insert(infos, { Name = "Name", Category = "Preset", Get = name, Set = name })
	end

	const function add(category: string, label: string)
		const key = `{category}\0{label}`
		kept[key] = fluid.source(true)
		table.insert(infos, { Name = label, Category = category, Get = kept[key], Set = kept[key] })
	end

	for property in set.properties do
		add("Properties", property)
	end

	for attribute in set.attributes do
		add("Attributes", attribute)
	end

	for _, tag in set.tags do
		add("Tags", tag)
	end

	table.sort(infos, function(first: any, second: any): boolean
		if first.Category ~= second.Category then
			return order[first.Category] < order[second.Category]
		end

		return first.Name < second.Name
	end)

	const function pick(category: string, values: { [string]: any }): { [string]: any }
		const picked = {}
		for label, value in values do
			if kept[`{category}\0{label}`]() then
				picked[label] = value
			end
		end

		return picked
	end

	const function save()
		const tags = {}
		for _, tag in set.tags do
			if kept[`Tags\0{tag}`]() then
				table.insert(tags, tag)
			end
		end

		const picked: Presets.Set = {
			properties = pick("Properties", set.properties),
			attributes = pick("Attributes", set.attributes),
			tags = tags,
		}

		if is_default then
			Presets.set_default(instance.ClassName, picked)
		else
			Presets.add(if name() ~= "" then name() else instance.ClassName, instance.ClassName, picked)
		end

		PresetSheets.saved(nil)
	end

	const is_empty = next(kept) == nil

	return Elements.PropertyGrid({
		Properties = infos,
		EmptyText = "",
		Split = 0.6,
		create("Frame")({
			Name = "Save",
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, PADDING),
				PaddingRight = UDim.new(0, PADDING),
				PaddingTop = UDim.new(0, PADDING),
				PaddingBottom = UDim.new(0, PADDING),
			}),
			create("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, PADDING),
			}),
			Elements.Label({
				LayoutOrder = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = if is_empty
					then "Everything has its default value here: there is nothing to keep"
					elseif is_default
					then `Uncheck what a new {instance.ClassName} should not get`
					else "Uncheck what the preset should not change",
				TextColor = "Muted",
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Elements.Button({
				LayoutOrder = 2,
				Text = if is_default
					then `Give it to every new {instance.ClassName}`
					else "Save the preset",
				Icon = "floppy-disk",
				Disabled = is_empty,
				Activated = save,
			}),
		}),
	})
end

const function Row(preset: Presets.Preset, order: () -> number, title: any, buttons: { any })
	return create("Frame")({
		Name = "Preset",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundTransparency = 1,
		Elements.Icon({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, ICON_LEFT, 0.5, 0),
			Icon = PluginFramework.getClassIcon(preset.class),
			IconSize = 16,
		}),
		title,
		Elements.Label({
			Name = "Description",
			Position = UDim2.fromOffset(TEXT_LEFT, 25),
			Size = UDim2.new(1, -TEXT_LEFT - BUTTONS, 0, 18),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = Presets.describe(preset),
			TextColor = "Muted",
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		buttons,
		Elements.Separator({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
		}),
	})
end

const function RowButton(place: number, icon: string, tooltip: string, activated: () -> ())
	return Elements.IconButton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -PADDING - (place - 1) * 26, 0.5, 0),
		Icon = icon,
		Tooltip = tooltip,
		Activated = activated,
	})
end

const function DefaultRow(preset: Presets.Preset, order: () -> number)
	return Row(preset, order, Elements.Label({
		Name = "Title",
		Position = UDim2.fromOffset(TEXT_LEFT, 5),
		Size = UDim2.new(1, -TEXT_LEFT - BUTTONS, 0, 20),
		AutomaticSize = Enum.AutomaticSize.None,
		Text = preset.class,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
	}), {
		RowButton(1, "trash-can", `New {preset.class} as Studio makes it`, function()
			Presets.remove_default(preset.class)
		end),
	})
end

const function PresetRow(preset: Presets.Preset, order: () -> number)
	return Row(preset, order, Elements.Input({
		Position = UDim2.fromOffset(TEXT_LEFT, 5),
		Size = UDim2.new(1, -TEXT_LEFT - BUTTONS, 0, 20),
		Bare = true,
		Value = preset.name,
		Committed = function(text: string)
			if text ~= "" and text ~= preset.name then
				Presets.rename(preset.id, text)
			end
		end,
	}), {
		RowButton(2, "paint-brush", "Give it to what is selected", function()
			PresetSheets.applied:fire(preset)
		end),
		RowButton(1, "trash-can", "Delete the preset", function()
			Presets.remove(preset.id)
		end),
	})
end

const function Category(
	order: number,
	title: string,
	hint: string,
	rows: any,
	row: any,
	get_button: () -> string,
	is_default: boolean,
	get_first: () -> Instance?
)
	return Elements.Section({
		LayoutOrder = order,
		Text = title,
		create("Frame")({
			Name = "Hint",
			LayoutOrder = -1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, ICON_LEFT),
				PaddingRight = UDim.new(0, PADDING),
				PaddingTop = UDim.new(0, PADDING),
				PaddingBottom = UDim.new(0, PADDING),
			}),
			Elements.Label({
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = hint,
				TextColor = "Muted",
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		}),
		(fluid.for_values :: any)(rows, row),
		create("Frame")({
			Name = "Add",
			LayoutOrder = 1000,
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundTransparency = 1,
			Elements.Button({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, ICON_LEFT, 0.5, 0),
				Text = get_button,
				Icon = "plus-large",
				Disabled = function()
					return get_first() == nil
				end,
				Activated = function()
					PresetSheets.save(fluid.untrack(get_first), is_default)
				end,
			}),
		}),
	})
end

const function SettingsPage(get_first: () -> Instance?)
	return Elements.ScrollFrame({
		Size = UDim2.fromScale(1, 1),
		Bare = true,
		Spacing = 0,
		Category(
			1,
			"New instances",
			"What an instance gets as soon as you insert it, with Studio or with Explora",
			Presets.defaults,
			DefaultRow,
			function()
				const first = get_first()
				return if first
					then `Start every new {first.ClassName} like {first.Name}`
					else "Select an instance to start from"
			end,
			true,
			get_first
		),
		Category(
			2,
			"Presets",
			"Properties, attributes and tags to give in one click. The brush gives them to what is selected",
			Presets.list,
			PresetRow,
			function()
				const first = get_first()
				return if first
					then `New preset from {first.Name}`
					else "Select an instance to start from"
			end,
			false,
			get_first
		),
	})
end

--[=[
	@within PresetSheets
	@function save
	@param instance Instance?
	@param is_default boolean -- for the new instances of its class, instead of a preset

	opens the page that says what to keep of it
]=]
function PresetSheets.save(instance: Instance?, is_default: boolean)
	PresetSheets.is_default(is_default)
	PresetSheets.saved(instance)
end

--[=[
	@within PresetSheets
	@function create
	@param get_first () -> Instance? -- the first one selected
	@return { Instance }
]=]
function PresetSheets.create(get_first: () -> Instance?): { any }
	return {
		Elements.Sheet({
			Title = "Settings",
			Open = PresetSheets.configuring,
			Dismissed = function()
				PresetSheets.configuring(false)
			end,
			Render = function()
				return SettingsPage(get_first)
			end,
		}),
		Elements.Sheet({
			Title = function()
				return if PresetSheets.is_default()
					then "New instances"
					else "New preset"
			end,
			Open = function()
				return (PresetSheets.saved :: any)() ~= nil
			end,
			Dismissed = function()
				PresetSheets.saved(nil)
			end,
			Render = function()
				return SavePage(fluid.untrack(PresetSheets.saved) :: any, fluid.untrack(PresetSheets.is_default))
			end,
		}),
	}
end

return PresetSheets
