-----------------------------------
-- Prestige: start a level 75 job over from level 1 for a permanent bonus on every job. Five times per job.
--
-- The NPC (Emeritus, Ru'Lude Gardens, by Home Point #1) does it, after two questions. !prestige shows where you stand.
-- Each rank also pays Battle Marks, Prestige 1 gives the job's Paragon title, the server hears about it, and Prestige 5
-- adds the job's capstone. Squad mates are not part of it. Numbers: prestige_settings.lua.
--
-- Mistglass (the glass UI add-on) shows a prestige page and stars by your name. It asks with "!prestige mg" and reads
-- the "[MG:P]" lines this sends back, hidden from the chat log; nothing is sent to a player who never asked.
--
-- Run records (0.3.0): PRESTIGE_<JOB>_ON<rank> = when that rank was reached (os.time), PRESTIGE_<JOB>_RUN = the play time
-- (seconds, +1) a run started at, PRESTIGE_<JOB>_T<rank> = how long the run after that rank took, PRESTIGE_<JOB>_BEST =
-- the fastest, PRESTIGE_<JOB>_DONE = the rank whose run is finished,
-- PRESTIGE_<JOB>_PERKS = points in its three perks (three digits), PRESTIGE_<JOB>_RVW / _RVAT / _RVL = the rival's defeats
-- this run, when it is due, and how often it beat you since; PRESTIGE_RIVAL_WON / _LOST = the score of all time, PRESTIGE_RIVAL_OFF = 1: turned off by the player.
-- PRESTIGE_<JOB>_S<level> = this run's time at 15, 30, 45 and 60; PRESTIGE_BR<rank>_<level> = the same of your fastest run of that rank;
-- PRESTIGE_<JOB>_G0 to _G7 = what you wore when you prestiged it (two pieces each), PRESTIGE_<JOB>_GP = 1: still to be put back on,
-- PRESTIGE_GEAR_OFF = 1: not by itself; PRESTIGE_PERK_JOB = the job last looked at for unspent perk points.
-- PRESTIGE_<JOB>_MS = the last milestone reached (rank * 1000 + level). !prestige history shows them; Mistglass gets them as H lines.
--
-- Self-check (0.3.0): at server start and at the first log in, everything this relies on is looked for. Anything
-- missing is named in the map server log; if it is something prestiging needs, prestiging pauses (the NPC says so)
-- instead of half working. Bonuses already earned keep working where they can.
--
-- Kept in char vars: PRESTIGE_<JOB> = 0-5, PRESTIGE_GROUP_<KEY> = the group step paid (and the run records above). Nothing else is saved, and no database or program file is changed: with the
-- mod off the bonuses are gone, your jobs stay at the level they have, and the ranks come back when it is on again.
-- For other add-ons: xi.prestige.rank(player, job), xi.prestige.running(player), xi.prestige.bonuses(player).
-- GPL-3.0
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('prestige')
local S = require('modules/prestige/lua/prestige_settings')

local JOBS = { 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP',
    'DNC', 'SCH', 'GEO', 'RUN' }
local JOB_TITLES = { 'WARRIOR', 'MONK', 'WHITE_MAGE', 'BLACK_MAGE', 'RED_MAGE', 'THIEF', 'PALADIN', 'DARK_KNIGHT', 'BEASTMASTER', 'BARD',
    'RANGER', 'SAMURAI', 'NINJA', 'DRAGOON', 'SUMMONER', 'BLUE_MAGE', 'CORSAIR', 'PUPPETMASTER',
    'DANCER', 'SCHOLAR', 'GEOMANCER', 'RUNE_FENCER' }
-- the Altonis mod adds a job of its own, Time Mage (24; 23 is empty). Only there is xi.job.TIM: looked up each time, as that mod may
-- load after this one
local function timeMage()
    local id = xi.job and tonumber(xi.job.TIM)
    return id and id > 22 and id or nil
end
setmetatable(JOBS, { __index = function(_, job) return job ~= nil and job == timeMage() and 'TIM' or nil end })
setmetatable(JOB_TITLES, { __index = function(_, job) return job ~= nil and job == timeMage() and 'TIME_MAGE' or nil end })

local function lastJob()
    return timeMage() or 22
end

-- every job there is, in order, past the empty number: for job, name in eachJob() do
local function eachJob()
    local job, last = 0, lastJob()
    return function()
        repeat
            job = job + 1
        until JOBS[job] or job > last

        return JOBS[job] and job, JOBS[job]
    end
end

-- the optional jobs (Forever v0.5.10): each pair is a switch in the launcher. Off, or on an older server, they don't exist
local SWITCH = { [19] = 'ENABLE_SCH_DNC', [20] = 'ENABLE_SCH_DNC', [21] = 'ENABLE_GEO_RUN', [22] = 'ENABLE_GEO_RUN' }
local function isOpen(job)
    if not JOBS[job] then
        return false
    elseif not SWITCH[job] or timeMage() then   -- (Altonis opens these four itself and leaves the switches off)
        return true
    end

    local v = xi.settings and xi.settings.main and xi.settings.main[SWITCH[job]]
    return v == true or (type(v) == 'number' and v ~= 0)
end

-- the jobs open on this server, in order: { job id, name }
local function openJobs()
    local out = {}
    for job, name in eachJob() do
        if isOpen(job) then
            out[#out + 1] = { job, name }
        end
    end

    return out
end
local MAX_RANK = 5
local NEED = tonumber(S.NEED_LEVEL) or 75
local STARS = { [0] = '-', '*', '**', '***', '****', '*****' }
-- (settings an older prestige_settings.lua doesn't have)
S.JOBS_NEEDED = S.JOBS_NEEDED or { 1, 3, 5, 8, 12 }
S.MARKS = S.MARKS or { 300, 500, 750, 1000, 1500 }
S.STARS = S.STARS or { 1, 3, 6, 10, 18 }
if S.AF_VENDOR == nil then S.AF_VENDOR = true end
if S.GEAR_BACK == nil then S.GEAR_BACK = true end
S.AF_COST = tonumber(S.AF_COST) or 300
S.AF_PLUS_COST = tonumber(S.AF_PLUS_COST) or 750
S.AF_NPC = S.AF_NPC or { name = 'AF Exchange', zone = 'RULUDE_GARDENS', x = 6.24, y = 3.0, z = -8.73, rot = 179 }
do -- Emeritus stood in Upper Jeuno until 0.6.0: a settings file that still has that spot untouched gets the new one
    local n = S.NPC
    if n == nil or n.zone == 'UPPER_JEUNO' and n.x == -96 and n.y == 0 and n.z == 167.5 then
        S.NPC = { name = n and n.name or 'Emeritus', zone = 'RULUDE_GARDENS', x = -6.28, y = 3.0, z = -8.69, rot = 203 }
    end
end

local ZONE_NAMES = { UPPER_JEUNO = 'Upper Jeuno', RULUDE_GARDENS = 'Ru\'Lude Gardens' }
local function npcPlace()
    local z = tostring(S.NPC.zone)
    if ZONE_NAMES[z] then
        return ZONE_NAMES[z]
    end

    local words = string.gsub(string.lower(z), '_', ' ')
    return (string.gsub(words, '(%a)(%a*)', function(a, b) return string.upper(a) .. b end))
end
S.CAPSTONES = S.CAPSTONES or {}
S.MILESTONES = S.MILESTONES or {
    { 15, 25,  { { 'REGEN', 1, 'Regen +1' }, { 'REFRESH', 1, 'Refresh +1' } } },
    { 30, 50,  { { 'ACC', 5, 'Accuracy +5' }, { 'RACC', 5, 'Ranged Accuracy +5' }, { 'MACC', 5, 'Magic Accuracy +5' } } },
    { 45, 75,  { { 'ATT', 10, 'Attack +10' }, { 'RATT', 10, 'Ranged Attack +10' }, { 'MATT', 5, 'Magic Attack +5' } } },
    { 60, 100, { { 'EXP_BONUS', 15, 'Experience +15%' } } },
}
table.sort(S.MILESTONES, function(a, b) return a[1] < b[1] end)

-- The settings file is never overwritten, so a file from before 0.4.0 (no BONUS_SET) still has the old bonuses. Those that
-- are exactly the old defaults get the new ones; anything its owner changed stays. { old, new }, the same as in the file.
local UPGRADES = {
    WAR = { { { 'STR', 'STR +%d', { 1, 2, 3, 4, 6 } } }, { { 'STR', 'STR +%d', { 2, 4, 6, 8, 10 } } } },
    WHM = { { { 'CURE_POTENCY', 'Cure potency +%d%%', { 2, 4, 6, 8, 10 } } },
        { { 'CURE_POTENCY', 'Cure potency +%d%%', { 2, 4, 6, 8, 10 } }, { 'HPHEAL', 'HP while resting +%d', { 2, 4, 6, 8, 10 } } } },
    BLM = { { { 'MATT', 'Magic Attack +%d', { 1, 2, 4, 6, 8 } } }, { { 'MATT', 'Magic Attack +%d', { 2, 4, 6, 8, 10 } } } },
    PLD = { { { 'DEF', 'Defense +%d', { 5, 10, 15, 20, 30 } } }, { { 'DEF', 'Defense +%d', { 10, 20, 30, 40, 60 } } } },
    BST = { { { 'VIT', 'VIT +%d', { 1, 2, 3, 4, 6 } } },
        { { 'VIT', 'VIT +%d', { 2, 4, 6, 8, 10 } }, { 'HP', 'Max HP +%d', { 10, 20, 30, 40, 50 } } } },
    BRD = { { { 'MEVA', 'Magic Evasion +%d', { 3, 6, 9, 12, 15 } } }, { { 'MEVA', 'Magic Evasion +%d', { 5, 10, 15, 20, 25 } } } },
    RNG = { { { 'RACC', 'Ranged Accuracy +%d', { 3, 6, 9, 12, 15 } } },
        { { 'RACC', 'Ranged Accuracy +%d', { 3, 6, 9, 12, 15 } }, { 'CRITHITRATE', 'Critical hit rate +%d%%', { 1, 1, 1, 2, 2 } } } },
    NIN = { { { 'SUBTLE_BLOW', 'Subtle Blow +%d', { 2, 4, 6, 8, 10 } } },
        { { 'SUBTLE_BLOW', 'Subtle Blow +%d', { 2, 4, 6, 8, 10 } }, { 'DEX', 'DEX +%d', { 1, 2, 3, 4, 6 } } } },
    BLU = { { { 'INT', 'INT +%d', { 1, 2, 3, 4, 6 } }, { 'MND', 'MND +%d', { 1, 2, 3, 4, 6 } } },
        { { 'INT', 'INT +%d', { 2, 3, 4, 6, 8 } }, { 'MND', 'MND +%d', { 2, 3, 4, 6, 8 } } } },
}
local CAP_UPGRADES = { SMN = { { 'CONSERVE_MP', 5, 'Conserve MP +5' }, { 'CONSERVE_MP', 15, 'Conserve MP +15' } } }

local function same(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' then
        return a == b
    end

    for k, v in pairs(a) do
        if not same(v, b[k]) then
            return false
        end
    end

    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end

    return true
end

if S.BONUS_SET == nil then
    for name, u in pairs(UPGRADES) do
        if same(S.BONUSES[name], u[1]) then
            S.BONUSES[name] = u[2]
        end
    end

    for name, u in pairs(CAP_UPGRADES) do
        if same(S.CAPSTONES[name], u[1]) then
            S.CAPSTONES[name] = u[2]
        end
    end
end

-- (perks and the rival, for a settings file from before 0.4.0: the same as in the file)
S.PERK_RESET = S.PERK_RESET or 200
S.PERKS = S.PERKS or {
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
}

-- the four optional jobs, for a settings file from before 0.5.0 (the same as in the file). An empty list stays off.
if (tonumber(S.BONUS_SET) or 1) < 3 then
    local function add(to, new)
        for name, v in pairs(next(to) and new or {}) do
            if to[name] == nil then
                to[name] = v
            end
        end
    end

    add(S.PERKS, {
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
    })
    add(S.BONUSES, {
        DNC = { { 'AGI',             'AGI +%d',                  { 2, 4, 6, 8, 10 } },
                { 'CHR',             'CHR +%d',                  { 2, 4, 6, 8, 10 } } },
        SCH = { { 'MPHEAL',          'MP while resting +%d',     { 2, 4, 6, 8, 10 } },
                { 'SPELLINTERRUPT',  'Spells interrupted %d%% less', { 3, 6, 9, 12, 15 } } },
        GEO = { { 'MDEF',            'Magic Defense +%d',        { 2, 4, 6, 8, 10 } } },
        RUN = { { 'STATUS_MEVA',     'Resist harmful effects +%d', { 5, 10, 15, 20, 25 } } },
    })
    add(S.CAPSTONES, {
        DNC = { 'CONSERVE_TP',          10,   'Conserve TP +10' },
        SCH = { 'MAGIC_BURST_BONUS_CAPPED', 5, 'Magic burst damage +5%' },
        GEO = { 'ABSORB_DMG_TO_MP',     5,    '5% of damage taken comes back as MP' },
        RUN = { 'INQUARTATA',           3,    'Parry rate +3%' },
    })
end

-- the Time Mage of the Altonis mod, for a settings file from before 0.7.0 (the same as in the file). An empty list stays off.
if (tonumber(S.BONUS_SET) or 1) < 4 then
    for list, new in pairs({
        PERKS     = { { 'Long Moment', 'ENH_MAGIC_DURATION', { 10, 20, 30 }, 'Enhancing magic lasts %d%% longer' },
                      { 'Quick Hand',  'RAPID_SHOT',         { 5, 10, 15 },  'Rapid Shot +%d%%' },
                      { 'Double Time', 'DOUBLE_ATTACK',      { 2, 4, 6 },    'Double Attack +%d%%' } },
        BONUSES   = { { 'MACC', 'Magic Accuracy +%d', { 2, 4, 6, 8, 10 } } },
        CAPSTONES = { 'SNAPSHOT', 5, 'Snapshot +5%' },
    }) do
        if next(S[list]) and S[list].TIM == nil then
            S[list].TIM = new
        end
    end
end

-- (job groups, for a settings file from before 0.9.0: the same as in the file)
S.GROUP_STEPS = S.GROUP_STEPS or { { 3, 2, 150 }, { 6, 3, 300 }, { 10, 3, 500 }, { 15, 3, 1000 } }
S.GROUPS = S.GROUPS or {
    { key = 'MELEE', name = 'Melee', jobs = { 'WAR', 'MNK', 'THF', 'PLD', 'DRK', 'SAM', 'NIN', 'DRG', 'RUN' },
      bonuses = { { 'ATT', 'Attack +%d', { 5, 10, 15, 20 } } }, top = { 'DOUBLE_ATTACK', 2, 'Double Attack +2%' } },
    { key = 'RANGED', name = 'Ranged and Pets', jobs = { 'RNG', 'COR', 'BST', 'PUP' },
      bonuses = { { 'RATT', 'Ranged Attack +%d', { 5, 10, 15, 20 } } }, top = { 'CRITHITRATE', 2, 'Critical hit rate +2%' } },
    { key = 'SUPPORT', name = 'Support', jobs = { 'WHM', 'RDM', 'BRD', 'DNC', 'GEO', 'TIM' },
      bonuses = { { 'HP', 'Max HP +%d', { 10, 20, 30, 40 } }, { 'MP', 'Max MP +%d', { 10, 20, 30, 40 } } },
      top = { 'ENH_MAGIC_DURATION', 10, 'Enhancing magic lasts 10% longer' } },
    { key = 'NUKE', name = 'Nuke', jobs = { 'BLM', 'SMN', 'BLU', 'SCH' },
      bonuses = { { 'MACC', 'Magic Accuracy +%d', { 2, 4, 6, 8 } } }, top = { 'MAGIC_CRITHITRATE', 2, 'Magic critical hit rate +2%' } },
}

S.RIVAL = S.RIVAL or {
    ON     = true,
    LEVELS = { { 20, 35 }, { 50, 65 } },
    CHANCE = 6,
    WARN   = 15,
    ABOVE  = 1,
    HP     = 2.5,
    HP_EACH = 1.0,
    DAMAGE = 110,
    GROWS  = { HP = 10, DAMAGE = 5, MOST = 3 },
    BACK   = 30,
    STAYS  = 10,
    MARKS  = { 75, 125 },
    REVENGE = 25,
    EXP    = 5,
}

if S.TITLE == nil then S.TITLE = true end
if S.ANNOUNCE == nil then S.ANNOUNCE = true end
local MARKS_VAR = 'XIFO_BATTLE_MARKS'   -- (battle_marks.lua's)

xi.prestige = xi.prestige or {}
local X = xi.prestige
X.VERSION = '0.9.0'

-- the Artifact armor our own AF Exchange sells
local AF = {}
do
    local fine, list = pcall(require, 'modules/prestige/lua/prestige_af')
    if fine and type(list) == 'table' then
        AF = list
    else
        print('[prestige] no AF Exchange: ' .. tostring(list))
    end
end

-- the battle_marks module, with vendors of its own. It says so itself (xi.battleMarks): the server empties its list of modules
-- once they are loaded, so looking there only works while they still are.
X.ownVendors = function()
    if xi.battleMarks then
        return true
    end

    for _, mod in ipairs(xi.module and xi.module.registry or {}) do
        if mod.name == 'battle_marks' and mod.enabled ~= false then
            return true
        end
    end

    return false
end

-- Battle Marks are paid only where something takes them: that module's vendors, or our AF Exchange
X.hasMarks = function()
    return X.ownVendors() or S.AF_VENDOR == true and next(AF) ~= nil
end

local function tell(player, text)
    player:printToPlayer('[Prestige] ' .. text, xi.msg.channel.SYSTEM_3)
end

local function log(text)
    print('[prestige] ' .. text)
end

-----------------------------------
-- self-check
-----------------------------------
-- what prestiging can't do without: a missing one pauses it; the rest only lose one feature each (named in the log)
local NEEDS = { 'mod', 'settings', 'effect', 'objType', 'module', 'msg' }
local PLAYER_NEEDS = { 'getCharVar', 'setCharVar', 'getMainJob', 'getJobLevel', 'setLevel', 'addMod', 'getLocalVar',
    'setLocalVar', 'printToPlayer', 'customMenu', 'timer', 'updateHealth', 'getName', 'isEngaged', 'hasStatusEffect' }
local PLAYER_NICE = { delExp = 'the exp left over is not cleared', printToArea = 'the server-wide message is shown to you only',
    addTitle = 'no title', setTitle = 'the title is not put on', getPlaytime = 'runs are timed by the clock, not play time',
    addStatusEffect = 'no auto-Reraise', recalculateStats = '',
    checkKillCredit = 'every kill counts for perks and the rival', addHP = 'no HP perks', addMP = 'no MP perks',
    addTP = 'no TP perks', equipItem = 'your gear is not put back on', canEquipItem = 'your gear is not put back on',
    getEquipID = 'your gear is not remembered', findItem = 'your gear is not put back on', getHPP = 'no low HP perks', getZone = 'no rival', getXPos = 'no rival' }

local function has(obj, key)
    local ok, v = pcall(function() return obj[key] end)
    return ok and v ~= nil
end

local function find(path)
    local t = _G
    for part in path:gmatch('[^%.]+') do
        if type(t) ~= 'table' and type(t) ~= 'userdata' then
            return nil
        end

        t = t[part]
    end

    return t
end

X.problems = {}   -- what the self-check found missing: { text, pauses }
X.paused = nil    -- why prestiging is paused, when it is

local function problem(text, pauses)
    for _, p in ipairs(X.problems) do
        if p[1] == text then
            return
        end
    end

    X.problems[#X.problems + 1] = { text, pauses }
    print(string.format('[prestige] %s: %s', pauses and 'PAUSED' or 'self-check', text))
    if pauses and not X.paused then
        X.paused = text
    end
end

X.checkServer = function()
    for _, key in ipairs(NEEDS) do
        if type(xi[key]) ~= 'table' then
            problem('xi.' .. key .. ' is missing', true)
        end
    end

    local nice = {
        ['xi.experiencePoints.calculate'] = 'kills give the full rate during a run',
        ['xi.regime.checkRegime'] = 'book and page exp give the full rate during a run',
        ['xi.mob.onMobDeathEx'] = 'camp bonuses give the full rate during a run',
        ['npcUtil.completeQuest'] = 'quest exp gives the full rate during a run',
        ['npcUtil.completeMission'] = 'mission exp gives the full rate during a run',
        ['npcUtil.giveReward'] = 'reward exp gives the full rate during a run',
        ['GetMobByID'] = 'no rival',
        ['DespawnMob'] = 'no rival',
        ['xi.mobMod'] = 'no rival',
        ['GetZone'] = 'Emeritus can\'t be placed (use the commands)',
        ['xi.title'] = 'no titles',
        ['xi.settings.map.EXP_RATE'] = 'the run rate is worked out from 1x',
    }
    for path, loses in pairs(nice) do
        if find(path) == nil then
            problem(path .. ' is missing: ' .. loses, false)
        end
    end

    return #X.problems == 0
end

-- once, at the first log in: the player functions (they can only be looked at on a player)
local playerChecked = false
X.checkPlayer = function(player)
    if playerChecked then
        return
    end

    playerChecked = true
    for _, key in ipairs(PLAYER_NEEDS) do
        if not has(player, key) then
            problem('player:' .. key .. '() is missing', true)
        end
    end

    for key, loses in pairs(PLAYER_NICE) do
        if not has(player, key) and loses ~= '' then
            problem('player:' .. key .. '() is missing: ' .. loses, false)
        end
    end

    if #X.problems == 0 then
        log(string.format('%s self-check: everything it needs is here', X.VERSION))
    end
end

-----------------------------------
-- time
-----------------------------------
-- a run is timed in play time where the server keeps it, else by the clock
local function playClock(player)
    local ok, t = pcall(function() return player:getPlaytime(true) end)
    if ok and tonumber(t) and t > 0 then
        return math.floor(t)
    end

    return os.time()
end

X.duration = function(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
    if h > 0 then
        return string.format('%dh %02dm', h, m)
    end

    return m > 0 and string.format('%dm', m) or 'under a minute'
end

local function day(t)
    return t and t > 0 and os.date('%d %b %Y', t) or nil
end

-- a menu's answer arrives while the menu is still closing: the next step waits a moment
local function later(player, fn)
    player:timer(50, function(p)
        local ok, err = pcall(fn, p)
        if not ok then
            log(tostring(err))
        end
    end)
end

-----------------------------------
-- ranks and bonuses
-----------------------------------
X.rank = function(player, job)
    local name = isOpen(job) and JOBS[job]
    return name and math.max(0, math.min(MAX_RANK, tonumber(player:getCharVar('PRESTIGE_' .. name)) or 0)) or 0
end

-- the run after the job's rank has already reached the level (a level lost to a death later doesn't start it again)
X.finished = function(player, job)
    local name, rank = JOBS[job], X.rank(player, job)
    return rank > 0 and (player:getCharVar('PRESTIGE_' .. name .. '_DONE') == rank
        or player:getCharVar('PRESTIGE_' .. name .. '_T' .. rank) > 0)   -- (finished before _DONE was kept)
end

-- leveling a prestiged job back up now
X.running = function(player)
    local job = player:getMainJob()
    return X.rank(player, job) > 0 and player:getJobLevel(job) < NEED and not X.finished(player, job)
end

local function jobsReady(player)
    local n = 0
    for job in eachJob() do
        if isOpen(job) and (player:getJobLevel(job) >= NEED or X.rank(player, job) > 0) then
            n = n + 1
        end
    end

    return n
end

-- how many different jobs have been prestiged, and the stars that gives
X.prestiged = function(player)
    local n = 0
    for job in eachJob() do
        if X.rank(player, job) > 0 then
            n = n + 1
        end
    end

    return n
end

X.stars = function(player)
    local n, stars = X.prestiged(player), 0
    for i, need in ipairs(S.STARS) do
        if n >= need then
            stars = i
        end
    end

    return stars
end

-----------------------------------
-- job groups: every rank of a job counts for its group, and a group's steps give a bonus on every job
-----------------------------------
-- a step's { ranks, different jobs, marks }; a group with fewer open jobs than that asks for all it has
local function groupNeeds(step, open)
    return tonumber(step[1]) or 0, math.min(tonumber(step[2]) or 1, math.max(1, open)), tonumber(step[3]) or 0
end

-- every group: { group = its settings, ranks = all its jobs' ranks added up, jobs = how many of them are prestiged, open, step }
X.groups = function(player)
    local ids, out = {}, {}
    for job, name in eachJob() do
        ids[name] = isOpen(job) and job or nil
    end

    for _, group in ipairs(S.GROUPS) do
        local g = { group = group, ranks = 0, jobs = 0, open = 0, step = 0, names = {} }
        for _, name in ipairs(group.jobs) do
            if ids[name] then
                local rank = X.rank(player, ids[name])
                g.names[#g.names + 1] = name
                g.open, g.ranks, g.jobs = g.open + 1, g.ranks + rank, g.jobs + (rank > 0 and 1 or 0)
            end
        end

        for i, step in ipairs(S.GROUP_STEPS) do
            local ranks, jobs = groupNeeds(step, g.open)
            if g.step == i - 1 and g.ranks >= ranks and g.jobs >= jobs then
                g.step = i
            end
        end

        if g.open > 0 then
            out[#out + 1] = g
        end
    end

    return out
end

-- a group's bonuses at a step, as { stat, amount, how it is shown }
local function groupGives(group, step)
    local out = {}
    for _, b in ipairs(step > 0 and group.bonuses or {}) do
        local amount = tonumber(b[3][math.min(step, #b[3])]) or 0
        if amount ~= 0 then
            out[#out + 1] = { b[1], amount, string.format(b[2], amount) }
        end
    end

    if group.top and step >= #S.GROUP_STEPS and step > 0 then
        out[#out + 1] = group.top
    end

    return out
end

local function groupText(group, step)
    local words = {}
    for i, b in ipairs(groupGives(group, step)) do
        words[i] = b[3]
    end

    return table.concat(words, ', ')
end

-- what a group's next step still needs, nil when it has them all
local function groupNext(g)
    local step = S.GROUP_STEPS[g.step + 1]
    if not step then
        return nil
    end

    local ranks, jobs = groupNeeds(step, g.open)
    local parts = {}
    if g.ranks < ranks then
        parts[1] = string.format('%d more rank%s', ranks - g.ranks, ranks - g.ranks == 1 and '' or 's')
    end

    if g.jobs < jobs then
        parts[#parts + 1] = string.format('%d more different job%s', jobs - g.jobs, jobs - g.jobs == 1 and '' or 's')
    end

    return table.concat(parts, ' and ')
end

-- the group a job is in, nil for none
local function groupOf(player, job)
    for _, g in ipairs(X.groups(player)) do
        for _, name in ipairs(g.group.jobs) do
            if name == JOBS[job] then
                return g
            end
        end
    end
end

-----------------------------------
-- run records and history
-----------------------------------
local function var(name, what)
    return 'PRESTIGE_' .. (name or 'NONE') .. '_' .. what
end

X.CHECKS = { 15, 30, 45, 60 }

-- { on = { [rank] = os.time }, took = { [rank] = seconds }, best = seconds or 0, run = seconds so far or nil }
X.history = function(player, job)
    local name = JOBS[job]
    local h = { on = {}, took = {}, best = player:getCharVar(var(name, 'BEST')) }
    for rank = 1, MAX_RANK do
        h.on[rank] = player:getCharVar(var(name, 'ON' .. rank))
        h.took[rank] = player:getCharVar(var(name, 'T' .. rank))
    end

    local start = player:getCharVar(var(name, 'RUN'))
    if start > 0 then
        h.run = math.max(0, playClock(player) - (start - 1))
    end

    return h
end

local function startRun(player, job, rank)
    local name = JOBS[job]
    player:setCharVar(var(name, 'ON' .. rank), os.time())
    player:setCharVar(var(name, 'T' .. rank), 0)
    player:setCharVar(var(name, 'DONE'), 0)
    player:setCharVar(var(name, 'MS'), 0)
    player:setCharVar(var(name, 'RVW'), 0)
    player:setCharVar(var(name, 'RVAT'), 0)
    for _, level in ipairs(X.CHECKS) do
        player:setCharVar(var(name, 'S' .. level), 0)
    end

    player:setCharVar(var(name, 'RUN'), playClock(player) + 1)
end

-- Racing yourself: every rank levels slower than the one before, so a run is only compared with your fastest finished
-- run of the same rank, on any job. Returns its seconds and its job's name, or nil.
X.fastest = function(player, rank, notJob)
    local best, who
    for job, name in eachJob() do
        local took = job ~= notJob and player:getCharVar(var(name, 'T' .. rank)) or 0
        if took > 0 and (not best or took < best) then
            best, who = took, name
        end
    end

    return best, who
end

local function raceText(mine, theirs)
    local diff = mine - theirs
    if math.abs(diff) < 60 then
        return 'level with'
    end

    return string.format('%s %s', X.duration(math.abs(diff)), diff < 0 and 'faster than' or 'slower than')
end

-- the time at levels 15, 30, 45 and 60 of a run, against that fastest run
X.split = function(player)
    local job = player:getMainJob()
    local name, rank, level = JOBS[job], X.rank(player, job), player:getJobLevel(job)
    local start = player:getCharVar(var(name, 'RUN'))
    for _, check in ipairs(X.CHECKS) do
        -- (only on the level itself: a run that was past it when this came has no time for it)
        if level == check and start > 0 and player:getCharVar(var(name, 'S' .. check)) == 0 then
            local mine = math.max(1, playClock(player) - (start - 1))
            player:setCharVar(var(name, 'S' .. check), mine)
            local theirs = player:getCharVar(string.format('PRESTIGE_BR%d_%d', rank, check))
            tell(player, string.format('%s level %d after %s of play%s.', name, check, X.duration(mine),
                theirs > 0 and string.format(': %s your fastest Prestige %d run', raceText(mine, theirs), rank) or ''))
        end
    end
end

-- the run of the main job is over when it reaches the level again: its time, and whether it is the best
-- returns the seconds it took (nil when it wasn't timed: a run started before 0.3.0) and the best
local function finishRun(player, job, rank)
    local name = JOBS[job]
    local start = player:getCharVar(var(name, 'RUN'))
    if start <= 0 then
        return nil, player:getCharVar(var(name, 'BEST'))
    end

    local took = math.max(1, playClock(player) - (start - 1))
    player:setCharVar(var(name, 'RUN'), 0)
    player:setCharVar(var(name, 'T' .. rank), took)
    local best = player:getCharVar(var(name, 'BEST'))
    if best == 0 or took < best then
        best = took
        player:setCharVar(var(name, 'BEST'), best)
    end

    return took, best
end

-----------------------------------
-- milestones: rewards on the way back up
-----------------------------------
-- the highest milestone level reached in this run. Kept as rank * 1000 + level, so an older run's never counts.
X.milestone = function(player, job)
    local kept, rank = player:getCharVar(var(JOBS[job], 'MS')), X.rank(player, job)
    return rank > 0 and math.floor(kept / 1000) == rank and kept % 1000 or 0
end

local function boostText(stone)
    local out = {}
    for i, b in ipairs(stone[3] or {}) do
        out[i] = b[3]
    end

    return table.concat(out, ', ')
end

-- what a milestone gives, in words
X.milestoneText = function(stone)
    local parts = {}
    if (tonumber(stone[2]) or 0) > 0 and X.hasMarks() then
        parts[1] = string.format('%d Battle Marks', stone[2])
    end

    local boosts = boostText(stone)
    if boosts ~= '' then
        parts[#parts + 1] = boosts .. ' for this run'
    end

    return table.concat(parts, ' and ')
end

-- the next one of the main job's run, or nil
X.nextMilestone = function(player)
    local at = X.milestone(player, player:getMainJob())
    for _, stone in ipairs(S.MILESTONES) do
        if stone[1] > at and stone[1] < NEED then
            return stone
        end
    end
end

-- pays every milestone the main job has passed and not been paid for (several at once after a big kill, or on a run
-- that began before milestones did)
X.payMilestones = function(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job], X.rank(player, job)
    if not name or rank == 0 or X.finished(player, job) then
        return 0
    end

    local level, at, paid = player:getJobLevel(job), X.milestone(player, job), 0
    for _, stone in ipairs(S.MILESTONES) do
        if stone[1] > at and stone[1] <= level and stone[1] < NEED then
            -- (noted first: an error can cost a reward, never pay it twice)
            player:setCharVar(var(name, 'MS'), rank * 1000 + stone[1])
            local marks = tonumber(stone[2]) or 0
            if marks > 0 and X.hasMarks() then
                player:setCharVar(MARKS_VAR, player:getCharVar(MARKS_VAR) + marks)
            end

            tell(player, string.format('%s level %d on your Prestige %d run: %s.', name, stone[1], rank, X.milestoneText(stone)))
            paid = paid + 1
        end
    end

    return paid
end

-- what the main job's next rank still needs, in a sentence; nil when it is ready or done
X.nextHint = function(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job], X.rank(player, job)
    if not name or rank >= MAX_RANK then
        return nil
    end

    local need = tonumber(S.JOBS_NEEDED[rank + 1]) or #JOBS
    local ready, close = {}, {}
    for j in eachJob() do
        local lv = isOpen(j) and player:getJobLevel(j) or 0
        if lv >= NEED or X.rank(player, j) > 0 then
            ready[#ready + 1] = JOBS[j]
        elseif lv > 1 then
            close[#close + 1] = { JOBS[j], lv }
        end
    end

    local parts = {}
    if #ready < need then
        table.sort(close, function(a, b) return a[2] > b[2] end)
        local near = {}
        for i = 1, math.min(3, #close) do
            near[i] = close[i][1] .. ' ' .. close[i][2]
        end

        parts[#parts + 1] = string.format('%d jobs at %d: you have %d%s', need, NEED, #ready,
            #ready > 0 and ' (' .. table.concat(ready, ', ') .. ')' or '')
        if #near > 0 then
            parts[#parts] = parts[#parts] .. '. Closest: ' .. table.concat(near, ', ')
        end
    end

    if player:getJobLevel(job) < NEED then
        table.insert(parts, 1, string.format('%s back to %d (now %d)', name, NEED, player:getJobLevel(job)))
    end

    if #parts == 0 then
        return nil
    end

    return string.format('Prestige %d of %s needs %s.', rank + 1, name, table.concat(parts, '; and '))
end

-----------------------------------
-- perks: a point for each rank, only for the job that earned it
-----------------------------------
-- the points in each of the job's three perks (kept as three digits). More than its rank gives (a GM lowered it): none.
X.perks = function(player, job)
    local name = JOBS[job]
    if not name or not S.PERKS[name] then
        return { 0, 0, 0 }, 0
    end

    local kept, rank = player:getCharVar(var(name, 'PERKS')), X.rank(player, job)
    local got = { math.floor(kept / 100) % 10, math.floor(kept / 10) % 10, kept % 10 }
    if got[1] + got[2] + got[3] > rank then
        return { 0, 0, 0 }, rank
    end

    return got, rank - got[1] - got[2] - got[3]
end

local PERK_MOST = 3
local function perkText(perk, points)
    points = math.max(1, math.min(PERK_MOST, points))
    return string.format(perk[4], (perk[5] or perk[3])[points])
end

-- a reminder of unspent points: at a log in and when the job is another one than last time, not at every zone line
X.remindPerks = function(player, login)
    local job = player:getMainJob()
    local _, free = X.perks(player, job)
    if login or player:getCharVar('PRESTIGE_PERK_JOB') ~= job then
        if X.prestiged(player) > 0 then
            player:setCharVar('PRESTIGE_PERK_JOB', job)
        end

        if free > 0 then
            tell(player, string.format('%s has %d perk point%s to spend: !prestige perks', JOBS[job], free, free == 1 and '' or 's'))
        end
    end

    if login then
        local others = {}
        for other, name in eachJob() do
            local _, left = X.perks(player, other)
            if other ~= job and left > 0 then
                others[#others + 1] = name .. ' ' .. left
            end
        end

        if #others > 0 then
            tell(player, 'Perk points to spend on your other jobs: ' .. table.concat(others, ', ') .. '.')
        end
    end
end

-- fn(stat or KILL_ word, amount, low HP only) for every perk of the main job that has points
local function eachPerk(player, fn)
    local job = player:getMainJob()
    local list = S.PERKS[JOBS[job]]
    if not list or X.rank(player, job) == 0 then
        return
    end

    local got = X.perks(player, job)
    for i, perk in ipairs(list) do
        if got[i] and got[i] > 0 then
            local stat = perk[2]:match('^LOW:(.+)$')
            fn(stat or perk[2], perk[3][math.min(PERK_MOST, got[i])] or 0, stat ~= nil)
        end
    end
end

local function lowHealth(player)
    local ok, hpp = pcall(function() return player:getHPP() end)
    return ok and tonumber(hpp) and hpp > 0 and hpp < 50
end

-- the rival's defeats in this run (kept as rank * 10 + wins)
X.rivalWins = function(player, job)
    local kept, rank = player:getCharVar(var(JOBS[job], 'RVW')), X.rank(player, job)
    return rank > 0 and math.floor(kept / 10) == rank and kept % 10 or 0
end

-- { [mod id] = amount }: every job's bonus at its rank, the capstones of the jobs at Prestige 5, and the boosts of the run
-- the main job is on
X.bonuses = function(player)
    local out = {}
    for job, name in eachJob() do
        local rank = X.rank(player, job)
        for _, b in ipairs(S.BONUSES[name] or {}) do
            local id = xi.mod[b[1]]
            local amount = rank > 0 and tonumber(b[3][rank]) or 0
            if id and amount ~= 0 then
                out[id] = (out[id] or 0) + amount
            end
        end

        local cap = S.CAPSTONES[name]
        if rank >= MAX_RANK and cap and xi.mod[cap[1]] then
            out[xi.mod[cap[1]]] = (out[xi.mod[cap[1]]] or 0) + (tonumber(cap[2]) or 0)
        end
    end

    for _, g in ipairs(X.groups(player)) do
        for _, b in ipairs(groupGives(g.group, g.step)) do
            local id = xi.mod[b[1]]
            if id then
                out[id] = (out[id] or 0) + (tonumber(b[2]) or 0)
            end
        end
    end

    if X.running(player) then
        local at = X.milestone(player, player:getMainJob())
        for _, stone in ipairs(S.MILESTONES) do
            for _, b in ipairs(stone[1] <= at and stone[3] or {}) do
                local id = xi.mod[b[1]]
                if id then
                    out[id] = (out[id] or 0) + (tonumber(b[2]) or 0)
                end
            end
        end

        local wins, id = X.rivalWins(player, player:getMainJob()), xi.mod.EXP_BONUS
        if wins > 0 and id then
            out[id] = (out[id] or 0) + wins * (tonumber(S.RIVAL.EXP) or 0)
        end
    end

    local low
    eachPerk(player, function(stat, amount, lowOnly)
        if lowOnly and low == nil then
            low = lowHealth(player)
        end

        local id = xi.mod[stat]
        if id and (not lowOnly or low) then
            out[id] = (out[id] or 0) + amount
        end
    end)

    return out
end

-- the capstones that aren't a stat: Reraise (PUP)
local function autoReraise(player)
    for job, name in eachJob() do
        local cap = S.CAPSTONES[name]
        if cap and cap[1] == 'RERAISE' and X.rank(player, job) >= MAX_RANK then
            return true
        end
    end

    return false
end

local allMods = {}
local function note(list)
    for _, b in ipairs(list) do
        if b[1] == 'RERAISE' or b[1]:find('^KILL_') then
            -- (not a stat)
        elseif xi.mod[b[1]] then
            allMods[xi.mod[b[1]]] = true
        else
            log('this server has no stat called ' .. tostring(b[1]) .. ': skipped')
        end
    end
end

for _, list in pairs(S.BONUSES) do
    note(list)
end

for _, cap in pairs(S.CAPSTONES) do
    note({ cap })
end

for _, stone in ipairs(S.MILESTONES) do
    note(stone[3] or {})
end

for _, group in ipairs(S.GROUPS) do
    note(group.bonuses or {})
    note({ group.top })
end

note({ { 'EXP_BONUS' } })
for _, perks in pairs(S.PERKS) do
    for _, perk in ipairs(perks) do
        note({ { (perk[2]:gsub('^LOW:', '')) } })
    end
end

-- What was put on is noted on the entity itself, so it is put on once and only a difference is added later. A new entity
-- (after a zone line) starts clean, notes and stats both.
local function wear(entity, want)
    local changed = false
    for id in pairs(allMods) do
        local key = 'PRESTIGE_MOD_' .. id
        -- (a local var can't be below 0: the amount is kept with 100000 added)
        local had = entity:getLocalVar(key)
        had = had == 0 and 0 or had - 100000
        local diff = (want[id] or 0) - had
        if diff ~= 0 then
            entity:addMod(id, diff)
            entity:setLocalVar(key, (want[id] or 0) == 0 and 0 or want[id] + 100000)
            changed = true
        end
    end

    if changed then
        entity:updateHealth()
    end

    return changed
end

local function isBot(entity)
    return entity:getCharVar('[Bot]Started') ~= 0
end

X.refresh = function(entity)
    if entity:getObjType() ~= xi.objType.PC or isBot(entity) then
        return false
    end

    local changed = wear(entity, X.bonuses(entity))
    if autoReraise(entity) and not entity:hasStatusEffect(xi.effect.RERAISE) then
        entity:addStatusEffect(xi.effect.RERAISE, 1, 0, 3600)
    end

    return changed
end

local watchHealth -- (further down)

-- every minute while you are in an area: the Reraise capstone put back after it was used, and a run's boosts put on or
-- taken off if you changed jobs without leaving. Once per body (a zone line makes a new one).
local function keepUp(player, again)
    if not again and player:getLocalVar('PRESTIGE_KEEP') ~= 0 or isBot(player) then
        return
    end

    player:setLocalVar('PRESTIGE_KEEP', 1)
    player:timer(60000, function(p)
        pcall(X.refresh, p)
        pcall(watchHealth, p)
        pcall(X.remindPerks, p, false)
        keepUp(p, true)
    end)
end

-----------------------------------
-- low HP perks: your HP is looked at every 3 seconds, only while the main job has one
-----------------------------------
watchHealth = function(player, again)
    if not again and player:getLocalVar('PRESTIGE_LOW') ~= 0 then
        return
    end

    local has = false
    eachPerk(player, function(_, _, lowOnly) has = has or lowOnly end)
    if not has then
        player:setLocalVar('PRESTIGE_LOW', 0)
        return
    end

    player:setLocalVar('PRESTIGE_LOW', 1)
    player:timer(3000, function(p)
        pcall(function()
            local now = lowHealth(p) and 2 or 1
            if p:getLocalVar('PRESTIGE_WASLOW') ~= now then
                p:setLocalVar('PRESTIGE_WASLOW', now)
                X.refresh(p)
            end
        end)
        watchHealth(p, true)
    end)
end

-- every way a perk can start or stop: a choice, a login, another job
local function perksChanged(player)
    X.refresh(player)
    watchHealth(player)
end

-----------------------------------
-- what Mistglass reads ("[MG:P]" lines, hidden from the log there)
-----------------------------------
local function mg(player, text)
    player:printToPlayer('[MG:P]' .. text, xi.msg.channel.SYSTEM_3)
end

local function list(t)
    local out = {}
    for i, v in ipairs(t) do
        out[i] = tostring(v)
    end

    return table.concat(out, ',')
end

-- (a job after the 18th that is switched off is level -1, and so is the empty number 23 before a Time Mage; with all off, only the 18 are sent)
-- R: where everything stands; J: what a job gives (one line per bonus); C: its capstone; OPEN: show the page
X.sendData = function(player, full)
    local ranks, levels = {}, {}
    local open = openJobs()
    for job = 1, open[#open][1] do
        ranks[job], levels[job] = X.rank(player, job), isOpen(job) and player:getJobLevel(job) or -1
    end

    if full then
        for _, row in ipairs(open) do
            local name = row[2]
            for _, b in ipairs(S.BONUSES[name] or {}) do
                mg(player, string.format('J|%s|%s|%s', name, (b[2]:gsub('|', '/')), list(b[3])))
            end

            local cap = S.CAPSTONES[name]
            if cap then
                mg(player, string.format('C|%s|%s', name, (tostring(cap[3]):gsub('|', '/'))))
            end
        end
    end

    -- H: a prestiged job's record: when each rank came, how long each run took, the best, this run so far
    for job, name in eachJob() do
        if (ranks[job] or 0) > 0 then
            local h = X.history(player, job)
            mg(player, string.format('H|%s|%s|%s|%d|%d', name, list(h.on), list(h.took), h.best, h.run or -1))
        end
    end

    -- G: a group: which of how many, its name, step of steps, ranks and jobs now, those the next step needs (0: all done),
    -- what it gives now, what the next step gives, its jobs (Mistglass 0.41.0)
    local groups = X.groups(player)
    for i, g in ipairs(groups) do
        local ranks, jobs = 0, 0
        if S.GROUP_STEPS[g.step + 1] then
            ranks, jobs = groupNeeds(S.GROUP_STEPS[g.step + 1], g.open)
        end

        local function plain(text) return (text:gsub('|', '/')) end
        mg(player, string.format('G|%d|%d|%s|%d|%d|%d|%d|%d|%d|%s|%s|%s', i, #groups, plain(g.group.name), g.step, #S.GROUP_STEPS, g.ranks, g.jobs,
            ranks, jobs, plain(groupText(g.group, g.step)), ranks > 0 and plain(groupText(g.group, g.step + 1)) or '', list(g.names)))
    end

    local rates = {}
    for rank = 1, MAX_RANK do
        rates[rank] = X.runRate(rank)
    end

    mg(player, string.format('R|1|%s|%s|%s|%d|%s|%d|%d|%s|%s', list(ranks), list(levels), list(S.JOBS_NEEDED), NEED, list(S.STARS),
        player:getMainJob(), X.hasMarks() and player:getCharVar(MARKS_VAR) or -1, list(rates), tostring(tonumber(xi.settings.map.EXP_RATE) or 1)))
    player:setLocalVar('PRESTIGE_MG', 1)
end

-----------------------------------
-- prestiging
-----------------------------------
-- nil when the main job can be prestiged now, else why not
X.refusal = function(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job], X.rank(player, job)
    if X.paused then
        return 'Prestige is paused until it is updated for this server version (' .. X.paused .. ').'
    elseif not name or not isOpen(job) then
        return 'That job can\'t be prestiged here.'
    elseif not S.ALLOW_HARDCORE and (tonumber(player:getCharVar('[HC]Mode')) or 0) > 0 then
        return 'Hardcore, Randomized and Era characters can\'t prestige.'
    elseif rank >= MAX_RANK then
        return name .. ' is already at Prestige 5, the highest there is.'
    elseif player:getJobLevel(job) < NEED then
        return string.format('%s has to be level %d first (it is %d).', name, NEED, player:getJobLevel(job))
    end

    local ready, need = jobsReady(player), tonumber(S.JOBS_NEEDED[rank + 1]) or #JOBS
    if ready < need then
        return string.format('Prestige %d needs %d jobs that have reached level %d. You have %d.', rank + 1, need, NEED, ready)
    elseif player:isEngaged() then
        return 'Not while you are fighting.'
    elseif player:hasStatusEffect(xi.effect.LEVEL_SYNC) or player:hasStatusEffect(xi.effect.LEVEL_RESTRICTION) then
        return 'Not while you are level synced or level restricted.'
    end
end

-- what prestiging the main job now would give, line by line (the NPC shows it before asking)
X.preview = function(player)
    local job = player:getMainJob()
    local name, at = JOBS[job], X.rank(player, job)
    local to, lines = at + 1, {}
    for _, b in ipairs(S.BONUSES[name] or {}) do
        local new, old = tonumber(b[3][to]) or 0, at > 0 and tonumber(b[3][at]) or 0
        if new ~= 0 then
            lines[#lines + 1] = 'On every job, for good: ' .. string.format(b[2], new) ..
                (old ~= 0 and string.format(' (now %s)', string.format(b[2], old)) or '') .. '.'
        end
    end

    local cap = S.CAPSTONES[name]
    if to == MAX_RANK and cap then
        lines[#lines + 1] = 'And its capstone, on every job: ' .. cap[3] .. '.'
    end

    local marks = tonumber(S.MARKS[to]) or 0
    if marks > 0 and X.hasMarks() then
        lines[#lines + 1] = string.format('%d Battle Marks.', marks)
    end

    if to == 1 and S.TITLE and xi.title and xi.title['PARAGON_OF_' .. JOB_TITLES[job] .. '_EXCELLENCE'] then
        lines[#lines + 1] = string.format('The title Paragon of %s Excellence.', (JOB_TITLES[job]:gsub('_', ' '):lower():gsub('(%a)(%a*)', function(a, b) return a:upper() .. b end)))
    end

    if at == 0 then
        local after = X.prestiged(player) + 1
        for i, need in ipairs(S.STARS) do
            if after == need then
                lines[#lines + 1] = string.format('A new star by your name (%d of %d).', i, #S.STARS)
            end
        end
    end

    local g = groupOf(player, job)
    if g and g.step < #S.GROUP_STEPS then
        local step = S.GROUP_STEPS[g.step + 1]
        local ranks, jobs = groupNeeds(step, g.open)
        local there = g.ranks + 1 >= ranks and g.jobs + (at == 0 and 1 or 0) >= jobs
        lines[#lines + 1] = there and string.format('Step %d of the %s group, on every job: %s.', g.step + 1, g.group.name, groupText(g.group, g.step + 1))
            or string.format('A rank for the %s group: %d of %d for its next step.', g.group.name, math.min(g.ranks + 1, ranks), ranks)
    end

    lines[#lines + 1] = string.format('Then %s levels back to %d at %sx experience (your other jobs keep the normal rate).',
        name, NEED, tostring(X.runRate(to)))
    local levels = {}
    for _, stone in ipairs(S.MILESTONES) do
        if stone[1] < NEED then
            levels[#levels + 1] = tostring(stone[1])
        end
    end

    if #levels > 0 then
        lines[#lines + 1] = string.format('Rewards on the way back up, at level %s.', table.concat(levels, ', '))
    end

    if S.PERKS[name] then
        table.insert(lines, #lines, string.format('A perk point for %s: %s, %s or %s.', name, S.PERKS[name][1][1], S.PERKS[name][2][1], S.PERKS[name][3][1]))
    end

    return lines
end

local function announce(player, text)
    local decorated = string.format('\129\154 %s \129\154', text)
    local ok = pcall(function()
        player:printToArea(decorated, xi.msg.channel.SYSTEM_3, xi.msg.area.SYSTEM, '', false)
    end)
    if not ok then
        tell(player, text)
    end
end

-- the rewards besides the bonus: marks, the title, the server's news
local function reward(player, job, rank)
    local name = JOBS[job]
    local marks = tonumber(S.MARKS[rank]) or 0
    if marks > 0 and X.hasMarks() then
        player:setCharVar(MARKS_VAR, player:getCharVar(MARKS_VAR) + marks)
        tell(player, string.format('You earned %d Battle Marks (%d now).', marks, player:getCharVar(MARKS_VAR)))
    end

    local title = xi.title and xi.title['PARAGON_OF_' .. JOB_TITLES[job] .. '_EXCELLENCE']
    if S.TITLE and title then
        pcall(function()
            player:addTitle(title)
            player:setTitle(title)
        end)
        if rank == 1 then
            tell(player, string.format('New title: Paragon of %s Excellence.', (JOB_TITLES[job]:gsub('_', ' '):lower():gsub('(%a)(%a*)', function(a, b) return a:upper() .. b end))))
        end
    end

    local cap = S.CAPSTONES[name]
    if rank == MAX_RANK and cap then
        tell(player, string.format('Capstone! On every job, for good: %s.', cap[3]))
    end

    if S.ANNOUNCE then
        announce(player, string.format('%s has reached Prestige %d on %s!', player:getName(), rank, name))
    end
end

-- steps a group has reached that were not told and paid yet, each once (PRESTIGE_GROUP_<KEY> = the last one). At a log in
-- (quiet) these are the ones from before 0.9.0: paid as well, but not news for the server.
X.payGroups = function(player, quiet)
    local reached = {}
    for _, g in ipairs(X.groups(player)) do
        local key = 'PRESTIGE_GROUP_' .. g.group.key
        local had = player:getCharVar(key)
        if g.step > had then
            player:setCharVar(key, g.step)
            reached[#reached + 1] = g
            local marks = 0
            for i = had + 1, g.step do
                marks = marks + (tonumber(S.GROUP_STEPS[i][3]) or 0)
            end

            tell(player, string.format('%s group: step %d of %d! On every job, for good: %s.', g.group.name, g.step, #S.GROUP_STEPS, groupText(g.group, g.step)))
            if marks > 0 and X.hasMarks() then
                player:setCharVar(MARKS_VAR, player:getCharVar(MARKS_VAR) + marks)
                tell(player, string.format('You earned %d Battle Marks (%d now).', marks, player:getCharVar(MARKS_VAR)))
            end

            if S.ANNOUNCE and not quiet then
                announce(player, string.format('%s has reached step %d of the %s group!', player:getName(), g.step, g.group.name))
            end
        end
    end

    return reached
end

-----------------------------------
-- gear memory: what you wore when you prestiged a job is put back on when it reaches the level again
-----------------------------------
local BAGS = { 0, 8, 10, 11, 12, 13, 14, 15, 16 } -- the inventory and the Mog Wardrobes: what can be worn from
local ID_MOST = 32768                             -- (two pieces in one char var)

local function wornNow(player)
    local worn, any = {}, false
    for slot = 0, 15 do
        local ok, id = pcall(function() return player:getEquipID(slot) end)
        id = ok and tonumber(id) or 0
        worn[slot] = id > 0 and id < ID_MOST and id or 0
        any = any or worn[slot] > 0
    end

    return any and worn or nil
end

local function keepGear(player, name, worn)
    for i = 0, 7 do
        player:setCharVar(var(name, 'G' .. i), worn[i * 2] * ID_MOST + worn[i * 2 + 1])
    end
end

-- { [slot] = item id }, or nil when nothing was kept for the job
X.gearOf = function(player, job)
    local worn, any = {}, false
    for i = 0, 7 do
        local kept = player:getCharVar(var(JOBS[job], 'G' .. i))
        worn[i * 2], worn[i * 2 + 1] = math.floor(kept / ID_MOST), kept % ID_MOST
        any = any or kept > 0
    end

    return any and worn or nil
end

local function itemName(id)
    local ok, name = pcall(function() return GetReadOnlyItem(id):getName() end)
    name = ok and type(name) == 'string' and name ~= '' and name or 'item ' .. id
    return (string.gsub(string.gsub(name, '_', ' '), '(%a)([%w\']*)', function(a, b) return string.upper(a) .. b end))
end

-- the bag to wear it from, or nil. A copy another slot is wearing doesn't count: two of the same ring need two (from one
-- bag, the server takes the one that isn't worn).
local function bagWith(player, id, slot)
    local used = {}
    for other = 0, 15 do
        if other ~= slot and player:getEquipID(other) == id then
            local ok, bag = pcall(function() return player:getEquippedItem(other):getLocationID() end)
            bag = ok and bag or 0
            used[bag] = (used[bag] or 0) + 1
        end
    end

    for _, bag in ipairs(BAGS) do
        if player:findItem(id, bag) then
            local ok, all = pcall(function() return player:findItems(id, bag) end)
            if (ok and type(all) == 'table' and #all or 1) > (used[bag] or 0) then
                return bag
            end
        end
    end
end

-- puts the kept gear of the main job on. Slots that were empty then are left as they are. Returns pieces on, pieces not.
X.wearGear = function(player)
    local worn = X.gearOf(player, player:getMainJob())
    if not worn then
        return nil
    end

    local on, away, cannot = 0, {}, {}
    for slot = 0, 15 do -- (the main weapon before the shield or grip)
        local id = worn[slot]
        if id > 0 and player:getEquipID(slot) ~= id then
            local bag = bagWith(player, id, slot)
            if not bag then
                away[#away + 1] = itemName(id)
            elseif not player:canEquipItem(id, true) then
                cannot[#cannot + 1] = itemName(id)
            else
                pcall(function() player:equipItem(id, bag, slot) end)
            end
        end
    end

    for slot = 0, 15 do
        on = on + (worn[slot] > 0 and player:getEquipID(slot) == worn[slot] and 1 or 0)
    end

    return on, away, cannot
end

local function gearNow(player)
    local on, away, cannot = X.wearGear(player)
    if not on then
        return false
    end

    tell(player, string.format('Your %s gear from before: %d piece%s on.', JOBS[player:getMainJob()], on, on == 1 and '' or 's'))
    if #away > 0 then
        tell(player, 'Not with you: ' .. table.concat(away, ', ') .. '. Fetch them and type !prestige gear.')
    end

    if #cannot > 0 then
        tell(player, 'You can\'t wear these right now: ' .. table.concat(cannot, ', ') .. '.')
    end

    return true
end

-- (an auto-gear add-on that dresses the player would undo it at the next zone line: then it is only done when asked)
local function dressedByOther(player)
    local ok, off = pcall(function() return xi.autoGear.isOff(player) end)
    return ok and not off
end

-- waits until you are not fighting: another weapon in a fight would cost your TP
local function gearWhenFree(player)
    if player:getLocalVar('PRESTIGE_GEAR') ~= 0 then
        return
    end

    player:setLocalVar('PRESTIGE_GEAR', 1)
    local function try(p)
        local job = p:getMainJob()
        local key = var(JOBS[job], 'GP')
        if p:getCharVar(key) ~= 1 or p:getJobLevel(job) < NEED then
            p:setLocalVar('PRESTIGE_GEAR', 0)
        elseif p:isEngaged() or p:getHP() <= 0 or p:hasStatusEffect(xi.effect.LEVEL_SYNC) or p:hasStatusEffect(xi.effect.LEVEL_RESTRICTION) then
            p:timer(5000, try)
        else
            p:setCharVar(key, 0)
            p:setLocalVar('PRESTIGE_GEAR', 0)
            gearNow(p)
        end
    end

    player:timer(2000, try)
end

-- the run is over
X.gearDue = function(player, job)
    if not S.GEAR_BACK or not X.gearOf(player, job) then
        return
    elseif player:getCharVar('PRESTIGE_GEAR_OFF') == 1 then
        return
    elseif dressedByOther(player) then
        tell(player, 'Auto-gear picks what you wear. !prestige gear puts on what you had before this run.')
        return
    end

    player:setCharVar(var(JOBS[job], 'GP'), 1)
    gearWhenFree(player)
end

-- after a log in or a zone line: still to do?
X.gearAgain = function(player)
    if JOBS[player:getMainJob()] and player:getCharVar(var(JOBS[player:getMainJob()], 'GP')) == 1 then
        gearWhenFree(player)
    end
end

-- !prestige gear (on, off)
X.gearCommand = function(player, how)
    if how == 'on' or how == 'off' then
        player:setCharVar('PRESTIGE_GEAR_OFF', how == 'off' and 1 or 0)
        tell(player, how == 'on' and 'When a run is done, the gear you wore before it goes back on by itself.'
            or 'Your gear is not put back by itself any more. It is still remembered: !prestige gear puts it on.')
    elseif player:isEngaged() then
        tell(player, 'Not while you are fighting.')
    elseif not gearNow(player) then
        tell(player, 'No gear is remembered for this job. That happens when you prestige it.')
    end
end

X.start = function(player, job, rank)
    -- the answer may come long after the question: everything is asked again
    if player:getMainJob() ~= job or X.rank(player, job) ~= rank then
        tell(player, 'Your job changed, so nothing was done.')
        return false
    end

    local why = X.refusal(player)
    if why then
        tell(player, why)
        return false
    end

    local name = JOBS[job]
    local var = 'PRESTIGE_' .. name
    local starsBefore = X.stars(player)
    local okGear, worn = pcall(wornNow, player) -- (setLevel takes it off)
    -- the rank first: if the server stopped halfway, you would have a rank too many and not a level too few
    player:setCharVar(var, rank + 1)
    local ok, err = pcall(function() player:setLevel(1) end)
    if not ok or player:getJobLevel(job) ~= 1 then
        player:setCharVar(var, rank)
        tell(player, 'The server could not reset your level, so you were not given a rank. Please check your level.')
        log(string.format('%s: %s was not reset: %s', player:getName(), name, tostring(err)))
        return false
    end

    -- setLevel leaves the exp one point under the next level: start from 0, with nothing for a Raise to give back
    pcall(function()
        player:delExp(60000)
        player:setCharVar('expLost', 0)
    end)

    pcall(startRun, player, job, rank + 1)
    if S.GEAR_BACK and okGear and worn and pcall(keepGear, player, name, worn) then
        tell(player, 'What you were wearing is remembered. Keep it: at level ' .. NEED .. ' it goes back on.')
    end

    player:setCharVar(var .. '_GP', 0)
    X.refresh(player)
    log(string.format('%s: %s is now Prestige %d', player:getName(), name, rank + 1))
    tell(player, string.format('%s is now Prestige %d, and starts again at level 1!', name, rank + 1))
    for _, b in ipairs(S.BONUSES[name] or {}) do
        if b[3][rank + 1] ~= 0 then
            tell(player, 'On every job, for good: ' .. string.format(b[2], b[3][rank + 1]) .. '.')
        end
    end

    pcall(reward, player, job, rank + 1)
    local okGroups, reached = pcall(X.payGroups, player)
    keepUp(player)
    local _, free = X.perks(player, job)
    if free > 0 then
        tell(player, string.format('%s has %d perk point%s to spend: !prestige perks', name, free, free == 1 and '' or 's'))
    end

    local stars = X.stars(player)
    if stars > starsBefore then
        tell(player, string.format('A new star by your name: %d of %d!', stars, #S.STARS))
    end

    if player:getLocalVar('PRESTIGE_MG') ~= 0 then
        X.sendData(player, false)
        mg(player, string.format('NEW|%s|%d|%d', name, rank + 1, stars))
        for _, g in ipairs(okGroups and reached or {}) do
            mg(player, string.format('GROUP|%s|%d|%d', (g.group.name:gsub('|', '/')), g.step, #S.GROUP_STEPS))
        end
    end

    return true
end

-- the main job is back at the level: the run is over
X.levelUp = function(player)
    if player:getObjType() ~= xi.objType.PC or isBot(player) then
        return false
    end

    local job = player:getMainJob()
    local name, rank = JOBS[job], X.rank(player, job)
    if not name or rank == 0 or X.finished(player, job) then
        return false
    end

    pcall(X.split, player)
    if X.payMilestones(player) > 0 then
        X.refresh(player)
    end

    if player:getJobLevel(job) ~= NEED then
        return false
    end

    local record, whose = X.fastest(player, rank, job)
    local took, best = finishRun(player, job, rank)
    if took and (not record or took < record) then -- (the one to beat from now on; 0: no time for that level)
        for _, check in ipairs(X.CHECKS) do
            player:setCharVar(string.format('PRESTIGE_BR%d_%d', rank, check), player:getCharVar(var(name, 'S' .. check)))
        end
    end

    player:setCharVar(var(name, 'DONE'), rank)
    X.refresh(player)   -- (the run's boosts end)
    log(string.format('%s: %s run after Prestige %d is done%s', player:getName(), name, rank,
        took and ' in ' .. X.duration(took) or ''))
    if took then
        tell(player, string.format('%s is back to %d! Your Prestige %d run took %s of play%s.', name, NEED, rank, X.duration(took),
            took == best and ' (your best ' .. name .. ' run yet)' or ', best ' .. X.duration(best)))
        if record then
            tell(player, string.format('That is %s your fastest Prestige %d run so far (%s, %s).', raceText(took, record), rank, whose, X.duration(record)))
        end
    else
        tell(player, string.format('%s is back to %d! Your Prestige %d run is done.', name, NEED, rank))
    end

    pcall(X.gearDue, player, job)

    if S.ANNOUNCE then
        announce(player, string.format('%s has finished a Prestige %d run on %s%s!', player:getName(), rank, name,
            took and ' in ' .. X.duration(took) or ''))
    end

    tell(player, X.nextHint(player) or (rank < MAX_RANK and string.format('%s is ready for Prestige %d. See %s in %s.', name, rank + 1, S.NPC.name, npcPlace())
        or string.format('%s has all five ranks.', name)))
    if player:getLocalVar('PRESTIGE_MG') ~= 0 then
        X.sendData(player, false)
        mg(player, string.format('DONE|%s|%d|%d|%d', name, rank, took or -1, best or 0))
    end

    return true
end

-----------------------------------
-- the rival: an adventurer of your own job, gone wrong, who comes for you during a run
-----------------------------------
-- { name, race, face, how it fights at half health }. The same one every time: it remembers you.
--   rage: hits harder; quick: attacks faster; mend: heals itself. Each for a while, and it says so.
local RIVALS = {
    WAR = { 'Bralgor',   8, 3,  'rage' },  MNK = { 'Tessaro',  1, 9,  'quick' }, WHM = { 'Ilvane',    4, 6,  'mend' },
    BLM = { 'Nixxit',    5, 11, 'mend' },  RDM = { 'Corvaine', 3, 2,  'mend' },  THF = { 'Zharri',    7, 8,  'quick' },
    PLD = { 'Aldemar',   3, 10, 'mend' },  DRK = { 'Mordrake', 3, 5,  'rage' },  BST = { 'Garrun',    8, 12, 'rage' },
    BRD = { 'Lysette',   2, 4,  'quick' }, RNG = { 'Vashti',   7, 13, 'quick' }, SAM = { 'Kurogane',  1, 14, 'rage' },
    NIN = { 'Shirazu',   2, 15, 'quick' }, DRG = { 'Vireaux',  4, 1,  'rage' },  SMN = { 'Pippolo',   6, 7,  'mend' },
    BLU = { 'Rashiid',   1, 6,  'rage' },  COR = { 'Jacquard', 1, 12, 'quick' }, PUP = { 'Mimikko',   6, 9,  'rage' },
    DNC = { 'Sorelle',   4, 13, 'quick' }, SCH = { 'Quillon',  1, 3,  'mend' },  GEO = { 'Tatamo',   5, 6,  'mend' },
    RUN = { 'Ravanne',   2, 8,  'rage' },  TIM = { 'Orlogg',   1, 11, 'quick' },
}
-- the server has no outfits for the optional jobs' adventurers: whose clothes theirs wear
local CLOTHES = { DNC = 'THF', SCH = 'BLM', GEO = 'WHM', RUN = 'RDM', TIM = 'RDM' }
-- a plain fighter, with the Fomors' moves (data/mob_skill_lists.yaml). Forever v0.5.9 and newer look it up by template, older ones by group
local BODY = { group = 3738, zone = 86, template = 'Savage_Hound_Condottiere', skills = 115 }
local MOVES = { 248, 249, 252 }                           -- Grim Halo, Netherspikes, Dancing Chains
local PLAIN_LOOK = '0x01000504971028209730974097506C6100703E80'
local FAR, LOOK_EVERY = 60, 3

X.rivals = X.rivals or {}   -- [character id] = the fight going on: { id = mob id, ... }, or { coming = true }

-- each player's own switch: !prestige rival off
X.rivalOff = function(player)
    return player:getCharVar('PRESTIGE_RIVAL_OFF') == 1
end

X.rivalName = function(job)
    return RIVALS[JOBS[job]][1]
end

local function minutes(n)
    return (tonumber(n) or 0) * 60
end

local function lossesOf(player, job)
    return player:getCharVar(var(JOBS[job], 'RVL'))
end

-- the level at which the next visit of this run is due (picked once and kept: rank * 1000 + visit * 100 + level), or nil
X.rivalDue = function(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job], X.rank(player, job)
    local visit = X.rivalWins(player, job) + 1
    local window = S.RIVAL.LEVELS[visit]
    if not window then
        return nil
    end

    local key, kept = var(name, 'RVAT'), nil
    kept = player:getCharVar(key)
    local mark = rank * 1000 + visit * 100
    if kept < mark or kept >= mark + 100 then
        local level = player:getJobLevel(job)
        -- (a run already past this visit's levels gets it now)
        local lo, hi = math.max(window[1], math.min(level, window[2])), window[2]
        kept = mark + math.random(lo, hi)
        player:setCharVar(key, kept)
    end

    return kept - mark
end

-- everyone fighting on your side here: you, your party, your squad mates
local function fighters(player)
    local out = {}
    local ok, party = pcall(function() return player:getPartyWithTrusts() end)
    for _, member in ipairs(ok and type(party) == 'table' and party or { player }) do
        local here = false
        pcall(function()
            here = member:isAlive() and member:getZoneID() == player:getZoneID() and member:checkDistance(player) < 50
        end)
        if here then
            out[#out + 1] = member
        end
    end

    return out
end

local function hasFlag(mask, flag)
    return flag and flag > 0 and math.floor((tonumber(mask) or 0) / flag) % 2 == 1
end

-- a place it can come to: the open world and dungeons, never a town, a battlefield, an instance or Dynamis
local function rivalGround(player)
    local zone = player:getZone()
    if not zone or player:getBattlefield() or player:getInstance() or player:isInDynamis() then
        return nil
    end

    local mask, T = zone:getTypeMask(), xi.zoneType
    if not T or hasFlag(mask, T.CITY) or hasFlag(mask, T.DYNAMIS) or hasFlag(mask, T.INSTANCED) then
        return nil
    end

    return (hasFlag(mask, T.OUTDOORS) or hasFlag(mask, T.DUNGEON)) and zone or nil
end

-- open ground about 12 yalms from you that it can walk from; nil: none
local function rivalSpot(zone, player)
    local me = { x = player:getXPos(), y = player:getYPos(), z = player:getZPos() }
    local turn = math.random() * 2 * math.pi
    for _, far in ipairs({ 12, 8, 16, 5 }) do
        for step = 0, 7 do
            local a = turn + step * math.pi / 4
            local ok, spot = pcall(function()
                local p = zone:findClosestNavPoint({ x = me.x + far * math.cos(a), y = me.y, z = me.z + far * math.sin(a) })
                if p and math.abs(p.y - me.y) < 3 and (p.x - me.x) ^ 2 + (p.z - me.z) ^ 2 > 9 and zone:canReach(p, me) then
                    return p
                end
            end)
            if ok and spot then
                return spot
            end
        end
    end
end

local function removeRival(fight)
    local mob = GetMobByID(fight.id)
    if mob and mob:getLocalVar('PRESTIGE_RIVAL') == fight.owner then
        DespawnMob(fight.id)
    end
end

-- not now: it tries again later (after: seconds)
local function putOff(player, job, after)
    player:setCharVar(var(JOBS[job], 'RVT'), os.time() + after)
end

local function rivalWon(player, fight)
    local job = fight.job
    local losses = lossesOf(player, job) + 1
    player:setCharVar(var(JOBS[job], 'RVL'), losses)
    player:setCharVar('PRESTIGE_RIVAL_LOST', player:getCharVar('PRESTIGE_RIVAL_LOST') + 1)
    putOff(player, job, minutes(S.RIVAL.BACK))
    tell(player, string.format('%s: "%s"', fight.name, losses == 1 and 'Is that all? I\'ll add your name to my list.'
        or string.format('That\'s %d times now, %s. You make it easy.', losses, player:getName())))
    tell(player, string.format('%s walks away, stronger for it. It will be back.', fight.name))
    log(string.format('%s: beaten by the rival %s (%d in a row)', player:getName(), fight.name, losses))
end

local function rivalLost(player, fight)
    local job, rank = fight.job, X.rank(player, fight.job)
    if rank ~= fight.rank then
        return
    end

    local name = JOBS[job]
    local wins, losses = X.rivalWins(player, job) + 1, math.min(lossesOf(player, job), S.RIVAL.GROWS.MOST)
    player:setCharVar(var(name, 'RVW'), rank * 10 + wins)
    player:setCharVar(var(name, 'RVL'), 0)
    player:setCharVar('PRESTIGE_RIVAL_WON', player:getCharVar('PRESTIGE_RIVAL_WON') + 1)
    putOff(player, job, minutes(S.RIVAL.BACK))
    tell(player, string.format('%s: "%s"', fight.name, S.RIVAL.LEVELS[wins + 1] and 'Enjoy it. We\'re not finished.' or 'Tch... until your next run, then.'))
    local marks = X.hasMarks() and (tonumber(S.RIVAL.MARKS[wins] or S.RIVAL.MARKS[#S.RIVAL.MARKS]) or 0) + losses * S.RIVAL.REVENGE or 0
    local parts = {}
    if marks > 0 then
        player:setCharVar(MARKS_VAR, player:getCharVar(MARKS_VAR) + marks)
        parts[1] = string.format('%d Battle Marks', marks)
    end

    if X.running(player) and player:getMainJob() == job and S.RIVAL.EXP > 0 then
        parts[#parts + 1] = string.format('Experience +%d%% for this run', S.RIVAL.EXP)
    end

    tell(player, string.format('You beat your rival%s!%s', losses > 0 and ' and got even' or '', #parts > 0 and ' ' .. table.concat(parts, ' and ') .. '.' or ''))
    X.refresh(player)
    log(string.format('%s: beat the rival %s (win %d of the run)', player:getName(), fight.name, wins))
    if S.ANNOUNCE then
        announce(player, string.format('%s has beaten the rival %s on %s!', player:getName(), fight.name, name))
    end
end

-- at half health, once
local TRICKS = {
    rage = function(mob)
        mob:addMod(xi.mod.ATTP, 25)
        mob:timer(20000, function(b) b:delMod(xi.mod.ATTP, 25) end)
        return 'flies into a rage and hits harder for 20 seconds!'
    end,
    quick = function(mob)
        mob:addMod(xi.mod.HASTE_ABILITY, 2000)
        mob:timer(20000, function(b) b:delMod(xi.mod.HASTE_ABILITY, 2000) end)
        return 'moves like the wind: faster attacks for 20 seconds!'
    end,
    mend = function(mob)
        mob:setHP(math.min(mob:getMaxHP(), mob:getHP() + math.floor(mob:getMaxHP() * 0.15)))
        return 'mends its wounds!'
    end,
}

-- Monsters only think while somebody is in their area, so a fight you left (a zone line, going home knocked out) is
-- settled when you come in somewhere else, or at your next kill. true: there is no fight going on any more.
X.settleRival = function(player)
    local fight = X.rivals[player:getID()]
    if not fight then
        return true
    elseif not fight.id then
        -- (on its way: the zone line dropped its timer)
        if fight.zone == player:getZoneID() and os.time() < fight.till then
            return false
        end

        X.rivals[player:getID()] = nil
        return true
    end

    local mob = GetMobByID(fight.id)
    local there = mob and mob:getLocalVar('PRESTIGE_RIVAL') == fight.owner and mob:isAlive()
    if there and fight.zone == player:getZoneID() then
        return false
    end

    if not fight.over then
        fight.over = true
        if fight.down > 0 then
            rivalWon(player, fight)
        else
            putOff(player, fight.job, minutes(S.RIVAL.BACK))
            tell(player, string.format('%s has lost your track... for now.', fight.name))
        end
    end

    if there then
        removeRival(fight)
    end

    X.rivals[player:getID()] = nil
    return true
end

-- one look at the fight; true: go on
local function watchRival(mob, fight)
    if fight.over or not mob:isAlive() then
        return false
    end

    fight.time = fight.time + LOOK_EVERY
    local player = GetPlayerByID(fight.owner)
    local here = player and player:getZoneID() == mob:getZoneID()
    if here and player:isAlive() then
        fight.down = 0
    elseif here or fight.down > 0 then
        -- you are down: whoever is left has half a minute to finish it. Going home while down is losing too.
        fight.down = fight.down + LOOK_EVERY
        if fight.down < 30 and here then
            return true
        end

        fight.over = true
        if player then
            rivalWon(player, fight)
        end

        removeRival(fight)
        X.rivals[fight.owner] = nil
        return false
    end

    if not here or player:checkDistance(mob) > FAR or fight.time > minutes(S.RIVAL.STAYS) then
        fight.over = true
        if player then
            putOff(player, fight.job, minutes(S.RIVAL.BACK))
            tell(player, string.format('%s has lost your track... for now.', fight.name))
        end

        removeRival(fight)
        X.rivals[fight.owner] = nil
        return false
    end

    if not fight.tricked and mob:getHPP() < 50 then
        fight.tricked = true
        tell(player, fight.name .. ' ' .. TRICKS[fight.style](mob))
    end

    return true
end

local function keepWatch(mob, fight)
    mob:timer(LOOK_EVERY * 1000, function(b)
        local ok, on = pcall(watchRival, b, fight)
        if not ok then
            log('rival: ' .. tostring(on))
            fight.over = true
            pcall(removeRival, fight)
            X.rivals[fight.owner] = nil
        elseif on then
            keepWatch(b, fight)
        end
    end)
end

X.spawnRival = function(player)
    local job = player:getMainJob()
    local name = JOBS[job]
    local who, zone = RIVALS[name], rivalGround(player)
    local spot = zone and rivalSpot(zone, player)
    if not spot then
        return nil
    end

    local set, level = S.RIVAL, player:getMainLvl() + S.RIVAL.ABOVE
    local look = PLAIN_LOOK
    if xi.crowds and type(xi.crowds.makeLook) == 'function' then
        local ok, l = pcall(xi.crowds.makeLook, who[2], who[3], CLOTHES[name] or name, math.min(75, math.max(10, math.ceil(level / 10) * 10)))
        look = ok and l or look
    end

    local mob = zone:insertDynamicEntity({
        objtype = xi.objType.MOB, name = 'PrestigeRival', packetName = who[1], look = look,
        x = spot.x, y = spot.y, z = spot.z, rotation = 0,
        allegiance = xi.allegiance and xi.allegiance.MOB or 0,
        groupId = BODY.group, groupZoneId = BODY.zone, template = BODY.template, templateZone = BODY.zone, skillList = BODY.skills,
        minLevel = level, maxLevel = level, releaseIdOnDisappear = true, specialSpawnAnimation = true,
        onMobMobskillChoose = function() return MOVES[math.random(#MOVES)] end,
    })
    if not mob then
        return nil
    end

    local fight = { id = mob:getID(), owner = player:getID(), job = job, rank = X.rank(player, job), name = who[1], style = who[4], time = 0, down = 0,
        zone = player:getZoneID() }
    X.rivals[fight.owner] = fight
    local M = xi.mobMod
    mob:setSpawn(spot.x, spot.y, spot.z, 0)
    mob:spawn()
    mob:setLocalVar('PRESTIGE_RIVAL', fight.owner)
    mob:setAllegiance(xi.allegiance and xi.allegiance.MOB or 0)
    mob:setMobMod(M.NO_DROPS, 1)
    mob:setMobMod(M.GIL_MAX, -1)
    mob:setMobMod(M.NO_DESPAWN, 1)
    mob:setMobMod(M.NO_REST, 1)
    mob:setMobMod(M.NO_LINK, 1)
    mob:setMobMod(M.CHECK_AS_NM, 1)
    mob:setMobMod(M.CLAIM_TYPE, xi.claimType and xi.claimType.NON_EXCLUSIVE or 1)

    local grown = math.min(set.GROWS.MOST, lossesOf(player, job))
    local times = (set.HP + math.max(0, #fighters(player) - 1) * set.HP_EACH) * (1 + grown * set.GROWS.HP / 100)
    mob:setMobMod(M.BASE_DAMAGE_MULTIPLIER, math.floor(set.DAMAGE + grown * set.GROWS.DAMAGE))
    mob:addMod(xi.mod.HP, math.min(32000, math.floor(mob:getMaxHP() * (times - 1))))
    mob:updateHealth()
    mob:setHP(mob:getMaxHP())
    mob:addListener('DEATH', 'PRESTIGE_RIVAL_DEATH', function()
        if fight.over then
            return
        end

        fight.over = true
        X.rivals[fight.owner] = nil
        local ok, err = pcall(function()
            local winner = GetPlayerByID(fight.owner)
            if winner then
                rivalLost(winner, fight)
            end
        end)
        if not ok then
            log('rival: ' .. tostring(err))
        end
    end)

    local losses = lossesOf(player, job)
    tell(player, string.format('%s: "%s"', who[1], losses > 0 and string.format('%s! Back for number %d?', player:getName(), losses + 1)
        or player:getCharVar('PRESTIGE_RIVAL_WON') > 0 and string.format('%s. I\'ve been practicing.', player:getName())
        or string.format('So you\'re the %s who started over. I never had to.', name)))
    mob:timer(3000, function(b)
        local target = GetPlayerByID(fight.owner)
        if not fight.over and target and target:getZoneID() == b:getZoneID() then
            b:updateEnmity(target)
        end
    end)
    keepWatch(mob, fight)
    log(string.format('%s: the rival %s (level %d, %d HP) is here', player:getName(), who[1], level, mob:getMaxHP()))
    return mob, fight
end

-- it comes when your fight is over; after two minutes without a break it tries another day
local function approach(player, job, tries)
    local id = player:getID()
    player:timer((tries == 0 and S.RIVAL.WARN or 5) * 1000, function(p)
        local ok, err = pcall(function()
            local gone = X.rivalOff(p) or p:getMainJob() ~= job or not X.running(p) or not p:isAlive() or not rivalGround(p) or tries > 24
            if not gone and p:isEngaged() then
                approach(p, job, tries + 1)
                return
            end

            X.rivals[id] = nil
            if gone or not X.spawnRival(p) then
                putOff(p, job, 300)
            end
        end)
        if not ok then
            X.rivals[id] = nil
            log('rival: ' .. tostring(err))
        end
    end)
end

-- after a kill worth experience: is it due, and is this the one?
X.maybeRival = function(player)
    local job, id = player:getMainJob(), player:getID()
    if S.RIVAL.ON == false or X.rivalOff(player) or not X.running(player) then
        return false
    end

    if not X.settleRival(player) then
        return false
    end

    local due = X.rivalDue(player)
    if not due or player:getJobLevel(job) < due or os.time() < player:getCharVar(var(JOBS[job], 'RVT')) or
        not rivalGround(player) or math.random(math.max(1, S.RIVAL.CHANCE)) ~= 1
    then
        return false
    end

    -- (a zone line before it comes drops the timer: the note runs out by itself)
    X.rivals[id] = { zone = player:getZoneID(), till = os.time() + S.RIVAL.WARN + 150 }
    tell(player, string.format('You feel eyes on your back. %s is close: finish your fight and get ready!', X.rivalName(job)))
    approach(player, job, 0)
    return true
end

-- a kill you were part of
X.onKill = function(mob, player)
    if not mob or not player or not player:isPC() or isBot(player) or not player:isAlive() or
        X.rank(player, player:getMainJob()) == 0 or mob:getLocalVar('PRESTIGE_RIVAL') ~= 0 or mob:getMaster() ~= nil
    then
        return
    end

    local ok, counts = pcall(function() return player:checkKillCredit(mob) end)
    if ok and not counts then
        return   -- (too far away, or worth no experience)
    end

    eachPerk(player, function(what, amount)
        if what == 'KILL_HP' then
            player:addHP(math.floor(player:getMaxHP() * amount / 100))
        elseif what == 'KILL_MP' and player:getMaxMP() > 0 then
            player:addMP(math.floor(player:getMaxMP() * amount / 100))
        elseif what == 'KILL_TP' then
            player:addTP(amount)
        end
    end)
    X.maybeRival(player)
end

X.showRival = function(player)
    local job = player:getMainJob()
    if S.RIVAL.ON == false or not RIVALS[JOBS[job]] then
        tell(player, 'There are no rivals here.')
        return
    end

    tell(player, string.format('Your rival on %s is %s. All rivals: you won %d, they won %d.', JOBS[job], X.rivalName(job),
        player:getCharVar('PRESTIGE_RIVAL_WON'), player:getCharVar('PRESTIGE_RIVAL_LOST')))
    if X.rivalOff(player) then
        tell(player, 'It is turned off and leaves you alone. !prestige rival on brings it back.')
        return
    end

    if not X.running(player) then
        tell(player, 'It only hunts you while you level a prestiged job back up. !prestige rival off turns it off.')
        return
    end

    local wins, losses = X.rivalWins(player, job), lossesOf(player, job)
    if not S.RIVAL.LEVELS[wins + 1] then
        tell(player, 'You beat it for good this run. It waits for your next one.')
        return
    end

    local w = S.RIVAL.LEVELS[wins + 1]
    tell(player, string.format('This run: beaten %d of %d times. It shows up next somewhere from level %d to %d, while you hunt.', wins, #S.RIVAL.LEVELS, w[1], w[2]))
    if losses > 0 then
        tell(player, string.format('It beat you %d time%s since your last win, and grew stronger. Beat it for %d more marks.', losses, losses == 1 and '' or 's',
            math.min(losses, S.RIVAL.GROWS.MOST) * S.RIVAL.REVENGE))
    end
end

-- !prestige rival on / off. It is kept for the character, on every job and in every run.
X.switchRival = function(player, on)
    if S.RIVAL.ON == false then
        tell(player, 'Rivals are turned off for this whole server, in the Prestige settings.')
        return
    end

    if on then
        player:setCharVar('PRESTIGE_RIVAL_OFF', 0)
        tell(player, 'Your rival is ON. It hunts you while you level a prestiged job back up.')
        return
    end

    player:setCharVar('PRESTIGE_RIVAL_OFF', 1)
    -- (one that is only on its way sees the switch when it gets here)
    local fight = X.rivals[player:getID()]
    if fight and fight.id and not fight.over then
        fight.over = true
        if fight.down > 0 or not player:isAlive() then
            rivalWon(player, fight)   -- (it already had you)
        else
            putOff(player, fight.job, minutes(S.RIVAL.BACK))
            tell(player, string.format('%s turns around and leaves.', fight.name))
        end

        removeRival(fight)
        X.rivals[player:getID()] = nil
    end

    tell(player, 'Your rival is OFF: it won\'t come for you, and you don\'t get its rewards. !prestige rival on brings it back.')
end

-----------------------------------
-- what you see
-----------------------------------
local function bonusLines(player)
    local lines = {}
    for job, name in eachJob() do
        local rank = X.rank(player, job)
        for _, b in ipairs(rank > 0 and S.BONUSES[name] or {}) do
            if b[3][rank] ~= 0 then
                lines[#lines + 1] = string.format('%s P%d: %s', name, rank, string.format(b[2], b[3][rank]))
            end
        end

        local cap = S.CAPSTONES[name]
        if rank >= MAX_RANK and cap then
            lines[#lines + 1] = string.format('%s capstone: %s', name, cap[3])
        end
    end

    for _, g in ipairs(X.groups(player)) do
        if g.step > 0 then
            lines[#lines + 1] = string.format('%s group, step %d: %s', g.group.name, g.step, groupText(g.group, g.step))
        end
    end

    return lines
end

local function showBonuses(player)
    local lines = bonusLines(player)
    if #lines == 0 then
        tell(player, 'You have no prestige bonuses yet.')
        return
    end

    tell(player, 'Your bonuses, on every job:')
    for _, line in ipairs(lines) do
        tell(player, line)
    end
end

local function showHistory(player)
    local any = false
    for job, name in eachJob() do
        local rank = X.rank(player, job)
        if rank > 0 then
            any = true
            local h = X.history(player, job)
            local parts = {}
            for r = 1, rank do
                local bits = {}
                bits[#bits + 1] = day(h.on[r]) or 'before records'
                if h.took[r] > 0 then
                    bits[#bits + 1] = 'run ' .. X.duration(h.took[r])
                end

                parts[#parts + 1] = string.format('P%d %s', r, table.concat(bits, ', '))
            end

            local tail = h.best > 0 and ('; best run ' .. X.duration(h.best)) or ''
            if h.run then
                tail = tail .. string.format('; this run %s so far', X.duration(h.run))
            end

            tell(player, string.format('%s: %s%s', name, table.concat(parts, '; '), tail))
        end
    end

    if not any then
        tell(player, 'No job has been prestiged yet.')
    end
end

-- !prestige groups: each group, what it gives now and what comes next
X.showGroups = function(player)
    local groups = X.groups(player)
    if #groups == 0 then
        tell(player, 'Job groups are switched off on this server.')
        return
    end

    tell(player, 'Every rank of a job counts for its group. Each step gives a bonus on every job:')
    for _, g in ipairs(groups) do
        local names = {}
        for job, name in eachJob() do
            for _, mine in ipairs(isOpen(job) and g.group.jobs or {}) do
                if mine == name then
                    names[#names + 1] = name .. (X.rank(player, job) > 0 and ' ' .. X.rank(player, job) or '')
                end
            end
        end

        local want = groupNext(g)
        tell(player, string.format('%s, step %d of %d (%s): %s', g.group.name, g.step, #S.GROUP_STEPS, table.concat(names, ', '),
            g.step > 0 and groupText(g.group, g.step) or 'nothing yet'))
        tell(player, want and string.format('   Next: %s, with %s.', groupText(g.group, g.step + 1), want) or '   All steps done!')
    end
end

local function showRewards(player)
    for _, row in ipairs(openJobs()) do
        local name = row[2]
        local parts = {}
        for _, b in ipairs(S.BONUSES[name] or {}) do
            parts[#parts + 1] = (string.format(b[2], 0):gsub('0', table.concat(b[3], '/'), 1))
        end

        local cap = S.CAPSTONES[name]
        tell(player, string.format('%s: %s%s', name, table.concat(parts, ', '), cap and ('; at 5: ' .. cap[3]) or ''))
    end
end

local function showStatus(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job] or '?', X.rank(player, job)
    local total = 0
    for j in eachJob() do
        total = total + X.rank(player, j)
    end

    tell(player, string.format('%s: Prestige %d of %d %s   All jobs: %d of %d ranks, %d jobs prestiged, %d of %d stars.', name, rank,
        MAX_RANK, STARS[rank], total, MAX_RANK * #openJobs(), X.prestiged(player), X.stars(player), #S.STARS))
    if X.running(player) then
        tell(player, string.format('Leveling back up: %d of %d, at %sx experience.', player:getJobLevel(job), NEED,
            tostring(X.runRate(rank))))
        local at, on = X.milestone(player, job), {}
        for _, stone in ipairs(S.MILESTONES) do
            if stone[1] <= at and boostText(stone) ~= '' then
                on[#on + 1] = boostText(stone)
            end
        end

        if #on > 0 then
            tell(player, 'This run\'s boosts: ' .. table.concat(on, ', ') .. '.')
        end

        local stone = X.nextMilestone(player)
        if stone then
            tell(player, string.format('Next reward at level %d: %s.', stone[1], X.milestoneText(stone)))
        end
    else
        tell(player, X.refusal(player) or string.format('%s is ready for Prestige %d. See %s in %s.', name, rank + 1, S.NPC.name, npcPlace()))
    end

    local hint = X.nextHint(player)
    if hint and X.running(player) then
        tell(player, hint)
    elseif hint and X.refusal(player) and not X.paused then
        -- (the refusal said one thing it needs; the hint says all of it, and what is closest)
        tell(player, hint)
    end
end

-- !prestige next: where every job stands, the ones you can do now first
X.showNext = function(player)
    if X.paused then
        tell(player, 'Prestiging is paused on this server. !prestige check says why.')
        return
    end

    local have = jobsReady(player)
    local ready, wait, back, close, done, least = {}, {}, {}, {}, {}, nil
    for job, name in eachJob() do
        local rank, level = X.rank(player, job), isOpen(job) and player:getJobLevel(job) or 0
        local need = tonumber(S.JOBS_NEEDED[rank + 1]) or lastJob()
        if level <= 0 then
            -- (not open here, or never unlocked)
        elseif level < NEED and rank > 0 and not X.finished(player, job) then
            back[#back + 1] = string.format('%s %d', name, level)
        elseif rank >= MAX_RANK then
            done[#done + 1] = name
        elseif level < NEED then
            close[#close + 1] = { name, level }
        elseif have >= need then
            ready[#ready + 1] = string.format('%s (Prestige %d)', name, rank + 1)
        else
            wait[#wait + 1] = string.format('%s (Prestige %d: %d jobs)', name, rank + 1, need)
            least = math.min(least or need, need)
        end
    end

    tell(player, #ready > 0 and 'Ready now: ' .. table.concat(ready, ', ') .. '. See ' .. S.NPC.name .. ' in ' .. npcPlace() .. ', on that job.'
        or 'No job is ready to prestige right now.')
    if #wait > 0 then
        tell(player, string.format('At %d, but waiting for more jobs that reached it: %s. You have %d, so %d more for the next one.', NEED,
            table.concat(wait, ', '), have, least - have))
    end

    if #back > 0 then
        tell(player, string.format('On the way back to %d: %s.', NEED, table.concat(back, ', ')))
    end

    if #close > 0 then
        table.sort(close, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
        local near = {}
        for i = 1, math.min(5, #close) do
            near[i] = close[i][1] .. ' ' .. close[i][2]
        end

        tell(player, string.format('Closest to %d after that: %s.', NEED, table.concat(near, ', ')))
    end

    if #done > 0 then
        tell(player, 'All five ranks: ' .. table.concat(done, ', ') .. '.')
    end

    local jobs = X.prestiged(player)
    for _, stars in ipairs(S.STARS) do
        if stars > jobs then
            tell(player, string.format('Your next star comes at %d prestiged jobs. You have %d.', stars, jobs))
            break
        end
    end
end

local function menu(player, title, options)
    local out = {}
    for i, o in ipairs(options) do
        out[i] = { o[1], function(p)
            if o[2] then
                later(p, o[2])
            end
        end }
    end

    player:customMenu({ title = title, options = out })
end

-- the perks of the main job: what each gives, a point put in after one question, all of them taken back for marks
local perkMenu
local function resetPrice(player)
    return X.hasMarks() and math.max(0, tonumber(S.PERK_RESET) or 0) or 0
end

-- true when the point was put in
X.choosePerk = function(player, job, i)
    local name = JOBS[job]
    local list = S.PERKS[name]
    if player:getMainJob() ~= job or not list or not list[i] then
        tell(player, 'Your job changed, so nothing was done.')
        return false
    end

    local got, free = X.perks(player, job)
    if free < 1 then
        tell(player, string.format('%s has no perk points left. Each rank gives one.', name))
        return false
    elseif got[i] >= PERK_MOST then
        tell(player, list[i][1] .. ' is already full.')
        return false
    end

    got[i] = got[i] + 1
    player:setCharVar(var(name, 'PERKS'), got[1] * 100 + got[2] * 10 + got[3])
    perksChanged(player)
    tell(player, string.format('%s %d of %d: %s, while you are on %s.', list[i][1], got[i], PERK_MOST, perkText(list[i], got[i]), name))
    return true
end

X.resetPerks = function(player, job)
    local name, price = JOBS[job], resetPrice(player)
    if player:getMainJob() ~= job or player:getCharVar(var(name, 'PERKS')) == 0 then
        tell(player, 'There is nothing to take back.')
        return false
    elseif player:getCharVar(MARKS_VAR) < price and price > 0 then
        tell(player, string.format('That costs %d Battle Marks. You have %d.', price, player:getCharVar(MARKS_VAR)))
        return false
    end

    if price > 0 then
        player:setCharVar(MARKS_VAR, player:getCharVar(MARKS_VAR) - price)
    end

    player:setCharVar(var(name, 'PERKS'), 0)
    perksChanged(player)
    tell(player, string.format('Your %s perk points are back%s.', name, price > 0 and string.format(' for %d Battle Marks', price) or ''))
    return true
end

perkMenu = function(player)
    local job = player:getMainJob()
    local name = JOBS[job]
    local list = S.PERKS[name]
    if not list then
        tell(player, 'That job has no perks here.')
        return
    elseif X.rank(player, job) == 0 then
        tell(player, string.format('%s gets its first perk point at Prestige 1.', name))
        for _, perk in ipairs(list) do
            tell(player, string.format('%s: %s / %s / %s', perk[1], perkText(perk, 1), perkText(perk, 2), perkText(perk, 3)))
        end

        return
    end

    local got, free = X.perks(player, job)
    local options = {}
    for i, perk in ipairs(list) do
        local now = got[i] > 0 and 'now ' .. perkText(perk, got[i]) or 'not yet'
        tell(player, string.format('%s %d/%d: %s%s', perk[1], got[i], PERK_MOST, now,
            got[i] < PERK_MOST and '; next ' .. perkText(perk, got[i] + 1) or ''))
        options[i] = { string.format('%s %d/%d', perk[1], got[i], PERK_MOST), function(p)
            if free < 1 or got[i] >= PERK_MOST then
                X.choosePerk(p, job, i)   -- (says why not)
                return
            end

            menu(p, string.format('Put a point in %s?', perk[1]), {
                { 'Yes', function(q)
                    if X.choosePerk(q, job, i) and select(2, X.perks(q, job)) > 0 then
                        perkMenu(q)
                    end
                end },
                { 'No', perkMenu },
            })
        end }
    end

    if got[1] + got[2] + got[3] > 0 then
        local price = resetPrice(player)
        options[#options + 1] = { price > 0 and string.format('Take all back (%d marks)', price) or 'Take all back', function(p)
            menu(p, 'Take every point back?', { { 'No' }, { 'Yes', function(q)
                if X.resetPerks(q, job) then
                    perkMenu(q)
                end
            end } })
        end }
    end

    options[#options + 1] = { 'Close' }
    menu(player, string.format('%s perks (%d to spend)', name, free), options)
end

local function progress(player)
    showStatus(player)
    if player:getLocalVar('PRESTIGE_MG') ~= 0 then
        X.sendData(player, false)
        mg(player, 'OPEN')
    end
end

local npcMenu
npcMenu = function(player)
    local job = player:getMainJob()
    local name, rank = JOBS[job] or '?', X.rank(player, job)
    menu(player, string.format('Prestige (%s P%d)', name, rank), {
        { 'Prestige this job', function(p)
            local why = X.refusal(p)
            if why then
                tell(p, why)
                return
            end

            local now, at = p:getMainJob(), X.rank(p, p:getMainJob())
            tell(p, string.format('Prestige %d for %s gives you:', at + 1, JOBS[now]))
            for _, line in ipairs(X.preview(p)) do
                tell(p, line)
            end

            tell(p, string.format('Your %s goes back to level 1. Gear it can\'t wear comes off. This can\'t be undone.', JOBS[now]))
            menu(p, string.format('%s: level %d to 1?', JOBS[now], p:getJobLevel(now)), {
                { 'No' },
                { 'Yes', function(q)
                    menu(q, 'Really? There is no undo.', {
                        { 'No, keep my level' },
                        { string.format('Yes, start %s over', JOBS[now]), function(r) X.start(r, now, at) end },
                    })
                end },
            })
        end },
        { 'My perks', perkMenu },
        { 'My rival', X.showRival },
        { 'My progress', progress },
        { 'More...', function(p)
            menu(p, 'Prestige', {
                { 'What can I do next?', X.showNext },
                { 'My job groups', X.showGroups },
                { 'My bonuses', showBonuses },
                { 'History and job list...', function(q)
                    menu(q, 'Prestige', {
                        { 'My history', showHistory },
                        { 'What each job gives', showRewards },
                        { 'Back', npcMenu },
                    })
                end },
                { 'Back', npcMenu },
            })
        end },
    })
end

X.menu = npcMenu

xi.module.registerCommand('prestige', {
    cmdprops = { permission = 0, parameters = 'ss' },
    onTrigger = function(player, what, how)
        what, how = string.lower(what or ''), string.lower(how or '')
        if what == 'bonuses' then
            showBonuses(player)
        elseif what == 'rewards' then
            showRewards(player)
        elseif what == 'perks' or what == 'perk' then
            perkMenu(player)
        elseif what == 'rival' then
            if how == 'on' or how == 'off' then
                X.switchRival(player, how == 'on')
            else
                X.showRival(player)
            end
        elseif what == 'next' then
            X.showNext(player)
        elseif what == 'groups' or what == 'group' then
            X.showGroups(player)
        elseif what == 'gear' then
            X.gearCommand(player, how)
        elseif what == 'history' then
            showHistory(player)
        elseif what == 'check' then
            if #X.problems == 0 then
                tell(player, string.format('Prestige %s: everything it needs is here.', X.VERSION))
            else
                for _, pr in ipairs(X.problems) do
                    tell(player, (pr[2] and 'Paused: ' or 'Missing: ') .. pr[1])
                end
            end
        elseif what == 'mg' or what == 'mgfull' then
            X.sendData(player, what == 'mgfull')
        elseif what == 'page' then
            -- (only Mistglass can read the page's data, and it has asked for it before: everyone else gets plain text)
            if player:getLocalVar('PRESTIGE_MG') ~= 0 then
                X.sendData(player, true)
                mg(player, 'OPEN')
            else
                showStatus(player)
                tell(player, 'The full page needs the Mistglass add-on. If you have it, type /mist prestige once.')
            end
        else
            showStatus(player)
            tell(player, '!prestige bonuses: what you have.   !prestige history: your ranks and runs.   !prestige rewards: what each job gives.')
            tell(player, '!prestige groups: your job groups, and what their next steps need.')
            tell(player, '!prestige next: which jobs are ready, and what the others need.   !prestige gear: puts on what you wore before you prestiged this job.')
            tell(player, '!prestige perks: spend your perk points.   !prestige rival: who is after you, and the score.')
            tell(player, '!prestige rival off (or on): turns your rival off or on.   !prestige page: the full page (with Mistglass).   !prestige check: is everything working?')
        end
    end,
})

-- for a GM: puts a rank right (your target, or yourself). Levels are not touched, and nothing is paid.
xi.module.registerCommand('setprestige', {
    cmdprops = { permission = 1, parameters = 'si' },
    onTrigger = function(player, jobName, rank)
        jobName, rank = string.upper(jobName or ''), tonumber(rank)
        local known = false
        for _, row in ipairs(openJobs()) do
            known = known or row[2] == jobName
        end

        if not known or not rank or rank < 0 or rank > MAX_RANK or rank % 1 ~= 0 then
            tell(player, '!setprestige <job, like DRK> <0 to 5>')
            return
        end

        local target = player:getCursorTarget()
        target = target and target:isPC() and target or player
        target:setCharVar('PRESTIGE_' .. jobName, rank)
        for _, g in ipairs(X.groups(target)) do -- (a step reached this way is not paid later)
            local key = 'PRESTIGE_GROUP_' .. g.group.key
            if g.step > target:getCharVar(key) then
                target:setCharVar(key, g.step)
            end
        end

        X.refresh(target)
        if target:getLocalVar('PRESTIGE_MG') ~= 0 then
            X.sendData(target, false)
        end

        tell(player, string.format('%s: %s is Prestige %d.', target:getName(), jobName, rank))
        log(string.format('%s set %s\'s %s to Prestige %d', player:getName(), target:getName(), jobName, rank))
    end,
})

-----------------------------------
-- experience while leveling back up
-----------------------------------
-- (an older settings file has RUN_EXP_RATE only, maybe one number for every rank: that is the fixed mode)
local function mode()
    return S.RUN_EXP_MODE or (S.RUN_EXP_RATE and 'fixed' or 'share')
end
S.RUN_EXP_SHARE = S.RUN_EXP_SHARE or { 0.40, 0.30, 0.25, 0.20, 0.15 }

local function pickRank(t, rank)
    if type(t) == 'table' then
        return tonumber(t[math.max(1, math.min(#t, rank))]) or 0
    end

    return tonumber(t) or 0
end

-- how much of the server's rate a run of this rank keeps (0 to 1; 1 = the server's own)
X.runShare = function(rank, serverRate)
    serverRate = tonumber(serverRate) or 1
    if mode() == 'fixed' then
        local want = pickRank(S.RUN_EXP_RATE, rank)
        return want > 0 and serverRate > want and want / serverRate or 1
    end

    local share = pickRank(S.RUN_EXP_SHARE, rank)
    return share > 0 and math.min(1, share) or 1
end

-- the rate a run of this rank is at on this server (8 = 8x), rounded for showing
X.runRate = function(rank, serverRate)
    serverRate = tonumber(serverRate) or tonumber(xi.settings.map.EXP_RATE) or 1
    return math.floor(serverRate * X.runShare(rank, serverRate) * 100 + 0.5) / 100
end

local function runShare(serverRate, player)
    return player and X.runShare(X.rank(player, player:getMainJob()), serverRate) or 1
end

local function isRun(player)
    if player == nil then
        return false
    end

    local ok, yes = pcall(function()
        return player:isPC() and X.running(player)
    end)

    return ok and yes
end

m:addOverride('xi.experiencePoints.calculate', function(member, mob, data)
    local out = super(member, mob, data)
    if type(out) == 'table' and (tonumber(out.exp) or 0) > 0 and isRun(member) then
        out.exp = math.max(1, math.floor(out.exp * runShare(xi.settings.map.EXP_RATE, member)))
    end

    return out
end)

-- Exp from scripts is multiplied by a setting at the moment it is paid, so the setting is lower for just that call.
local function atRunRate(setting, fn)
    return function(player, ...)
        local main = xi.settings.main
        local before = main[setting]
        local share = isRun(player) and runShare(before, player) or 1
        if share == 1 then
            return fn(player, ...)
        end

        main[setting] = before * share
        local out = { pcall(fn, player, ...) }
        main[setting] = before
        if not out[1] then
            error(out[2], 0)
        end

        return unpack(out, 2, table.maxn(out))
    end
end

-----------------------------------
-- hooks
-----------------------------------
m:addOverride('xi.player.onPlayerLevelUp', function(player)
    super(player)
    local ok, err = pcall(X.levelUp, player)
    if not ok then
        log('level up: ' .. tostring(err))
    end
end)

-- a kill, once for each player who was part of it: the perks that give something back, and maybe the rival
m:addOverride('xi.mob.onMobDeathEx', function(mob, player, isKiller, isWeaponSkillKill)
    local result = super(mob, player, isKiller, isWeaponSkillKill)
    local ok, err = pcall(X.onKill, mob, player)
    if not ok then
        log('kill: ' .. tostring(err))
    end

    return result
end)

m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    local result = super(player, firstLogin, zoning)
    pcall(X.checkPlayer, player)
    player:timer(1, function(p)
        local ok, err = pcall(function()
            if p:getObjType() == xi.objType.PC and not isBot(p) then
                X.payMilestones(p)
                X.payGroups(p, true)
            end

            X.refresh(p)
            if p:getObjType() == xi.objType.PC and not isBot(p) then
                watchHealth(p)
                X.settleRival(p)
                X.remindPerks(p, not zoning)
                X.gearAgain(p)
            end
        end)
        if not ok then
            log('bonuses: ' .. tostring(err))
        end

        if ok and X.prestiged(p) > 0 then
            keepUp(p)
        end
    end)

    return result
end)

-----------------------------------
-- the AF Exchange: Artifact armor for Battle Marks
-----------------------------------
local afMenu
local function afPrice(piece)
    return math.max(0, math.floor(piece[3] and S.AF_PLUS_COST or S.AF_COST))
end

X.buyAf = function(player, piece)
    local price, have = afPrice(piece), player:getCharVar(MARKS_VAR)
    if player:hasItem(piece[1]) then
        tell(player, 'You already have ' .. piece[2] .. '.')
    elseif have < price then
        tell(player, string.format('%s costs %d Battle Marks. You have %d.', piece[2], price, have))
    elseif player:getFreeSlotsCount() < 1 then
        tell(player, 'You need one free inventory slot.')
    elseif not player:addItem(piece[1]) then
        tell(player, piece[2] .. ' could not be given. No marks were used.')
    else
        player:setCharVar(MARKS_VAR, have - price)
        tell(player, string.format('Here is your %s! You have %d Battle Marks left.', piece[2], have - price))
        return true
    end

    return false
end

-- three to a page: { what it says, what it does }
local afPages
afPages = function(player, title, list, page, back)
    local last, options = math.max(1, math.ceil(#list / 3)), {}
    for i = (page - 1) * 3 + 1, math.min(#list, page * 3) do
        options[#options + 1] = list[i]
    end

    if last > 1 then
        options[#options + 1] = { page < last and 'More...' or 'Back to the start', function(p)
            afPages(p, title, list, page < last and page + 1 or 1, back)
        end }
    end

    options[#options + 1] = { 'Back', back }
    menu(player, last > 1 and string.format('%s (%d/%d)', title, page, last) or title, options)
end

local afPieces
-- (Altonis has quests of its own for the Dancer's and the Scholar's armor: there it isn't sold here)
local function afList(job)
    return not (timeMage() and (job == 19 or job == 20)) and AF[job] or {}
end

afPieces = function(player, job)
    local list = {}
    for _, piece in ipairs(afList(job)) do
        list[#list + 1] = { string.format('%s: %s', piece[2], player:hasItem(piece[1]) and 'have it' or afPrice(piece)), function(p)
            menu(p, string.format('%s for %d marks?', piece[2], afPrice(piece)), {
                { 'Buy it', function(q) X.buyAf(q, piece) end },
                { 'Back', function(q) afPieces(q, job) end },
            })
        end }
    end

    if #list == 0 then
        tell(player, 'There is no Artifact armor for ' .. (JOBS[job] or 'this job') .. ' here.')
        return
    end

    afPages(player, JOBS[job] .. ' Artifact armor', list, 1, afMenu)
end

afMenu = function(player)
    local job = player:getMainJob()
    menu(player, string.format('Battle Marks: %d', player:getCharVar(MARKS_VAR)), {
        { 'Armor for ' .. (JOBS[job] or '?'), function(p) afPieces(p, job) end },
        { 'Armor for another job', function(p)
            local list = {}
            for other = 1, 22 do
                if #afList(other) > 0 then
                    list[#list + 1] = { JOBS[other], function(q) afPieces(q, other) end }
                end
            end

            afPages(p, 'Which job?', list, 1, afMenu)
        end },
        { 'How do I earn marks?', function(p)
            tell(p, string.format('Prestige pays them: %s for Prestige 1 to 5 on each job, more at the milestones of a run, and for beating your rival.', table.concat(S.MARKS, ', ')))
            tell(p, string.format('Artifact armor costs %d, the +1 pieces %d.', S.AF_COST, S.AF_PLUS_COST))
        end },
        { 'Nothing' },
    })
end

local function placeNpc(n, look, open)
    local zone = xi.zone[n.zone] and GetZone(xi.zone[n.zone])
    if not zone then
        return false
    end

    local ok, made = false, nil
    if xi.crowds and type(xi.crowds.makeLook) == 'function' then
        ok, made = pcall(xi.crowds.makeLook, unpack(look))
    end

    look = ok and made or 2368

    return zone:insertDynamicEntity({
        objtype = xi.objType.NPC, name = n.name, packetName = n.name, look = look,
        x = n.x, y = n.y, z = n.z, rotation = n.rot, widescan = 1,
        onTrigger = function(player, npc)
            local ok, err = pcall(open, player)
            if not ok then
                log('menu: ' .. tostring(err))
            end
        end,
    }) ~= nil
end

m:addOverride('xi.server.onServerStart', function()
    super()
    pcall(X.checkServer)

    -- Every module is loaded by now, so these also cover the ones that load after this file.
    if xi.regime and xi.regime.checkRegime then
        xi.regime.checkRegime = atRunRate('BOOK_EXP_RATE', xi.regime.checkRegime)
    end

    if xi.mob and xi.mob.onMobDeathEx then -- (camp bonuses are paid here)
        local onDeath = xi.mob.onMobDeathEx
        local slow = atRunRate('BOOK_EXP_RATE', function(player, mob, ...)
            return onDeath(mob, player, ...)
        end)
        xi.mob.onMobDeathEx = function(mob, player, ...)
            return slow(player, mob, ...)
        end
    end

    for _, name in ipairs({ 'giveReward', 'completeQuest', 'completeMission' }) do
        if npcUtil and npcUtil[name] then
            npcUtil[name] = atRunRate('EXP_RATE', npcUtil[name])
        end
    end

    local ok, placed = pcall(placeNpc, S.NPC, { 1, 5, 'PLD', 75 }, npcMenu)
    log(ok and placed and S.NPC.name .. ' is in place' or 'ready (the NPC is not on this map server' .. (ok and ')' or ': ' .. tostring(placed) .. ')'))

    if S.AF_VENDOR == true and next(AF) and not X.ownVendors() then
        local okAf, there = pcall(placeNpc, S.AF_NPC, { 7, 2, 'PLD', 3 }, afMenu)
        if not okAf or there then
            log(okAf and S.AF_NPC.name .. ' is in place' or 'AF Exchange: ' .. tostring(there))
        end
    end
end)

return m
