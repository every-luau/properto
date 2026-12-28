--!strict

const NewInstances = require("@features/Properto/NewInstances")
const PropertoPanel = require("@features/Properto/PropertoPanel")
const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Place = PluginFramework.Place
const Settings = PluginFramework.Settings

--[=[
	@class PropertoController

	gives the panel the selection, and what was saved: the pins, the split between the names
	and the values, and the values of the custom enums of each instance, which are saved with
	the place
]=]
const PropertoController = {}

function PropertoController:init()
	PropertoPanel.pins = Settings.value("pins", { "Name", "Parent" } :: { string })
	PropertoPanel.split = Settings.value("split", 0.45)
	PropertoPanel.enums = Place.value("enums", fluid.untrack(Settings.value("enums", {} :: { [string]: any })))
	PropertoPanel.notes = Place.notes("enum_lists")
	NewInstances.start()
end

function PropertoController:selection_changed(instances: { Instance })
	PropertoPanel.selected(instances)
	NewInstances.check(instances)
end

return PropertoController
