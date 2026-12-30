[简体中文](README.md) | **English**

# nico's nextbots Hotbar Mod

Expands the nico's nextbots hotbar to 10 slots and lets you customize how it looks.

> The code and documentation of this project were written entirely by **ChatGPT** and **Claude**.

## Usage

Run this in your executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/loader.lua"))()
```

or

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/nn_hotbar.en.luau"))()
```

The script only works in nico's nextbots and its testing place. It exits immediately in other games.

## Features

### Two expansion modes (pick one)

| Mode | Description |
| --- | --- |
| Native | Loads the game's own backpack UI with 10 slots. Requires `hookmetamethod`. |
| Rewrite | Replaces the hotbar with a custom one that supports all the appearance settings below. |

### Controls in Rewrite mode

- Number keys `1`–`0` to equip or unequip tools
- Gamepad D-pad left/right to cycle tools
- Drag with mouse or touch to reorder
- Swap slots with a gamepad while the inventory is open

### Appearance

- Layout: slot size, spacing, position, display order
- Slots: corner radius, color, border
- Names, numbers and equipped highlight: toggle, size, color
- Colors can be set with RGBA sliders or hex input

### Icon replacement

- Enter a decal/image ID
- Pick a local image from the executor's file directory: PNG, JPG, GIF (animated), BMP, TGA, TIFF
- WEBP, HEIC, HEIF and AVIF only work if the Roblox engine can decode them
- Replace selected slots, or replace/restore all at once

Local images require file access and `getcustomasset` support.

### Other

- Draggable, minimizable and searchable menu
- Settings are saved automatically to `nnb_Hotbar_Config.json`
- One-click reset and unload

## Disclaimer

Using third-party executors violates the Roblox Terms of Use and may get your account penalized. Use at your own risk.

## Language

The script is available in Simplified Chinese (`nn_hotbar.luau`) and English (`nn_hotbar.en.luau`).
