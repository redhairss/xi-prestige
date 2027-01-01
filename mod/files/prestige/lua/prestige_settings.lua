-- Prestige: every number you may want to change. Restart the server after a change. Updates never overwrite this file
-- (a setting missing from an older copy of it gets its default).
return {
    NEED_LEVEL = 75,                    -- the level a job must reach before it can be prestiged
    JOBS_NEEDED = { 1, 3, 5, 8, 12 },   -- how many jobs must be at that level for Prestige 1, 2, 3, 4 and 5
                                        -- (a job you have prestiged always counts, whatever its level is now)
    -- How fast a prestiged job levels back up (kills, book pages, quests), after Prestige 1, 2, 3, 4 and 5: each run slower
    -- than the last. Only that job, only while it is your main job and under NEED_LEVEL; your other jobs keep the server's
    -- rate. RUN_EXP_MODE picks how the numbers are read:
    --   'share': a share of the server's own rate, so it suits any server (0.40 on a 20x server = 8x, on a 1x server 0.4x)
    --   'fixed': RUN_EXP_RATE's rates as they are (5 = 5x), never faster than the server's own rate
    RUN_EXP_MODE  = 'share',
    RUN_EXP_SHARE = { 0.40, 0.30, 0.25, 0.20, 0.15 },
    RUN_EXP_RATE  = { 8, 6, 5, 4, 3 },
    ALLOW_HARDCORE = false,             -- hardcore, Randomized and Era characters

    MARKS = { 300, 500, 750, 1000, 1500 }, -- Battle Marks for reaching Prestige 1 to 5: the AF Exchange takes them
    -- The AF Exchange, near Emeritus, sells Artifact armor for Battle Marks. On a server with the battle_marks module
    -- that one's own vendors are used instead. false: no vendor, and without that module no marks are paid either.
    AF_VENDOR = true,
    AF_COST = 300,                      -- Battle Marks for an Artifact piece
    AF_PLUS_COST = 750,                 -- and for a +1 piece
    AF_NPC = { name = 'AF Exchange', zone = 'RULUDE_GARDENS', x = 6.24, y = 3.0, z = -8.73, rot = 179 },
    GEAR_BACK = true,                   -- what you wore when you prestiged a job goes back on when it is at NEED_LEVEL again
    TITLE = true,                       -- Prestige 1 on a job gives its "Paragon of <Job> Excellence" title, worn at once
    ANNOUNCE = true,                    -- tell the whole server when someone prestiges
    STARS = { 1, 3, 6, 10, 18 },        -- the stars by your name (Mistglass draws them): how many different jobs you
                                        -- must have prestiged for 1, 2, 3, 4 and 5 stars

    -- Rewards on the way back to 75. Each is reached once per run: Battle Marks, and a boost
    -- for that job that adds up and lasts until the run is done. { } = none.
    -- { level, Battle Marks, { { 'the stat', the amount, 'how it is shown' }, ... } }
    MILESTONES = {
        { 15, 25,  { { 'REGEN', 1, 'Regen +1' }, { 'REFRESH', 1, 'Refresh +1' } } },
        { 30, 50,  { { 'ACC', 5, 'Accuracy +5' }, { 'RACC', 5, 'Ranged Accuracy +5' }, { 'MACC', 5, 'Magic Accuracy +5' } } },
        { 45, 75,  { { 'ATT', 10, 'Attack +10' }, { 'RATT', 10, 'Ranged Attack +10' }, { 'MATT', 5, 'Magic Attack +5' } } },
        { 60, 100, { { 'EXP_BONUS', 15, 'Experience +15%' } } },
    },

    -- Perks: each rank gives its job one point, to put in one of three perks (at most 3 in each). They work only while you
    -- are ON that job, at every level. PERK_RESET: the Battle Marks it costs to take a job's points back (free on a server
    -- without them). PERKS = {} turns them off.
    -- { 'name', 'the stat', { at 1, 2, 3 points }, 'how it is shown', { the numbers shown, when they aren't the same } }
    -- Not stats: KILL_HP, KILL_MP (percent of your most, for a kill worth experience), KILL_TP (1000 = 100%).
    -- 'LOW:<stat>' works while your HP is under half.
    PERK_RESET = 200,
    PERKS = {
        WAR = { { 'Berserker',     'DOUBLE_ATTACK',          { 2, 4, 6 },            'Double Attack +%d%%' },
                { 'Ironhide',      'DMGPHYS',                { -200, -400, -600 },   'Physical damage taken -%d%%', { 2, 4, 6 } },
                { 'Warpath',       'KILL_TP',                { 100, 200, 300 },      'Kills give %d%% TP', { 10, 20, 30 } } },
        MNK = { { 'Stone Fists',   'KICK_ATTACK_RATE',       { 4, 8, 12 },           'Kick Attacks +%d%%' },
                { 'Riposte',       'COUNTER',                { 3, 6, 9 },            'Counter +%d%%' },
                { 'Second Wind',   'KILL_HP',                { 4, 7, 10 },           'Kills give back %d%% HP' } },
        WHM = { { 'Grace',         'CURE_POTENCY',           { 4, 8, 12 },           'Cure potency +%d%%' },
                { 'Quick Prayer',  'CURE_CAST_TIME',         { 5, 10, 15 },          'Cures cast %d%% faster' },
                { 'Wellspring',    'KILL_MP',                { 3, 5, 8 },            'Kills give back %d%% MP' } },
        BLM = { { 'Hexfire',       'MATT',                   { 4, 8, 12 },           'Magic Attack +%d' },
                { 'Swift Runes',   'FASTCAST',               { 4, 7, 10 },           'Fast Cast +%d%%' },
                { 'Soul Siphon',   'KILL_MP',                { 4, 7, 10 },           'Kills give back %d%% MP' } },
        RDM = { { 'Duelist',       'DOUBLE_ATTACK',          { 2, 4, 6 },            'Double Attack +%d%%' },
                { 'Piercing Mind', 'MACC',                   { 4, 8, 12 },           'Magic Accuracy +%d' },
                { 'Lingering',     'ENH_MAGIC_DURATION',     { 10, 20, 30 },         'Enhancing magic lasts %d%% longer' } },
        THF = { { 'Cutthroat',     'CRIT_DMG_INCREASE',      { 4, 8, 12 },           'Critical hit damage +%d%%' },
                { 'Shadowstep',    'EVA',                    { 6, 12, 18 },          'Evasion +%d' },
                { 'Flurry',        'TRIPLE_ATTACK',          { 1, 2, 3 },            'Triple Attack +%d%%' } },
        PLD = { { 'Bulwark',       'SHIELDBLOCKRATE',        { 4, 8, 12 },           'Shield block rate +%d%%' },
                { 'Vow',           'ENMITY',                 { 5, 10, 15 },          'Enmity +%d' },
                { 'Last Stand',    'LOW:DMG',                { -500, -1000, -1500 }, 'Under half HP: damage taken -%d%%', { 5, 10, 15 } } },
        DRK = { { 'Reaper',        'KILL_HP',                { 4, 7, 10 },           'Kills give back %d%% HP' },
                { 'Executioner',   'ALL_WSDMG_ALL_HITS',     { 4, 7, 10 },           'Weapon skill damage +%d%%' },
                { 'Bloodrush',     'LOW:HASTE_ABILITY',      { 500, 1000, 1500 },    'Under half HP: Haste +%d%%', { 5, 10, 15 } } },
        BST = { { 'Feral',         'DOUBLE_ATTACK',          { 2, 4, 6 },            'Double Attack +%d%%' },
                { 'Alpha',         'CHARM_CHANCE',           { 5, 10, 15 },          'Charm chance +%d%%' },
                { 'Thick Hide',    'DMGPHYS',                { -200, -400, -600 },   'Physical damage taken -%d%%', { 2, 4, 6 } } },
        BRD = { { 'Encore',        'SONG_DURATION_BONUS',    { 10, 20, 30 },         'Songs last %d%% longer' },
                { 'Allegro',       'SONG_SPELLCASTING_TIME', { 5, 10, 15 },          'Songs cast %d%% faster' },
                { 'Showstopper',   'KILL_TP',                { 100, 200, 300 },      'Kills give %d%% TP', { 10, 20, 30 } } },
        RNG = { { 'Quickdraw',     'SNAPSHOT',               { 4, 7, 10 },           'Snapshot +%d%%' },
                { 'Double Tap',    'RAPID_SHOT',             { 5, 10, 15 },          'Rapid Shot +%d%%' },
                { 'Scavenger',     'RECYCLE',                { 10, 20, 30 },         'Recycle +%d%%' } },
        SAM = { { 'Deathblow',     'ALL_WSDMG_ALL_HITS',     { 3, 6, 9 },            'Weapon skill damage +%d%%' },
                { 'Persistence',   'ZANSHIN',                { 5, 10, 15 },          'Zanshin +%d%%' },
                { 'Momentum',      'KILL_TP',                { 100, 200, 300 },      'Kills give %d%% TP', { 10, 20, 30 } } },
        NIN = { { 'Twin Fangs',    'DUAL_WIELD',             { 2, 4, 6 },            'Dual Wield +%d%%' },
                { 'Elementalist',  'NIN_NUKE_BONUS_GEAR',    { 5, 10, 15 },          'Ninjutsu Magic Attack +%d' },
                { 'Vanish',        'LOW:EVA',                { 10, 20, 30 },         'Under half HP: Evasion +%d' } },
        DRG = { { 'High Flyer',    'JUMP_ATT_BONUS',         { 6, 12, 18 },          'Jump attack +%d%%' },
                { 'Impale',        'ALL_WSDMG_ALL_HITS',     { 3, 6, 9 },            'Weapon skill damage +%d%%' },
                { 'Dragon Heart',  'KILL_HP',                { 4, 7, 10 },           'Kills give back %d%% HP' } },
        SMN = { { 'Pactbound',     'BP_DELAY',               { 2, 4, 6 },            'Blood Pacts ready %d seconds sooner' },
                { 'Kinship',       'PERPETUATION_REDUCTION', { 1, 2, 3 },            'Avatar upkeep -%d MP' },
                { 'Mana Font',     'KILL_MP',                { 4, 7, 10 },           'Kills give back %d%% MP' } },
        BLU = { { 'Azure Might',   'MATT',                   { 4, 7, 10 },           'Magic Attack +%d' },
                { 'Savagery',      'DOUBLE_ATTACK',          { 2, 4, 6 },            'Double Attack +%d%%' },
                { 'Devour',        'KILL_MP',                { 4, 7, 10 },           'Kills give back %d%% MP' } },
        COR = { { 'High Roller',   'QUICK_DRAW_DMG_PERCENT', { 5, 10, 15 },          'Quick Draw damage +%d%%' },
                { 'Fast Hands',    'SNAPSHOT',               { 4, 7, 10 },           'Snapshot +%d%%' },
                { 'Jackpot',       'KILL_TP',                { 100, 200, 300 },      'Kills give %d%% TP', { 10, 20, 30 } } },
        PUP = { { 'Tuned Up',      'AUTO_MELEE_SKILL',       { 5, 10, 15 },          'Automaton melee skill +%d' },
                { 'Marksman',      'AUTO_RANGED_SKILL',      { 5, 10, 15 },          'Automaton ranged skill +%d' },
                { 'Failsafe',      'LOW:DMG',                { -500, -1000, -1500 }, 'Under half HP: damage taken -%d%%', { 5, 10, 15 } } },
        -- (the optional jobs of Forever v0.5.10: they count only while the launcher has them switched on)
        DNC = { { 'Crowd Pleaser', 'WALTZ_POTENCY',          { 5, 10, 15 },          'Waltzes heal %d%% more' },
                { 'Sure Step',     'STEP_ACCURACY',          { 5, 10, 15 },          'Step accuracy +%d' },
                { 'Ovation',       'KILL_TP',                { 100, 200, 300 },      'Kills give %d%% TP', { 10, 20, 30 } } },
        SCH = { { 'Long Study',    'HELIX_EFFECT',           { 6, 12, 18 },          'Helix damage +%d' },
                { 'Kind Light',    'REGEN_BONUS',            { 2, 4, 6 },            'Your Regen spells heal +%d a tick' },
                { 'Night Reader',  'KILL_MP',                { 4, 7, 10 },           'Kills give back %d%% MP' } },
        GEO = { { 'Deep Roots',    'INDI_DURATION',          { 30, 60, 90 },         'Indi spells last %d seconds longer' },
                { 'Earthshaker',   'MATT',                   { 4, 7, 10 },           'Magic Attack +%d' },
                { 'Ley Line',      'KILL_MP',                { 4, 7, 10 },           'Kills give back %d%% MP' } },
        RUN = { { 'Lasting Ward',  'VALIANCE_VALLATION_DURATION', { 20, 40, 60 },    'Vallation and Valiance last %d seconds longer' },
                { 'Blade Wall',    'INQUARTATA',             { 2, 4, 6 },            'Parry rate +%d%%' },
                { 'Unbroken',      'LOW:DMG',                { -500, -1000, -1500 }, 'Under half HP: damage taken -%d%%', { 5, 10, 15 } } },
        -- Time Mage: only with the Altonis mod
        TIM = { { 'Long Moment',   'ENH_MAGIC_DURATION',     { 10, 20, 30 },         'Enhancing magic lasts %d%% longer' },
                { 'Quick Hand',    'RAPID_SHOT',             { 5, 10, 15 },          'Rapid Shot +%d%%' },
                { 'Double Time',   'DOUBLE_ATTACK',          { 2, 4, 6 },            'Double Attack +%d%%' } },
    },

    -- Job groups: every prestige rank counts for its job's group, and each step a group reaches gives a bonus on ALL your
    -- jobs, always. GROUP_STEPS: { ranks in the group added up, how many different jobs they must come from, Battle Marks }.
    -- bonuses: { 'the stat', 'how it is shown', { at step 1, 2, 3, 4 } }; top: one more at the last step. key: what it is
    -- saved under, so don't change that one. GROUPS = {} turns them off. A job can be in one group or in none.
    GROUP_STEPS = { { 3, 2, 150 }, { 6, 3, 300 }, { 10, 3, 500 }, { 15, 3, 1000 } },
    GROUPS = {
        { key = 'MELEE', name = 'Melee', jobs = { 'WAR', 'MNK', 'THF', 'PLD', 'DRK', 'SAM', 'NIN', 'DRG', 'RUN' },
          bonuses = { { 'ATT', 'Attack +%d', { 5, 10, 15, 20 } } }, top = { 'DOUBLE_ATTACK', 2, 'Double Attack +2%' } },
        { key = 'RANGED', name = 'Ranged and Pets', jobs = { 'RNG', 'COR', 'BST', 'PUP' },
          bonuses = { { 'RATT', 'Ranged Attack +%d', { 5, 10, 15, 20 } } }, top = { 'CRITHITRATE', 2, 'Critical hit rate +2%' } },
        { key = 'SUPPORT', name = 'Support', jobs = { 'WHM', 'RDM', 'BRD', 'DNC', 'GEO', 'TIM' },
          bonuses = { { 'HP', 'Max HP +%d', { 10, 20, 30, 40 } }, { 'MP', 'Max MP +%d', { 10, 20, 30, 40 } } },
          top = { 'ENH_MAGIC_DURATION', 10, 'Enhancing magic lasts 10% longer' } },
        { key = 'NUKE', name = 'Nuke', jobs = { 'BLM', 'SMN', 'BLU', 'SCH' },
          bonuses = { { 'MACC', 'Magic Accuracy +%d', { 2, 4, 6, 8 } } }, top = { 'MAGIC_CRITHITRATE', 2, 'Magic critical hit rate +2%' } },
    },

    -- The rival: an adventurer of your own job, gone wrong, who comes for you while you level a prestiged job back up.
    RIVAL = {
        ON     = true,                         -- false: no rivals for anyone (each player has a switch too: !prestige rival off)
        LEVELS = { { 20, 35 }, { 50, 65 } },   -- one visit in each of these, at a level picked at random
        CHANCE = 6,                            -- once it is due: 1 in this many kills worth experience brings it
        WARN   = 15,                           -- seconds between its warning and its arrival (it waits for your fight to end)
        ABOVE  = 1,                            -- levels above you (the level you fight at)
        HP     = 2.5,                          -- its HP: this many monsters of its level when you are alone,
        HP_EACH = 1.0,                         -- and this much more for each one fighting beside you
        DAMAGE = 110,                          -- its plain hits, in percent of a normal monster's
        GROWS  = { HP = 10, DAMAGE = 5, MOST = 3 }, -- each time it beats you, in percent (counted at most MOST times)
        BACK   = 30,                           -- minutes before it tries again after it beat you or lost your track
        STAYS  = 10,                           -- minutes before it gives up on a fight
        MARKS  = { 75, 125 },                  -- Battle Marks for the first and second win of a run
        REVENGE = 25,                          -- more for each time it had beaten you since your last win (MOST counts here too)
        EXP    = 5,                            -- percent more experience from kills for the rest of the run, for each win
    },

    -- where the NPC stands
    NPC = { name = 'Emeritus', zone = 'RULUDE_GARDENS', x = -6.28, y = 3.0, z = -8.69, rot = 203 },

    -- Which defaults the bonuses below started from. In a file without this line, bonuses you never changed get the 0.4.0
    -- numbers; ones you changed are left alone. Under 3, the four jobs added in 0.5.0 get their defaults where the file says
    -- nothing about them; under 4, so does Time Mage (0.7.0). At 4, everything here is used exactly as written.
    BONUS_SET = 4,

    -- What each job's prestige gives, at Prestige 1 to 5. It works on ALL your jobs, always.
    -- { 'the stat (scripts/enum/mod.codegen.lua)', 'how it is shown', { P1, P2, P3, P4, P5 } }
    BONUSES = {
        WAR = { { 'STR',             'STR +%d',                  { 2, 4, 6, 8, 10 } } },
        MNK = { { 'HPP',             'Max HP +%d%%',             { 2, 4, 6, 8, 10 } } },
        WHM = { { 'CURE_POTENCY',    'Cure potency +%d%%',       { 2, 4, 6, 8, 10 } },
                { 'HPHEAL',          'HP while resting +%d',     { 2, 4, 6, 8, 10 } } },
        BLM = { { 'MATT',            'Magic Attack +%d',         { 2, 4, 6, 8, 10 } } },
        RDM = { { 'FASTCAST',        'Fast Cast +%d%%',          { 1, 2, 3, 4, 5 } } },
        THF = { { 'EVA',             'Evasion +%d',              { 3, 6, 9, 12, 15 } },
                { 'TREASURE_HUNTER', 'Treasure Hunter +%d',      { 0, 0, 1, 1, 2 } } },
        PLD = { { 'DEF',             'Defense +%d',              { 10, 20, 30, 40, 60 } } },
        DRK = { { 'ATT',             'Attack +%d',               { 5, 10, 15, 20, 25 } } },
        BST = { { 'VIT',             'VIT +%d',                  { 2, 4, 6, 8, 10 } },
                { 'HP',              'Max HP +%d',               { 10, 20, 30, 40, 50 } } },
        BRD = { { 'MEVA',            'Magic Evasion +%d',        { 5, 10, 15, 20, 25 } } },
        RNG = { { 'RACC',            'Ranged Accuracy +%d',      { 3, 6, 9, 12, 15 } },
                { 'CRITHITRATE',     'Critical hit rate +%d%%',  { 1, 1, 1, 2, 2 } } },
        SAM = { { 'STORETP',         'Store TP +%d',             { 2, 4, 6, 8, 10 } } },
        NIN = { { 'SUBTLE_BLOW',     'Subtle Blow +%d',          { 2, 4, 6, 8, 10 } },
                { 'DEX',             'DEX +%d',                  { 1, 2, 3, 4, 6 } } },
        DRG = { { 'ACC',             'Accuracy +%d',             { 3, 6, 9, 12, 15 } } },
        SMN = { { 'MPP',             'Max MP +%d%%',             { 2, 4, 6, 8, 10 } } },
        BLU = { { 'INT',             'INT +%d',                  { 2, 3, 4, 6, 8 } },
                { 'MND',             'MND +%d',                  { 2, 3, 4, 6, 8 } } },
        COR = { { 'EXP_BONUS',       'Experience +%d%%',         { 2, 4, 6, 8, 10 } } },
        PUP = { { 'REGEN',           'Regen +%d',                { 1, 1, 2, 2, 3 } } },
        DNC = { { 'AGI',             'AGI +%d',                  { 2, 4, 6, 8, 10 } },
                { 'CHR',             'CHR +%d',                  { 2, 4, 6, 8, 10 } } },
        SCH = { { 'MPHEAL',          'MP while resting +%d',     { 2, 4, 6, 8, 10 } },
                { 'SPELLINTERRUPT',  'Spells interrupted %d%% less', { 3, 6, 9, 12, 15 } } },
        GEO = { { 'MDEF',            'Magic Defense +%d',        { 2, 4, 6, 8, 10 } } },
        RUN = { { 'STATUS_MEVA',     'Resist harmful effects +%d', { 5, 10, 15, 20, 25 } } },
        TIM = { { 'MACC',            'Magic Accuracy +%d',       { 2, 4, 6, 8, 10 } } },   -- (Time Mage: only with Altonis)
    },

    -- The capstone: one more bonus a job gives at Prestige 5, on every job too.
    -- { 'the stat', the amount as the server counts it, 'how it is shown' }. RERAISE is not a stat: Reraise always on you,
    -- put back a minute after it is used.
    CAPSTONES = {
        WAR = { 'DOUBLE_ATTACK',        5,    'Double Attack +5%' },
        MNK = { 'COUNTER',              5,    'Counter +5%' },
        WHM = { 'CURE_POTENCY_RCVD',    10,   'Healing received +10%' },
        BLM = { 'MAGIC_CRITHITRATE',    5,    'Magic critical hit rate +5%' },
        RDM = { 'REFRESH',              1,    'Refresh +1' },
        THF = { 'CRITHITRATE',          3,    'Critical hit rate +3%' },
        PLD = { 'DMGPHYS',              -500, 'Physical damage taken -5%' },   -- (in hundredths of a percent)
        DRK = { 'ALL_WSDMG_ALL_HITS',   5,    'Weapon skill damage +5%' },
        BST = { 'MOVE_SPEED_STACKABLE', 8,    'Movement speed +8%' },
        BRD = { 'HASTE_GEAR',           500,  'Haste +5%' },                   -- (in hundredths of a percent)
        RNG = { 'CRIT_DMG_INCREASE',    5,    'Critical hit damage +5%' },
        SAM = { 'REGAIN',               50,   'Regain: +5 TP every 3 seconds' },
        NIN = { 'DMGMAGIC',             -500, 'Magic damage taken -5%' },      -- (in hundredths of a percent)
        DRG = { 'SKILLCHAINDMG',        1000, 'Skillchain damage +10%' },      -- (in hundredths of a percent)
        SMN = { 'CONSERVE_MP',          15,   'Conserve MP +15' },
        BLU = { 'MACC',                 10,   'Magic Accuracy +10' },
        COR = { 'STORETP',              5,    'Store TP +5' },
        PUP = { 'RERAISE',              1,    'Auto-Reraise' },
        DNC = { 'CONSERVE_TP',          10,   'Conserve TP +10' },
        SCH = { 'MAGIC_BURST_BONUS_CAPPED', 5, 'Magic burst damage +5%' },
        GEO = { 'ABSORB_DMG_TO_MP',     5,    '5% of damage taken comes back as MP' },
        RUN = { 'INQUARTATA',           3,    'Parry rate +3%' },
        TIM = { 'SNAPSHOT',             5,    'Snapshot +5%' },   -- (Time Mage: only with Altonis)
    },
}
