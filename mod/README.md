# Prestige for XI: Forever Offline

Take a job you've brought to 75 back to level 1, and keep a permanent bonus that works on **every** job you play. Five times per job, on all 18 jobs, plus Dancer, Scholar, Geomancer and Rune Fencer when your server has them switched on.

> Version 0.9.0, tested on XI: Forever Offline v0.5.8, v0.5.9, v0.5.10. Played on a live server since 0.2.0. What 0.4.0 added (perks, the rival, rewards during a run) passes its tests but is new to live play, so please report anything odd. Back up your world before you turn it on.

## How it works

- Talk to **Emeritus** in Ru'Lude Gardens, near Home Point #1, on the job you want to prestige. First you see everything you'd get: the bonus (and what you have now), Battle Marks, the title, a new star if it gives one, and the EXP rate for the run back to 75. Then you're asked twice before anything happens. There's no undo.
- The job goes back to level 1 and you get its bonus right away, on all your jobs, at every level.
- **Prestige 1 only needs that job at 75.** Higher ranks need more jobs that have reached 75: 3, 5, 8, then 12. A job you've prestiged always counts.
- While you level it back up, experience slows down with each rank (see **Rates** below). Only that job, only while it's your main job; your other jobs keep the server's rate.
- Squad mates aren't part of it: they stay as they are.
- **Runs are timed** in play time. When the job is back at 75 you're told how long the run took and whether it's your best, the server hears about it, and you're told what the next rank needs.

## What each rank gives

- **The job's bonus**, on every job (table below).
- **Battle Marks:** 300, 500, 750, 1,000 and 1,500 for Prestige 1 to 5, which buy Artifact armor from the AF Exchange (below).
- **A title:** Prestige 1 on a job gives you its "Paragon of ... Excellence" title, and you wear it right away.
- **News:** the whole server hears about it.
- **At Prestige 5, the job's capstone:** one more bonus, on every job.
- **Stars by your name:** one at your first prestiged job, then at 3, 6, 10 and 18 jobs. Mistglass draws them (below).

