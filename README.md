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
