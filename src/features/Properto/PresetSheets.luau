--!strict

const Elements = require("@elements") :: any
const Presets = require("@features/Properto/Presets")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")

const create = fluid.create :: any

--[=[
	@class PresetSheets

	the page that says what a new preset keeps, and the one that lists them
]=]
const PresetSheets = {
	saved = fluid.source(nil :: Instance?),
	managing = fluid.source(false),
}

--[ CONSTANTS ]--

const PADDING = 8
const ROW_HEIGHT = 34

--[ PAGES ]--

const function SavePage(instance: Instance)
	const set = Presets.get_savable(instance)
	const name = fluid.source(instance.Name)
	const kept: { [string]: any } = {}

	const order: { [string]: number } = { Preset = 1, Properties = 2, Attributes = 3, Tags = 4 }
	const infos: { any } = {
		{ Name = "Name", Category = "Preset", Get = name, Set = name },
	}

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

		Presets.add(if name() ~= "" then name() else instance.ClassName, instance.ClassName, picked)
		PresetSheets.saved(nil)
	end

	return Elements.PropertyGrid({
		Properties = infos,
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
				Text = if #infos == 1
					then "Everything has its default value here: there is nothing to keep"
					else "Uncheck what the preset should not change",
				TextColor = "Muted",
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Elements.Button({
				LayoutOrder = 2,
				Text = "Save the preset",
				Icon = "floppy-disk",
				Disabled = #infos == 1,
				Activated = save,
			}),
		}),
	})
end

const function PresetRow(preset: Presets.Preset, order: () -> number)
	return create("Frame")({
		Name = "Preset",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		BackgroundTransparency = 1,
		Elements.Icon({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, PADDING, 0.5, 0),
			Icon = PluginFramework.getClassIcon(preset.class),
			IconSize = 16,
		}),
		Elements.Input({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, PADDING + 24, 0.5, 0),
			Size = UDim2.new(1, -PADDING * 2 - 56, 0, 24),
			Value = preset.name,
			Committed = function(text: string)
				if text ~= "" and text ~= preset.name then
					Presets.rename(preset.id, text)
				end
			end,
		}),
		Elements.IconButton({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -PADDING, 0.5, 0),
			Icon = "trash-can",
			Tooltip = "Delete the preset",
			Activated = function()
				Presets.remove(preset.id)
			end,
		}),
	})
end

const function ManagePage()
	return Elements.ScrollFrame({
		Size = UDim2.fromScale(1, 1),
		Bare = true,
		Spacing = 0,
		(fluid.for_values :: any)(Presets.list, PresetRow),
		Elements.Label({
			Size = UDim2.new(1, 0, 0, 60),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = "No preset yet",
			TextColor = "Muted",
			Visible = function()
				return #Presets.list() == 0
			end,
		}),
	})
end

--[=[
	@within PresetSheets
	@function create
	@return { Instance }
]=]
function PresetSheets.create(): { any }
	return {
		Elements.Sheet({
			Title = "New preset",
			Open = function()
				return (PresetSheets.saved :: any)() ~= nil
			end,
			Dismissed = function()
				PresetSheets.saved(nil)
			end,
			Render = function()
				return SavePage(fluid.untrack(PresetSheets.saved) :: any)
			end,
		}),
		Elements.Sheet({
			Title = "Presets",
			Open = PresetSheets.managing,
			Dismissed = function()
				PresetSheets.managing(false)
			end,
			Render = ManagePage,
		}),
	}
end

return PresetSheets