| Job | Bonus at Prestige 1 / 2 / 3 / 4 / 5 | Capstone at Prestige 5 |
|---|---|---|
| WAR | STR +2/4/6/8/10 | Double Attack +5% |
| MNK | Max HP +2/4/6/8/10% | Counter +5% |
| WHM | Cure potency +2/4/6/8/10%, HP while resting +2/4/6/8/10 | Healing received +10% |
| BLM | Magic Attack +2/4/6/8/10 | Magic critical hit rate +5% |
| RDM | Fast Cast +1/2/3/4/5% | Refresh +1 |
| THF | Evasion +3/6/9/12/15, Treasure Hunter +0/0/1/1/2 | Critical hit rate +3% |
| PLD | Defense +10/20/30/40/60 | Physical damage taken -5% |
| DRK | Attack +5/10/15/20/25 | Weapon skill damage +5% |
| BST | VIT +2/4/6/8/10, Max HP +10/20/30/40/50 | Movement speed +8% |
| BRD | Magic Evasion +5/10/15/20/25 | Haste +5% |
| RNG | Ranged Accuracy +3/6/9/12/15, Critical hit rate +1/1/1/2/2% | Critical hit damage +5% |
| SAM | Store TP +2/4/6/8/10 | Regain: +5 TP every 3 seconds |
| NIN | Subtle Blow +2/4/6/8/10, DEX +1/2/3/4/6 | Magic damage taken -5% |
| DRG | Accuracy +3/6/9/12/15 | Skillchain damage +10% |
| SMN | Max MP +2/4/6/8/10% | Conserve MP +15 |
| BLU | INT and MND +2/3/4/6/8 | Magic Accuracy +10 |
| COR | Experience +2/4/6/8/10% | Store TP +5 |
| PUP | Regen +1/1/2/2/3 | Auto-Reraise (put back a minute after it's used) |
| DNC* | AGI and CHR +2/4/6/8/10 | Conserve TP +10 |
| SCH* | MP while resting +2/4/6/8/10, Spells interrupted 3/6/9/12/15% less | Magic burst damage +5% |
| GEO* | Magic Defense +2/4/6/8/10 | 5% of damage taken comes back as MP |
| RUN* | Resist harmful effects +5/10/15/20/25 | Parry rate +3% |
| TIM** | Magic Accuracy +2/4/6/8/10 | Snapshot +5% |

\* The optional jobs of Forever v0.5.10 (RULES > Optional jobs in the launcher). They count only while their switch is on. Switch them off and their ranks are kept, but give nothing until they're back on. They have no Paragon title, because the game has none for them.

\*\* Time Mage comes with the Kingdom of Altonis mod by 35Mill_, and only counts where that mod is on. The four optional jobs are always open there, whatever their switches say, and the AF Exchange leaves out Dancer and Scholar armor, because Altonis has its own quests for it.

All of these numbers are in `server/modules/prestige/lua/prestige_settings.lua`. Restart the server after changing them. Updates keep your copy. (Coming from before 0.4.0: bonuses you never changed get the new numbers by themselves; ones you changed are left alone. To keep the old numbers, add `BONUS_SET = 2,` to your file.)

## Job groups

Every prestige rank also counts for its job's group. Each step a group reaches gives a bonus on **every** job, for good, and Battle Marks once.

| Group | Jobs | Bonus at step 1 / 2 / 3 / 4 | Extra at step 4 |
|---|---|---|---|
| Melee | WAR, MNK, THF, PLD, DRK, SAM, NIN, DRG, RUN | Attack +5/10/15/20 | Double Attack +2% |
| Ranged and Pets | RNG, COR, BST, PUP | Ranged Attack +5/10/15/20 | Critical hit rate +2% |
| Support | WHM, RDM, BRD, DNC, GEO, TIM | Max HP and Max MP +10/20/30/40 | Enhancing magic lasts 10% longer |
| Nuke | BLM, SMN, BLU, SCH | Magic Accuracy +2/4/6/8 | Magic critical hit rate +2% |

| Step | Ranks in the group, added up | From at least | Battle Marks |
|---|---|---|---|
| 1 | 3 | 2 different jobs | 150 |
| 2 | 6 | 3 different jobs | 300 |
| 3 | 10 | 3 different jobs | 500 |
| 4 | 15 | 3 different jobs | 1,000 |

Warrior at Prestige 2 and Monk at Prestige 1 make three ranks from two jobs: step 1 of Melee. `!prestige groups` shows where you stand. Ranks from before 0.9.0 count too. Mistglass shows them on its prestige page from version 0.41.0.

## The AF Exchange

**AF Exchange** stands in the same row as Emeritus in Ru'Lude Gardens and sells Artifact armor for the Battle Marks Prestige pays you: 300 for a piece, 750 for a +1 piece, for any job that has some. You need one free inventory slot, and you can't buy a piece you already have. Artifact weapons still come from their quests, and buying a piece doesn't complete its quest.

The prices, the vendor's place and an off switch are in `prestige_settings.lua` (`AF_COST`, `AF_PLUS_COST`, `AF_NPC`, `AF_VENDOR`). If your server already runs the `battle_marks` module, its own vendors are used and this one stays away.

## Perks

Every rank also gives that job **one perk point**. Put it in one of the job's three perks, up to three points each. With five ranks you can't fill them all, so pick what suits you. Perks work only while you're **on that job**, at any level.

Spend points with `!prestige perks`, or "My perks" at Emeritus. Taking a job's points back costs 200 Battle Marks. Ranks you already have count.

| Job | Perk (1 / 2 / 3 points) | Perk | Perk |
|---|---|---|---|
| WAR | **Berserker**: Double Attack +2/4/6% | **Ironhide**: Physical damage taken -2/4/6% | **Warpath**: Kills give 10/20/30% TP |
| MNK | **Stone Fists**: Kick Attacks +4/8/12% | **Riposte**: Counter +3/6/9% | **Second Wind**: Kills give back 4/7/10% HP |
| WHM | **Grace**: Cure potency +4/8/12% | **Quick Prayer**: Cures cast 5/10/15% faster | **Wellspring**: Kills give back 3/5/8% MP |
| BLM | **Hexfire**: Magic Attack +4/8/12 | **Swift Runes**: Fast Cast +4/7/10% | **Soul Siphon**: Kills give back 4/7/10% MP |
| RDM | **Duelist**: Double Attack +2/4/6% | **Piercing Mind**: Magic Accuracy +4/8/12 | **Lingering**: Enhancing magic lasts 10/20/30% longer |
| THF | **Cutthroat**: Critical hit damage +4/8/12% | **Shadowstep**: Evasion +6/12/18 | **Flurry**: Triple Attack +1/2/3% |
| PLD | **Bulwark**: Shield block rate +4/8/12% | **Vow**: Enmity +5/10/15 | **Last Stand**: Under half HP: damage taken -5/10/15% |
| DRK | **Reaper**: Kills give back 4/7/10% HP | **Executioner**: Weapon skill damage +4/7/10% | **Bloodrush**: Under half HP: Haste +5/10/15% |
| BST | **Feral**: Double Attack +2/4/6% | **Alpha**: Charm chance +5/10/15% | **Thick Hide**: Physical damage taken -2/4/6% |
| BRD | **Encore**: Songs last 10/20/30% longer | **Allegro**: Songs cast 5/10/15% faster | **Showstopper**: Kills give 10/20/30% TP |
| RNG | **Quickdraw**: Snapshot +4/7/10% | **Double Tap**: Rapid Shot +5/10/15% | **Scavenger**: Recycle +10/20/30% |
| SAM | **Deathblow**: Weapon skill damage +3/6/9% | **Persistence**: Zanshin +5/10/15% | **Momentum**: Kills give 10/20/30% TP |
| NIN | **Twin Fangs**: Dual Wield +2/4/6% | **Elementalist**: Ninjutsu Magic Attack +5/10/15 | **Vanish**: Under half HP: Evasion +10/20/30 |
| DRG | **High Flyer**: Jump attack +6/12/18% | **Impale**: Weapon skill damage +3/6/9% | **Dragon Heart**: Kills give back 4/7/10% HP |
| SMN | **Pactbound**: Blood Pacts ready 2/4/6 seconds sooner | **Kinship**: Avatar upkeep -1/2/3 MP | **Mana Font**: Kills give back 4/7/10% MP |
| BLU | **Azure Might**: Magic Attack +4/7/10 | **Savagery**: Double Attack +2/4/6% | **Devour**: Kills give back 4/7/10% MP |
| COR | **High Roller**: Quick Draw damage +5/10/15% | **Fast Hands**: Snapshot +4/7/10% | **Jackpot**: Kills give 10/20/30% TP |
| PUP | **Tuned Up**: Automaton melee skill +5/10/15 | **Marksman**: Automaton ranged skill +5/10/15 | **Failsafe**: Under half HP: damage taken -5/10/15% |
| DNC | **Crowd Pleaser**: Waltzes heal 5/10/15% more | **Sure Step**: Step accuracy +5/10/15 | **Ovation**: Kills give 10/20/30% TP |
| SCH | **Long Study**: Helix damage +6/12/18 | **Kind Light**: Your Regen spells heal +2/4/6 a tick | **Night Reader**: Kills give back 4/7/10% MP |
| GEO | **Deep Roots**: Indi spells last 30/60/90 seconds longer | **Earthshaker**: Magic Attack +4/7/10 | **Ley Line**: Kills give back 4/7/10% MP |
| RUN | **Lasting Ward**: Vallation and Valiance last 20/40/60 seconds longer | **Blade Wall**: Parry rate +2/4/6% | **Unbroken**: Under half HP: damage taken -5/10/15% |

## Your rival

While you level a prestiged job back up, someone is hunting you: an adventurer of your own job, gone wrong, with a name and a face that stay the same.

- It comes **twice a run**, somewhere between levels 20 and 35 and again between 50 and 65, while you're hunting outdoors or in a dungeon. Never in towns, battlefields, instances or Dynamis.
- You're warned first, and it waits for the fight you're in to end.
- It's one level above you and tougher the more people fight beside you. At half health it does something: hits harder, attacks faster, or heals.
- **Win:** 75 Battle Marks the first time and 125 the second, and 5% more experience from kills for the rest of the run.
- **Lose:** it walks away stronger (10% more HP and 5% more damage, up to three times) and tries again later. Beating it then pays 25 marks more for each time it had beaten you, up to three.
- Changing areas or running far away shakes it off for half an hour. That isn't a loss, unless you were knocked out.

`!prestige rival` shows who it is and the score.

**Don't want a rival?** Type `!prestige rival off`. It stays off for your character, on every job, until you type `!prestige rival on`. Without it you don't get its marks and experience, and everything else works the same. Turning it off in the middle of a fight sends it away, but if you're already knocked out, that fight counts as lost. To turn rivals off for the whole server, set `ON = false` under `RIVAL` in the settings; its numbers are there too.

## Rewards on the way back up

Each run has four milestones. Each one pays Battle Marks once and adds a boost for that job. The boosts add up and last until the run is done.

| Level | Battle Marks | Boost for the rest of the run |
|---|---|---|
| 15 | 25 | Regen +1, Refresh +1 |
| 30 | 50 | Accuracy, Ranged Accuracy and Magic Accuracy +5 |
| 45 | 75 | Attack and Ranged Attack +10, Magic Attack +5 |
| 60 | 100 | Experience from kills +15% |

If you're in the middle of a run when you update, you get what you've already passed at your next login. `!prestige` shows your boosts and the next reward. Change them in `MILESTONES` in the settings (`{ }` = none).

## Handy things

- **Your gear comes back.** What you wear when you prestige a job is remembered. When that job is back at 75, it goes back on by itself, once you're not fighting. It has to be in your inventory or a Mog Wardrobe; you're told what's missing, and `!prestige gear` tries again. `!prestige gear off` stops it from happening by itself. For the whole server: `GEAR_BACK = false` in the settings.
- **Race yourself.** At levels 15, 30, 45, 60 and 75 of a run you hear how long it took so far, and how that compares with your fastest finished run **of the same rank**, on any job. (Each rank levels slower, so other ranks wouldn't be fair.) Runs from before 0.8.0 can only be compared at 75.
- **What next?** `!prestige next` lists the jobs that are ready, the ones that wait for more jobs at 75, the ones on their way back, and the closest others. Emeritus has it under "More...".
- **Perk points you forgot.** When you log in you hear about unspent points on all your jobs, and after a job change about that job's.

## Rates

A run (leveling a prestiged job back to 75) gets a share of your server's own EXP rate, smaller each rank:

| Run after | Share of the server's rate | On a 20x server | On a 5x server | On a 1x server |
|---|---|---|---|---|
| Prestige 1 | 40% | 8x | 2x | 0.4x |
| Prestige 2 | 30% | 6x | 1.5x | 0.3x |
| Prestige 3 | 25% | 5x | 1.25x | 0.25x |
| Prestige 4 | 20% | 4x | 1x | 0.2x |
| Prestige 5 | 15% | 3x | 0.75x | 0.15x |

So every server gets the same feel, each run slower than the last, without working out numbers. In the settings, `RUN_EXP_SHARE` holds the shares. If you'd rather set the rates themselves, set `RUN_EXP_MODE = 'fixed'` and put them in `RUN_EXP_RATE` (`{ 8, 6, 5, 4, 3 }` = 8x to 3x); a fixed rate is never faster than the server's own. It covers kills, book and camp pages, quests and missions.

## Mistglass

With the [Mistglass](https://github.com/redhairss/mistglass) UI add-on (0.9.0 or later), type `/mist prestige` once. From then on:

- **Stars under your name**, where the game draws it. Your own name has to be showing: in VanaCore, `nameplates.hideown=0`.
- **A prestige page** (`/mist prestige`, or "My progress" at Emeritus): every job's level, rank, bonus and capstone, your stars and totals, and what the next rank still needs.
- **A banner** when you reach a new rank, and another when you finish a run.
- **Your record** on the page (Mistglass 0.9.2 or later): when the chosen job reached its rank, its best run, and how long the run you're on has taken so far.

Mistglass asks the server with `!prestige mg` and reads the answer out of the chat, so you never see it. Without Mistglass, nothing extra shows up in your chat.

## Commands

- `!prestige`: where your job stands, and what's missing for the next rank
- `!prestige next`: which jobs are ready, and what the others still need
- `!prestige gear`: puts on what you wore before you prestiged this job (`off` / `on`: by itself or not)
- `!prestige bonuses`: what you have
- `!prestige history`: when you reached each rank, how long each run took, your best run, and the run you're on
- `!prestige check`: whether everything Prestige needs is on this server (see **Keeping it working**)
- `!prestige rewards`: what each job gives
- `!prestige perks`: your perks, and spending points
- `!prestige rival`: who is after you, and the score
- `!prestige rival off` / `!prestige rival on`: turns your rival off or on
- `!prestige page`: open the Mistglass page (without Mistglass: where your job stands, as text)
- `!setprestige DRK 2` (GM): puts a rank right, without touching levels or paying anything

## Install

Close the game first. Both ways use the launcher, so there are no files to copy by hand.

**Way 1: from GitHub (easiest)**

1. In the launcher, open **OPTIONS > Mods**.
2. Press **Add from GitHub...**
3. Type `redhairss/xi-prestige` and press OK. The launcher downloads the newest release for your Forever version, checks it, installs it and turns it on.
4. Press **PLAY**.

**Way 2: with the zip**

1. Download the `prestige-...zip` file from [Releases](https://github.com/redhairss/xi-prestige/releases/latest). Don't unzip it.
2. In the launcher, open **OPTIONS > Mods**, press **Add a mod...** and pick the zip.
3. When it asks "Turn it on now?", answer **No**.
4. Find Prestige in the list, press **Turn on**, and say yes to its install script.
5. Press **PLAY**.

If you answered Yes in step 3, the launcher says it's on but hasn't installed it yet. Press **Reapply** on Prestige to finish.

**Updates** come the same way: **Check for mod updates** on the Mods page. After a Forever update that Prestige doesn't list yet, the launcher sets it aside; once a release here supports your version, it goes back in at PLAY. Your ranks are kept the whole time.

It changes no database tables and no program files. If you turn it off, the bonuses stop and your jobs stay at the level they have. Your ranks come back when you turn it on again. (Marks and titles you were given stay yours.)

Playing with any mod on takes the shield off hardcore characters. That's the launcher's own rule. They can't prestige unless you allow it in the settings.

## Keeping it working

XI: Forever Offline changes quickly. Each release lists only the Forever versions it was tested on.

- **A self-check** runs at server start and at the first log in. If an update removed or renamed something Prestige uses, the map server log says exactly what (lines starting `[prestige] self-check:` or `[prestige] PAUSED:`), and so does `!prestige check`.
  - Something prestiging can't do without (like resetting a level): **prestiging pauses**, and Emeritus says so instead of half working. Bonuses you already have keep working where they can.
  - Something only one feature needs (like the slower EXP during a run): that feature is skipped and named in the log; the rest works.
- **Releases:** `python3 tools/release.py --forever v0.5.7 --server <that version's server folder>` runs the tests against it, adds the version to `supports`, and builds the zip, mod.json and SHA256SUMS.txt for the Mods page. Add `--publish` to release it.
- Found a problem? Open an issue on GitHub with your Forever version and the `[prestige]` lines from the map server log.

## For developers

`luajit tests/test_prestige.lua <server folder>` runs the module against a pretend world, using the server's own override code, stat list and experience formula. Other add-ons can use `xi.prestige.rank(player, job)`, `xi.prestige.running(player)`, `xi.prestige.bonuses(player)`, `xi.prestige.stars(player)`, `xi.prestige.runRate(rank)`, `xi.prestige.history(player, job)` and `xi.prestige.nextHint(player)`.

If your server gives new jobs a head start (a warper or NPC that levels a job up for free), have it check `xi.prestige.running(player)` and skip a job that's being re-leveled, or a prestige run can be skipped.

The idea comes from CatsEyeXI's prestige system. The code, NPC and most of the numbers are our own. GPL-3.0.
