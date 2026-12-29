# Karabiner-Elements config

This directory is linked to `~/.config/karabiner`. Karabiner-Elements reads `karabiner.json` from there.

Karabiner-Elements reads only `karabiner.json`, and JSON does not allow comments. Notes about the config live in this file instead.

## Keyboards

| Device                | vendor_id | product_id | Entry in `devices` |
| --------------------- | --------- | ---------- | ------------------ |
| Kinesis Advantage2 QD | 10730     | 258        | Key remaps         |

While the Kinesis keyboard is connected, `disable_built_in_keyboard_if_exists` turns off the built-in keyboard.
When it is unplugged, the built-in keyboard works again without switching profiles.

The `Default` profile is the only profile. Its profile-level settings apply to every keyboard.

## Rules

- F1: runs `~/.local/bin/capture-area`.
- F2: runs `~/.local/bin/capture-win`.
- F3: sends Cmd+Shift+V (Clippy Snippets).
- F4: sends Ctrl+Shift (toggle vi/en).
- F5: sends Ctrl+Cmd+Q (lock screen).
- F12: opens Finder.

The F keys match with or without fn, because the rules use `"modifiers": { "optional": ["fn"] }`.

## Finding device IDs

Open Karabiner-Elements, then Settings > Devices, to see the vendor and product ID of each keyboard.
