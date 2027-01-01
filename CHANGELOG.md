# Changelog

## 0.9.0 (31 December 2026)

- **New: job groups.** Every prestige rank now also counts for its job's group: Melee, Ranged and Pets, Support, or Nuke. Each group has four steps, and each step gives a bonus on every job, plus Battle Marks.
- Ranks of the same job all count, but the steps also need two or three different jobs from the group.
- **Ranks you already have count.** You get the bonuses and marks at your next login.
- `!prestige groups` shows where each group stands and what its next step needs. Emeritus has it under "More...". Your history and the list of what each job gives moved one menu further.
- Your settings file is kept. New settings: `GROUPS` and `GROUP_STEPS` (`GROUPS = {}` turns them off).

## 0.8.0 (31 December 2026)

- **New: your gear comes back.** What you wore when you prestiged a job goes back on when that job is 75 again. Missing pieces are named, and `!prestige gear` tries again. `!prestige gear off` turns it off for you. It works for jobs you prestige from now on.
- **New: race yourself.** At levels 15, 30, 45, 60 and 75 you hear your time, and how it compares with your fastest run of the same rank on any job.
- **New: `!prestige next`** shows which jobs are ready and what the others still need. Emeritus has it under "More...".
- **Better perk reminder:** at login it names all your jobs with unspent points, not only the one you're on. It also reminds you after a job change.
- Your settings file is kept.

## 0.7.1 (30 December 2026)

- Fixed: perks that work under half HP didn't start when you changed jobs without leaving the area. They waited for the next zone line or login. Now they start within a minute.
- Your settings file is kept.

## 0.7.0 (29 December 2026)

- **New: works with the Kingdom of Altonis mod.** Its Time Mage can be prestiged like any other job. It gives Magic Accuracy +2/4/6/8/10 on every job, and Snapshot +5% at Prestige 5. It has three perks and a rival of its own. Thanks to 35Mill_ for picking the bonuses.
- With Altonis on, Dancer, Scholar, Geomancer and Rune Fencer count as open. Altonis opens them itself, and Prestige used to think they were switched off.
- With Altonis on, the AF Exchange doesn't sell Dancer or Scholar armor. Altonis has its own quests for it.
- This passes its tests, but hasn't been played together with Altonis yet. If something is off, please report it.
- Without Altonis nothing changes. Your settings file is kept.

## 0.6.0 (29 December 2026)

- **Emeritus moved to Ru'Lude Gardens**, near Home Point #1, where the NPCs of my other mods stand too. If you gave Emeritus a spot of your own in the settings, it stays there.
- **New: the AF Exchange**, in the same row. It sells Artifact armor for Battle Marks: 300 a piece, 750 for a +1 piece.
- **Battle Marks are now paid on every server.** Before, ranks, milestones and rival wins paid them only where another module was installed, so most players never got any. Marks for ranks you reached before this update aren't paid afterwards.
- Taking a job's perk points back now costs 200 Battle Marks everywhere (it was free on servers without marks).
- Your settings file is kept. New settings: `AF_VENDOR`, `AF_COST`, `AF_PLUS_COST`, `AF_NPC`.

## 0.5.0 (28 December 2026)

- **New: prestige Dancer, Scholar, Geomancer and Rune Fencer**, the optional jobs of Forever v0.5.10. Each has its own bonus, Prestige 5 capstone, three perks and rival. They count only while the launcher has them switched on (RULES > Optional jobs); on older versions nothing changes.
- The stars by your name are unchanged: five stars still takes 18 prestiged jobs, and the new ones count toward it.
- Your settings file is kept, and the new jobs work without adding anything to it.
- The new jobs show on Mistglass's Prestige page from Mistglass 0.29.0. Everything else works with any version.

## 0.4.5 (28 December 2026)

- Supports Forever v0.5.10. Nothing else changed.

## 0.4.4 (27 December 2026)

- **Fixed:** `!prestige page` without the Mistglass add-on filled your chat with raw data. Now it shows where your job stands, as text.

## 0.4.3 (27 December 2026)

- **New: turn your rival off.** `!prestige rival off`, and `!prestige rival on` to bring it back. It's kept for your character, on every job. In co-op everyone has their own switch.
- `!prestige` lists all the commands.

## 0.4.2 (27 December 2026)

- **Works on Forever v0.5.9.** That version makes monsters in a new way, so your rival wouldn't have appeared on it. Still works on v0.5.8.
- Nothing else changed.

## 0.4.1 (26 December 2026)

- **Fixed:** your rival uses special moves. The list of moves it was given isn't one the server knows, so it only had plain hits.

## 0.4.0 (26 December 2026)

- Supports Forever v0.5.8. On v0.5.6 or v0.5.7, stay on 0.3.2.
- **Perks:** every rank gives that job a point to put in one of three perks, like Reaper (kills give back HP), Executioner (weapon skill damage) or Bloodrush (Haste under half HP) on DRK. They work while you're on that job. `!prestige perks`. Ranks you already have count.
- **A rival:** an adventurer of your own job hunts you twice during each run. Beat it for Battle Marks and faster experience; lose and it comes back stronger. `!prestige rival`.
- **Fixed:** Emeritus wears his armor.
- **Rewards on the way back up:** at levels 15, 30, 45 and 60 of every run you get Battle Marks (25, 50, 75, 100) and a boost for that job that lasts until the run is done. Already on a run? What you've passed is given at your next login. `!prestige` shows your boosts and the next reward.
- **Stronger bonuses for the jobs that gave little:** WAR, WHM, BLM, PLD, BST, BRD, RNG, NIN and BLU, and SMN's capstone (Conserve MP +15). Nothing got weaker. Your settings file is kept: only numbers you never changed are updated.
- **Fixed:** dying at 75 and dropping to 74 after a finished run no longer slows your experience again, and the server no longer hears "finished a run" a second time.

## 0.3.2 (25 December 2026)

- Supports Forever v0.5.8 as well as v0.5.6 and v0.5.7.
- Nothing changed in how Prestige plays: your ranks, runs and settings carry on.

## 0.3.1 (23 December 2026)

- Supports Forever v0.5.7 as well as v0.5.6.
- The readme explains installing and updating from the launcher with **Add from GitHub...**.
- Nothing changed in how Prestige plays.

## 0.3.0 (22 December 2026)

- **A clearer choice at Emeritus:** before you're asked, you see everything prestiging would give: the bonus (and what you have now), Battle Marks, the title, a new star, and the EXP rate for the run back to 75.
- **Runs are timed** in play time. When the job reaches 75 again, you're told how long the run took and whether it's your best; the server hears about it; and you're told what the next rank needs.
- **`!prestige history`:** when you reached each rank, each run's time, your best run, and the run you're on. Also "My history" at Emeritus.
- **What the next rank needs** in `!prestige`, with your closest jobs: "Prestige 2 of DRK needs 3 jobs at 75: you have 1 (DRK). Closest: THF 70, DRG 49."
- **A self-check** at server start and first log in. Anything missing after a Forever update is named in the log and by `!prestige check`. If prestiging can't work, it pauses instead of half working.
- For Mistglass: run records and a "run finished" message (shown by Mistglass 0.9.2).
- `tools/release.py` makes a Mods page release in one command.

## 0.2.1 (22 December 2026)

- Supports only the Forever version it was tested on (v0.5.6).

## 0.2.0 (22 December 2026)

- First public release: five ranks per job, capstones, Battle Marks, titles, server messages, stars and a page with Mistglass, and run rates as a share of the server's rate.
