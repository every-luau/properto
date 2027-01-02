--!strict

const PluginFramework = require("@framework")
const fluid = require("@pkg/fluid")
const Settings = PluginFramework.Settings

--[=[
	@class AnchorPosition

	what happens to Position when the AnchorPoint of an instance changes. each value of the
	setting is the text it shows
]=]
const AnchorPosition = {
	KEEP = "Keep Position",
	STAY = "Stay in place",
	MATCH = "Match anchor",
	mode = nil :: any,
}

--[ CONSTANTS ]--

const MODES = { AnchorPosition.KEEP, AnchorPosition.STAY, AnchorPosition.MATCH }

--[ TYPES ]--

type Origin = { anchor: Vector2, position: UDim2, last: UDim2 }

--[ INTERNAL ]--

AnchorPosition.mode = Settings.value("anchor_position", AnchorPosition.KEEP)

const origins: { [GuiObject]: Origin } = setmetatable({}, { __mode = "k" }) :: any

const function get_origin(object: GuiObject, anchor: Vector2): Origin
	const known = origins[object]
	if known and known.last == object.Position then
		return known
	end

	const origin = { anchor = anchor, position = object.Position, last = object.Position }
	origins[object] = origin

	return origin
end

const function get_correction(before: number, after: number): number
	const missing = math.round(before - after)
	return if math.abs(missing) > 1 then missing else 0
end

const function stay(object: GuiObject, anchor: Vector2, before: Vector2)
	const origin = get_origin(object, anchor)
	const moved = object.AnchorPoint - origin.anchor
	const size = object.Size

	const offset = UDim2.new(
		size.X.Scale * moved.X,
		math.round(size.X.Offset * moved.X),
		size.Y.Scale * moved.Y,
		math.round(size.Y.Offset * moved.Y)
	)
	object.Position = origin.position + offset

	const after = object.AbsolutePosition
	const x = get_correction(before.X, after.X)
	const y = get_correction(before.Y, after.Y)

	if x ~= 0 or y ~= 0 then
		object.Position += UDim2.fromOffset(x, y)
	end

	origin.last = object.Position
end

--[ API ]--

--[=[
	@within AnchorPosition
	@function get_modes
	@return { string }
]=]
function AnchorPosition.get_modes(): { string }
	return MODES
end

--[=[
	@within AnchorPosition
	@function change
	@param object GuiObject
	@param change () -> () -- gives the new AnchorPoint

	runs `change`, then moves the object as the setting says. to stay in place, what the
	AnchorPoint moves is added to Position, in scale for a size in scale. several changes in
	a row start from the same Position, so that rounding does not add up
]=]
function AnchorPosition.change(object: GuiObject, change: () -> ())
	const mode = fluid.untrack(AnchorPosition.mode)
	const anchor = object.AnchorPoint
	const before = object.AbsolutePosition

	change()

	if mode == AnchorPosition.MATCH then
		object.Position = UDim2.fromScale(object.AnchorPoint.X, object.AnchorPoint.Y)
	elseif mode == AnchorPosition.STAY then
		stay(object, anchor, before)
	end
end

return AnchorPosition
