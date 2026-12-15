<h1 align="center"><img src=".github/banner.png" alt="DotColors – colored damage numbers per Warlock DoT, an addon for WoW: Forever"></h1>

<p align="center">

[![CurseForge](https://img.shields.io/badge/CurseForge-DotColors-f16436?logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/dotcolors) [![Latest release](https://img.shields.io/github/v/release/RiFrost/DotColors)](https://github.com/RiFrost/DotColors/releases/latest)

</p>

As a Warlock you have several DoTs ticking on the same target, and the default damage numbers all look alike. DotColors replaces them with its own floating numbers and gives every DoT its own color, so you can see at a glance which tick came from which spell.

| Spell | Default color |
|-------|---------------|
| Corruption | purple |
| Bane of Agony | poison green |
| Immolate | orange |
| Siphon Life | teal |
| Lash of Pain (Succubus) | pink |
| Drain Life / Drain Soul | blue |
| Wrack | crimson |

Hits that can't be matched to one of these spells (for example Rain of Fire, Hellfire, Bane of Doom or direct spells like Shadow Bolt) appear as "Other Shadow" or "Other Fire".

> **Status:** early development. Built and tested for Warlocks on WoW: Forever (interface 16001).

## Features

- Own floating damage numbers, one color per DoT
- Numbers appear above the enemy's nameplate, or at a fixed anchor you can move
- Critical hits are shown larger
- Optional spell icon next to each number
- Hides Blizzard's own damage numbers so nothing shows twice
- Options window to change colors, font size, display time, rise height, spacing and position
- Minimap button and an entry in the AddOn menu (puzzle icon at the minimap)

## Installation

1. Download the latest release.
2. Extract the `DotColors` folder into
   `World of Warcraft\_forever_\Interface\AddOns\`
3. Check the folder structure: the file must be at
   `AddOns\DotColors\DotColors.toc`, not one folder deeper.
4. **Restart the game completely.** `/reload` does not pick up newly installed addons.

## Usage

Open the options window by clicking the DotColors button at the edge of the minimap, through the AddOn menu (puzzle icon), or by typing `/dc`. Right-click the minimap button for a preview of all colors; drag it to move it along the edge.

The options window has five pages:

- **General:** where numbers appear, icons, hiding Blizzard's numbers, group mode, minimap button
- **Display:** font size, display time, rise height, spacing between spells, gap between stacked numbers
- **Spells:** tick or untick a spell to show or hide its numbers; click a color to change it, Shift-click for a sample number, right-click to reset it
- **Position:** move the fixed anchor used when no nameplate is visible
- **Statistics:** casts, hits, crit rate, total damage, damage per hit, share of all your damage and, for DoTs, how many of the possible ticks arrived ("ticks used") for each of your spells, saved per character. Hover over a column heading for an explanation. Casts, ticks and crits are counted by DotColors; damage comes from the game's built-in damage meter after each fight, because damage amounts can't be read during combat.

### Commands

| Command | What it does |
|---------|--------------|
| `/dc` | Open or close the options window |
| `/dc test` | Show sample numbers in every color |
| `/dc color <name> <hex>` | Change a color, e.g. `/dc color agony 00ff66` (no arguments: list all) |
| `/dc size <8-48>` | Set the font size |
| `/dc move` | Unlock the fixed anchor to drag it |
| `/dc plates` | Toggle numbers above nameplates |
| `/dc blizz` | Toggle hiding Blizzard's damage numbers (`/dc blizz status` shows details) |
| `/dc minimap` | Show or hide the minimap button |
| `/dc debug` | Write each hit and its detected spell to chat |
| `/dc meter` | Show what the game's damage meter reports for the last fight |
| `/dc reset` | Reset all settings |
| `/dc help` | List all commands |

## How it works

WoW: Forever runs on the modern game client and its addon restrictions. Addons get **no combat log**, and damage amounts are **"secret values"**: an addon may display them, but not read them. So there is no direct way to ask the game which spell caused a damage number.

What addons can still see:

- each damage event on a unit, with its **damage school** (Shadow, Fire, …) and whether it was a crit
- your own **spell casts**

DotColors combines the two. Every DoT ticks at a fixed rhythm after it is cast: Bane of Agony every 2 seconds, Corruption and Immolate every 3 seconds. When a Shadow or Fire hit arrives exactly when a DoT is due to tick, DotColors gives it that DoT's color. Immolate is easy anyway, because it's the only Fire DoT. Your pet's attacks are matched to its casts the same way.

### In groups and instances

The game reports every hit on an enemy, no matter who dealt it. In a group, DotColors would show everybody's damage. So in groups and instances (option "In groups: only my own damage", on by default) it switches to a group mode:

- DotColors shows only hits it matched to your own spells: your DoT ticks, Drain Life / Drain Soul, Wrack and your pet's spells.
- Blizzard's own numbers stay on for your direct hits like Shadow Bolt, because the game shows only your own damage there. Only Blizzard's DoT tick and pet spell numbers stay hidden.
- Ticks must arrive closer to their expected time (0.15 s instead of 0.35 s), so other players' hits rarely take a DoT's color.

## Known limitations

- **Simultaneous ticks:** when two Shadow DoTs tick at exactly the same moment, both numbers appear, but their colors can be swapped.
- **Wrack:** while you channel Wrack, Corruption, Bane of Agony and Siphon Life tick twice as fast and Wrack itself hits every second. With this many Shadow hits close together, colors are swapped more often.
- **Another Warlock on the same target:** the game doesn't say who dealt the damage, so their ticks can be colored as yours. In groups this becomes rare (see below), but a tick that lands within 0.15 s of yours can still take your color.
- **Dungeons:** the game restricts more data inside instances. Detection may be less reliable there.
- **Damage amounts can't be summed or compared**, because they are secret values. Only how they are shown can change.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the code guidelines and commit conventions.
