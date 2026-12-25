# Prestige for XI: Forever Offline

Take a job you've brought to 75 back to level 1, and keep a permanent bonus that works on **every** job you play. Five times per job, 18 jobs.

> Version 0.3.2, tested on XI: Forever Offline v0.5.6, v0.5.7, v0.5.8. Played on a live server since 0.2.0. Back up your world before you turn it on.

## How it works

- Talk to **Emeritus** in Upper Jeuno, next to Home Point #1, on the job you want to prestige. First you see everything you'd get: the bonus (and what you have now), Battle Marks, the title, a new star if it gives one, and the EXP rate for the run back to 75. Then you're asked twice before anything happens. There's no undo.
- The job goes back to level 1 and you get its bonus right away, on all your jobs, at every level.
- **Prestige 1 only needs that job at 75.** Higher ranks need more jobs that have reached 75: 3, 5, 8, then 12. A job you've prestiged always counts.
- While you level it back up, experience slows down with each rank (see **Rates** below). Only that job, only while it's your main job; your other jobs keep the server's rate.
- Squad mates aren't part of it: they stay as they are.
- **Runs are timed** in play time. When the job is back at 75 you're told how long the run took and whether it's your best, the server hears about it, and you're told what the next rank needs.

## What each rank gives

- **The job's bonus**, on every job (table below).
- **Battle Marks:** 300, 500, 750, 1,000 and 1,500 for Prestige 1 to 5, on a server that has the `battle_marks` module. Anywhere else this reward is skipped, since there would be nothing to spend them on.
- **A title:** Prestige 1 on a job gives you its "Paragon of ... Excellence" title, and you wear it right away.
- **News:** the whole server hears about it.
- **At Prestige 5, the job's capstone:** one more bonus, on every job.
- **Stars by your name:** one at your first prestiged job, then at 3, 6, 10 and all 18 jobs. Mistglass draws them (below).

| Job | Bonus at Prestige 1 / 2 / 3 / 4 / 5 | Capstone at Prestige 5 |
|---|---|---|
| WAR | STR +1/2/3/4/6 | Double Attack +5% |
| MNK | Max HP +2/4/6/8/10% | Counter +5% |
| WHM | Cure potency +2/4/6/8/10% | Healing received +10% |
| BLM | Magic Attack +1/2/4/6/8 | Magic critical hit rate +5% |
| RDM | Fast Cast +1/2/3/4/5% | Refresh +1 |
| THF | Evasion +3/6/9/12/15, Treasure Hunter +0/0/1/1/2 | Critical hit rate +3% |
| PLD | Defense +5/10/15/20/30 | Physical damage taken -5% |
| DRK | Attack +5/10/15/20/25 | Weapon skill damage +5% |
| BST | VIT +1/2/3/4/6 | Movement speed +8% |
| BRD | Magic Evasion +3/6/9/12/15 | Haste +5% |
| RNG | Ranged Accuracy +3/6/9/12/15 | Critical hit damage +5% |
| SAM | Store TP +2/4/6/8/10 | Regain: +5 TP every 3 seconds |
| NIN | Subtle Blow +2/4/6/8/10 | Magic damage taken -5% |
| DRG | Accuracy +3/6/9/12/15 | Skillchain damage +10% |
| SMN | Max MP +2/4/6/8/10% | Conserve MP +5 |
| BLU | INT and MND +1/2/3/4/6 | Magic Accuracy +10 |
| COR | Experience +2/4/6/8/10% | Store TP +5 |
| PUP | Regen +1/1/2/2/3 | Auto-Reraise (put back a minute after it's used) |

All of these numbers are in `server/modules/prestige/lua/prestige_settings.lua`. Restart the server after changing them. Updates keep your copy.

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
- `!prestige bonuses`: what you have
- `!prestige history`: when you reached each rank, how long each run took, your best run, and the run you're on
- `!prestige check`: whether everything Prestige needs is on this server (see **Keeping it working**)
- `!prestige rewards`: what each job gives
- `!prestige page`: open the Mistglass page
- `!setprestige DRK 2` (GM): puts a rank right, without touching levels or paying anything

## Install

In the launcher, with the game closed: **OPTIONS > Mods > Add from GitHub...**, type `redhairss/xi-prestige`, and press OK. It downloads the newest release for your Forever version, checks it, installs it and turns it on. (Or download the zip from [Releases](https://github.com/redhairss/xi-prestige/releases/latest) and use **Add a mod...**.)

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
