# omarchy-dotfiles

Personal [Omarchy](https://omarchy.org/) config, tracked outside `~/.config`
and symlinked into place. Omarchy's own refresh/update tooling writes
*through* symlinks rather than replacing them, so this is safe to keep
alongside a normal Omarchy install.

## Layout

```
hypr/     ~/.config/hypr/*                     (Hyprland: keybindings, monitors, input, looks)
bin/      ~/.local/bin/*                       (personal scripts)
hooks/    ~/.config/omarchy/hooks/<event>.d/*  (omarchy automation hooks)
plugins/  ~/.config/omarchy/plugins/<id>/*     (omarchy-shell plugins)
bar/modules/  ~/.config/omarchy/bar/modules/*  (custom "type": "qml" bar modules)
cliamp/   ~/.config/cliamp/{config.toml,playlists/*}  (cliamp player settings + playlists)
foliate/  ~/.config/com.github.johnfactotum.Foliate/themes/*  (Foliate custom themes)
applications/  ~/.local/share/applications/*   (desktop-entry overrides)
```

Each file is symlinked individually from its target directory (the
directories themselves are real, not symlinks) — `hypr/` from
`~/.config/hypr/`, `bin/` from `~/.local/bin/`, each `hooks/<event>.d/`
subdirectory from the matching `~/.config/omarchy/hooks/<event>.d/`, and each
`plugins/<id>/` subdirectory from the matching
`~/.config/omarchy/plugins/<id>/`. For cliamp, only `config.toml` and the
playlist files are tracked; runtime state (`history.toml`, `resume.json`,
`cliamp.log`, `*.bak`) stays local.

## Setting up on a new machine

```bash
git clone https://github.com/DerailleurAgile/omarchy-dotfiles.git ~/Work/omarchy-dotfiles

for f in ~/Work/omarchy-dotfiles/hypr/*; do
  ln -sf "$f" ~/.config/hypr/"$(basename "$f")"
done
hyprctl reload

mkdir -p ~/.local/bin
for f in ~/Work/omarchy-dotfiles/bin/*; do
  ln -sf "$f" ~/.local/bin/"$(basename "$f")"
done

for d in ~/Work/omarchy-dotfiles/hooks/*/; do
  event="$(basename "$d")"
  mkdir -p ~/.config/omarchy/hooks/"$event"
  for f in "$d"*; do
    ln -sf "$f" ~/.config/omarchy/hooks/"$event"/"$(basename "$f")"
  done
done

for d in ~/Work/omarchy-dotfiles/plugins/*/; do
  id="$(basename "$d")"
  mkdir -p ~/.config/omarchy/plugins/"$id"
  for f in "$d"*; do
    ln -sf "$f" ~/.config/omarchy/plugins/"$id"/"$(basename "$f")"
  done
  omarchy plugin enable "$id"
done

mkdir -p ~/.config/cliamp/playlists
ln -sf ~/Work/omarchy-dotfiles/cliamp/config.toml ~/.config/cliamp/config.toml
for f in ~/Work/omarchy-dotfiles/cliamp/playlists/*; do
  ln -sf "$f" ~/.config/cliamp/playlists/"$(basename "$f")"
done

mkdir -p ~/.config/com.github.johnfactotum.Foliate/themes
for f in ~/Work/omarchy-dotfiles/foliate/themes/*; do
  ln -sf "$f" ~/.config/com.github.johnfactotum.Foliate/themes/"$(basename "$f")"
done

mkdir -p ~/.local/share/applications
for f in ~/Work/omarchy-dotfiles/applications/*; do
  ln -sf "$f" ~/.local/share/applications/"$(basename "$f")"
done
```

## Notable customizations

### `cchapman.moonphase` — moon phase in the bar

Defined in [`plugins/cchapman.moonphase/`](plugins/cchapman.moonphase/) (see
its own README).

**What it does:** an `omarchy-shell` bar-widget plugin that draws the current
lunar phase as a small disc — a circle in the bar foreground colour with the
terminator painted over it, position derived from the moon's age within the
synodic month. Computed locally (no network), refreshed every 30 minutes.
Hover for the phase name and illuminated fraction; left-click for a popup
with a large rendering of the phase (or a configurable `onClick` command);
right-click for a `notify-send`. Tunables — `style`, `size`, `hemisphere`,
`showPercent`, `onClick` — via the widget's `shell.json` layout entry or the
Style → Bar settings form.

**Why a plugin, not a custom `shell.json` module:** it shows up in
`omarchy plugin list` / `enable` / `disable`, carries its own settings schema,
and only touches the documented `bar.*` contract, so it survives shell
updates.

### `cchapman.weather` — bigger weather glyph in the bar

Defined in [`plugins/cchapman.weather/`](plugins/cchapman.weather/) (see
its own README).

**What it does:** a clone of the stock `omarchy.weather` plugin whose only
real edit is in `BarWidget.qml` — `fontSize: 28` /
`opticalSize: Style.bar.iconCanvas + 14`, up from the stock ~13 px glyph,
which is too small to read on this ~157 PPI panel. Only the glyph canvas
grows; the 21 px click slot and the bar height are unchanged. `Panel.qml`
and `Model.js` are verbatim copies of the packaged plugin.

**Why a clone, not a `shell.json` tweak:** the bar exposes no icon-size
setting, so reaching `BarWidget.qml` needs a clone.

**Maintenance:** unlike `cchapman.moonphase`, a clone does *not* survive
shell updates cleanly — `omarchy update` moves the packaged plugin and the
shell APIs it calls, and the frozen clone breaks silently (this already
cost one whole-session keyboard lock after 4.0.3, when the panel's
`close()` started throwing on a since-removed writable property). After
every `omarchy update`, diff `Panel.qml` / `Model.js` against
`/usr/share/omarchy/shell/plugins/panels/weather/`, copy forward any
packaged-only changes, then `omarchy restart shell` (the plugin hot-reload
does not reliably reload a changed cloned panel). Full procedure in the
plugin's own README.

### `font-preview` — see installed fonts rendered in themselves

Defined in [`bin/font-preview`](bin/font-preview).

**Why:** Omarchy's own font picker (`omarchy font list` / the Style → Font
menu) prints every font name in the same UI font, so the choices are
indistinguishable at a glance.

