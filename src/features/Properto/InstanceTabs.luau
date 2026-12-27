--!strict

const Elements = require("@elements") :: any
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")

const create = fluid.create :: any

--[=[
	@class InstanceTabs

	one tab per selected instance, after one for all of them. it says which one the panel
	changes, and shows nothing but its name when a single instance is selected
]=]
const InstanceTabs = {
	height = 28,
}

--[ TYPES ]--

export type Props = {
	Instances: () -> { Instance },
	Focused: () -> Instance?,
	Changed: (instance: Instance?) -> (),
}

--[ CONSTANTS ]--

const ALL = "All"
const MAX_TABS = 40
const MAX_NAME = 140

--[ INTERNAL ]--

const function use_name(instance: Instance): () -> string
	const name = fluid.source(instance.Name)

	fluid.cleanup(
		instance:GetPropertyChangedSignal("Name"):Connect(function()
			name(instance.Name)
		end)
	)

	return name
end

const function Tab(props: Props, palette: () -> any, tab: any, order: () -> number)
	const instance = if tab == ALL then nil else tab :: Instance

	const hovering, bind_hover = Elements.useHover()
	const name = if instance
		then use_name(instance)
		else function()
			return `All ({#props.Instances()})`
		end

	const function is_active(): boolean
		return props.Focused() == instance or #props.Instances() == 1
	end

	return create("TextButton")({
		Name = "Tab",
		LayoutOrder = order,
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = function()
			return if is_active()
				then palette().Background
				elseif hovering()
				then palette().SurfaceHover
				else palette().Surface
		end,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Activated = function()
			props.Changed(instance)
		end,
		bind_hover,
		create("UIPadding")({
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}),
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		}),
		Elements.Icon({
			LayoutOrder = 1,
			Icon = if instance
				then PluginFramework.getClassIcon(instance.ClassName)
				else "four-squares-diamond-grid",
			IconSize = 16,
		}),
		Elements.Label({
			LayoutOrder = 2,
			Text = name,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor = function()
				return if is_active() then "Title" else "Muted"
			end,
			create("UISizeConstraint")({ MaxSize = Vector2.new(MAX_NAME, math.huge) }),
		}),
	})
end

--[ TABS ]--

const function render(props: Props): Instance
	const palette = Elements.usePalette()

	const tabs = fluid.derive(function(): { any }
		const instances = props.Instances()
		const list: { any } = if #instances > 1 then { ALL } else {}

		return table.move(instances, 1, math.min(#instances, MAX_TABS), #list + 1, list)
	end)

	return create("Frame")({
		Name = "Tabs",
		Size = UDim2.new(1, 0, 0, InstanceTabs.height),
		BackgroundColor3 = function()
			return palette().Surface
		end,
		BorderSizePixel = 0,
		create("ScrollingFrame")({
			Size = UDim2.new(1, 0, 1, -1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Selectable = false,
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.X,
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			CanvasSize = UDim2.new(),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 1),
			}),
			(fluid.for_values :: any)(tabs, function(tab, order)
				return Tab(props, palette, tab, order)
			end),
		}),
		Elements.Label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 1, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = "Nothing selected",
			TextColor = "Muted",
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = function()
				return #props.Instances() == 0
			end,
		}),
		Elements.Separator({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
		}),
	})
end

return setmetatable(InstanceTabs, {
	__call = function(_self, props: Props): Instance
		return render(props)
	end,
})
