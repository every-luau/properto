--!strict

const Elements = require("@elements") :: any
const DefaultValues = require("@features/Properto/DefaultValues")
const Sets = require("@features/Properto/Sets")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const SettingsPages = PluginFramework.SettingsPages
const valueCodec = PluginFramework.valueCodec

const create = fluid.create :: any

--[=[
	@class DefaultValuesSheets

	the list of the classes that start with other values, and the page of one class: all its
	properties, as in the window, on a model that is in no place
]=]
const DefaultValuesSheets = {
	choosing = fluid.source(false),
	editing = fluid.source(nil :: string?),
}

--[ CONSTANTS ]--

const PADDING = 8
const SEARCH_HEIGHT = 40
const SAVE_DELAY = 0.15
const COMMON = {
	"Part",
	"MeshPart",
	"Model",
	"Script",
	"Sound",
	"ParticleEmitter",
	"PointLight",
	"ScreenGui",
	"Frame",
	"TextLabel",
	"TextButton",
	"ImageLabel",
	"UIListLayout",
	"UICorner",
	"UIStroke",
}
const LIST_HINT = "What you insert, with Studio or with Explora, starts with these values. Copies keep their own."

const recents = PluginFramework.Recents.create("recent_defaults", 4)

--[ INTERNAL ]--

const function Column(order: number, children: { any })
	return create("Frame")({
		Name = "Column",
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIPadding")({
			PaddingLeft = UDim.new(0, PADDING),
			PaddingRight = UDim.new(0, PADDING),
			PaddingBottom = UDim.new(0, PADDING),
		}),
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, PADDING),
		}),
		children,
	})
end

const function can_save(model: Instance, info: any): boolean
	if not info.Set or info.ClassName or not PluginFramework.Traits.is_copied(info.Name) then
		return false
	end

	const ok, value = pcall(function()
		return (model :: any)[info.Name]
	end)

	return ok and (value == nil or valueCodec.encode(value) ~= nil)
end

const function keep_saved(class_name: string, model: Instance, tags: any): () -> ()
	local waiting: thread? = nil

	const function save()
		waiting = nil
		DefaultValues.set(class_name, Sets.read(model))
	end

	const function save_later()
		if not waiting then
			waiting = task.delay(SAVE_DELAY, save)
		end
	end

	fluid.cleanup(model.Changed:Connect(save_later))
	fluid.cleanup(model.AttributeChanged:Connect(save_later))

	local is_first = true
	fluid.effect(function()
		tags.Items()

		if is_first then
			is_first = false
		else
			save_later()
		end
	end)

	const function flush()
		if waiting then
			task.cancel(waiting)
			save()
		end
	end

	fluid.cleanup(flush)

	return function()
		if waiting then
			task.cancel(waiting)
			waiting = nil
		end
	end
end

--[ PAGES ]--

--[=[
	@within DefaultValuesSheets
	@function List
	@return Instance -- the page of the settings
]=]
function DefaultValuesSheets.List(): any
	return Elements.ScrollFrame({
		Size = UDim2.fromScale(1, 1),
		Bare = true,
		Spacing = 0,
		SettingsPages.hint(LIST_HINT, 1),
		Column(2, {
			(fluid.for_values :: any)(DefaultValues.get_classes, function(class_name: string, order: () -> number)
				return Elements.MenuButton({
					LayoutOrder = order,
					Text = class_name,
					Description = function()
						const saved = DefaultValues.get(class_name)
						return if saved then Sets.describe(saved) else ""
					end,
					Icon = PluginFramework.getClassIcon(class_name),
					Activated = function()
						DefaultValuesSheets.editing(class_name)
					end,
				})
			end),
		}),
		Column(3, {
			Elements.Button({
				Text = "Choose a class...",
				Icon = "plus-large",
				Activated = function()
					DefaultValuesSheets.choosing(true)
				end,
			}),
		}),
	})
end