**What it does:** a self-contained Python script that shells out to
`fc-list`, then generates and opens a local HTML specimen sheet where each
installed font's name and a sample pangram render *in that font*. Two tabs —
monospace (the fonts `omarchy font set` can target) and every installed
family — plus live search, the current monospace font highlighted, and a
ready-to-copy `omarchy font set "…"` command on each monospace card.

```bash
font-preview            # regenerate + open in the default browser
font-preview --no-open  # just regenerate the HTML file
```

**Staying in sync:** the "current font" highlight is a snapshot taken at
generation time — the page has no way to notice a later font change on its
own. [`hooks/font-set.d/regenerate-font-preview`](hooks/font-set.d/regenerate-font-preview)
regenerates the HTML automatically every time `omarchy font set` (or the
Fonts menu) runs, so the data on disk is always current; an already-open
browser tab still needs its **↺ Reload** button clicked to pick that up,
since a local file can't push updates into an open tab.

### `font-compare` — see fonts rendered live in real terminal windows

Defined in [`bin/font-compare`](bin/font-compare).

**Why:** `font-preview` (above) is a browser page — good for browsing names
and shapes, but a browser doesn't render exactly like `foot` does, and it
can't show box-drawing, ligatures, or Nerd Font icons the way your actual
prompt uses them. A terminal also only reads its font once at startup —
`omarchy font set` correctly rewrites every terminal's config, but an
already-open window won't reflect it until it's restarted — so there's no
way to preview a font change live inside one running terminal at all.

**What it does:** opens one real `foot` window per font passed in — each
with its font overridden on the command line (`-f`, `-a fontcompare-tag`),
no config file touched — showing a pangram, box-drawing, ligatures, and Nerd
Font icons, then drops into a live shell so you can try your actual prompt.
Windows tile onto your current workspace like any other new window, so
several fonts are visible side by side at once. Re-running closes the
previous batch first.

