--!strict

const Elements = require("@elements") :: any
const AnchorPosition = require("@features/Properto/AnchorPosition")
const DefaultValues = require("@features/Properto/DefaultValues")
const DefaultValuesSheets = require("@features/Properto/DefaultValuesSheets")
const Presets = require("@features/Properto/Presets")
const Sets = require("@features/Properto/Sets")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Signal = require("@pkg/signal")
const Settings = PluginFramework.Settings
const SettingsPages = PluginFramework.SettingsPages

const create = fluid.create :: any

--[=[
	@class PropertoSheets

	the settings, with the list of the presets, and the page of a preset, where its values are
	changed like the ones of an instance. what they change is applied and saved at once
]=]
const PropertoSheets = {
	configuring = fluid.source(false),
	editing = fluid.source(nil :: string?),
	shows_read_only = Settings.value("shows_read_only", true),
	applied = Signal.new() :: any,
}

--[ CONSTANTS ]--

const PADDING = 8
const SPLIT = 0.5
const COLOR_FORMATS = { "RGB", "Hex", "HSV", "HSL", "Color3" }
const PRESETS_HINT = "A preset keeps the properties, the attributes and the tags of an instance. Give it to others in one click"
const VALUES_HINT = "The cross beside a name takes the value out of the preset"
const EMPTY_HINT = "Nothing in it yet. Change something on an instance, then take its values here"

--[ INTERNAL ]--

type Kind = "properties" | "attributes"

const function Buttons(order: number, buttons: { any })
	return create("Frame")({
		Name = "Buttons",
		LayoutOrder = order,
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
		buttons,
	})
end

const function get_settings(): { any }
	return {
		{
			Name = "Read only properties",
			Description = "Shows the properties that nobody can change, such as ClassName or AbsoluteSize. Turn it off for a shorter list.",
			Category = "List",
			IsSwitch = true,
			Get = PropertoSheets.shows_read_only,
			Set = PropertoSheets.shows_read_only,
		},
		{
			Name = "Color format",
			Description = "How the color picker writes a color. It also changes when you pick another one in the color picker.",
			Category = "Colors",
			Options = COLOR_FORMATS,
			Get = Elements.colorFormat,
			Set = Elements.colorFormat,
		},
		{
			Name = "On a new AnchorPoint",
			Description = "Keep Position does not touch Position, so the object moves on screen. Stay in place changes Position so that the object does not move. Match anchor writes it in Position: 0.5, 0 gives {0.5, 0}, {0, 0}.",
			Category = "Interface",
			Options = AnchorPosition.get_modes(),
			Get = AnchorPosition.mode,
			Set = AnchorPosition.mode,
		},
	}
end

--[ PRESETS ]--

const function PresetButton(preset: Presets.Preset, order: () -> number)
	return Elements.MenuButton({
		LayoutOrder = order,
		Text = preset.name,
		Description = Sets.describe(preset),
		Icon = PluginFramework.getClassIcon(preset.class),
		Activated = function()
			PropertoSheets.editing(preset.id)
		end,
	})
end

const function PresetsPage(get_first: () -> Instance?)
	return Elements.ScrollFrame({
		Size = UDim2.fromScale(1, 1),
		Bare = true,
		Spacing = 0,
		SettingsPages.hint(PRESETS_HINT, 1),
		create("Frame")({
			Name = "Presets",
			LayoutOrder = 2,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, PADDING),
				PaddingRight = UDim.new(0, PADDING),
			}),
			create("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, PADDING),
			}),
			(fluid.for_values :: any)(Presets.list, PresetButton),
		}),
		Buttons(3, {
			Elements.Button({
				Text = function()
					const first = get_first()
					return if first
						then `New preset from {first.Name}`
						else "Select an instance to start from"
				end,
				Icon = "plus-large",
				Disabled = function()
					return get_first() == nil
				end,
				Activated = function()
					const first = fluid.untrack(get_first)
					if first then
						PropertoSheets.create_preset(first)
					end
				end,
			}),
		}),
	})
end

