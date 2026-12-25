# Tab Appearance

Give each Tern tab its own icon and background, even when it contains multiple panes. Works in the sidebar and horizontal tab bar.

## Install

Tested with Tern 1.0.3 on macOS. The native editor and image previews use Apple's Command Line Tools to build a local helper on first use.

```sh
tern plugin install github.com/cmd8/tern-tab-appearance
```

## Use

Select a tab and press **⌘K**. Choose **Tab appearance: edit** to open the editor or **Tab appearance: reset** to restore that tab’s default icon and background immediately.
Tern 1.0.3 does not expose the built-in tab right-click menu to plugins.

- Choose an emoji, drop an image from Finder or click the drop zone for the macOS file chooser.
- Pick a swatch, use the system color well, type a six-digit hex color or import an image. Color backgrounds support solid, stripes, dots and grid.
- Switch between Icon and Background to preview both. Apply saves the changed fields together. Cancel discards them.
- Choose **Reset to defaults** and then **Apply** to remove both overrides and delete the tab’s saved record. Use default icon and Use default background reset just the selected field.

The commands are `plugin.tab-appearance.edit` and `plugin.tab-appearance.reset` in Keyboard settings.

## Storage and rendering

Tern's local `tern.kv` store holds one record per window key and tab ID. On macOS the default file is
`~/Library/Application Support/Tern/plugin-data/tab-appearance/kv.json`. Imported images are stored as PNG data. The original files can move or disappear. The file is plain JSON.

A window start or plugin reload restores styles for matching IDs. Renaming, reordering and changing the active pane preserve the style. Closing a tab removes its record. Tern assigns a new ID to a tab opened with Reopen closed tab. A newly created tab with the same name starts with the defaults.

On macOS, the native helper samples the center crop of each image background. It uses white or dark text with no shading when possible. For mixed images it estimates how much black shading to add for readable white text. The editor and Carly previews use the same calculation. While a sample is pending or unavailable, the renderer uses a conservative dark overlay. The saved artwork is unchanged.

The renderer uses Tern's window CSS API and the native tab row classes in the horizontal strip and vertical sidebar. These selectors depend on Tern's UI markup. Tabs without overrides keep Tern's own presentation. Hover cards are unchanged.

## Ask Carly

Try “Use the Slack logo for this tab and give it a dark green dotted background.”

The plugin advertises two export names. Artwork guidance is available on demand through plugin help and the first call. There is no per-message context provider. Carly chooses online sources for existing logos and can supply original artwork. Small display size is a legibility consideration. SVGs keep their viewBox.

Carly must supply a numeric tab ID to `prepare_tab` as of version 2.0. For “this tab”, copy the ID in brackets on the `(active)` tab line of the **original request’s Window outline**. Reuse that ID for the entire edit, including retries and previews, even if focus changes. For an explicitly named tab, use its own ID. If the target is unclear, ask. A closed tab ends the edit. Palette actions still operate on the tab focused when invoked.

Return the guidance before looking for or creating artwork. For a saved SVG or PNG, the macOS helper provides a temporary preview file for `see()`. The sample uses generic text, a short sidebar row and a longer horizontal row. With no background selected it shows light and dark surfaces. The preview expires after two minutes or upon plugin reload.

Match the requested change to the subject and style of the part that stays. A themed background should communicate its subject even with the title hidden. Place the focal point about 72% of the way across the tab, centered vertically. Leave the left and center quiet for the title and the far right clear for shortcuts and the close button. In a batch, return the guidance once before designing and vary the subjects, compositions and techniques across tabs. After applying, call `prepare_tab(p.tab)` and use `see` to check both crops for every image. The suggested ratios are design targets and do not restrict upload dimensions.

```lua
p = await(plugins["tab-appearance"].prepare_tab(tabId))
if p.preview then see(p.preview) end
return p
```

In a later call, pass a single-use target and one or both fields.

```lua
return await(plugins["tab-appearance"].style_tab(p.target, {
    icon = {kind = "emoji", value = "🦊"},
    background = {kind = "grid", value = "#245852"},
}))
```

Both fields accept `svg` (self-contained markup up to 128 KiB), `png` (base64 up to 512 KiB decoded), or `default` with no value to clear. Icons also accept `emoji`. Backgrounds also accept `color`, `stripes`, `dots` and `grid` with a `#RRGGBB` value. A newer edit to the same tab supersedes the old target.

## Development

Run from the root of this repository. The cached helper executable is keyed by the Swift source hash.

```sh
tern plugin link "$PWD"
tern plugin test .
sh tests/reload.sh
```

The AppKit smoke test uses a sample image, exercises both drop targets and automatically cancels the macOS chooser.

```sh
work=$(mktemp -d)
swiftc native/Editor.swift tests/native/*.swift -o "$work/test"
"$work/test" /path/to/sample.png
```