```bash
font-compare --list                                    # fonts you can pass in
font-compare "CaskaydiaMono Nerd Font" "JetBrainsMono Nerd Font" "Adwaita Mono"
```

Windows are spawned directly (`setsid ... & disown`), not via
`hyprctl dispatch exec` — this machine's Hyprland fork routes `dispatch`
through a Lua config layer where a plain exec string doesn't reliably spawn
a process.

### `foliate-light` — Foliate with readable highlights, highlight shortcuts, important marks, and note bubbles

Defined in [`bin/foliate-light`](bin/foliate-light).

**Why:** with the desktop on `prefer-dark`, Foliate 3.3 renders the book
page with dark colors no matter what the in-app Light Style swatch says.
The page is kept light with custom themes whose `dark` colors match their
`light` colors: [`foliate/themes/`](foliate/themes/), which shows up as
Paper / Sepia / Grass **(Light)** in *Font & Layout Settings → Color*. Pick
one of those; the built-in themes always give a dark page in dark mode. Keep
*Invert Colors in Dark Mode* off. But `reader.html` still blends annotation highlights with
`screen` in dark mode, which washes them out on a light page.
Upstream: [foliate#1597](https://github.com/johnfactotum/foliate/issues/1597).

**What it does:** on every launch, extracts four files from Foliate's
gresource, patches them, points `G_RESOURCE_OVERLAYS` at the patched copies
(in `~/.cache/foliate-light/`), and runs Foliate:

- `reader/reader.html`: switches the dark-mode highlight blend from `screen`
  to `multiply`.
- `book-viewer.js`: keyboard shortcuts for highlights.
- `reader/reader.js`: draws a red curly bracket with a **!** to the right of
  highlights marked important, aligned to the text column's edge, and floats
  each highlight's note in a bubble beside it (see **Note bubbles** below).
  Also re-lays out each chapter once its images and fonts have loaded (and
  again ~0.6 s later), as a font-size change does, so pages don't come out
  cut off or mis-sized until you press Ctrl +/-.
- `foliate-js/overlayer.js`: when a click lands on overlapping annotations,
  real highlights win over bracket-only marks.

| With… | Ctrl+H | Ctrl+1 | Ctrl+2 | Ctrl+Shift+1 |
|---|---|---|---|---|
| text selected | highlight, last-used color | highlight yellow | highlight light blue | bracket-only important mark (no fill) |
| a highlight clicked | — | recolor yellow | recolor light blue | toggle important |

Ctrl+Shift+1 ("!") rather than Ctrl+I, because Foliate uses Ctrl+I for book
info.

Light blue is `rgb(153,193,241)`, the first blue in the Custom Color dialog
(Foliate has no built-in blue). None of the shortcuts change the last-used
color. Each one closes the selection popover itself; otherwise the popover's
pointer grab stays active and the window stops taking clicks. They also skip
the color/note popover that stock Foliate opens after every new highlight. The
Highlight button still opens it.

**Important marks** are stored as a ❗ at the start of the highlight's note,
because Foliate's annotation records have no spare field. The mark survives in
stock Foliate and in exports as visible note text. Deleting the ❗ from the
note removes the bracket.

**Note bubbles:** a highlight's note shows in a bubble level with the
highlight, to the right of the text column and of any bracket. The bubble's
left edge takes the highlight's color, or red for a bracket-only mark. The
bubbles live in a click-through layer above the whole reader, not in Foliate's
page overlay, which is clipped to the page. Nothing reflows, and the bubbles
can use the empty space beside the page. If there's no room there (narrow
window, sidebar open, between the pages of a two-page spread), a bubble
overlaps the right edge of the text instead, ending just left of the bracket.
Bubbles that would collide stack downward, and long notes are cut off at 10
lines. A note that is only the ❗ mark shows no bubble.

On a selection, Ctrl+Shift+1 creates a **bracket-only mark**: a transparent
highlight with the ❗ note. Existing highlights inside the range keep their
colors, and unhighlighted text stays plain. To add color as well, highlight
first with Ctrl+H/1/2, then click the highlight and press Ctrl+Shift+1.
Toggling a bracket-only mark off deletes it, with Foliate's usual Undo toast,
rather than leaving an invisible highlight behind. Pressing Ctrl+1/2 on one
fills it with color.