const function PresetPage(id: string, get_first: () -> Instance?)
	const start = fluid.untrack(function()
		return Presets.get(id)
	end)

	if not start then
		return nil
	end

	const function get(): Presets.Preset
		return Presets.get(id) or start
	end

	const about: { any } = {
		{
			Name = "Name",
			Category = "Preset",
			Get = function()
				return get().name
			end,
			Set = function(name: string)
				if name ~= "" then
					Presets.update(id, { name = name })
				end
			end,
		},
	}

	const rows: { [string]: any } = {}

	const function get_row(kind: Kind, category: string, name: string): any
		const key = `{kind}\0{name}`
		if rows[key] then
			return rows[key]
		end

		local last = fluid.untrack(function()
			return Presets.get_value(id, kind, name)
		end)

		rows[key] = {
			Name = name,
			Category = category,
			Get = function()
				const value = Presets.get_value(id, kind, name)
				last = if value ~= nil then value else last

				return last
			end,
			Set = function(value: any)
				Presets.set_value(id, kind, name, value)
			end,
			Action = {
				Icon = "x",
				Activated = function()
					Presets.set_value(id, kind, name, nil)
				end,
			},
		}

		return rows[key]
	end

	const function add_rows(infos: { any }, kind: Kind, category: string)
		const names = {}
		for name in (get() :: any)[kind] do
			table.insert(names, name)
		end

		table.sort(names)

		for _, name in names do
			table.insert(infos, get_row(kind, category, name))
		end
	end

	const function is_empty(): boolean
		const preset = get()
		return next(preset.properties) == nil and next(preset.attributes) == nil and #preset.tags == 0
	end

	return Elements.PropertyGrid({
		Split = SPLIT,
		Properties = fluid.derive(function(): { any }
			const infos = table.clone(about)
			add_rows(infos, "properties", "Properties")
			add_rows(infos, "attributes", "Attributes")

			return infos
		end),
		Elements.TagEditor({
			LayoutOrder = 1,
			Tags = function()
				return get().tags
			end,
			Added = function(tag: string)
				const tags = table.clone(fluid.untrack(get).tags)
				if not table.find(tags, tag) then
					table.insert(tags, tag)
					Presets.update(id, { tags = tags })
				end
			end,
			Removed = function(tag: string)
				const tags = {}
				for _, other in fluid.untrack(get).tags do
					if other ~= tag then
						table.insert(tags, other)
					end
				end

				Presets.update(id, { tags = tags })
			end,
		}),
		(fluid.for_values :: any)(function()
			return { if is_empty() then EMPTY_HINT else VALUES_HINT }
		end, function(text)
			return SettingsPages.hint(text, 2)
		end),
		Buttons(3, {
			Elements.Button({
				LayoutOrder = 1,
				Text = "Give it to what is selected",
				Icon = "check",
				Disabled = function()
					return get_first() == nil or is_empty()
				end,
				Activated = function()
					PropertoSheets.applied:fire(fluid.untrack(get))
				end,
			}),
			Elements.Button({
				LayoutOrder = 2,
				Text = function()
					const first = get_first()
					return if first
						then `Take the values of {first.Name}`
						else "Take the values of an instance"
				end,
				Icon = "arrow-down-to-line",
				Disabled = function()
					const first = get_first()
					return first == nil or first.ClassName ~= start.class
				end,
				Activated = function()
					const first = fluid.untrack(get_first)
					if first then
						Presets.copy_from(id, first)
					end
				end,
			}),
			Elements.Button({
				LayoutOrder = 3,
				Text = "Delete the preset",
				Icon = "trash-can",
				Activated = function()
					PropertoSheets.editing(nil)
					Presets.remove(id)
				end,
			}),
		}),
	})
end

--[ SHEETS ]--

--[=[
	@within PropertoSheets
	@function create_preset
	@param instance Instance

	saves what is not the default in `instance`, then opens the preset
]=]
function PropertoSheets.create_preset(instance: Instance)
	PropertoSheets.editing(Presets.add(instance))
end

--[=[
	@within PropertoSheets
	@function create
	@param get_first () -> Instance? -- the first one selected
	@return { Instance }
]=]
function PropertoSheets.create(get_first: () -> Instance?): { any }
	const title = fluid.source("")

	const function is_editing(): boolean
		return (PropertoSheets.editing :: any)() ~= nil
	end

	fluid.effect(function()
		const id: string? = (PropertoSheets.editing :: any)()
		const preset = if id then Presets.get(id) else nil
		if preset then
			title(preset.name)
		end
	end)

	return {
		SettingsPages.create({
			open = PropertoSheets.configuring,
			pages = {
				{
					title = "Display",
					description = "What the list shows and how values are written",
					icon = "three-sliders-horizontal",
					properties = get_settings,
				},
				{
					title = "Default values",
					description = "What each new instance starts with",
					icon = "circle-plus",
					count = function()
						return tostring(#DefaultValues.get_classes())
					end,
					render = function()
						return DefaultValuesSheets.List()
					end,
				},
				{
					title = "Presets",
					description = "Values to give to other instances in one click",
					icon = "star",
					count = function()
						return tostring(#Presets.list())
					end,
					render = function()
						return PresetsPage(get_first)
					end,
				},
			},
		}),
		Elements.Sheet({
			Title = title,
			Open = is_editing,
			Dismissed = function()
				PropertoSheets.editing(nil)
			end,
			Render = function()
				return PresetPage(fluid.untrack(PropertoSheets.editing) :: any, get_first)
			end,
		}),
		DefaultValuesSheets.create(get_first),
	}
end

return PropertoSheets