const function Editor(class_name: string, get_first: () -> Instance?)
	const model = DefaultValues.make_model(class_name)
	const models = { model }
	const search = fluid.source("")

	const function get_models(): { Instance }
		return models
	end

	const properties: any = PluginFramework.useInstanceProperties(get_models)
	const tags = PluginFramework.useInstanceTags(get_models)
	const attributes = PluginFramework.useInstanceAttributes(get_models)
	const forget = keep_saved(class_name, model, tags)

	const infos = fluid.derive(function(): { any }
		const kept = {}
		for _, info in properties() do
			if can_save(model, info) then
				table.insert(kept, info)
			end
		end

		return kept
	end)

	const function get_source(): Instance?
		const first = get_first()
		return if first and first.ClassName == class_name
			then first
			else nil
	end

	return create("Frame")({
		Name = "Editor",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Elements.SearchInput({
			Position = UDim2.fromOffset(PADDING, PADDING),
			Size = UDim2.new(1, -PADDING * 2, 0, 24),
			Icon = "magnifying-glass",
			Placeholder = "Search, modified...",
			Suggest = function(text: string)
				return PluginFramework.completeProperties(text, infos())
			end,
			Clearable = true,
			Value = search,
			Changed = search,
		}),
		create("Frame")({
			Name = "Grid",
			Position = UDim2.fromOffset(0, SEARCH_HEIGHT),
			Size = UDim2.new(1, 0, 1, -SEARCH_HEIGHT),
			BackgroundTransparency = 1,
			Elements.PropertyGrid({
				Properties = infos,
				Query = search,
				EmptyText = "Nothing matches",
				Elements.TagEditor({
					LayoutOrder = 1,
					Tags = tags.Items,
					Suggestions = tags.Suggestions,
					Added = tags.Add,
					Removed = tags.Remove,
				}),
				Elements.AttributeEditor({
					LayoutOrder = 2,
					Attributes = attributes.Items,
					Saved = attributes.Save,
					Removed = attributes.Remove,
				}),
				SettingsPages.hint(
					"It is saved as you go. Type modified in the search to see only what you changed.",
					3
				),
				Column(4, {
					Elements.Button({
						LayoutOrder = 1,
						Text = function()
							const first = get_source()
							return if first
								then `Take the values of {first.Name}`
								else `Take the values of a {class_name} you select`
						end,
						Icon = "arrow-down-to-line",
						Disabled = function()
							return get_source() == nil
						end,
						Activated = function()
							const first = fluid.untrack(get_source)
							if first then
								DefaultValues.copy_into(model, first)
							end
						end,
					}),
					Elements.Button({
						LayoutOrder = 2,
						Text = "Go back to the values of Studio",
						Icon = "trash-can",
						Activated = function()
							forget()
							DefaultValues.set(class_name, nil)
							DefaultValuesSheets.editing(nil)
						end,
					}),
				}),
			}),
		}),
	})
end

--[ SHEETS ]--

--[=[
	@within DefaultValuesSheets
	@function create
	@param get_first () -> Instance? -- the first one selected
	@return { Instance }
]=]
function DefaultValuesSheets.create(get_first: () -> Instance?): { any }
	const title = fluid.source("")
	const classes = fluid.source({} :: { any })

	fluid.effect(function()
		const class_name: string? = (DefaultValuesSheets.editing :: any)()
		if class_name then
			title(`New {class_name}`)
		end
	end)

	fluid.effect(function()
		if DefaultValuesSheets.choosing() then
			classes(recents.arrange(PluginFramework.getClassOptions(COMMON, "Common")))
		end
	end)

	return {
		Elements.Sheet({
			Title = title,
			Open = function()
				return (DefaultValuesSheets.editing :: any)() ~= nil
			end,
			Dismissed = function()
				DefaultValuesSheets.editing(nil)
			end,
			Render = function()
				return Editor(fluid.untrack(DefaultValuesSheets.editing) :: any, get_first)
			end,
		}),
		Elements.Command({
			Open = DefaultValuesSheets.choosing,
			Options = classes,
			Placeholder = "The default values of...",
			EmptyText = "No such class",
			Activated = function(class_name)
				recents.add(class_name)
				DefaultValuesSheets.editing(class_name)
			end,
			Dismissed = function()
				DefaultValuesSheets.choosing(false)
			end,
		}),
	}
end

return DefaultValuesSheets
