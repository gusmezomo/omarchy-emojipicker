# Emoji Picker — an Omarchy plugin

The Omarchy emoji picker with your recently used emojis on top. It is a fork of the built-in `omarchy.emojis` plugin and takes its place once enabled.

![Emoji Picker with recent emojis](docs/screenshot.png)

## Features

- **Recent emojis first:** up to two rows of the emojis you used last, above the full list.
- **Quick repeat:** the last emoji you used is already selected, so opening the picker and pressing `Enter` inserts it again.
- **Search:** start typing to filter by keyword. The recents step aside and only the matches show.
- **Follows the Omarchy theme:** same look as the built-in picker, in the colors of the active theme.
- **Private:** the last 60 emojis are kept in a file on your computer, and the plugin never touches the internet.
- **Translated labels:** English and Brazilian Portuguese, following the language selected in Omarchy.

## Requirements

Omarchy with the Quickshell-based shell (`omarchy-shell`), the version with plugins in `~/.config/omarchy/plugins/`.

## Installation

```sh
omarchy plugin add https://github.com/gusmezomo/omarchy-emojipicker.git --enable
```

This clones the plugin into `~/.config/omarchy/plugins/gusmezomo.emojipicker`, enables it, and disables the built-in picker.

### Keyboard shortcut

Omarchy's default shortcut, `SUPER + CTRL + E`, opens this plugin as soon as it is enabled, and so does any shortcut of yours that toggles `omarchy.emojis`. No change is needed.

To replace the default shortcut with `SUPER + E`, add this to `~/.config/hypr/bindings.lua`:

```lua
-- Remove the default emoji picker shortcut
hl.unbind("SUPER + CTRL + E")

-- Open the Emoji Picker plugin
o.bind("SUPER + E", "Emoji picker", "omarchy-shell shell toggle gusmezomo.emojipicker")
```

If you already have a line for `SUPER + E`, replace it instead of adding a second one. Then check that the config loaded without errors:

```sh
hyprctl reload && hyprctl configerrors
```

### Update and remove

```sh
omarchy plugin update gusmezomo.emojipicker
omarchy plugin remove gusmezomo.emojipicker
```

If an update doesn't show up, run `omarchy restart shell`.

Before removing the plugin, point any shortcut that names `gusmezomo.emojipicker` back to `omarchy.emojis`. If the built-in picker doesn't come back on its own, run `omarchy plugin enable omarchy.emojis`.

## Usage

| Action | Key |
|---|---|
| Open / close | your shortcut |
| Search | type a keyword, in English |
| Move | arrow keys, `Page Up` / `Page Down` |
| Insert the selected emoji | `Enter` or click |
| Clear the search, then close | `Esc` |

The recents appear after you insert your first emoji with the plugin.

## Configuration

To show more or fewer rows of recents, change `recentRows` in `Emojis.qml` and run `omarchy restart shell`:

```qml
property int recentRows: 2
```

To clear the recents, delete the history file and restart the shell:

```sh
rm ~/.local/state/omarchy-emojipicker/recent.json
omarchy restart shell
```

## Development

The history and navigation logic lives in `Recents.js` and is tested with Node:

```sh
node --test tests/
```

## License

MIT. Based on the emoji picker from [Omarchy](https://github.com/omacom/omarchy), copyright (c) David Heinemeier Hansson. See [LICENSE](LICENSE).
