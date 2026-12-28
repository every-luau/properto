# Properto

A Properties window for Roblox Studio.

- Pin a property to see it at the top. It stays in its category too.
- Tags and attributes are in the same window.
- Give an attribute a list of values and it becomes a dropdown. The lists are saved in the place, so
  your team has them too.
- Works from the keyboard: Tab, Shift + Tab and the arrows move from row to row, Enter opens or checks, Left and Right fold, F2 edits an attribute, and typing replaces the value. Shift + scroll goes faster.
- Copy one property, one attribute or all of them, and paste on other instances, here or in
  [Explora](https://github.com/every-luau/explora).
- The icon of the class, at the top right, changes the class of what is selected.
- Ctrl+C copies the value of the selected row, as a text.
- The color picker opens with the format you used last: RGB, Hex, HSV, HSL or Color3.
- The gear opens the settings, by category. "New instances" says what a class starts with: from then on, every `Part` you insert,
  with Studio or with Explora, gets those values at once. "Presets" lists what you saved.
- Presets: the brush at the top right saves the properties, attributes and tags of an instance under a name.
  Pick the preset to give them to everything that is selected, in any place.
- Select two instances and open Compare to see only what is not the same. The arrow of a value gives it to
  the other instance.
- "Reset to default" gives the values of an instance you insert with Studio, not the old ones of `Instance.new`.
- Press on a value and slide: the row you release on opens.
- Search a name, `modified`, or a value such as `>10`.
- With several instances selected, a tab for each one and a tab for all of them. Each change is one undo.

## Build it

```sh
embr run setup     # the tools and the framework, once
embr dev           # puts the plugin in Studio, and again at each change
embr run studio    # puts it in Studio once
```

Made with [plugin-framework](https://github.com/every-luau/plugin-framework).
