🌐 **Available languages:** English | [Português (Brasil)](https://github.com/gutogirardon/Oliven-Survival/blob/main/README-PTBR.md)

# Oliven Survival

A top-down 2D action RPG built with Godot 4.8 and GDScript. Choose a class, venture outside the village to hunt monsters, explore dungeons, and build your character with equipment and passive cards. Attacks are automatic: your job is to position yourself, dodge incoming attacks, and decide which build to bring into battle.

A single-player experience available in Brazilian Portuguese, English, and Spanish. Runs on desktop, web browsers, Android, and iOS, always in landscape mode.

![Battle against the Shattered Guardian, boss of the Oliven Ruins](docs/media/dungeon_boss.gif)

## The Game

### Five Classes

Druid, Sorcerer, Paladin, Knight, and Monk, each with unique weapons, attributes, and starting decks. Three character slots are available.

![Character creation and class selection](docs/media/character_creation.gif)

### Hunting Areas

Twelve hunting areas, ranging from level 1 to 120, with no time limit. Floors become increasingly challenging as you descend, and each area features its own monsters, music, and specialized loot.

- 43 regular monsters and 9 world bosses, all recorded in the bestiary.
- 41 quests, including storyline quests and area-specific tasks.
- Rifts that open during hunts, each with its own rules.

![Hunting in the Oliven Outskirts](docs/media/hunting.gif)

### Dungeons

Three dungeons with ten waves each, featuring different objectives: survive, protect the crystal, purify areas, and hunt elite monsters. The fifth wave features a miniboss, while the tenth introduces a multi-phase boss with ground-telegraphed attacks. Each completed wave improves loot rarity.

### Progression

- **Equipment:** Eight equipment slots, six rarity tiers, equipment sets with bonuses, and unique items dropped by world bosses.
- **Cards:** 74 passive cards dropped by monsters that can be used to build your deck.
- **Blacksmith:** Upgrade, recycle, reforge, enchant, and craft equipment.
- **Village:** Library, merchant, blacksmith, achievement monument, and hunting gate.

## Controls

| Action | Keyboard | Touch |
|---|---|---|
| Movement | WASD or arrow keys | Drag your finger across the screen |
| Interact | E | On-screen button |
| Character | I | On-screen button |
| Journal | J | On-screen button |
| Pause and settings | Esc | On-screen button |

## Getting Started

You will need [Godot 4.8](https://godotengine.org/download).

1. Clone the repository.
2. Import the `project.godot` file into Godot.
3. Press F5 to run the game.

### Web Version

Install the Godot 4.8 export templates (Editor > Manage Export Templates) and run:

```bash
tools/export_web.sh
tools/serve_web.sh
```

The game will be available at `http://localhost:8060`.

### Tests

```bash
tools/run_tests.sh
```

On macOS, the scripts look for Godot in `/Applications`. If Godot is installed elsewhere, specify its path:

```bash
GODOT=/path/to/godot tools/run_tests.sh
```

## Project Structure

```
src/core/         Pure game logic, independent of scenes
src/definitions/  Data definitions (Resources)
src/run/          Gameplay: combat, waves, hunting, bosses, loot
src/village/      Village and NPCs
src/meta/         Characters, progression, and save system
src/ui/           Screens and HUD
src/audio/        Music, ambient audio, and sound effects
data/             Content: monsters, cards, items, areas, quests
assets/           Artwork, sounds, fonts, and translations
tests/            Automated tests (GUT)
```

Game content and balancing are managed through `.tres` files inside `data/`, allowing new monsters, cards, and areas to be created without modifying the source code.

The complete game design is available in [docs/GAME_DESIGN.md](docs/GAME_DESIGN.md), and the architecture is documented in [docs/DEVELOPMENT_PLAN.md](docs/DEVELOPMENT_PLAN.md).

## Development Status

Currently in active development. The entire core gameplay loop is already playable, while account management and authentication are still provisional implementations.

## Credits

- [GUT](https://github.com/bitwes/Gut), used for automated testing, licensed under the MIT License.
- Alegreya Sans and Grenze Gotisch fonts, licensed under the SIL Open Font License.
