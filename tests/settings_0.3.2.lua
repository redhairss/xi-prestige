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

    MARKS = { 300, 500, 750, 1000, 1500 }, -- Battle Marks for reaching Prestige 1 to 5. Paid only on a server that has
                                           -- the battle_marks module (otherwise there is nothing to spend them on)
    TITLE = true,                       -- Prestige 1 on a job gives its "Paragon of <Job> Excellence" title, worn at once
    ANNOUNCE = true,                    -- tell the whole server when someone prestiges
    STARS = { 1, 3, 6, 10, 18 },        -- the stars by your name (Mistglass draws them): how many different jobs you
                                        -- must have prestiged for 1, 2, 3, 4 and 5 stars

    -- where the NPC stands
    NPC = { name = 'Emeritus', zone = 'UPPER_JEUNO', x = -96.0, y = 0.0, z = 167.5, rot = 128 },

    -- What each job's prestige gives, at Prestige 1 to 5. It works on ALL your jobs, always.
    -- { 'the stat (scripts/enum/mod.codegen.lua)', 'how it is shown', { P1, P2, P3, P4, P5 } }
    BONUSES = {
        WAR = { { 'STR',             'STR +%d',                  { 1, 2, 3, 4, 6 } } },
        MNK = { { 'HPP',             'Max HP +%d%%',             { 2, 4, 6, 8, 10 } } },
        WHM = { { 'CURE_POTENCY',    'Cure potency +%d%%',       { 2, 4, 6, 8, 10 } } },
        BLM = { { 'MATT',            'Magic Attack +%d',         { 1, 2, 4, 6, 8 } } },
        RDM = { { 'FASTCAST',        'Fast Cast +%d%%',          { 1, 2, 3, 4, 5 } } },
        THF = { { 'EVA',             'Evasion +%d',              { 3, 6, 9, 12, 15 } },
                { 'TREASURE_HUNTER', 'Treasure Hunter +%d',      { 0, 0, 1, 1, 2 } } },
        PLD = { { 'DEF',             'Defense +%d',              { 5, 10, 15, 20, 30 } } },
        DRK = { { 'ATT',             'Attack +%d',               { 5, 10, 15, 20, 25 } } },
        BST = { { 'VIT',             'VIT +%d',                  { 1, 2, 3, 4, 6 } } },
        BRD = { { 'MEVA',            'Magic Evasion +%d',        { 3, 6, 9, 12, 15 } } },
        RNG = { { 'RACC',            'Ranged Accuracy +%d',      { 3, 6, 9, 12, 15 } } },
        SAM = { { 'STORETP',         'Store TP +%d',             { 2, 4, 6, 8, 10 } } },
        NIN = { { 'SUBTLE_BLOW',     'Subtle Blow +%d',          { 2, 4, 6, 8, 10 } } },
        DRG = { { 'ACC',             'Accuracy +%d',             { 3, 6, 9, 12, 15 } } },
        SMN = { { 'MPP',             'Max MP +%d%%',             { 2, 4, 6, 8, 10 } } },
        BLU = { { 'INT',             'INT +%d',                  { 1, 2, 3, 4, 6 } },
                { 'MND',             'MND +%d',                  { 1, 2, 3, 4, 6 } } },
        COR = { { 'EXP_BONUS',       'Experience +%d%%',         { 2, 4, 6, 8, 10 } } },
        PUP = { { 'REGEN',           'Regen +%d',                { 1, 1, 2, 2, 3 } } },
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
        SMN = { 'CONSERVE_MP',          5,    'Conserve MP +5' },
        BLU = { 'MACC',                 10,   'Magic Accuracy +10' },
        COR = { 'STORETP',              5,    'Store TP +5' },
        PUP = { 'RERAISE',              1,    'Auto-Reraise' },
    },
}
