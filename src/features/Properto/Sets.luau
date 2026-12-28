--!strict

const Elements = require("@elements") :: any
const PluginFramework = require("@framework")
const Traits = PluginFramework.Traits
const valueCodec = PluginFramework.valueCodec

--[=[
	@class Sets

	properties, attributes and tags as plain tables, to save them with the settings
]=]
const Sets = {}

--[ TYPES ]--

--[=[
	@within Sets
	@interface Set
	.properties { [string]: any }
	.attributes { [string]: any }
	.tags { string }

	what is saved has the same fields, with values that fit in JSON
]=]
export type Set = {
	properties: { [string]: any },
	attributes: { [string]: any },
	tags: { string },
}

--[ CONSTANTS ]--

const WORDS = 6

--[ INTERNAL ]--

const function encode_all(values: { [string]: any }): { [string]: any }
	const encoded = {}
	for name, value in values do
		encoded[name] = valueCodec.encode(value)
	end

	return encoded
end

const function decode_all(saved: { [string]: any }): { [string]: any }
	const values = {}
	for name, value in saved do
		values[name] = valueCodec.decode(value)
	end

	return values
end

--[ READING ]--

--[=[
	@within Sets
	@function read
	@param instance Instance
	@return Set -- what is not the default, ready to be saved. what cannot be is left out
]=]
function Sets.read(instance: Instance): Set
	const changed: Set = Traits.get_changed(instance)
	return {
		properties = encode_all(changed.properties),
		attributes = encode_all(changed.attributes),
		tags = changed.tags,
	}
end

--[=[
	@within Sets
	@function decode
	@param saved Set
	@return Set -- for `Traits.apply`
]=]
function Sets.decode(saved: Set): Set
	return {
		properties = decode_all(saved.properties),
		attributes = decode_all(saved.attributes),
		tags = saved.tags,
	}
end

--[=[
	@within Sets
	@function is_empty
	@param set Set
	@return boolean
]=]
function Sets.is_empty(set: Set): boolean
	return next(set.properties) == nil and next(set.attributes) == nil and #set.tags == 0
end

--[=[
	@within Sets
	@function describe
	@param saved Set
	@return string -- such as `Material Neon, Transparency 0.5`
]=]
function Sets.describe(saved: Set): string
	const words: { string } = {}
	for _, values in { saved.properties, saved.attributes } do
		for name, value in decode_all(values) do
			table.insert(words, `{name} {Elements.describeValue(value)}`)
		end
	end

	table.sort(words)

	for _, tag in saved.tags do
		table.insert(words, `tag {tag}`)
	end

	if #words > WORDS then
		const others = #words - WORDS
		return `{table.concat(words, ", ", 1, WORDS)} and {others} more`
	end

	return if #words == 0 then "Nothing" else table.concat(words, ", ")
end

return Sets
