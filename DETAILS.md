# That Lucky Bastard: details

Everything the addon does, page by page, with its commands, options and limits. The [README](README.md) has the short version.

## The breakdown window

- **Per player:** total value, vendor value, share of the run, and how far above or below an equal split they are. Players with the same loot share a place.
- **Per item:** every item with its count and value, grouped by category: epic, blue and green BoE, Bind on Pickup, quest items, profession materials, other, coins, junk. Coins are one sum per player, with no items under it.
- **Item menu:** right-click an item. *Auction price* or *Vendor price* sets its price for every copy in the run. *Ignore* keeps it listed, worth nothing: no value, no item count, no award, no drop in the statistics. For a stack, - and + set how many copies are ignored. *Split with* shares its value equally between the players you tick: it then shows under each of them with their share (1/2, 1/3...). Untick its looter to give it to the others. Copies picked up and roll wins stay with the looter; the value follows the shares, and the Need and Greed value stays with the looter, their share of it (someone given an item never rolled for it). Ignore and Split cover the copies already looted: later copies follow the general rule, so a later copy of a split item shows as a line of its own. These marks are saved with the run and travel in its share code (versions before 0.7.0 read past them; 0.8.0 counts a partly ignored stack in full).
- **Enchanting materials:** dust, essences, shards and crystals (Trade Goods › Enchanting) are ignored as they are looted, by anyone: nearly all come from disenchanting an item already counted. Counted again in the item menu, for the rare one from a chest. They close no bet calls and get no loot notice. Runs looted before 0.8.1 stay as they are. Statistics counted when the run closed keep what they counted.
- **Master loot and Gargul:** a master looter who picks everything up and hands it out later would count for all of it. An item awarded with Gargul, the addon many master looters hand loot out with, counts for who got it instead: one copy is given to the winner, as *Split with* does by hand ("given" on the looter's list, the value with the winner). With Gargul installed, yours as master looter or not, its awards are read as they are made; they reach every Gargul user in the group. Without it, the line Gargul's awarder posts in your group's chat is read (its English wording only). Nothing happens when the winner looted the item themself within ten seconds (handed out from the corpse: the game's loot line already said so), when the winner is not in the run, or when it was awarded for disenchanting. One copy per award: out of a stack, one goes into a line of its own. An award changed or undone in Gargul is followed. An item you split or gave by hand is left alone, and changing one given this way makes it yours to decide. Loot handed out after the run still lands on it, for four hours; statistics counted when the run closed keep what they counted. Reading only: nothing is sent. Options › Loot › *Gargul awards* turns it off; what was given stays. `/tlb report` says whether Gargul was found and how many awards were read.
- **Columns or list:** one column per player (with portraits), or an expandable list. A group of more than five gets columns for its top five by loot, and the others on a *bench* under them: small cards side by side, each with a picture, the name, the award and the loot value one under the other (the options say which). One row of them is shown; it ends with an arrow marked **List**, with the number of players the row had no room for under it, which shows that run as a list without touching the option. At the top of the list its mirror, an arrow marked **Columns**, brings the columns back.
- **Mini mode:** the third layout (Options › Breakdown), in any theme. The window becomes a small one: under its title bar, one card per player with their picture, name, award and total (as far as the options show them), the biggest total first unless another order is chosen. There are no columns, no loot, no footer, and no buttons but the cogwheel beside the cross, which opens the options (in the full window it is at the foot, where the Options button was); the window is exactly as big as its cards: about 570 by 150 for five players, narrower for fewer, with only the dungeon's short name in its title bar (ZF, Mara, KDS, as in the meter). A run of more than five players shows its top five, and the row then ends with an arrow that counts the others and shows the run as a list in the full window, where the Columns arrow leads back. There is no race in mini mode.
- **Need rolls:** Analysis › Rolls has an All | Need switch. Need lists only what was won on Need, with each player's Need wins and what they are worth. Hovering an item shows whether it was won on Need or Greed, and everyone's roll on it.
- **The race:** when you leave a run alive, its columns race for their places (each time you leave it: go back in, and it is run again on the way out). They start side by side in name order. Each player's loot falls into their column, item by item and copy by copy (20 cloth fall as 20 icons), each icon as big as its worth (its area follows its value; cheap ones stay small but visible). A column shows up to 30 copies of one item and 80 pieces in all, the most valuable; the rest still count. First everything but the run's three most valuable items falls, into every column at once, cheapest first, with each player's gold as coins all through (about as many for everyone, since everyone near a corpse gets the same share). Then the three fall one by one into their owners' columns, the third most valuable first, each shown with its name and worth as it lands. Each column's total counts up as its pieces land, and a faint bar behind its pile rises with it (all the way up is the richest player's final total). No place is shown until the last of the three is down; then all the places at once, with a fanfare. Items turn as they fall, and heavy ones land with a thud; coins spin, bounce and settle, with a clink; a tension sound plays under the last three. The piles stay a second and a half, then the race fades out and the run fades in as it is, the columns in their places on the podium. It takes about seven seconds, and a click on the columns skips it; `/tlb race` plays it again for the run on show. It needs one column per player in podium order (both are the defaults) and two players or more with some loot between them; it can be switched off under End of run.
- **Hype (beta):** a second race, louder, to switch on under Options › End of run (off by default; it needs the race). The same loot into the same piles, with captions slammed in over the columns: the dungeon's name and LOOT REVEAL; the first drop thrown in, with a counter on each head; the three best items one by one, each huge on turning rays with its name, its price counting up, a word across it (NOT BAD, NO WAY, WHAT?!) and red arrows on who gets it; a cut to black before the best and a replay after it; the places from the last to the second, the last stamped ROBBED (from three players up, and only when every player has a column); a spotlight and the stamp THAT LUCKY BASTARD on the winner, with confetti; then a flash, and the run as it is. About sixteen seconds; a click skips it, and Sounds silences it. Its fixed words are in Anton (Open Font License), names in the game's own font. As a beta, the switch is saved only once you touch it: a later version may turn it on for everyone who has not.
- **Awards:** when a run ends, each player gets one light-hearted award (revealed one by one where there is no race): the one that fits them best out of about fifty, such as Jackpot, Lion's Share, Fair Share, Loaded Dice, Window Shopper, The Farmer, The Saint or Empty Pockets. The further a player is from normal, the stronger the fit: an average roll of 51 earns nothing, an average of 95 is hard to miss. Every award weighs the same: the most striking fit wins, whichever award it is. Hover an award to see the rule behind it, or click it for the list of all awards.
  - *How many players can have one award:* one in a party of up to five, two in a group of up to ten, three in anything bigger. The second and third are numbered: Hoarder, Hoarder II, Hoarder III. Players with the same score share a place (three players who each rolled a 100 are all Natural 100), and two players with the same score and the same loot share the award whatever the limit.
  - *Moments* are odd things the dice did: Natural 100, Snake Eyes, Heartbreak (lost with 95 or more), Lowball (won with 5 or less), Photo Finish (won by one point), Deja Vu (the same number twice in a row), Hot Streak, Dry Spell, Nemesis and Overkill (a Need win worth under 1s). Hot Streak, Loaded Dice and Cursed Dice only count rolls that were a contest: a win nobody rolled against, or a Greed number against someone's Need, decides nothing. The dice awards need five such rolls and an average far from 50: about 65 (or 36) over 15 rolls, 76 (or 25) over 5.
  - *From WoW lore, and for roles, classes and bosses:* AFK (picked up nothing, rolled on nothing), Hunter Loot (a hunter who won on Need), Need Before Greed (chose Need on two rolls more than the group's average), 50 DKP Minus (lost three rolls more than the group's average), Tank Tax, Healer's Tip and Top DPS (one and a half times the average of their role, two or more of it), Class Act and Class Clown (one and a half times, or half, the average of their class, three or more of it), and Boss's Pet (loot from a boss: one player per boss, one in all in a party; it ranks just above the consolation prizes).
  - *Consolation prizes* go only to players nothing else fits, the best of them first: Collector, Busy Hands, Always Second, Average Joe, Magpie, Boss Magnet, Trash Panda, Leftovers, Booby Prize, Runner-up, First Dibs and Last Call. They score below 0.3, so they never take another award's place. A player left with nothing at all is a Tourist.
