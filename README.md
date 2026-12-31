<img src="https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/media/logo.png" alt="" width="96" align="right">

# That Lucky Bastard

A World of Warcraft addon for **WoW Forever** that shows who got what in a dungeon run, and who got lucky.

It records what every player in your group loots, puts a gold value on it, and shows the result when you leave the dungeon. It never sends a chat message on its own: what it shows stays on your screen unless you share a run.

![The breakdown after a run of The Deadmines](https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/.previews/run.png)

## What you get

- **The breakdown:** each player's total, their share of the run and how far they are from an equal split, with every item they looted.
- **Awards:** one per player when the run ends, out of about fifty: Jackpot, Ninja, Luckiest, Heartbreak, Empty Pockets... In raids an award can go to two or three players. Hover one to see its rule.
- **Need rolls:** Analysis › Rolls shows every roll, or only what was won on Need. Hover an item to see everyone's roll on it.
- **The race:** as you leave, every player's loot falls into their column, each item as big as its worth, the run's three best last. Hype (beta) is a louder one, off until you switch it on.
- **Front page, analysis:** a mock newspaper, and the run's timeline, rolls and numbers, each in its own window.
- **Farming:** a small tracker for farming outside dungeons, alone or in a group: a clock, gold per hour, and your loot popping up as it comes. A dungeon on the way can join the farm. Shift-click the minimap button.
- **The meter:** a small window like a damage meter, with a bar per player that grows live as the loot comes in.
- **Statistics:** your dungeons, records, luck, the people you run with and what dropped where, with item search and an export for spreadsheets.
- **While you play:** notices for valuable loot and familiar faces, one line in player and item tooltips, and a bet on the lucky bastard.
- **Sharing:** post a run as a link in chat or as a short summary anyone can read, or copy it as a code to paste anywhere. Players with the addon open links and codes.

| ![The race: each player's loot falls into their column](https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/.previews/race.png) | ![The front page](https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/.previews/paper.png) |
| --- | --- |
| ![The timeline](https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/.previews/timeline.png) | ![The meter](https://raw.githubusercontent.com/Dreskn/ThatLuckyBastard/main/.previews/meter.png) |

## How loot is valued

- Vendor prices come from the game. Auction prices come from TradeSkillMaster or [Auctionator](https://www.curseforge.com/wow/addons/auctionator), if you have one of them.
- In a group, players with the addon agree on one auction price per item, so everyone sees the same values. Hidden messages, never chat; Options › Loot turns it off. A price far from your own price addon's is set aside.
- Bind on Pickup, quest and grey items count at vendor price.
- A blue dot marks an auction price. Right-click an item to switch its price, ignore it, or split it between players.
- Master loot: an item awarded with Gargul counts for who got it, not for the master looter who picked it up.

## Install and use

1. Put the `ThatLuckyBastard` folder in the Forever client's `Interface\AddOns` folder.
2. Restart the game or `/reload` UI.

A run starts when you enter a dungeon, and the window opens when you leave it alive.

| Command | Effect |
| --- | --- |
| `/tlb` | Open or close the window |
| `/tlb options` | Open the options |
| `/tlb help` | List every command |

The minimap button does the same: left-click for the window, right-click for a menu.

## Good to know

- The game only reports another player's loot when you are close to them. Loot picked up far away is missed.
- Quest rewards (except on a farm), trades and crafted items are not counted.
- Auction prices are taken as they are, so one unrealistic listing can distort a run.
- Built for WoW Forever (interface 16001). The addon's text is in English only.

## Feedback

Found a bug, or have an idea? [Open an issue](https://github.com/Dreskn/ThatLuckyBastard/issues) on GitHub, or leave a comment on the CurseForge page. `/tlb report` gives your version and settings to paste in, with no names in it.

## More

- [Details](https://github.com/Dreskn/ThatLuckyBastard/blob/main/DETAILS.md): every page, option, command and limit.
- [Changelog](https://github.com/Dreskn/ThatLuckyBastard/blob/main/CHANGELOG.md)
- [MIT license](https://github.com/Dreskn/ThatLuckyBastard/blob/main/LICENSE)
