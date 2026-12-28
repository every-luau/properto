--!strict

const CollectionService = game:GetService("CollectionService")

const Elements = require("@elements") :: any
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Undo = PluginFramework.Undo

const create = fluid.create :: any

--[=[
	@class CompareView

	two instances side by side, with only what is not the same. the arrow of a value gives it
	to the other instance
]=]
const CompareView = {}

--[ CONSTANTS ]--

const ROW_HEIGHT = 26
const HEADER_HEIGHT = 32
const NAME_SHARE = 0.36
const VALUE_SHARE = (1 - NAME_SHARE) / 2
const NAME_INSET = 16
const INSET = 8
const SWATCH = 12
const BUTTON = 20
const LONG = 14
const NOTHING = "none"

--[ INTERNAL ]--

const function describe(difference: any, value: any): string
	if difference.Kind == "tag" then
		return if value then "Has it" else NOTHING
	end

	const text = if value ~= nil
		then Elements.describeValue(value)
		else NOTHING
	return if text == "" then "empty" else text
end

const function get_color(value: any): Color3?
	if typeof(value) == "BrickColor" then
		return value.Color
	end

	return if typeof(value) == "Color3" then value else nil
end

const function give(difference: any, value: any, target: Instance)
	Undo.run(`Change {difference.Name}`, function()
		if difference.Kind == "attribute" then
			target:SetAttribute(difference.Name, value)
		elseif difference.Kind == "property" then
			(target :: any)[difference.Name] = value
		elseif value then
			CollectionService:AddTag(target, difference.Name)
		else
			CollectionService:RemoveTag(target, difference.Name)
		end
	end)
end

const function Cell(difference: any, value: any, column: number, get_target: () -> Instance?, changed: () -> ())
	const hovering = fluid.source(false)
	const color = get_color(value)
	const left = INSET + if color then SWATCH + 6 else 0
	const text = describe(difference, value)

	return create("Frame")({
		Name = if column == 0 then "First" else "Second",
		Position = UDim2.fromScale(NAME_SHARE + column * VALUE_SHARE, 0),
		Size = UDim2.new(VALUE_SHARE, 0, 1, -1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		MouseEnter = function()
			hovering(true)
		end,
		MouseLeave = function()
			hovering(false)
		end,
		if color
			then create("Frame")({
				Name = "Swatch",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, INSET, 0.5, 0),
				Size = UDim2.fromOffset(SWATCH, SWATCH),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				create("UICorner")({ CornerRadius = UDim.new(0, 3) }),
			})
			else nil,
		Elements.Label({
			Position = UDim2.fromOffset(left, 0),
			Size = function()
				return UDim2.new(1, -left - if hovering() then BUTTON + 4 else 4, 1, 0)
			end,
			AutomaticSize = Enum.AutomaticSize.None,
			Text = text,
			TextColor = if text == NOTHING then "Muted" else "Title",
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		if #text > LONG
			then Elements.Tooltip({ Text = text, Side = "Top" })
			else nil,
		Elements.IconButton({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -2, 0.5, 0),
			Size = UDim2.fromOffset(BUTTON, BUTTON),
			Icon = if column == 0
				then "arrow-small-right"
				else "arrow-small-left",
			Visible = hovering,
			Activated = function()
				const target = get_target()
				if target then
					give(difference, value, target)
					changed()
				end
			end,
		}),
	})
end

const function Line(palette: () -> any)
	return create("Frame")({
		Name = "Line",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = function()
			return palette().RowLine
		end,
		BorderSizePixel = 0,
	})
end

--[ VIEW ]--

--[=[
	@within CompareView
	@function create
	@param get_pair () -> (Instance?, Instance?)
	@return Frame
]=]
function CompareView.create(get_pair: () -> (Instance?, Instance?)): any
	const palette = Elements.usePalette()
	const differences, refresh = PluginFramework.useInstanceDiff(get_pair)
	const closed = fluid.source({} :: { [string]: boolean })

	const function get_first(): Instance?
		return (get_pair())
	end

	const function get_second(): Instance?
		return (select(2, get_pair()))
	end

	const categories = fluid.derive(function(): { string }
		const names: { string } = {}
		for _, difference in differences() do
			if names[#names] ~= difference.Category then
				table.insert(names, difference.Category)
			end
		end

		return names
	end)

	const function Row(difference: any, order: () -> number)
		return create("Frame")({
			Name = difference.Name,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			BackgroundTransparency = 1,
			Elements.Label({
				Position = UDim2.fromOffset(NAME_INSET, 0),
				Size = UDim2.new(NAME_SHARE, -NAME_INSET - 4, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = difference.Name,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Cell(difference, difference.First, 0, get_second, refresh),
			Cell(difference, difference.Second, 1, get_first, refresh),
			Line(palette),
		})
	end

	const function Category(name: string, order: () -> number)
		const rows = fluid.derive(function(): { any }
			const list = {}
			for _, difference in differences() do
				if difference.Category == name then
					table.insert(list, difference)
				end
			end

			return list
		end)

		return Elements.Section({
			LayoutOrder = order,
			Text = name,
			Expanded = function()
				return closed()[name] ~= true
			end,
			Activated = function(open: boolean)
				const next_closed = table.clone(fluid.untrack(closed) :: any)
				next_closed[name] = not open
				closed(next_closed)
			end,
			(fluid.for_values :: any)(rows, Row),
		})
	end

	const function Title(column: number, get_instance: () -> Instance?)
		return create("Frame")({
			Name = "Title",
			Position = UDim2.fromScale(NAME_SHARE + column * VALUE_SHARE, 0),
			Size = UDim2.fromScale(VALUE_SHARE, 1),
			BackgroundTransparency = 1,
			Elements.Icon({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, INSET, 0.5, 0),
				IconSize = 16,
				Icon = function()
					const instance = get_instance()
					return if instance
						then PluginFramework.getClassIcon(instance.ClassName)
						else nil
				end,
			}),
			Elements.Label({
				Position = UDim2.fromOffset(INSET + 22, 0),
				Size = UDim2.new(1, -INSET - 26, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					const instance = get_instance()
					return if instance then instance.Name else ""
				end,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		})
	end

	return create("Frame")({
		Name = "Compare",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Header",
			Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
			BackgroundTransparency = 1,
			Elements.Label({
				Position = UDim2.fromOffset(NAME_INSET, 0),
				Size = UDim2.new(NAME_SHARE, -NAME_INSET, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					const count = #differences()
					return if count == 1 then "1 difference" else `{count} differences`
				end,
				TextColor = "Muted",
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Title(0, get_first),
			Title(1, get_second),
			Line(palette),
		}),
		Elements.ScrollFrame({
			Position = UDim2.fromOffset(0, HEADER_HEIGHT),
			Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
			Bare = true,
			Spacing = 0,
			(fluid.for_values :: any)(categories, Category),
		}),
		Elements.Label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Text = "They are the same",
			TextColor = "Muted",
			Visible = function()
				return #differences() == 0
			end,
		}),
	})
end

return table.freeze(CompareView)