- **When you leave:** one thing at a time. The window and its reveal come first; once the reveal is over, the bet's result; then one notice: the streak, or a hint the first few runs. If you leave in a fight, all of it waits for the fight to end (and stays away if you died); open the window yourself meanwhile and the reveal plays then.
- **Under the breakdown:** run time, group loot per hour, a fairness score, any dungeon record the run set, how it compares with your average over the earlier runs there, and the streak it belongs to.
- **Notes:** click the run's date at the foot of the window to write a note: one line of your own (up to 80 letters), shown there, on the solo page and in Statistics. Enter keeps it, Escape lets it go, an empty note removes it. It is kept with the run and never shared.
- **History:** past runs are kept and can be browsed. **Pin** a run and it is never deleted: not by the limit on runs to keep, not by `/tlb clear`. **Delete** removes just the run on show, after asking; `/tlb clear` asks too. **Reprice** puts today's auction prices on the run on show, after asking: for when the auction house wasn't scanned before it (see Prices).

## Farming

- **The farm tracker:** a small strip for farming outside dungeons, alone or in a group. Shift-click the minimap button to open it (or the Farm button, or `/tlb farm`). **Start** begins a farm where you are, named after the zone. The strip shows the clock and its keys, and under them your gold: your total, your coins, your items and your gold per hour. In a group, a switch sits above it: **group**, with the group's total, or **solo**. **Pause** records nothing and stops the clock; **Stop** ends the farm and opens it in the window. Drag the strip to move it; under the mouse, the padlock locks its place and the cross hides it (a farm goes on). It is where you left it, and open if it was, at your next login.
- **Pop-ups:** each item you pick up drops out from under the strip with how many and their worth, stays a moment, then folds back in, and its worth goes into your total. The same item again adds to its line; at most five show at once. Coins you loot rise as small amounts out of your gold, and in a group what the others get rises above the switch. The valuable loot notice still shows, with its own option.
- **Solo in a group:** click the switch above the strip to slide it to **solo**: only your loot is recorded (and only your share of coins), and Stop opens the solo page. Those in the group with nothing recorded yet (no loot, no coins, no roll) leave the farm. Slide it back to take the group in, from then on. The next farm starts the way you left it.
- **Quests:** on a farm, quest rewards count: the items you are handed when you turn a quest in, and its gold, with your coins. Items you buy from a vendor do not.
- **A dungeon on the way:** entering a dungeon (or a raid, recorded or not) sets the farm aside, its clock waiting at the door, and the dungeon's own run starts. When you come out alive, the strip asks **Add <dungeon> and resume?** Yes: the farm goes on, with the dungeon's time on its clock and your share of the dungeon as one line (a small **dungeons** figure on the strip); the rest of the time away, in town or waiting to answer, is a pause. A dungeon nobody looted anything in is not added, and its time is a pause too. No: the farm ends at the dungeon's door. Going back in first (a corpse run, say), the question waits until you are out again; two dungeons before an answer are asked about together. Gold per hour, on the strip, the solo page and in Statistics, leaves the dungeons out, their gold and their time.
- **How a farm ends:** with Stop, or No on the way out of a dungeon. A `/reload` carries on. Logging out, or a disconnect, ends it at the moment you logged out (or at the dungeon's door, if it was set aside); so does logging in on another character. Starting another farm before answering ends the one set aside at the door. Nothing else ends it.
- **After Stop:** alone, the solo page: the time farmed (pauses left out; the time in dungeons, if any), your total, gold per hour against your average and your best in that zone, the best item, your note, and your loot with how many came per hour. A dungeon run done alone gets the same page. In a group, the usual columns, each with that player's time in the group. Farms have no race, awards, bets or Front page (`/tlb race` still plays the race on a group farm).
- **Counted apart:** farms have their own page in Statistics and stay out of the dungeon pages. The people you farm with count on Regulars as farms, not runs; what they loot on a farm counts in none of your comparisons.

## Front page and analysis

Two windows about the run on show, opened from the main window's top row. Each closes again on a second click.

- **Front page:** a mock newspaper written from the run, with a short story for every award. The headline goes to the run's most outstanding award: the one furthest from normal, whoever has it. Opened during a run, it reports on the run so far.
- **Analysis:** three tabs about the run, following the main window from run to run:
  - *Timeline:* a chart of every player's running total through the run, with boss kills marked. You see when someone pulled ahead, and which drop did it.
  - *Rolls:* every roll that was won: the item, the winner, and what everyone else rolled.
  - *Numbers:*
    - *Fairness*, from 0 (one player took everything) to 100 (everyone got the same).
    - *Where the loot came from:* after a boss kill, profession materials, or trash.
    - *Roll luck:* for each player, the rolls they entered, the wins they could expect, and the wins they had.
    - *Streak:* standings over the runs you have done in a row with the same group or in the same dungeon.
    - *At today's prices:* the run re-valued at current auction prices, against the prices recorded at the time.
    - *Award scores:* how well each player fitted each award.
    - A button to **export** the run as text for a spreadsheet.

## Statistics

Tables over all your runs, from the Statistics button beside Options. Click a column title to sort.

- **Dungeons:** per dungeon, the number of runs, average group loot, your average, average time, gold per hour for the group and for you, and average fairness. Sort by "Group / hour" to pick tonight's dungeon.
- **Farms:** by zone, the farms you did there, their time, your loot, your gold per hour, your best per hour (farms of 15 minutes or more) and the item that brought you the most. Switch to **Every farm** for each farm with its time, gold per hour, whether you were alone, and its note; filter by zone or note, click one to open it.
- **Records:** your richest run, best personal haul, biggest single item and fastest run per dungeon.
- **Runs:** every dungeon run that is kept, with time, loot, your share, fairness, top looter and its note. Filter by dungeon, player or note; click a run to open it.
- **Luck:** rolls entered, wins expected and wins had, for you and for everyone you run with, plus average rolls.
- **Regulars:** the people you run with: runs and farms together (counted apart), their loot and yours in those runs, the difference, and the award they had most often in your runs. Every award counts alike.
- **Drops:** per dungeon, every item seen, in how many of your runs, how many of it, its average value, and who got it last.
- **Roles:** how loot shares turn out by role and by class, against an equal share.
- **Find item:** search past runs for an item to see when it dropped and who got it.
- **Awards:** what every award means.
- **Export all runs:** one line per player of every run, as text for a spreadsheet.

## While you play

- **The meter:** a small window like a damage meter, opened with the Meter button or `/tlb meter`. Its title bar is slimmer than the other windows' and names the dungeon the way players do (RFC, SFK, ZF, KDS); Dire Maul, and a dungeon with no common short name, keep their full name. One row per player, the most loot first: the rank, a bar in the class colour as long as the player's loot is next to the leader's, the name, the total and the share. It follows the run in progress as the loot comes in: bars grow to their new length, and rows slide past one another when someone overtakes. Once the run is over, each player's award appears beside the name. With no run going, it shows the run on show in the main window, or the latest. Hover a row for the details, click it to open the run. It can be moved and sized, always to whole rows (the mouse wheel scrolls rows that do not fit); the padlock in its bottom right corner, shown under the mouse, locks its place and size, and the cog beside it opens the meter's options. Escape leaves it open, and it is where you left it, locked and open if it was, at your next login. Each theme draws it its own way: flat bars in Modern, the game's own bars in Classic, a strip of paper in Receipt. Options › Meter sets its look with a slider each: **Bar height**, **Spacing** (between rows; the window keeps as many rows as it had), **Text size** (the rows' text, next to the theme's own), and **Opacity** in three parts, from clear to solid: Background (the window and its title bar), Bars, and Text (names, figures and the title). Tick **Link** at the bracket beside them and the three move as one; ticking it moves nothing by itself. The page also says whether a row shows the rank, the share and the award, and has two boxes for dungeons and raids (not farms, which have their strip): Open on entering (going back in counts), and Close on leaving (alive or dead, loot or none).
- **Live notices:** a small on-screen notice when someone loots something valuable.
- **Bets:** as a dungeon or raid run starts and there are two of you, a small card asks who will be the lucky bastard, the player with the most loot at the end: the group's names, five to a row (a raid group per row), yours among them. Players who join are added until calls close, at the first roll, the first green or better item anyone loots, or the first boss kill. A card for the next run stays until its calls close: the last run's result is then said as a notice. A star marks your call in the windows and the meter. When you leave, once the race is over, the card says whether you called it and how many of your calls were right. **Say it** posts your call, or the result, to the group, only when clicked. The **Bet** button and `/tlb bet` open the card for the run on show.
- **Familiar faces:** a notice when someone you have run with joins your group, with your history together.
- **Tooltips:** one line in the tooltip of a player you have run with (runs together, both your loot, and the award they had most often), and one in the tooltip of an item seen in your runs ("seen in 3 runs, last to ..."). The options say which kinds of item get theirs: epic, blue and green BoE and Bind on Pickup unless you choose otherwise.
- **Streak recap:** when you chain runs with mostly the same group, or in the same dungeon, each starting within half an hour of the one before, the end of a run brings a notice with the standings so far.

## Sharing a run

The **Share** button (or `/tlb share`) shares the run on show, in three ways:

- **A link in chat.** Pick a channel: say, yell, emote, party, raid, raid warning, instance, guild, officer, a channel or community you joined, or a whisper to a player whose full name you type (names are suggested as you type: your group, friends, guild, and the players you have run with). The link goes into your chat box and you send it yourself. Players with the addon click it to see the run; others see plain text. During a fight the game sends nothing: the run comes once the fight is over. Global channels (General, Trade, LocalDefense and the like) are not offered, and links posted there stay plain text.
- **A summary in chat** anyone can read, like a damage meter's report. Choose **Summary** in the Share window, check the lines, and click a channel to post them. A first line names the run, then one line per player, most loot first. Options › Share sets how many players (5 by default) and what the lines show. Emote and raid warning are not offered for a summary.
- **A code.** The run as text to copy out of the game and paste anywhere: about 3,000 to 9,000 characters for a five-player dungeon, and 30,000 to 80,000 for a raid of forty. Anyone with the addon imports it in the **Shared runs** window (`/tlb import`).

A click on a link asks the player who posted it for the run. Their addon sends it back through hidden addon messages, never through chat, at the pace the game allows: a few seconds to about half a minute for a dungeon, a few minutes for a raid. Several players asking at once each get theirs, in turns. It works while they are online, and only for runs they posted a link to.

A code or a link from another player is read as data, never run. Its length is checked first, and one that holds more than a raid could (items, pickups, rolls, bosses) is refused, so a code written to slow the game down is turned away at once.

Runs shared with you keep the prices their owner recorded. The totals and awards are worked out on your side, with your own options (categories shown, auction or vendor prices), so they can differ from what the owner sees. They are listed in the Shared runs window, and among your own runs in the breakdown window, by date, marked "shared by". They count in none of your statistics, records or streaks and cannot be pinned. They are kept up to your number of runs to keep, counted apart from your own runs: importing never costs you a run of yours. Past that number, the ones that arrived first go. A run that came by link from its recorder is only replaced by another link from them, not by a pasted code, and your note on it stays.

## How loot is valued

- **Vendor price** comes from the game.
- **Auction price** comes from TradeSkillMaster if installed (its market value), and from [Auctionator](https://www.curseforge.com/wow/addons/auctionator) otherwise or for an item TradeSkillMaster has no price for. Up to 0.9.5 it was the other way round. Without either, only vendor prices are used.
- **Market value** is the auction price when one is known, and the vendor price otherwise.
- **Price sync:** in a group, players with the addon agree on one auction price per item, so the same loot is worth the same on every screen. TradeSkillMaster's prices come first, its app keeping them the most up to date; then Auctionator's, the most recent first (it tells how old each one is, in days); between two of the same rank, the player whose name comes first. Without a price addon you get the group's prices. Hover an item to see whose price it is, and how old or that it is TSM's. Only prices travel, as hidden addon messages to the group, never chat: Ignore, Split, the categories and the Auction/Vendor choices stay each player's own, so totals still differ where those do. The game lets nothing through during a fight: prices found then go when it ends. A price can change during the run when a more recent one arrives; after the run it stays. Whoever joins late or reloads gets the list from another player, and a price that was missed is said again. Only messages on the group's own channel are read. Junk and bound items are left out. A price more than ten times above or below the one your own price addon gives is set aside: your items keep the price they had, and the item's tooltip says whose price it was. `/tlb sync` says where it stands. Options › Loot › *Sync prices* turns it off: nothing is sent and nothing is taken.
- **Historical or current:** by default a run keeps the auction prices recorded when its loot dropped. With auction prices from *Today* (Options › Loot), your runs are valued at today's prices where there is one. Statistics kept over all runs (dungeons, records, regulars, and how a run compares with your average) count every run the same way, whatever the options: the auction prices recorded (the vendor's where there is none) and every category, hidden ones too. Runs shared with you keep their owner's prices.
- **Reprice:** the button beside Delete makes today's auction prices the recorded ones of the run on show, for good. Items with no price today keep theirs; Ignore, Split and the Auction/Vendor switch stay. On a run still going, prices agreed with your group stay too. Your own runs only, with Auctionator or TradeSkillMaster. Statistics keep what the run added when it closed. Analysis › Numbers says when a run was repriced.
- **Bind on Pickup and quest items** count at vendor price, since they cannot be sold to other players.
- **Junk** (grey items) counts at vendor price by default, since a stray auction listing for a grey means little. Right-click one to pick its auction price instead.
- All loot counts the same, whether it came from a boss, a roll or a profession.
- **Coins** count at face value (since 0.6.1). The game splits a corpse's coins evenly among the group members near it and tells each only their own share, so every group member close enough to be seen is given that same share. Coins you loot alone are yours alone. Coins are not shown on the timeline or in loot by source, nor among the Need wins.
- A **blue dot** next to a value means it is an auction price. An **orange dot** means the item could be auctioned but no price is known, so its vendor price was used. Hover the item for details.
- Prices are recorded when the item is looted and do not change afterwards, except by Reprice and, during the run, by price sync.

## Commands and runs

A run starts automatically when you enter a dungeon (and raids, if enabled). The window opens by itself when you leave the dungeon alive, as a summary of the run, and can be opened at any time:

| Command | Effect |
| --- | --- |
| `/tlb` | Open or close the window |
| `/tlb help` | The commands, in eight lines |
| `/tlb options` | Open the options |
| `/tlb paper` | The front page of the run on show |
| `/tlb race` | The race again, for the run on show |
| `/tlb analysis` | Its timeline, rolls and numbers (also `/tlb timeline`, `rolls`, `numbers`) |
| `/tlb stats` | Statistics (also `/tlb dungeons`, `farms`, `records`, `runs`, `luck`, `regulars`, `drops`, `roles`) |
| `/tlb search <item name>` | Find an item in past runs |
| `/tlb awards` | What every award means |
| `/tlb export` | The run on show as text for a spreadsheet; `/tlb export all` for every run |
| `/tlb share` | Share the run on show: a link in chat, or a code |
| `/tlb import` | The Shared runs window: import a code, and the runs shared with you |
| `/tlb meter` | The loot meter |
| `/tlb bet` | Your call on the lucky bastard |
| `/tlb theme modern` / `classic` / `receipt` | Change the look |
| `/tlb farm` | The farm tracker |
| `/tlb start` | Start a farm, where you are |
| `/tlb stop` | Stop the farm; with none going, end the dungeon run in progress (asks first) |
| `/tlb pin` | Pin the run on show so that it is never deleted; again to unpin |
| `/tlb delete` | Delete the run on show (asks first; not for a pinned run) |
| `/tlb clear` | Delete all runs except pinned ones, those shared with you included (asks first, saying how many) |
| `/tlb sync` | Price sync: on or off, and how many prices this run has from the group |
| `/tlb capture` | Record raw loot and roll messages, and Gargul's lines in group chat, for troubleshooting |
| `/tlb news` | What's new, again |
| `/tlb welcome` | The first-install welcome, again |
| `/tlb example` | An example run, made up, with its race |
| `/tlb reset windows` | Every window back to where and how big it was at first |
| `/tlb report` | Your version and settings as text, to copy into a bug report |

The minimap button does the same: left-click for the window, right-click for a menu (the breakdown, the meter, the farm tracker, Statistics, Options, What's new), shift-click for the farm tracker, drag to move it.

**Keys:** the game's key bindings list That Lucky Bastard under AddOns: the breakdown window, the meter, the farm tracker, and one key that starts, pauses and resumes a farm.

### Welcome, news and hints

- **Welcome:** the first time the addon is installed, a few seconds after you log in (never in a fight or inside a dungeon), a window of four short pages: what the addon does, with an example run to watch; the theme and the layout, shown live on that run; what opens, shows or sounds by itself; and where to find everything. Skip, Done or the cross end it for good. `/tlb welcome` and Options › About bring it back.
- **What's new:** after an update that has something to show, a dot sits on the minimap button, and the first time you open the window yourself (the button, `/tlb`, a key; not in a fight, not during a run) a window lists what changed, version by version, with a button beside the items that have something to open. It follows your theme. A version of fixes alone brings no list. If you skipped versions you get the last three in one. `/tlb news` and Options › About show it again.
- **Hints:** a short notice the first time something matters, once each: after your first runs (awards, the item menu, Share, Statistics, one per run), your first farm, the first time you open the meter. None before the welcome is over. Options › About switches them off, or shows them all again.
- **An example run** comes with the addon: The Deadmines, made up, with rolls, bosses and coins, its items valued like real loot. The welcome plays it, the empty window offers it ("See an example run"), and `/tlb example` opens it. It is never saved, counted or shared, and is gone at the next login.
- **Report:** `/tlb report` (or Options › About) puts your version, the game's, your theme and layout, the options you changed and a few counts in a box to copy into a bug report. No player's name, item or run is in it.
- **Errors:** when something in the addon fails, it keeps a note of it: the file, the line and what went wrong, for the last ten. One line in your chat window says so, once per session, and the report lists them. The game's own error display gets them as before.
- **Reset windows:** `/tlb reset windows` (or Options › About) puts every window back where and how big it was at first, for one dragged off the screen.

### Starting a new run

- Entering a different dungeon starts a new run.
- Running back in as a ghost after a wipe continues the same run.
- If you leave dead and come back to life outside (a spirit healer, a resurrection), the run is shown as when you leave alive.
- A player who is replaced stays in the run, and so does the replacement: one run, six players. When the group itself is another one (fewer than half the same people), what follows is a new run: at once if it forms while you are inside, and without asking when you come back in with it. Whoever joined in the last two minutes of a run and did nothing in it is left out of it.
- If you come back into the same dungeon within 20 minutes without having died out of it, That Lucky Bastard asks whether it is a new run. Yes moves what came since you arrived to the new run: the loot with its Need and Greed marks, the coins, the bosses and the rolls. Set Options › Runs › Same dungeon to "New run" and it no longer asks.
- If you reset the instance yourself, the run is closed automatically.
- A reload or a short disconnect inside the dungeon continues the run.

## Options

A search box sits over the list of pages: type a word and every option with it in its name or tooltip is listed, a click away. **Basics** comes first: the few choices most players make (theme, layout, what opens or sounds by itself, raids), each also on its own page, and three **presets**: Quiet (nothing opens, shows or sounds by itself), Standard (as installed) and Full show (the meter, bets, notices, hints and sounds all on). **About** comes last: the version, What's new and the welcome again, hints, Reset windows, Report, and the addon's links to copy.

Between them, nine pages, named after what they set:

- **Look:** the theme (Modern, the default, Classic, or Receipt: each player's loot printed on a till receipt), the Modern theme's accent colour (TLB, the addon's teal; Class, your class colour; or Custom, your own, from three sliders or the game's colour picker), the size of every window, amounts as 12g 34s (the default), 12g 34s 56c or 12g, and the minimap button.
- **Breakdown:** the layout (Columns, List or Mini), then the window from top to bottom: the players' picture (3D model of the whole body by default, 2D portrait, class icon or none), their names (as the game shows them, full, or first name only) and their order (Podium, top looter in the middle, by default; loot, role or name, with you first if you like); each player's share, share bar and vendor total; the items' order (value or name), icons, grouping by category and lining up across columns; what the bench shows (picture, award, gold); and the bottom line (run total, run stats).
- **Meter:** what its rows show (rank, share, award), how solid its background is, and whether it opens as a run starts and shuts as you leave. While this page is open, so is the meter.
- **Loot:** auction or vendor prices, auction prices as recorded when looted or as they are today, the addon they come from, which categories to show, whether hidden ones still count, price sync with your group, and Gargul awards (an awarded item counts for who got it).
- **During a run:** the valuable loot notice and its amount (5 gold by default), familiar faces, and bets.
- **End of run:** on leaving a dungeon alive, whether the breakdown opens (if not, the reveal waits for the first time you open it), a line in your chat window that only you see, and the streak recap; awards, the race, Hype (beta), their sounds and a screenshot. **Replay** plays the reveal again for the run on show, as `/tlb race` does.
- **Tooltips:** the line in a player's tooltip, the line in an item's, and the kinds of item that get theirs.
- **Share:** the chat summary: how many players (5 by default, up to 25), the first line (run link, run time, group total) and the player lines (share %, gap to equal split, award), with a preview.
- **Runs:** raid tracking, what happens when you come back into the same dungeon, and how many runs to keep (lowering it asks before deleting).

Every option says what it does under the mouse. One that does nothing as things stand is greyed out, and its tooltip says why in red, such as the share bar in Classic. **Defaults** puts back the page on show or every page, except the number of runs to keep.

## Limitations

- **Range.** The game only reports another player's loot when you are reasonably close to them. Loot picked up far away from you is missed.
- **Not counted:** quest rewards (except on a farm), trades and crafted items.
- **Coins before 0.6.1** were not recorded: older runs count without them, in a dungeon's averages and records too.
- **Trades are invisible.** If someone hands an item on, That Lucky Bastard still counts it for the player who looted it, unless it was awarded with Gargul (see Master loot and Gargul).
- **New figures start now.** The timeline, the roll sheet, roll luck and loot by source rely on details recorded from version 0.2.0 on. Runs recorded before have none of them.
- **Boss loot is a rule of thumb:** whatever was picked up within 90 seconds of a boss kill, profession materials aside.
- **Roll luck counts what the game reports.** A roll nobody won (everyone passed) is not counted, and a roll whose messages you were too far away to receive is missed.
- **Portraits need the player nearby.** The game cannot save them, so a player who is out of sight or gone from the group shows their class icon.
- **3D models are caught while the player is near you,** during the run, and kept until you /reload, so they show when you leave with the group far away. Anyone you were never near shows their class icon. In a raid, only players in sight when the window shows them.
- **3D models play emotes.** In the race each one cheers when one of the three best items lands in their column, then plays their place: the winner dances, the last cries. After it, the winner keeps dancing and the others play their award's emote. With models the race stays on the piles a second longer.
- **Item search and the Runs page only cover the runs that are kept** (300 by default; any number up to unlimited). A finished run takes about 4 to 9 KB in the saved file, where it is kept as one code (the same code sharing uses) with its item names; a raid of forty takes 30 to 90 KB. Kept this way the file has room for thousands of runs. Versions before 0.5.0 cannot read runs saved this way. Dungeon figures, records, regulars, luck, drops and roles are kept separately and are not affected by that limit.
- **People met once (one run or one farm) are forgotten after 90 days.** Regulars would otherwise fill up with strangers from random groups. Drops of junk and common items seen in one run are let go after a month, and who looted an item last is forgotten with the player.
- **Lowering the number of runs to keep asks first,** saying how many runs would go, then deletes them at once. Pinned runs stay.
- **Deleting runs does not change the statistics.** Dungeon figures, regulars, luck, drops and roles are added up when a run is closed, and keep what a deleted run contributed.
- **Fastest run** only compares runs with the most boss kills seen for that dungeon, so an abandoned run cannot take the record.
- **Auction prices are taken as they are.** A rarely traded item with an unrealistic listing can distort a run. Items valued at an auction price carry a blue dot, and an item worth more than half of the run on its own is highlighted in orange. Right-click an item to use its vendor price for that run, or to ignore it.

## Privacy

That Lucky Bastard never sends chat messages on its own. Everything it shows, including the awards, the notices and what it knows about the people you run with, appears only on the screen of the player who has it installed. The exceptions are runs you share yourself: you post a link in chat, or click a channel to post a summary, and when someone with the addon clicks a link, your addon sends them that run, and nothing else, through hidden addon messages. Nothing is ever posted when a run ends or at any other time without your click. One thing does travel by itself, inside your group only: auction prices (the item, its price, the price's age), as hidden addon messages, so that players with the addon value loot alike. They are never chat, carry nothing else, and Options › Loot › *Sync prices* stops them. Those prices are taken on trust: nothing in a message proves a price is real, or who it comes from. A price far from your own price addon's is set aside (see Price sync), but with no price addon you have nothing to compare with and take what your group says. If a price looks wrong, right-click the item for its vendor price, or turn *Sync prices* off. The export and the share code are text you copy yourself; nothing is written anywhere else. Gargul's awards are only read, from Gargul itself or from its line in your group's chat.

## Compatibility

- Built for WoW Forever (interface 16001), which runs on the modern game client.
- Optional: Auctionator or TradeSkillMaster for auction prices; Gargul, for loot a master looter hands out.
- English interface text only. Loot detection uses the game's own message formats and is not tied to English, but other languages have not been tested.

## Data

Runs, statistics and settings are saved account-wide in `WTF\Account\<account>\SavedVariables\ThatLuckyBastard.lua`. The game writes this file on logout and on `/reload`.

## Coming from FairShare

Versions up to 0.2.2 were called FairShare. To move over:

1. Delete the old `FairShare` folder from `Interface\AddOns`, and install `ThatLuckyBastard`.
2. To keep your runs, close the game first. In `WTF\Account\<account>\SavedVariables`, copy `FairShare.lua` to `ThatLuckyBastard.lua`, open the copy, and change `FairShareDB` on its first line to `ThatLuckyBastardDB`.

The commands changed with the name: `/fs` is now `/tlb`.

## Example data

One example run comes with the addon itself (see Welcome, news and hints). `ThatLuckyBastard_Example` is an optional test addon, found in the source repository rather than in the download. It adds three made-up runs, with rolls, boss kills and coins, so every window can be tried without running a dungeon. Its runs are never saved; disable or delete it to remove them.

## Development

`tests/` holds a small test rig that loads the addon into a real Lua 5.1 engine with stand-ins for the game, plays a dungeon run through its event handlers, and opens every window. It needs Python with the `lupa` package.

```bash
python tools/run_all.py
```

That runs every suite and the static check, as GitHub does at each push (`.github/workflows/tests.yml`). The static check alone:

```bash
python tests/luacheck.py ThatLuckyBastard/*.lua
```

`luacheck.py` compiles every file and fails one that nears Lua's limits (180 of 200 top-level locals, 50 of 60 outside variables in a function) or uses a global name missing from `tests/globals.txt`. The main window is `UI.lua` plus `Receipt`, `Footer`, `Bench`, `Models`, `Columns`, `Race`, `Solo` and `Notes`, loaded in that order and sharing the `ns.Breakdown` table.

Each `tests/test_*.lua` file is a suite, run on its own:

```bash
python tests/run_tests.py ThatLuckyBastard tests/test_ui.lua
```

`tools/build_release.py <version>` builds the release zip from the committed files, and `tools/mutate.py` checks that a test notices when a fix is taken out. `tools/make_logo.py` draws the addon's mark (needs Pillow); the brand colours live at the top of `ThatLuckyBastard/Core.lua`. `tools/make_receipt_edge.py` draws the torn edge of the Receipt theme's receipts, and `tools/make_coin.py` the race's coin, which is our own drawing; `tools/make_hype.py` draws the Hype race's pictures (rays, arrow, ring, stamps, heart, star).

The Receipt theme's typewriter font is Courier Prime, by the Courier Prime Project Authors, under the SIL Open Font License 1.1 (`ThatLuckyBastard/Media/CourierPrime-OFL.txt`).

The rig proves that the code runs and computes the right figures. It cannot show what a window looks like; that still needs the game.
