# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Scoundrel is a roguelike card game built with Godot 4.4 using GDScript. It features card-based combat, multiple game modes (Beginner, Normal, Hard), challenge modes, and a shop/crafting system with joker characters.

## Running the Project

Open the project in Godot 4.4+ and press F5 to run. The main scene is `scenes/MainMenu.tscn`.

## Architecture

### Autoloads (Global Singletons)
These scripts in `scripts/` are loaded automatically and accessible globally:
- **GameData** - Persistent game state: mode selection, achievements, best runs, save/load, challenge system
- **TransitionManager** - Scene transitions with animated wipe effects and title screen
- **MusicManager** - Background music playback with looping and web audio unlock handling
- **SoundManager** - Pooled sound effect system (8 players for overlapping sounds)
- **SettingsManager** - Audio/visual settings persistence, CRT filter, brightness/contrast

### Core Scripts
- **main.gd** - Main gameplay controller (~400KB). Handles deck management, room generation, combat, shop/joker systems, item usage, armory crafting, and all game state
- **card.gd** - Card entity with drag-and-drop, hover effects, dissolve animations, and suit-specific shaders (armored/powered variants)
- **main_menu.gd** - Menu navigation, mode selection, achievement display

### Scene Structure
```
scenes/
├── MainMenu.tscn  - Entry point/main menu
├── main.tscn      - Gameplay scene
├── card.tscn      - Reusable card prefab
└── coin.tscn      - Coin physics object
```

### Shaders (`shaders/`)
- `card_3d.gdshader` - 3D hover/tilt effect for cards
- `card_metallic.gdshader` - Armored (silver) and powered (purple) card effects
- `card_dissolve*.gdshader` - Suit-specific card dissolve animations (potion/weapon/monster variants)
- `crt_overlay.gdshader` - CRT scanline visual effect
- `background.gdshader` - Animated background

### Game Systems

**Card Types**: Hearts (potions/healing), Diamonds (weapons), Spades/Clubs (monsters), Jokers (Trader/Armorer)

**Items** (defined in `ITEM_TYPES` dictionary in main.gd): Scissors, Magnifying Glass, Key, Magic Potion, Shield, Poison, Hourglass, Mirror Shard, Phoenix Feather, Crowbar

**Floors**: Hard mode has 3 floors (Entrance → Great Hall → Dungeon) with 44 cards each. Floor 2 introduces armored monsters (25%), Floor 3 adds powered monsters (15%).

### Audio Architecture
Uses separate audio buses: Master, SFX, Music. SoundManager preloads all effects in a dictionary for pooled playback. Web builds require user interaction to unlock audio.

### Save Data
- `user://castro_save.dat` - Persistent data (unlocks, achievements, best runs)
- `user://save_data.json` - Mid-run saves
- `user://settings.cfg` - User preferences