It re-extracts every time, so the patches follow Foliate updates. Each patch
applies only if its anchor text appears exactly once. If any patch for a file
doesn't fit, that whole file is skipped (with a message on stderr) and Foliate
runs stock for that part.

**Launcher hookup:** it only takes effect if Foliate is started through it.
[`applications/com.github.johnfactotum.Foliate.desktop`](applications/com.github.johnfactotum.Foliate.desktop)
is the system desktop entry with `Exec` pointed at `foliate-light`. It
shadows the packaged entry, so if a Foliate update changes that entry,
regenerate it:

```bash
sed 's|^Exec=foliate |Exec=/home/cchapman/.local/bin/foliate-light |' \
  /usr/share/applications/com.github.johnfactotum.Foliate.desktop \
  > ~/Work/omarchy-dotfiles/applications/com.github.johnfactotum.Foliate.desktop
```

Foliate is single-instance: quit it fully before relaunching, or the new
launch hands off to the running process without the overlay.

### `proton-wg`: Proton VPN on/off toggle in the bar

Defined in [`bin/proton-wg`](bin/proton-wg).

**Why:** Proton's own CLI (`proton-vpn-cli` 1.0.5) stopped connecting after
the Oct 2026 update. It aborts in libnm under glib 2.90 because of a GVariant
data race ([GLib #4140](https://gitlab.gnome.org/GNOME/glib/-/work_items/4140)),
and the rest of the time its agent handshake times out. A plain WireGuard
config from the Proton account, imported into NetworkManager, avoids
Proton's software entirely. This script turns that connection on and off and
shows its state in the bar.

```bash
proton-wg status   # Waybar-style JSON for the bar
proton-wg toggle   # connect or disconnect, with a notification
proton-wg on|off
```

It controls the NetworkManager connection named `Proton US-FREE#113`. Set
`PROTON_WG_CONN` to use another one, and `PROTON_WG_EXPIRES` (YYYY-MM-DD) to
that config's expiry date.

**Checking the server actually answers.** NetworkManager marks a WireGuard
connection active the moment the interface exists, even if the server never
replies. An expired key or a dead server would then show "connected" while
all traffic disappears. So:
- **On connect,** the script pings Proton's in-tunnel DNS (`10.2.0.1`) and
  needs reply bytes on the interface within 8 seconds. If none come, it takes
  the tunnel down again and sends a "server not responding" notification.
- **While connected,** each status poll reads the interface's `rx_bytes`
  counter (no root needed). After 30 quiet seconds it sends one ping. If
  nothing comes back within 8 seconds, the icon turns amber (shield with an
  exclamation mark) and the tooltip lists likely causes. It goes green again
  as soon as replies resume.
- **Expiry:** in the last 30 days before `PROTON_WG_EXPIRES`, and after it,
  the tooltip and the connect notification say when the config expires and
  where to extend it.

Probe state lives in `$XDG_RUNTIME_DIR/proton-wg.state`.

**Setup:**
1. On account.protonvpn.com/downloads, under WireGuard configuration, choose
   GNU/Linux and create a config. Free accounts can pick specific free servers.
2. Import it. NetworkManager uses the file name as the interface name, which
   must be 15 characters or fewer, so rename the file first:
   ```bash
   cp ~/Downloads/<config>.conf /tmp/pvpn-us.conf
   nmcli connection import type wireguard file /tmp/pvpn-us.conf
   nmcli connection modify pvpn-us connection.id "Proton US-FREE#113" connection.autoconnect no
   rm /tmp/pvpn-us.conf   # it holds the private key; NetworkManager keeps its own copy
   ```
3. Link the bar module and add it to `~/.config/omarchy/shell.json` under
   `bar.layout.right`. shell.json isn't tracked here, so this snippet is the
   record:
   ```bash
   mkdir -p ~/.config/omarchy/bar/modules
   ln -s ~/Work/omarchy-dotfiles/bar/modules/proton-wg.qml ~/.config/omarchy/bar/modules/
   ```
   ```json
   { "id": "proton-wg", "type": "qml" }
   ```

The bar side is [`bar/modules/proton-wg.qml`](bar/modules/proton-wg.qml), a
small QML module that polls `proton-wg status` every 2 seconds and runs
`proton-wg toggle` on left-click. It's QML rather than a plain `"type":
"command"` module because the command module always draws its "active" state
in the theme's urgent color (red), which reads as an error. Connected shows a
shield with a padlock in the theme's `green`, read from the current theme's
`colors.toml` so it follows theme changes. Disconnected shows a crossed-out
shield in the normal bar color. Connected but not answering shows an amber
shield-alert in the theme's `yellow`. Proton configs expire after a year (this one on Nov 28, 2027). You
can extend them from the same downloads page.

### Window half-snapping (`SUPER+[` / `SUPER+]`)

Defined in [`hypr/bindings.lua`](hypr/bindings.lua).

**What it does:** snaps the focused window to exactly half the screen,
sized and positioned the way a real two-window tiled layout would look —
same gaps, same border, same height a tile normally gets — not a
full-height edge-to-edge float.

```
 SUPER+[                    SUPER+]
┌─────────┬─────────┐      ┌─────────┬─────────┐
│         │         │      │         │         │
│ snapped │  empty  │      │  empty  │ snapped │
│  left   │         │      │         │  right  │
│         │         │      │         │         │
└─────────┴─────────┘      └─────────┴─────────┘
```

**Keybindings:**

| Key | Action |
| --- | --- |
| `SUPER + [` | Snap the focused window to the left half |
| `SUPER + ]` | Snap the focused window to the right half |

**How it behaves:**

- Press the bracket for the side a window is *already* snapped to → it
  un-snaps back to a regular, full-size tile.
- Press the *other* bracket → it flips straight to the opposite side.
- Open a second window while one is snapped → the new window is
  automatically floated and sized into the remaining half, so the pair
  looks and behaves like a genuine split-screen tile.

**Why it's a float, not a real tile:** Hyprland's dwindle layout can't
leave a solo window's sibling space blank — a lone tiled window always
fills its whole container, there's no "half tile, half empty" in the
tiling tree. So this floats the window instead, computing the exact
geometry (`gaps_out` + `gaps_in` + `border_size`) that a real dwindle
split would produce, so it's visually indistinguishable from one. A
`window.open` hook then floats+mirrors any newly opened window into the
other half whenever exactly one snapped window already owns the
workspace, which is what makes the second window "tile as expected"
instead of just covering the first one full-screen.

### Caps Lock as Super (Kano keyboard)

Defined in [`hypr/input.lua`](hypr/input.lua).

**Why:** the Kano wireless keyboard (from the old Raspberry Pi kids' kit)
has no Super key, and Omarchy binds nearly every shortcut to `SUPER`.

**What it does:** sets `input.kb_options` to
`caps:super,shift:both_capslock_cancel`, making Caps Lock an additional
Super modifier. This replaces Omarchy's default `compose:caps`, so Caps
Lock no longer acts as a Compose key.

**Why it survives an update:** `hyprland.lua` loads
`require("default.hypr.omarchy")` (which sets the default `kb_options`)
*before* `require("hypr.input")`, so this override always wins on a
last-write basis. `omarchy update` only touches `/usr/share/omarchy/*`,
never `~/.config/hypr/*` — and every file there is symlinked into this
repo, so any stray write shows up as a `git diff`.

**Maintenance notes:**

- `hypr/hyprland.lua` here is a pinned copy of Omarchy's stock file. If a
  future release rewrites it and you adopt the new version, confirm
  `require("hypr.input")` still loads *after* `require("default.hypr.omarchy")`.
  Spot-check: `diff /usr/share/omarchy/config/hypr/hyprland.lua ~/.config/hypr/hyprland.lua`.
- The `kb_options` string is hardcoded. Omarchy's default appends
  `,grp:alts_toggle` when the primary `kb_layout` is non-Latin; if you
  ever add such a layout, replicate that in [`hypr/input.lua`](hypr/input.lua).
- Failure mode is loud, not silent: if the override ever stops applying,
  Caps Lock simply stops triggering `SUPER` bindings.
