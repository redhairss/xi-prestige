-----------------------------------
-- Prestige: start a level 75 job over from level 1 for a permanent bonus on every job. Five times per job.
--
-- The NPC (Emeritus, Upper Jeuno, by Home Point #1) does it, after two questions. !prestige shows where you stand.
-- Each rank also pays Battle Marks, Prestige 1 gives the job's Paragon title, the server hears about it, and Prestige 5
-- adds the job's capstone. Squad mates are not part of it. Numbers: prestige_settings.lua.
--
-- Mistglass (the glass UI add-on) shows a prestige page and stars by your name. It asks with "!prestige mg" and reads
-- the "[MG:P]" lines this sends back, hidden from the chat log; nothing is sent to a player who never asked.
--
-- Kept in char vars: PRESTIGE_<JOB> = 0-5. Nothing else is saved, and no database or program file is changed: with the
-- mod off the bonuses are gone, your jobs stay at the level they have, and the ranks come back when it is on again.
-- For other add-ons: xi.prestige.rank(player, job), xi.prestige.running(player), xi.prestige.bonuses(player).
-- GPL-3.0
-----------------------------------
require('modules/module_utils')
-----------------------------------
local m = Module:new('prestige')
local S = require('modules/prestige/lua/prestige_settings')

local JOBS = { 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP' }
local JOB_TITLES = { 'WARRIOR', 'MONK', 'WHITE_MAGE', 'BLACK_MAGE', 'RED_MAGE', 'THIEF', 'PALADIN', 'DARK_KNIGHT', 'BEASTMASTER', 'BARD',
    'RANGER', 'SAMURAI', 'NINJA', 'DRAGOON', 'SUMMONER', 'BLUE_MAGE', 'CORSAIR', 'PUPPETMASTER' }
local MAX_RANK = 5
local NEED = tonumber(S.NEED_LEVEL) or 75
local STARS = { [0] = '-', '*', '**', '***', '****', '*****' }
-- (settings an older prestige_settings.lua doesn't have)
S.JOBS_NEEDED = S.JOBS_NEEDED or { 1, 3, 5, 8, 12 }
S.MARKS = S.MARKS or { 300, 500, 750, 1000, 1500 }
S.STARS = S.STARS or { 1, 3, 6, 10, 18 }
S.CAPSTONES = S.CAPSTONES or {}
if S.TITLE == nil then S.TITLE = true end
if S.ANNOUNCE == nil then S.ANNOUNCE = true end
local MARKS_VAR = 'XIFO_BATTLE_MARKS'   -- (battle_marks.lua's)

xi.prestige = xi.prestige or {}
local X = xi.prestige

-- Battle Marks are paid only where the battle_marks module is loaded and on
X.hasMarks = function()
    for _, mod in ipairs(xi.module and xi.module.registry or {}) do
        if mod.name == 'battle_marks' and mod.enabled ~= false then
            return true
        end
    end

    return false
end

local function tell(player, text)
    player:printToPlayer('[Prestige] ' .. text, xi.msg.channel.SYSTEM_3)
end

local function log(text)
    print('[prestige] ' .. text)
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
    local name = JOBS[job]
    return name and math.max(0, math.min(MAX_RANK, tonumber(player:getCharVar('PRESTIGE_' .. name)) or 0)) or 0
end

-- leveling a prestiged job back up now
X.running = function(player)
    local job = player:getMainJob()
    return X.rank(player, job) > 0 and player:getJobLevel(job) < NEED
end

local function jobsReady(player)
    local n = 0
    for job = 1, #JOBS do
        if player:getJobLevel(job) >= NEED or X.rank(player, job) > 0 then
            n = n + 1
        end
    end

    return n
end

-- how many different jobs have been prestiged, and the stars that gives
X.prestiged = function(player)
    local n = 0
    for job = 1, #JOBS do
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

-- { [mod id] = amount }: every job's bonus at its rank, and the capstones of the jobs at Prestige 5
X.bonuses = function(player)
    local out = {}
    for job, name in ipairs(JOBS) do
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

    return out
end

-- the capstones that aren't a stat: Reraise (PUP)
local function autoReraise(player)
    for job, name in ipairs(JOBS) do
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
        if b[1] == 'RERAISE' then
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

-- every minute while you are in an area: the Reraise capstone put back after it was used
local function keepUp(player)
    player:timer(60000, function(p)
        pcall(X.refresh, p)
        keepUp(p)
    end)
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

-- R: where everything stands; J: what a job gives (one line per bonus); C: its capstone; OPEN: show the page
X.sendData = function(player, full)
    local ranks, levels = {}, {}
    for job = 1, #JOBS do
        ranks[job], levels[job] = X.rank(player, job), player:getJobLevel(job)
    end

    if full then
        for _, name in ipairs(JOBS) do
            for _, b in ipairs(S.BONUSES[name] or {}) do
                mg(player, string.format('J|%s|%s|%s', name, (b[2]:gsub('|', '/')), list(b[3])))
            end

            local cap = S.CAPSTONES[name]
            if cap then
                mg(player, string.format('C|%s|%s', name, (tostring(cap[3]):gsub('|', '/'))))
            end
        end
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
    if not name then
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

    X.refresh(player)
    log(string.format('%s: %s is now Prestige %d', player:getName(), name, rank + 1))
    tell(player, string.format('%s is now Prestige %d, and starts again at level 1!', name, rank + 1))
    for _, b in ipairs(S.BONUSES[name] or {}) do
        if b[3][rank + 1] ~= 0 then
            tell(player, 'On every job, for good: ' .. string.format(b[2], b[3][rank + 1]) .. '.')
        end
    end

    pcall(reward, player, job, rank + 1)
    if rank + 1 == MAX_RANK and S.CAPSTONES[name] and S.CAPSTONES[name][1] == 'RERAISE' then
        keepUp(player)
    end
    local stars = X.stars(player)
    if stars > starsBefore then
        tell(player, string.format('A new star by your name: %d of %d!', stars, #S.STARS))
    end

    if player:getLocalVar('PRESTIGE_MG') ~= 0 then
        X.sendData(player, false)
        mg(player, string.format('NEW|%s|%d|%d', name, rank + 1, stars))
    end

    return true
end

-----------------------------------
-- what you see
-----------------------------------
local function bonusLines(player)
    local lines = {}
    for job, name in ipairs(JOBS) do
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

local function showRewards(player)
    for _, name in ipairs(JOBS) do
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
    for j = 1, #JOBS do
        total = total + X.rank(player, j)
    end

    tell(player, string.format('%s: Prestige %d of %d %s   All jobs: %d of %d ranks, %d jobs prestiged, %d of %d stars.', name, rank,
        MAX_RANK, STARS[rank], total, MAX_RANK * #JOBS, X.prestiged(player), X.stars(player), #S.STARS))
    if X.running(player) then
        tell(player, string.format('Leveling back up: %d of %d, at %sx experience.', player:getJobLevel(job), NEED,
            tostring(X.runRate(rank))))
    else
        tell(player, X.refusal(player) or string.format('%s is ready for Prestige %d. See %s in Upper Jeuno.', name, rank + 1, S.NPC.name))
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

local function progress(player)
    showStatus(player)
    if player:getLocalVar('PRESTIGE_MG') ~= 0 then
        X.sendData(player, false)
        mg(player, 'OPEN')
    end
end

local function npcMenu(player)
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
            for _, b in ipairs(S.BONUSES[JOBS[now]] or {}) do
                if b[3][at + 1] ~= 0 then
                    tell(p, 'You get, on every job: ' .. string.format(b[2], b[3][at + 1]) .. '.')
                end
            end

            local cap = S.CAPSTONES[JOBS[now]]
            if at + 1 == MAX_RANK and cap then
                tell(p, 'And its capstone, on every job: ' .. cap[3] .. '.')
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
        { 'My progress', progress },
        { 'My bonuses', showBonuses },
        { 'What each job gives', showRewards },
    })
end

X.menu = npcMenu

xi.module.registerCommand('prestige', {
    cmdprops = { permission = 0, parameters = 's' },
    onTrigger = function(player, what)
        what = string.lower(what or '')
        if what == 'bonuses' then
            showBonuses(player)
        elseif what == 'rewards' then
            showRewards(player)
        elseif what == 'mg' or what == 'mgfull' then
            X.sendData(player, what == 'mgfull')
        elseif what == 'page' then
            X.sendData(player, true)
            mg(player, 'OPEN')
        else
            showStatus(player)
            tell(player, '!prestige bonuses: what you have.   !prestige rewards: what each job gives.')
        end
    end,
})

-- for a GM: puts a rank right (your target, or yourself). Levels are not touched, and nothing is paid.
xi.module.registerCommand('setprestige', {
    cmdprops = { permission = 1, parameters = 'si' },
    onTrigger = function(player, jobName, rank)
        jobName, rank = string.upper(jobName or ''), tonumber(rank)
        local known = false
        for _, name in ipairs(JOBS) do
            known = known or name == jobName
        end

        if not known or not rank or rank < 0 or rank > MAX_RANK or rank % 1 ~= 0 then
            tell(player, '!setprestige <job, like DRK> <0 to 5>')
            return
        end

        local target = player:getCursorTarget()
        target = target and target:isPC() and target or player
        target:setCharVar('PRESTIGE_' .. jobName, rank)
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
m:addOverride('xi.player.onGameIn', function(player, firstLogin, zoning)
    local result = super(player, firstLogin, zoning)
    player:timer(1, function(p)
        local ok, err = pcall(X.refresh, p)
        if not ok then
            log('bonuses: ' .. tostring(err))
        end

        if ok and autoReraise(p) then
            keepUp(p)
        end
    end)

    return result
end)

local function placeNpc()
    local n = S.NPC
    local zone = xi.zone[n.zone] and GetZone(xi.zone[n.zone])
    if not zone then
        return false
    end

    local look = 2368
    if xi.crowds and type(xi.crowds.makeLook) == 'function' then
        local ok, l = pcall(xi.crowds.makeLook, 1, 5, 'PLD', 3)
        look = ok and l or look
    end

    return zone:insertDynamicEntity({
        objtype = xi.objType.NPC, name = n.name, packetName = n.name, look = look,
        x = n.x, y = n.y, z = n.z, rotation = n.rot, widescan = 1,
        onTrigger = function(player, npc)
            local ok, err = pcall(npcMenu, player)
            if not ok then
                log('menu: ' .. tostring(err))
            end
        end,
    }) ~= nil
end

m:addOverride('xi.server.onServerStart', function()
    super()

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

    local ok, placed = pcall(placeNpc)
    log(ok and placed and S.NPC.name .. ' is in place' or 'ready (the NPC is not on this map server' .. (ok and ')' or ': ' .. tostring(placed) .. ')'))
end)

return m
