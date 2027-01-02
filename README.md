# Properto

A Properties window for Roblox Studio.

- Pin a property to see it at the top. It stays in its category too.
- Tags and attributes are in the same window.
- Give an attribute a list of values and it becomes a dropdown. The lists are saved in the place, so
  your team has them too.
- Works from the keyboard: Tab, Shift + Tab and the arrows move from row to row, Enter opens or checks, Left and Right fold, F2 edits an attribute, and typing replaces the value. Shift + scroll goes faster.
- Copy one property, one attribute or all of them, and paste on other instances, here or in
  [Explora](https://github.com/every-luau/explora).
- The icon of the class, at the top right, changes the class of what is selected, copies, pastes and has the presets.
- Ctrl+C copies the value of the selected row, as a text.
- In a `UDim2` such as Size or Position, `.5` or `2.0` alone is the scale of both axes and `200` their offset. `.5, 24`
  is for X, then Y.
- A click on an axis selects its numbers, and a second click selects everything. Ctrl+A opens the selected row with its
  text selected. While you type, Studio keeps the keys: on a keyboard where Ctrl+A does nothing, such as AZERTY, give a
  key to "Properto: Select all the text" in the shortcuts of Studio.
- "On a new AnchorPoint", in the settings: keep Position, keep the object at the same place on screen, or write the
  AnchorPoint in Position too.
- The color picker opens with the format you used last: RGB, Hex, HSV, HSL or Color3.
- The gear opens the settings, by category. The (i) of a row under the pointer explains it.
- Presets: the icon of the class saves the properties, attributes and tags of an instance under its name, and gives
  a preset to everything that is selected, in any place. In the settings, each preset has a page where its values are
  changed like the ones of an instance.
- Default values, in the settings: choose a class and change any of its properties, its tags and its attributes. What
  you insert, with Studio or with Explora, starts with them. It then has a `properto` tag, which Properto does not show,
  so that its copies are not taken for new instances.
- Select two instances and open Compare to see only what is not the same. The arrow of a value gives it to
  the other instance.
- "Reset to default" gives the values of an instance you insert with Studio, not the old ones of `Instance.new`.
- Press on a value and slide: the row you release on opens.
- Ctrl+F goes to the search when something is selected, and to the one of [Explora](https://github.com/every-luau/explora) otherwise.
- Search a name, `modified`, or a value such as `>10`. The search suggests the states, the types, the properties and their values.
- With several instances selected, a tab for each one and a tab for all of them. Each change is one undo.

## Build it

```sh
embr run setup     # the tools and the framework, once
embr dev           # puts the plugin in Studio, and again at each change
embr run studio    # puts it in Studio once
```

Made with [plugin-framework](https://github.com/every-luau/plugin-framework).
