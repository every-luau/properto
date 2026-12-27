--!strict

const PropertoPanel = require("@features/Properto/PropertoPanel")
const PluginFramework = require("@framework")
const Settings = PluginFramework.Settings

--[=[
	@class PropertoController

	gives the panel the selection, and what was saved: the pins, the split between the names
	and the values, and the values of the custom enums
]=]
const PropertoController = {}

function PropertoController:init()
	PropertoPanel.pins = Settings.value("pins", { "Name", "Parent" } :: { string })
	PropertoPanel.split = Settings.value("split", 0.45)
	PropertoPanel.enums = Settings.value("enums", {} :: { [string]: { string } })
end

function PropertoController:selection_changed(instances: { Instance })
	PropertoPanel.selected(instances)
end

return PropertoController
