# LevelOfCertainty

A standalone interface for Azeroth Survivors Reborn by **Amidamaru**.

**Current source: v0.2.27-alpha** · **[Release downloads](https://github.com/shadywitme-hub/LevelOfCertainty/releases)** · [Gameplay screenshots](https://github.com/shadywitme-hub/LevelOfCertainty/releases/tag/v0.2.19-alpha)

## Features

- Compare damage, DPS and spell contributions in Current and Overall. Reset Current between fights while Overall keeps counting.
- Track spell ranks and both racial abilities with fully visible icons during cooldowns. Cooldown data still informs upgrade recommendations. Hover over the gold **+** during an upgrade choice to see the reasoning behind a suggestion.
- Check character stats and estimated card rarity odds side by side or stacked.
- Track chests, guardian respawns and boss progress.
- Customize player, target, party and boss frames, combat text and minimap shape.
- Move and resize panels, adjust their backgrounds and save your layout.

## Installation

1. Download the desired version's `LevelOfCertainty_*.zip` under **Assets** on the release page.
2. Extract the folder so the file path ends in `Interface/AddOns/LevelOfCertainty/LevelOfCertainty.toc`.
3. Restart Reborn, enable LevelOfCertainty and enter a run. Keep the bundled UI enabled. No other third-party addon is required.

## Alpha limitations

Upgrade suggestions use recent and overall spell performance, available cards and some gear effects. They can be less reliable early in a run or when a card changes how a spell works. Card rarity percentages are estimates based on Luck and level.

## Set up your first run

Use the padlock to unlock a panel, drag it into position and resize it from the corner. Unlock the target frame while targeting an enemy to position the boss preview. Lock the target again to finish.

Click the chart on Current to show Overall. Use **+** on a panel to adjust its background. Click `<>` on Character stats to switch layouts. If the panel needs more room, move it away from neighboring panels first.

| Command | Action |
| --- | --- |
| `/locdps overall` | Toggle Overall |
| `/locdps reset` | Reset Current damage and time |
| `/loc odds` | Toggle estimated rarity odds |
| `/loctext` | Open combat text settings |
| `/locmap round` or `/locmap square` | Choose minimap shape |
| `/locvisual unlock` or `/locvisual lock` | Move or lock chest arrows |
| `/locvisual plates` | Toggle custom nameplates and restore native styling |
| `/locaction` | Toggle the spell tracker |
| `/locframes` | Toggle custom unit frames |
| `/lochud native` or `/lochud auto` | Restore the native HUD or resume automatic hiding |

## Feedback

Please include your class, game mode, addon version and steps to reproduce the issue. For unexpected suggestions, a screenshot of the cards and gold **+** tooltip helps.
