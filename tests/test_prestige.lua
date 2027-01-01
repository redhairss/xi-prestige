-- luajit tests/test_prestige.lua <server folder>    No server, no database: the module against a pretend world, with the
-- server's own module_utils.lua (overrides), stat list, job list and exp formula.
local SV = arg[1]; assert(SV, 'usage: test_prestige.lua <server folder>')
local LUA = 'mod/files/prestige/lua/'
math.randomseed(tonumber(arg[2]) or os.time())
local n = 0; local function ok(c, what) n = n + 1; if not c then error('FAILED: ' .. what, 2) end end
local LOG = {}; print = function(...) LOG[#LOG + 1] = table.concat({ ... }, ' ') end
xi = { objType = { NPC = 0, PC = 1, TRUST = 2, MOB = 3 }, msg = { channel = { SYSTEM_3 = 1 }, area = { SYSTEM = 4 } }, title = { PARAGON_OF_DARK_KNIGHT_EXCELLENCE = 198, PARAGON_OF_WARRIOR_EXCELLENCE = 218 }, zone = { UPPER_JEUNO = 244, RULUDE_GARDENS = 243 }, settings = { main = { BOOK_EXP_RATE = 20, EXP_RATE = 20 }, map = { EXP_RATE = 20 } },
    keyItem = {}, region = {}, mobDifficulty = { DECENT_CHALLENGE = 3 }, mobMod = { EXP_BONUS = 28 }, effect = { LEVEL_SYNC = 1, LEVEL_RESTRICTION = 2, DEDICATION = 3, SIGNET = 4, SANCTION = 5, RERAISE = 113 }, player = {}, server = {}, mob = {}, regime = {} }
utils = { clamp = function(v, a, b) return math.max(a, math.min(b, v)) end, splitStr = function(s) local t = {}; for p in s:gmatch('[^.]+') do t[#t + 1] = p end return t end }
npcUtil = {}
dofile(SV .. '/scripts/enum/mod.codegen.lua'); dofile(SV .. '/scripts/enum/job.codegen.lua')
package.loaded['modules/module_utils'] = true; dofile(SV .. '/modules/module_utils.lua')
package.loaded['modules/prestige/lua/prestige_settings'] = dofile(LUA .. 'prestige_settings.lua')
local S = package.loaded['modules/prestige/lua/prestige_settings']

-- the world
local PLACED, TIMERS = nil, {}
GetZone = function(id) return id == 243 and { insertDynamicEntity = function(_, t) PLACED = t; return {} end } or nil end
local byId = {}; GetPlayerByID = function(id) return byId[id] end
local E = {}; E.__index = E
local function entity(t, id, name) local e = setmetatable({ type = t, id = id, name = name, vars = {}, loc = {}, mods = {}, jobs = {}, mjob = 8, said = {}, eff = {}, exp = 0, got = 0 }, E); byId[id] = e; return e end
function E:getObjType() return self.type end  function E:isPC() return self.type == 1 end  function E:getID() return self.id end  function E:getName() return self.name end
function E:getCharVar(k) return self.vars[k] or 0 end  function E:setCharVar(k, v) self.vars[k] = v end
function E:getLocalVar(k) return self.loc[k] or 0 end  function E:setLocalVar(k, v) assert(v >= 0 and v % 1 == 0); self.loc[k] = v end
function E:addMod(k, v) self.mods[k] = (self.mods[k] or 0) + v end  function E:getMod(k) return self.mods[k] or 0 end
function E:getMainJob() return self.mjob end  function E:getJobLevel(j) return self.jobs[j] or 0 end  function E:getMainLvl() return self.jobs[self.mjob] or 0 end
function E:setLevel(l) if self.broken then error('no') end; self.jobs[self.mjob] = l; self.exp = 499 end
function E:delExp(x) self.exp = math.max(0, self.exp - x); self.vars.expLost = x end
function E:addExp(x) self.got = self.got + x end
function E:updateHealth() self.healths = (self.healths or 0) + 1 end
function E:getMaxHP() return 100 end  function E:getMaxMP() return 50 end  function E:setHP(v) self.hp = v end  function E:setMP(v) self.mp = v end
function E:isEngaged() return self.fighting end  function E:hasStatusEffect(e) return self.eff[e] or false end  function E:hasKeyItem() return false end
function E:getStatusEffect() end
function E:addStatusEffect(e, p, t, d) self.eff[e] = true; self.raised = (self.raised or 0) + 1 end
function E:addTitle(t) self.titles = self.titles or {}; self.titles[t] = true end  function E:setTitle(t) self.title = t end
local AREA = {}; function E:printToArea(t) AREA[#AREA + 1] = t end
function E:getMaster() return self.master end  function E:getCursorTarget() return self.cursor end
function E:printToPlayer(t) self.said[#self.said + 1] = t end
local CLOCK = 100000; function E:getPlaytime() return CLOCK end
local MINUTES = {}; function E:timer(ms, fn) if ms >= 60000 then if MINUTES then MINUTES[#MINUTES + 1] = { self, fn } end; return end; TIMERS[#TIMERS + 1] = { self, fn } end
function E:customMenu(t) self.menu = t; assert(#t.options <= 5); for _, o in ipairs(t.options) do assert(#o[1] <= 40, o[1]) end end
local function run() while #TIMERS > 0 do local t = table.remove(TIMERS, 1); t[2](t[1]) end end
local function pick(p, label) for _, o in ipairs(p.menu.options) do if o[1]:find(label, 1, true) then p.menu = nil; o[2](p); run(); return end end error('no choice ' .. label) end
local function heard(p, t) for _, s in ipairs(p.said) do if s:find(t, 1, true) then return true end end return false end

-- the server's own functions, then the module over them
dofile(SV .. '/scripts/globals/experience_points.lua')
local realCalc = xi.experiencePoints.calculate
xi.player.onGameIn = function() return 'in' end; xi.player.onPlayerLevelUp = function() end; xi.server.onServerStart = function() end
local bookSeen, missionSeen
xi.regime.checkRegime = function(p, boom) bookSeen = xi.settings.main.BOOK_EXP_RATE; if boom == 'boom' then error('page') end; p:addExp(100 * bookSeen) end
xi.mob.onMobDeathEx = function(mob, p, a, b) ok(mob == 'mob' and a == true and b == false, 'arguments kept'); bookSeen = xi.settings.main.BOOK_EXP_RATE; return 'dead' end
npcUtil.completeMission = function(p, a, b, c) missionSeen = xi.settings.main.EXP_RATE; return true, nil, c end
npcUtil.completeQuest = function() return true end; npcUtil.giveReward = function() return true end
xi.module.registry, xi.module.commandRegistry = {}, {}; xi.battleMarks = true
local mod = dofile(LUA .. 'prestige.lua')
local cmds = {}; for _, c in ipairs(xi.module.commandRegistry) do cmds[c.name] = c.command end
ok(cmds.prestige and cmds.setprestige and cmds.setprestige.cmdprops.permission == 1, 'commands')
local applied = 0
for _, o in ipairs(mod.overrides) do
    local name, fn = o[1] or o.name, o[2] or o.func
    local parts = utils.splitStr(name); local t = _G; for i = 1, #parts - 1 do t = t[parts[i]] end
    applyOverride(t, parts[#parts], fn, name, 'prestige.lua'); applied = applied + 1
end
ok(applied == 5, 'five overrides'); xi.server.onServerStart()
ok(PLACED and PLACED.name == 'Emeritus' and PLACED.x == -6.28, 'the NPC stands in Ru\'Lude Gardens')
for _, l in ipairs(LOG) do ok(not l:find('no stat', 1, true), l) end
-- settings make sense: 18 jobs, five steps each, never going down
local jobs = 0; for name, list in pairs(S.BONUSES) do jobs = jobs + 1; ok(name == 'TIM' or xi.job[name] and xi.job[name] <= 22, name); for _, b in ipairs(list) do ok(xi.mod[b[1]] and #b[3] == 5, name .. ' ' .. b[1]); for i = 2, 5 do ok(b[3][i] >= b[3][i - 1], name) end end end
ok(jobs == 23, '22 jobs and the Time Mage'); ok(xi.job.TIM == nil, 'no Time Mage on a plain server')

local p = entity(1, 10, 'Tester'); local M = xi.mod
p.jobs = { [8] = 75, [1] = 75 }
ok(xi.player.onGameIn(p) == 'in', 'game in keeps its answer'); run(); ok(next(p.mods) == nil and not p.healths, 'no rank, nothing touched')
p.jobs[8] = 74; PLACED.onTrigger(p); pick(p, 'Prestige this job'); ok(not p.menu and heard(p, 'level 75 first') and p.jobs[8] == 74, 'not 75 yet'); p.jobs[8] = 75
for why, set in pairs({ ['fighting'] = function(on) p.fighting = on end, ['level synced'] = function(on) p.eff[1] = on end, ['Hardcore'] = function(on) p.vars['[HC]Mode'] = on and 1 or 0 end, ['level 75 first'] = function(on) p.jobs[8] = on and 74 or 75 end }) do
    p.said = {}; set(true); p.jobs[3] = 75; ok(not xi.prestige.start(p, 8, 0) and heard(p, why) and p.vars.PRESTIGE_DRK == nil, 'refused: ' .. why); set(false)
end
-- saying no, at either question
PLACED.onTrigger(p); pick(p, 'Prestige this job'); pick(p, 'No'); ok(p.jobs[8] == 75, 'first no')
PLACED.onTrigger(p); pick(p, 'Prestige this job'); pick(p, 'Yes'); pick(p, 'No, keep'); ok(p.jobs[8] == 75 and not p.vars.PRESTIGE_DRK, 'second no')
-- a different job by the time of the answer
PLACED.onTrigger(p); pick(p, 'Prestige this job'); pick(p, 'Yes'); p.mjob = 1; pick(p, 'Yes, start DRK'); ok(p.jobs[8] == 75 and p.jobs[1] == 75 and not p.vars.PRESTIGE_WAR, 'job changed'); p.mjob = 8
-- a reset the server refuses gives no rank
p.broken = true; ok(not xi.prestige.start(p, 8, 0) and p.vars.PRESTIGE_DRK == 0 and p.jobs[8] == 75, 'failed reset'); p.broken = nil
-- yes (a mate out gets nothing now)
local mate = entity(2, 99, 'Mate'); mate.loc.SQUAD_ID = 5; mate.master = p
xi.squad = { activeMates = function() return { { mate = mate } } end, bodies = function() return {} end }
p.vars.XIFO_BATTLE_MARKS = 40; p.loc.PRESTIGE_MG = 1; p.said = {}
PLACED.onTrigger(p); pick(p, 'Prestige this job'); pick(p, 'Yes'); local late = p.menu.options[2][2]; pick(p, 'Yes, start DRK')
ok(p.vars.PRESTIGE_DRK == 1 and p.jobs[8] == 1 and p.exp == 0 and p.vars.expLost == 0, 'level 1, rank 1, exp 0')
ok(p.jobs[1] == 75, 'other jobs untouched'); ok(p.mods[M.ATT] == 5 and next(mate.mods) == nil, 'attack +5, the squad nothing')
ok(p.vars.XIFO_BATTLE_MARKS == 340 and heard(p, '300 Battle Marks'), 'marks paid'); ok(p.titles[198] and p.title == 198 and heard(p, 'Paragon of Dark Knight Excellence'), 'title')
ok(AREA[1] and AREA[1]:find('Tester has reached Prestige 1 on DRK', 1, true), 'the server hears'); ok(heard(p, 'A new star by your name: 1 of 5'), 'first star')
ok(heard(p, '[MG:P]R|1|0,0,0,0,0,0,0,1,') and heard(p, '[MG:P]NEW|DRK|1|1'), 'Mistglass told')
late(p); run(); ok(p.vars.PRESTIGE_DRK == 1, 'the same answer twice counts once')
ok(xi.prestige.running(p), 'leveling back up'); p.said = {}; cmds.prestige.onTrigger(p); ok(heard(p, 'DRK: Prestige 1 of 5') and heard(p, '1 of 75, at 8x') and heard(p, '1 of 5 stars'), 'status')
-- bonuses go on once, and again on a new body after a zone line
for _ = 1, 3 do xi.prestige.refresh(p); xi.prestige.refresh(mate) end; ok(p.mods[M.ATT] == 5 and next(mate.mods) == nil, 'not twice')
p.mods, p.loc = {}, {}; xi.player.onGameIn(p, false, true); run(); ok(p.mods[M.ATT] == 5, 'after a zone line')
-- a mate that is out as a character gets nothing
local body = entity(1, 50, 'Body'); body.vars['[Bot]Started'] = 1; xi.v2 = { member = { cardOf = function(e) if e == body then return 7, 10 end end } }
xi.player.onGameIn(body); run(); ok(next(body.mods) == nil, 'a mate as a character'); local bot = entity(1, 51, 'Bot'); bot.vars['[Bot]Started'] = 1; bot.vars.PRESTIGE_DRK = 5; xi.player.onGameIn(bot); run(); ok(next(bot.mods) == nil, 'bots get nothing')
-- Treasure Hunter and exp stay yours; ranks add up and go down again
p.vars.PRESTIGE_THF, p.vars.PRESTIGE_COR = 5, 5; xi.prestige.refresh(p); xi.prestige.refresh(mate)
ok(p.mods[M.TREASURE_HUNTER] == 2 and p.mods[M.EXP_BONUS] == 10 and p.mods[M.EVA] == 15 and p.mods[M.CRITHITRATE] == 3 and p.mods[M.STORETP] == 5 and next(mate.mods) == nil, 'bonuses and capstones (THF, COR at 5)')
cmds.setprestige.onTrigger(p, 'thf', 0); cmds.setprestige.onTrigger(p, 'cor', '0'); ok(p.mods[M.TREASURE_HUNTER] == 0 and p.mods[M.EVA] == 0 and p.mods[M.CRITHITRATE] == 0 and p.mods[M.STORETP] == 0, 'taken off again')
-- a capstone below 0, and the Reraise one
cmds.setprestige.onTrigger(p, 'pld', 5); ok(p.mods[M.DMGPHYS] == -500 and p.mods[M.DEF] == 60, 'PLD: -5% physical damage taken')
cmds.setprestige.onTrigger(p, 'pld', 4); ok(p.mods[M.DMGPHYS] == 0 and p.mods[M.DEF] == 40, 'and off at 4'); cmds.setprestige.onTrigger(p, 'pld', 0)
cmds.setprestige.onTrigger(p, 'pup', 5); ok(p.eff[113] and p.raised == 1, 'PUP 5: Reraise on'); xi.prestige.refresh(p); ok(p.raised == 1, 'not again while it is on')
p.eff[113] = nil; xi.prestige.refresh(p); ok(p.eff[113] and p.raised == 2, 'back after it was used'); cmds.setprestige.onTrigger(p, 'pup', 0); p.eff[113] = nil
-- what Mistglass gets: the whole list once, and the page
p.said = {}; cmds.prestige.onTrigger(p, 'mgfull'); local j, c = 0, 0
for _, t in ipairs(p.said) do if t:find('[MG:P]J|', 1, true) then j = j + 1 elseif t:find('[MG:P]C|', 1, true) then c = c + 1 end end
ok(j == 24 and c == 18 and heard(p, '[MG:P]J|DRK|Attack +%d|5,10,15,20,25') and heard(p, '[MG:P]C|PUP|Auto-Reraise'), 'bonus lines')
p.said = {}; cmds.prestige.onTrigger(p, 'mg'); local rl = 0; for _, l in ipairs(p.said) do if l:find('[MG:P]R|', 1, true) then rl = rl + 1 end end; ok(rl == 1 and heard(p, '|1,3,5,8,12|75|1,3,6,10,18|8|') and heard(p, '|8,6,5,4,3|20'), 'one line, with the rates')
-- a server without Battle Marks: none paid, and Mistglass told there are none
S.AF_VENDOR = false; xi.battleMarks = nil; p.said = {}; cmds.prestige.onTrigger(p, 'mg'); ok(heard(p, '|8|-1|'), 'no marks to show')
local nomarks = entity(1, 78, 'NoMarks'); nomarks.jobs = { [8] = 75 }; nomarks.vars.XIFO_BATTLE_MARKS = 0; ok(xi.prestige.start(nomarks, 8, 0) and nomarks.vars.XIFO_BATTLE_MARKS == 0 and not heard(nomarks, 'Battle Marks'), 'no marks paid')
xi.battleMarks = true
p.said = {}; cmds.prestige.onTrigger(p, 'page'); ok(heard(p, '[MG:P]OPEN'), 'the page')
p.loc.PRESTIGE_MG = 0; p.said = {}; cmds.prestige.onTrigger(p, 'page'); ok(not heard(p, '[MG:P]') and heard(p, 'All jobs:') and heard(p, 'needs the Mistglass add-on') and p.loc.PRESTIGE_MG == 0, 'the page without Mistglass: only text'); p.loc.PRESTIGE_MG = 1
local stranger = entity(1, 77, 'Stranger'); stranger.jobs = { [8] = 75 }; xi.prestige.start(stranger, 8, 0); for _, t in ipairs(stranger.said) do ok(not t:find('[MG:P]', 1, true), 'nothing for who never asked') end
p.said = {}; cmds.setprestige.onTrigger(p, 'XXX', 2); cmds.setprestige.onTrigger(p, 'DRK', 6); ok(p.vars.PRESTIGE_DRK == 1 and #p.said == 2, 'bad GM input')
-- exp: the server's real formula, then a quarter of it on a 20x server at 5x
local foe = { getMobMod = function() return 0 end, getMainLvl = function() return 10 end, getMod = function() return 0 end }
local d = { baseExp = 200, highestMemberLevel = 10, memberLevel = 10, memberTNL = 100, highestMemberTNL = 100, partySize = 1, mobDifficulty = 4, chainActive = false, regionId = 0 }
p.jobs[8] = 10; local full = realCalc(p, foe, d).exp; ok(full > 100, 'the real formula ran'); ok(xi.experiencePoints.calculate(p, foe, d).exp == math.floor(full * 0.4), 'kills at 8x after Prestige 1')
p.mjob = 1; ok(xi.experiencePoints.calculate(p, foe, d).exp == full, 'another job at the full rate'); p.mjob = 8
xi.settings.map.EXP_RATE = 1; ok(xi.experiencePoints.calculate(p, foe, d).exp == math.floor(full * 0.4), 'a 1x server: 0.4x (share)')
S.RUN_EXP_MODE = 'fixed'; ok(xi.experiencePoints.calculate(p, foe, d).exp == full, 'fixed: never above the server'); S.RUN_EXP_MODE = 'share'; xi.settings.map.EXP_RATE = 20
p.got = 0; xi.regime.checkRegime(p); ok(p.got == 800 and xi.settings.main.BOOK_EXP_RATE == 20, 'book pages at 8x, setting put back')
ok(not pcall(xi.regime.checkRegime, p, 'boom') and xi.settings.main.BOOK_EXP_RATE == 20, 'put back after an error too')
ok(xi.mob.onMobDeathEx('mob', p, true, false) == 'dead' and bookSeen == 8, 'camp bonus at 8x'); ok(xi.mob.onMobDeathEx('mob', nil, true, false) == 'dead' and bookSeen == 20, 'nobody\'s kill')
local a, b, c = npcUtil.completeMission(p, 1, 2, 'x'); ok(a == true and b == nil and c == 'x' and missionSeen == 8 and xi.settings.main.EXP_RATE == 20, 'missions at 8x, answers kept')
-- slower each rank: 6x, 5x, 4x, 3x; one number in an older settings file still works
for rank, want in ipairs({ 8, 6, 5, 4, 3 }) do p.vars.PRESTIGE_DRK = rank; p.got = 0; xi.regime.checkRegime(p); ok(math.abs(p.got - 100 * want) < 0.01, 'rank ' .. rank .. ' at ' .. want .. 'x') end
-- share mode suits any server; fixed mode, and an older settings file with one number, are rates as they are
local X = xi.prestige
ok(X.runRate(1, 20) == 8 and X.runRate(5, 20) == 3 and X.runRate(1, 5) == 2 and X.runRate(3, 1) == 0.25 and X.runRate(5, 1) == 0.15, 'share of any server')
S.RUN_EXP_MODE = 'fixed'; ok(X.runRate(1, 20) == 8 and X.runRate(1, 5) == 5 and X.runRate(5, 5) == 3 and X.runRate(2, 1) == 1, 'fixed, never above the server')
S.RUN_EXP_MODE, S.RUN_EXP_RATE = nil, 5; ok(X.runRate(4, 20) == 5, 'an older settings file: one number')
S.RUN_EXP_MODE, S.RUN_EXP_RATE = 'share', { 8, 6, 5, 4, 3 }; p.vars.PRESTIGE_DRK = 1
p.jobs[8] = 75; xi.regime.checkRegime(p); ok(bookSeen == 20 and not xi.prestige.running(p), 'back at 75: normal again')
-- all the way: every rank asks for its number of jobs, and there is no sixth
for j = 1, 18 do p.jobs[j] = 0 end; p.jobs[8] = 75; p.vars.PRESTIGE_DRK = 1
for rank = 1, 4 do
    local need = S.JOBS_NEEDED[rank + 1]; for j = 1, 18 do p.jobs[j] = 0 end; p.jobs[8] = 75; local have = 1
    for j = 1, 18 do if j ~= 8 and have < need - 1 then p.jobs[j] = 75; have = have + 1 end end
    ok(xi.prestige.refusal(p) ~= nil, 'one job short for ' .. rank + 1); for j = 1, 18 do if p.jobs[j] == 0 then p.jobs[j] = 75; break end end
    ok(xi.prestige.start(p, 8, rank) and p.vars.PRESTIGE_DRK == rank + 1, 'rank ' .. rank + 1); p.jobs[8] = 75
end
ok(p.mods[M.ATT] == 25 and p.mods[M.ALL_WSDMG_ALL_HITS] == 5 and next(mate.mods) == nil, 'full attack and the DRK capstone'); ok(not xi.prestige.start(p, 8, 5) and p.vars.PRESTIGE_DRK == 5 and p.jobs[8] == 75, 'no sixth')
cmds.prestige.onTrigger(p, 'bonuses'); cmds.prestige.onTrigger(p, 'rewards'); ok(heard(p, 'DRK: Attack +5/10/15/20/25; at 5: Weapon skill damage +5%') and heard(p, 'MNK: Max HP +2/4/6/8/10%'), 'reward list')
ok(heard(p, 'Capstone! On every job, for good: Weapon skill damage +5%'), 'capstone told'); ok(p.vars.XIFO_BATTLE_MARKS >= 340 + 500 + 750 + 1000 + 1500, 'every rank paid')
-- stars: 1, 3, 6, 10, 18 jobs prestiged
local q = entity(1, 60, 'Stars'); local want = { [0] = 0, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 4, 5 }
for nj = 0, 18 do for i, name in ipairs({ 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP' }) do q.vars['PRESTIGE_' .. name] = i <= nj and 1 or 0 end
    ok(xi.prestige.stars(q) == want[nj], 'stars at ' .. nj) end
-- every capstone is a stat this server has (or Reraise)
for name, cap in pairs(S.CAPSTONES) do ok(cap[1] == 'RERAISE' or xi.mod[cap[1]], 'capstone ' .. name) end
-- 0.3.0: the confirm preview, run records, the run-finished message, the next-rank hint, history, the self-check
local X = xi.prestige
local r = entity(1, 70, 'Runner'); r.jobs = { [8] = 75, [6] = 70, [14] = 49, [2] = 7 }; r.vars.XIFO_BATTLE_MARKS = 0
local pv = table.concat(X.preview(r), ' / ')
ok(pv:find('Attack +5', 1, true) and pv:find('300 Battle Marks', 1, true) and pv:find('Paragon of Dark Knight Excellence', 1, true)
    and pv:find('A new star by your name (1 of 5)', 1, true) and pv:find('at 8x experience', 1, true), 'preview: ' .. pv)
PLACED.onTrigger(r); pick(r, 'Prestige this job'); ok(heard(r, 'Prestige 1 for DRK gives you:') and heard(r, '300 Battle Marks.'), 'the NPC shows the preview'); r.menu = nil
CLOCK = 100000; ok(X.start(r, 8, 0), 'prestiged'); ok(r.vars.PRESTIGE_DRK_ON1 > 0 and r.vars.PRESTIGE_DRK_RUN == 100001, 'run started: date and play clock')
r.vars.PRESTIGE_THF = nil
pv = table.concat(X.preview(r), ' / ')
-- the hint while running: DRK back to 75, and 3 jobs (has DRK only): THF and DRG closest
local hint = X.nextHint(r); ok(hint and hint:find('DRK back to 75 (now 1)', 1, true) and hint:find('3 jobs at 75: you have 1 (DRK)', 1, true) and hint:find('Closest: THF 70, DRG 49, MNK 7', 1, true), 'hint: ' .. tostring(hint))
r.said = {}; cmds.prestige.onTrigger(r); ok(heard(r, 'Leveling back up') and heard(r, 'Closest: THF 70'), '!prestige shows the hint')
-- levels on the way don't finish it; 75 does, with the time of play
r.jobs[8] = 40; xi.player.onPlayerLevelUp(r); ok(r.vars.PRESTIGE_DRK_RUN == 100001, 'not yet at 40')
CLOCK = 100000 + 3 * 3600 + 12 * 60; r.jobs[8] = 75; r.said = {}; AREA = {}; r.loc.PRESTIGE_MG = 1
xi.player.onPlayerLevelUp(r)
ok(heard(r, 'DRK is back to 75! Your Prestige 1 run took 3h 12m of play (your best DRK run yet).'), 'run done, timed')
ok(r.vars.PRESTIGE_DRK_RUN == 0 and r.vars.PRESTIGE_DRK_T1 == 11520 and r.vars.PRESTIGE_DRK_BEST == 11520, 'run saved')
ok(#AREA >= 1 and AREA[#AREA]:find('finished a Prestige 1 run on DRK in 3h 12m', 1, true), 'the server hears')
ok(heard(r, 'Prestige 2 of DRK needs 3 jobs at 75'), 'what next')
ok(heard(r, '[MG:P]DONE|DRK|1|11520|11520') and heard(r, '[MG:P]H|DRK|'), 'Mistglass told')
-- a second, faster run is the new best; a slower one isn't
r.jobs[6], r.jobs[14] = 75, 75; CLOCK = 200000; ok(X.start(r, 8, 1), 'prestige 2'); CLOCK = 200000 + 2 * 3600; r.jobs[8] = 75; r.said = {}
xi.player.onPlayerLevelUp(r); ok(r.vars.PRESTIGE_DRK_BEST == 7200 and heard(r, 'took 2h 00m'), 'a new best')
-- the rank but no level after the run doesn't count twice; a run from before records just says it's done
xi.player.onPlayerLevelUp(r); ok(r.vars.PRESTIGE_DRK_T2 == 7200, 'once')
-- dying at 75 and earning the level back: no slow experience, no second 'finished' message
local heardBefore = #AREA; r.jobs[8] = 74; ok(not X.running(r), 'a finished run stays finished at 74'); r.jobs[8] = 75; r.said = {}; xi.player.onPlayerLevelUp(r)
ok(#AREA == heardBefore and #r.said == 0, 'and is not announced again')
r.vars.PRESTIGE_DRK_DONE = nil; r.jobs[8] = 74; ok(not X.running(r), 'also when it finished before _DONE was kept'); r.vars.PRESTIGE_DRK_T2 = nil; ok(X.running(r), 'a run not finished is running')
local old = entity(1, 71, 'Old'); old.jobs = { [8] = 75 }; old.vars.PRESTIGE_DRK = 1; xi.player.onPlayerLevelUp(old)
ok(heard(old, 'Your Prestige 1 run is done.') and not old.vars.PRESTIGE_DRK_T1, 'an untimed run')
-- not a bot, not another job, not a job never prestiged
heardBefore = #AREA; old.jobs[8] = 74; ok(not X.running(old), 'an untimed run stays finished'); old.jobs[8] = 75; xi.player.onPlayerLevelUp(old); ok(#AREA == heardBefore, 'once too')
local bot = entity(1, 72, 'Bot'); bot.jobs = { [8] = 75 }; bot.vars.PRESTIGE_DRK = 1; bot.vars['[Bot]Started'] = 1; ok(not X.levelUp(bot), 'not a bot')
local fresh = entity(1, 73, 'Fresh'); fresh.jobs = { [8] = 75 }; ok(not X.levelUp(fresh), 'never prestiged')
-- milestones: marks once each, boosts that add up, only on that job, gone when the run is done
AREA = {}
local g = entity(1, 80, 'Climber'); g.jobs = { [8] = 75, [1] = 75 }; ok(X.start(g, 8, 0), 'climb'); g.vars.XIFO_BATTLE_MARKS = 0
local function lv(n) g.jobs[8] = n; g.said = {}; xi.player.onPlayerLevelUp(g) end
lv(14); ok(#g.said == 0 and g.vars.XIFO_BATTLE_MARKS == 0, 'nothing at 14')
lv(15); ok(g.vars.XIFO_BATTLE_MARKS == 25 and g.mods[M.REGEN] == 1 and g.mods[M.REFRESH] == 1 and heard(g, 'DRK level 15 on your Prestige 1 run: 25 Battle Marks and Regen +1, Refresh +1 for this run.'), 'level 15')
lv(14); lv(15); ok(g.vars.XIFO_BATTLE_MARKS == 25 and g.mods[M.REGEN] == 1 and #g.said == 0, 'dying back and forth pays once and keeps the boost')
g.said = {}; cmds.prestige.onTrigger(g); ok(heard(g, "This run's boosts: Regen +1, Refresh +1.") and heard(g, 'Next reward at level 30: 50 Battle Marks and Accuracy +5'), 'status')
lv(46); ok(g.vars.XIFO_BATTLE_MARKS == 150 and g.mods[M.ACC] == 5 and g.mods[M.ATT] == 15 and g.mods[M.MATT] == 5, 'two at once')
g.mjob = 1; X.refresh(g); ok(g.mods[M.ATT] == 5 and g.mods[M.REGEN] == 0 and g.mods[M.ACC] == 0, 'another job: the bonus, not the boosts'); g.mjob = 8
ok(#MINUTES > 0, 'a check every minute'); local mine; for _, t in ipairs(MINUTES) do if t[1] == g then ok(not mine, 'only one'); mine = t end end; mine[2](g); ok(g.mods[M.ATT] == 15, 'back on the job: put on within a minute')
g.mods, g.loc = {}, {}; g.said = {}; xi.player.onGameIn(g, false, true); run(); ok(g.mods[M.ATT] == 15 and g.mods[M.REGEN] == 1 and #g.said == 0, 'after a zone line, not paid again')
lv(60); ok(g.vars.XIFO_BATTLE_MARKS == 250 and g.mods[M.EXP_BONUS] == 15, 'level 60')
lv(75); ok(g.mods[M.EXP_BONUS] == 0 and g.mods[M.REGEN] == 0 and g.mods[M.ATT] == 5 and g.vars.XIFO_BATTLE_MARKS == 250 and heard(g, 'DRK is back to 75!'), 'done: boosts gone, bonus stays')
g.jobs[6], g.jobs[14] = 75, 75; ok(X.start(g, 8, 1) and X.milestone(g, 8) == 0, 'a new run starts clean'); g.vars.XIFO_BATTLE_MARKS = 0; lv(15); ok(g.vars.XIFO_BATTLE_MARKS == 25, 'and pays again')
-- a run that began before milestones: what it passed is given at the next login
local mid = entity(1, 81, 'Midway'); mid.jobs = { [8] = 16 }; mid.vars.PRESTIGE_DRK = 1; xi.player.onGameIn(mid); run(); ok(mid.vars.XIFO_BATTLE_MARKS == 25 and mid.mods[M.REGEN] == 1, 'caught up at login')
S.AF_VENDOR = false; xi.battleMarks = nil; mid.said = {}; mid.jobs[8] = 30; xi.player.onPlayerLevelUp(mid); ok(mid.vars.XIFO_BATTLE_MARKS == 25 and heard(mid, 'run: Accuracy +5') and not heard(mid, 'Marks'), 'no marks on a server without them'); xi.battleMarks = true
for _, st in ipairs(S.MILESTONES) do for _, b in ipairs(st[3]) do ok(xi.mod[b[1]], 'milestone stat ' .. b[1]) end end
-- perks: a point a rank, on that job only
E.getHPP = function(self) return self.hpp or 100 end; E.addHP = function(self, v) self.gotHP = (self.gotHP or 0) + v end; E.addMP = function(self, v) self.gotMP = (self.gotMP or 0) + v end
E.addTP = function(self, v) self.gotTP = (self.gotTP or 0) + v end; E.isAlive = function(self) return not self.dead end; E.checkKillCredit = function(self, mob) return not mob.weak end
local REAL_RANDOM = math.random
local k = entity(1, 90, 'Perky'); k.jobs = { [8] = 75, [1] = 75, [6] = 75 }; k.vars.XIFO_BATTLE_MARKS = 0
cmds.prestige.onTrigger(k, 'perks'); ok(heard(k, 'first perk point at Prestige 1') and heard(k, 'Reaper: Kills give back 4% HP / Kills give back 7% HP / Kills give back 10% HP') and not k.menu, 'perks before Prestige 1: told, not chosen')
ok(X.start(k, 8, 0) and heard(k, 'DRK has 1 perk point to spend: !prestige perks'), 'told about the point')
k.vars.XIFO_BATTLE_MARKS = 0; k.said = {}; cmds.prestige.onTrigger(k, 'perks'); ok(k.menu and k.menu.title == 'DRK perks (1 to spend)' and #k.menu.options == 4 and heard(k, 'Bloodrush 0/3: not yet; next Under half HP: Haste +5%'), 'the menu')
pick(k, 'Executioner'); ok(k.menu.title == 'Put a point in Executioner?', 'asked'); pick(k, 'No'); ok(k.menu and X.perks(k, 8)[2] == 0, 'no'); pick(k, 'Executioner'); pick(k, 'Yes')
ok(X.perks(k, 8)[2] == 1 and select(2, X.perks(k, 8)) == 0 and k.mods[M.ALL_WSDMG_ALL_HITS] == 4 and heard(k, 'Executioner 1 of 3: Weapon skill damage +4%, while you are on DRK.') and not k.menu, 'chosen and on')
ok(not X.choosePerk(k, 8, 1) and heard(k, 'no perk points left'), 'no second one')
k.mjob = 1; X.refresh(k); ok(k.mods[M.ALL_WSDMG_ALL_HITS] == 0 and k.mods[M.ATT] == 5, 'not on another job'); k.mjob = 8; X.refresh(k); ok(k.mods[M.ALL_WSDMG_ALL_HITS] == 4, 'back')
ok(not X.resetPerks(k, 8) and heard(k, 'costs 200 Battle Marks. You have 0.'), 'taking back costs marks'); k.vars.XIFO_BATTLE_MARKS = 250
ok(X.resetPerks(k, 8) and k.vars.XIFO_BATTLE_MARKS == 50 and k.mods[M.ALL_WSDMG_ALL_HITS] == 0 and select(2, X.perks(k, 8)) == 1, 'taken back'); ok(not X.resetPerks(k, 8) and k.vars.XIFO_BATTLE_MARKS == 50, 'nothing twice')
-- the low HP one: on under half, off again
do -- a job change without a zone line: the minute's check starts the low HP watch (0.7.1; before, only a login or a zone line did)
    local z = entity(1, 87, 'Changer'); z.jobs = { [8] = 75, [1] = 75 }; z.vars.PRESTIGE_DRK, z.vars.PRESTIGE_DRK_PERKS = 1, 1; z.mjob = 1; TIMERS, MINUTES = {}, {}
    xi.player.onGameIn(z, false, false); local t = table.remove(TIMERS, 1); t[2](z); local mine; for _, q in ipairs(MINUTES) do if q[1] == z then mine = q end end
    ok(mine and #TIMERS == 0 and X.perks(z, 8)[3] == 1, 'on another job: no watch'); z.mjob = 8; mine[2](z); ok(#TIMERS == 1, 'back on the job: the watch starts within a minute')
    z.hpp = 30; t = table.remove(TIMERS); t[2](z); ok(z.mods[M.HASTE_ABILITY] == 500, 'and the perk works'); TIMERS, MINUTES = {}, {}
end
MINUTES = nil; local before = #TIMERS; ok(X.choosePerk(k, 8, 3) and #TIMERS == before + 1 and (k.mods[M.HASTE_ABILITY] or 0) == 0, 'Bloodrush waits'); local function tick() local t = table.remove(TIMERS); t[2](t[1]) end
k.hpp = 49; tick(); ok(k.mods[M.HASTE_ABILITY] == 500, 'under half'); k.hpp = 0; tick(); ok(k.mods[M.HASTE_ABILITY] == 0, 'not when knocked out'); k.hpp = 30; tick(); k.hpp = 80; tick(); ok(k.mods[M.HASTE_ABILITY] == 0 and #TIMERS == before + 1, 'healed, one watch')
k.vars.XIFO_BATTLE_MARKS = 200; X.resetPerks(k, 8); tick(); ok(#TIMERS == before, 'the watch ends with the perk')
-- kills
local prey = { getLocalVar = function() return 0 end, getMaster = function() end }
S.RIVAL.CHANCE = 1e6; X.choosePerk(k, 8, 1); xi.mob.onMobDeathEx('mob', nil, true, false); X.onKill(prey, k); ok(k.gotHP == 4, 'Reaper'); prey.weak = true; X.onKill(prey, k); ok(k.gotHP == 4, 'not from a kill worth nothing'); prey.weak = nil
k.dead = true; X.onKill(prey, k); ok(k.gotHP == 4, 'not while down'); k.dead = nil
k.vars.PRESTIGE_DRK_PERKS = 33; ok(X.perks(k, 8)[2] == 0 and X.perks(k, 8)[3] == 0, 'more points than ranks: none count'); k.vars.PRESTIGE_DRK_PERKS = 0
k.vars.PRESTIGE_DRK = 5; for _ = 1, 3 do ok(X.choosePerk(k, 8, 1), 'a point') end; ok(not X.choosePerk(k, 8, 1) and heard(k, 'Reaper is already full'), 'three at most'); X.choosePerk(k, 8, 2); X.choosePerk(k, 8, 2); ok(k.vars.PRESTIGE_DRK_PERKS == 320 and select(2, X.perks(k, 8)) == 0, 'five points')
k.gotHP = 0; X.onKill(prey, k); ok(k.gotHP == 10, 'Reaper 3')
local np = 0; for name, list in pairs(S.PERKS) do np = np + 1; ok((xi.job[name] or name == 'TIM') and #list == 3, name); for _, pk in ipairs(list) do local st = pk[2]:gsub('^LOW:', ''); ok(#pk[3] == 3 and (xi.mod[st] or st:find('^KILL_[HMT]P$')) and #pk[1] <= 14, name .. ' ' .. pk[1]); for i = 1, 3 do ok(string.format(pk[4], (pk[5] or pk[3])[i]) and (pk[5] or pk[3])[i] > 0, 'text') end end end; ok(np == 23, 'perks for 23 jobs')
-- menus are short enough for the game (150 bytes in all; a choice comes back with its title in 127, name and wrapping included)
for _, j in ipairs({ 'WAR', 'MNK', 'WHM', 'BLM', 'RDM', 'THF', 'PLD', 'DRK', 'BST', 'BRD', 'RNG', 'SAM', 'NIN', 'DRG', 'SMN', 'BLU', 'COR', 'PUP', 'DNC', 'SCH', 'GEO', 'RUN' }) do
    xi.settings.main.ENABLE_SCH_DNC, xi.settings.main.ENABLE_GEO_RUN = xi.job[j] > 18, xi.job[j] > 18; k.mjob = xi.job[j]; k.vars['PRESTIGE_' .. j] = 5; k.vars['PRESTIGE_' .. j .. '_PERKS'] = 111
    for _, open in ipairs({ function() cmds.prestige.onTrigger(k, 'perks') end, function() X.menu(k) end, function() X.menu(k); pick(k, 'More') end }) do
        open(); local bytes, long = #k.menu.title + 2, 0; for _, o in ipairs(k.menu.options) do bytes = bytes + #o[1] + 2; long = math.max(long, #o[1]) end
        ok(bytes <= 150 and #k.menu.title + long <= 127 - 31 - 15, j .. ' menu ' .. bytes)
    end
    for _, t in ipairs(k.said) do ok(#t <= 150, 'a line too long for the chat: ' .. t) end; k.vars['PRESTIGE_' .. j] = 0; k.menu = nil
end
-- the rival: a whole run with a pretend area
local GONE, SPAWN = {}, {}; xi.mobMod = setmetatable({ EXP_BONUS = 28 }, { __index = function(_, key) return key end }); xi.zoneType = { CITY = 1, OUTDOORS = 2, DUNGEON = 4, DYNAMIS = 0x80, INSTANCED = 0x100 }
local mobs = {}; GetMobByID = function(id) return mobs[id] end; DespawnMob = function(id) GONE[#GONE + 1] = id; mobs[id] = nil end
local field = { mask = 2 + 8 }; function field:getTypeMask() return self.mask end; function field:findClosestNavPoint(pt) return not self.walled and pt or nil end; function field:canReach() return true end
function field:insertDynamicEntity(t) assert(t.groupId and t.groupZoneId and t.template and t.templateZone == t.groupZoneId, 'a monster needs its group (v0.5.8) and its template (v0.5.9)'); local b = entity(3, 5000 + #SPAWN, t.packetName); b.table, b.maxhp, b.mobmods, b.ears, b.zone = t, 1000, {}, {}, 100; SPAWN[#SPAWN + 1] = b; mobs[b.id] = b; return b end
E.getZone = function(self) return self.area end; E.getZoneID = function(self) return self.zone end; E.getBattlefield = function(self) return self.bf end; E.getInstance = function() end; E.isInDynamis = function() return false end
E.getXPos = function() return 10 end; E.getYPos = function() return 0 end; E.getZPos = function() return 20 end; E.checkDistance = function(self, o) return o.far or self.far or 5 end; E.setSpawn = function() end; E.spawn = function() end; E.setAllegiance = function() end
E.setMobMod = function(self, a, v) self.mobmods[a] = v end; E.delMod = function(self, a, v) self:addMod(a, -v) end; E.addListener = function(self, ev, _, fn) self.ears[ev] = fn end; E.updateEnmity = function(self, t) self.mad = t end
E.getMaxHP = function(self) return (self.maxhp or 100) + (self.maxhp and self.mods[M.HP] or 0) end; E.getHP = function(self) return self.hp end
local v = entity(1, 95, 'Hunted'); v.jobs = { [8] = 75 }; v.area, v.zone = field, 100; v.getPartyWithTrusts = function() return { v, v.friend } end; X.start(v, 8, 0); v.vars.XIFO_BATTLE_MARKS = 0; TIMERS = {}; S.RIVAL.CHANCE = 1; X.rivals = {}
local function step(n) for _ = 1, n or 1 do local now = TIMERS; TIMERS = {}; for _, t in ipairs(now) do t[2](t[1]) end end end
local function hunt() v.said = {}; X.onKill(prey, v) end
v.jobs[8] = 19; hunt(); ok(#TIMERS == 0 and not X.rivals[95], 'not before level 20'); local due = X.rivalDue(v); ok(due >= 20 and due <= 35 and X.rivalDue(v) == due, 'a level is picked once')
v.jobs[8] = due - 1; hunt(); ok(not X.rivals[95], 'a level early'); v.jobs[8] = due
field.mask = 1; hunt(); ok(not X.rivals[95], 'never in town'); field.mask = 2 + 0x80; hunt(); ok(not X.rivals[95], 'nor Dynamis'); field.mask = 2; v.bf = {}; hunt(); ok(not X.rivals[95], 'nor a battlefield'); v.bf = nil
hunt(); ok(X.rivals[95] and heard(v, 'You feel eyes on your back. Mordrake is close') and #SPAWN == 0, 'the warning'); hunt(); ok(#v.said == 0 and #TIMERS == 1, 'only once')
v.fighting = true; step(3); ok(#SPAWN == 0, 'waits for your fight to end'); v.fighting = nil; step(); ok(#SPAWN == 1 and heard(v, 'Mordrake: "So you\'re the DRK who started over.'), 'here it is')
local b = SPAWN[1]; ok(b.table.minLevel == due + 1 and b.hp == 2500 and b.mobmods.BASE_DAMAGE_MULTIPLIER == 110 and b.mobmods.NO_DROPS == 1 and #b.table.look == 42, 'level, HP for one, damage'); step(); ok(b.mad == v, 'it comes at you')
b.hpp = 40; step(); ok(heard(v, 'flies into a rage') and b.mods[M.ATTP] == 25, 'the trick'); step(3); ok(b.mods[M.ATTP] == 0, 'over again'); local marks = v.vars.XIFO_BATTLE_MARKS
-- knocked out: half a minute for the others, then it has won
v.dead = true; step(9); ok(#GONE == 0, 'your squad may still win'); step(3); ok(#GONE == 1 and v.vars.PRESTIGE_DRK_RVL == 1 and v.vars.PRESTIGE_RIVAL_LOST == 1 and not X.rivals[95] and heard(v, 'I\'ll add your name to my list'), 'it won'); v.dead = nil; TIMERS = {}
hunt(); ok(not X.rivals[95], 'not right back'); v.vars.PRESTIGE_DRK_RVT = 0; v.friend = entity(2, 96, 'Mate'); v.friend.zone = 100
hunt(); step(); b = SPAWN[2]; ok(heard(v, 'Hunted! Back for number 2?') and b.hp == math.floor(3500 * 1.1) and b.mobmods.BASE_DAMAGE_MULTIPLIER == 115, 'stronger, and for two: ' .. tostring(b.hp))
AREA = {}; b.dead = true; b.ears.DEATH(b); ok(v.vars.XIFO_BATTLE_MARKS == marks + 100 and v.mods[M.EXP_BONUS] == 5 and X.rivalWins(v, 8) == 1 and v.vars.PRESTIGE_DRK_RVL == 0 and v.vars.PRESTIGE_RIVAL_WON == 1 and heard(v, 'and got even! 100 Battle Marks and Experience +5% for this run.') and #AREA == 1, 'you won')
b.ears.DEATH(b); ok(v.vars.PRESTIGE_RIVAL_WON == 1, 'once'); step(3); ok(#TIMERS == 0, 'its watch ended')
-- leaving: no win, no loss; a knocked out player who goes home has lost
v.vars.PRESTIGE_DRK_RVT = 0; hunt(); ok(not X.rivals[95], 'the second visit is later'); v.jobs[8] = X.rivalDue(v); ok(v.jobs[8] >= 50 and v.jobs[8] <= 65, 'from 50 to 65'); hunt(); step(); ok(#SPAWN == 3, 'again')
v.zone = 101; v.said = {}; xi.player.onGameIn(v, false, true); step(); ok(heard(v, 'lost your track') and not X.rivals[95] and GONE[#GONE] == SPAWN[3].id and (v.vars.PRESTIGE_DRK_RVL or 0) == 0, 'a zone line ends it'); v.zone = 100; TIMERS = {}
v.vars.PRESTIGE_DRK_RVT = 0; hunt(); step(); v.dead = true; step(2); v.dead = nil; v.zone = 101; v.said = {}; xi.player.onGameIn(v, false, true); step(); ok(v.vars.PRESTIGE_DRK_RVL == 1 and heard(v, 'stronger for it'), 'going home knocked out is a loss'); v.zone = 100; TIMERS = {}
v.vars.PRESTIGE_DRK_RVT = 0; hunt(); v.zone = 101; TIMERS = {}; ok(X.settleRival(v), 'a zone line before it came'); v.zone = 100; field.walled = true; hunt(); step(); ok(#SPAWN == 4 and not X.rivals[95] and v.vars.PRESTIGE_DRK_RVT > os.time(), 'nowhere to stand: later'); field.walled = nil
v.vars.PRESTIGE_DRK_RVT = 0; hunt(); step(); b = SPAWN[5]; b.far = 100; step(2); ok(not X.rivals[95] and GONE[#GONE] == b.id, 'you ran'); TIMERS = {}
v.vars.PRESTIGE_DRK_RVT = 0; hunt(); step(); b = SPAWN[6]; b.dead = true; b.ears.DEATH(b); ok(X.rivalWins(v, 8) == 2 and X.rivalDue(v) == nil and v.mods[M.EXP_BONUS] == 10 + (X.milestone(v, 8) >= 60 and 15 or 0), 'both beaten'); v.vars.PRESTIGE_DRK_RVT = 0; TIMERS = {}; hunt(); ok(not X.rivals[95], 'no third')
v.said = {}; cmds.prestige.onTrigger(v, 'rival'); ok(heard(v, 'Your rival on DRK is Mordrake. All rivals: you won 2, they won 2.') and heard(v, 'You beat it for good this run'), 'the score')
v.jobs[8] = 75; xi.player.onPlayerLevelUp(v); ok(v.mods[M.EXP_BONUS] == 0, 'the run is over: so is its boost'); hunt(); ok(not X.rivals[95], 'no run, no rival')
v.jobs[6], v.jobs[1] = 75, 75; ok(X.start(v, 8, 1) and X.rivalWins(v, 8) == 0, 'a new run, a new hunt'); S.RIVAL.ON = false; v.jobs[8] = 60; v.vars.PRESTIGE_DRK_RVT = 0; TIMERS = {}; hunt(); ok(not X.rivals[95], 'turned off'); S.RIVAL.ON = true
-- the player's own switch
v.jobs[8] = 60; v.vars.PRESTIGE_DRK_RVT = 0; X.rivals = {}; TIMERS = {}; v.dead = false; v.said = {}; cmds.prestige.onTrigger(v, 'rival', 'OFF'); ok(v.vars.PRESTIGE_RIVAL_OFF == 1 and heard(v, 'Your rival is OFF'), 'switched off'); hunt(); ok(not X.rivals[95] and #TIMERS == 0, 'off: it does not come')
v.said = {}; cmds.prestige.onTrigger(v, 'rival'); ok(heard(v, 'It is turned off'), 'and it says so'); v.said = {}; cmds.prestige.onTrigger(v, 'rival', 'on'); ok(v.vars.PRESTIGE_RIVAL_OFF == 0 and heard(v, 'Your rival is ON'), 'back on')
do
    local n = #SPAWN; hunt(); ok(X.rivals[95] and #TIMERS == 1, 'on: it comes again'); cmds.prestige.onTrigger(v, 'rival', 'off'); step(); ok(#SPAWN == n and not X.rivals[95], 'off during the warning: it never arrives')
    cmds.prestige.onTrigger(v, 'rival', 'on'); v.vars.PRESTIGE_DRK_RVT = 0; hunt(); cmds.prestige.onTrigger(v, 'rival', 'off'); cmds.prestige.onTrigger(v, 'rival', 'on'); hunt(); step(); ok(#SPAWN == n + 1, 'off and on during the warning: only one comes')
    local lost, won, gone = v.vars.PRESTIGE_RIVAL_LOST, v.vars.PRESTIGE_RIVAL_WON, #GONE; v.said = {}; cmds.prestige.onTrigger(v, 'rival', 'off')
    ok(#GONE == gone + 1 and GONE[#GONE] == SPAWN[#SPAWN].id and not X.rivals[95] and heard(v, 'turns around and leaves') and v.vars.PRESTIGE_RIVAL_LOST == lost and v.vars.PRESTIGE_RIVAL_WON == won, 'off in a fight: it leaves, nobody wins'); step(3); ok(#GONE == gone + 1, 'once')
    cmds.prestige.onTrigger(v, 'rival', 'on'); v.vars.PRESTIGE_DRK_RVT = 0; TIMERS = {}; hunt(); step(); v.dead = true; cmds.prestige.onTrigger(v, 'rival', 'off'); ok(v.vars.PRESTIGE_RIVAL_LOST == lost + 1 and not X.rivals[95], 'off while knocked out: still lost'); v.dead = false
    S.RIVAL.ON = false; v.said = {}; cmds.prestige.onTrigger(v, 'rival', 'on'); ok(heard(v, 'whole server') and v.vars.PRESTIGE_RIVAL_OFF == 1, 'the server setting comes first'); S.RIVAL.ON = true
    cmds.prestige.onTrigger(v, 'rival', 'on'); v.vars.PRESTIGE_DRK_RVT = 0; v.vars.PRESTIGE_DRK_RVL = 0; X.rivals = {}; TIMERS = {}; v.said = {}; cmds.prestige.onTrigger(v, ''); ok(heard(v, '!prestige rival off'), 'the list names it')
end
for _, style in pairs({ 1, 3, 4, 6, 7, 18 }) do v.mjob = style; v.jobs[style] = 40; v.vars['PRESTIGE_' .. ({ [1] = 'WAR', [3] = 'WHM', [4] = 'BLM', [6] = 'THF', [7] = 'PLD', [18] = 'PUP' })[style]] = 1; TIMERS = {}; local bb, f = X.spawnRival(v); ok(bb, 'every kind'); bb.hpp = 40; step(2); ok(f.tricked, 'trick of ' .. bb.name); X.rivals = {} end
TIMERS = {}; math.random = REAL_RANDOM
-- a settings file from 0.3: untouched bonuses become the new ones, changed ones stay
local old3 = dofile('tests/settings_0.3.2.lua'); old3.BONUSES.PLD[1][3] = { 1, 1, 1, 1, 99 }
package.loaded['modules/prestige/lua/prestige_settings'] = old3; dofile(LUA .. 'prestige.lua')
local function eq(a, b) if type(a) ~= 'table' then return a == b end; for k, v in pairs(a) do if type(b) ~= 'table' or not eq(v, b[k]) then return false end end; for k in pairs(b) do if a[k] == nil then return false end end; return true end
for name in pairs(S.BONUSES) do if name ~= 'PLD' then ok(eq(old3.BONUSES[name], S.BONUSES[name]), 'upgraded ' .. name) end; ok(eq(old3.CAPSTONES[name], S.CAPSTONES[name]), 'capstone ' .. name) end
ok(old3.BONUSES.PLD[1][3][5] == 99, 'a changed bonus is left alone'); ok(eq(old3.MILESTONES, S.MILESTONES), 'milestones reach an old file'); S.RIVAL.CHANCE = 6; ok(eq(old3.PERKS, S.PERKS) and eq(old3.RIVAL, S.RIVAL) and old3.PERK_RESET == S.PERK_RESET, 'so do perks and the rival')
local kept = dofile('tests/settings_0.3.2.lua'); kept.BONUS_SET = 2; package.loaded['modules/prestige/lua/prestige_settings'] = kept; dofile(LUA .. 'prestige.lua'); ok(kept.BONUSES.WAR[1][3][5] == 6, 'BONUS_SET keeps the file as written')
package.loaded['modules/prestige/lua/prestige_settings'] = S; X = xi.prestige
-- history
r.said = {}; cmds.prestige.onTrigger(r, 'history'); ok(heard(r, 'DRK: P1 ') and heard(r, 'run 3h 12m') and heard(r, 'run 2h 00m') and heard(r, 'best run 2h 00m'), 'history')
old.said = {}; cmds.prestige.onTrigger(old, 'history'); ok(heard(old, 'P1 before records'), 'history from before records')
fresh.said = {}; cmds.prestige.onTrigger(fresh, 'history'); ok(heard(fresh, 'No job has been prestiged yet.'), 'no history')
ok(X.duration(59) == 'under a minute' and X.duration(61) == '1m' and X.duration(3600 * 26 + 5 * 60) == '26h 05m', 'durations')
-- the self-check: all here; then a missing piece pauses prestiging, a nice-to-have doesn't
ok(#X.problems == 0, 'self-check clean: ' .. (X.problems[1] and X.problems[1][1] or ''))
cmds.prestige.onTrigger(r, 'check'); ok(heard(r, 'everything it needs is here'), '!prestige check')
local savedCalc = xi.experiencePoints.calculate; xi.experiencePoints.calculate = nil; X.checkServer(); xi.experiencePoints.calculate = savedCalc
ok(X.problems[1] and not X.problems[1][2] and not X.paused, 'a nice-to-have missing: logged, not paused')
local saved = xi.effect; xi.effect = nil; X.checkServer(); xi.effect = saved
ok(X.paused and X.paused:find('xi.effect', 1, true), 'a need missing: paused')
local z = entity(1, 74, 'Paused'); z.jobs = { [8] = 75 }; ok(not X.start(z, 8, 0) and heard(z, 'Prestige is paused') and not z.vars.PRESTIGE_DRK, 'paused: no prestige')
z.said = {}; cmds.prestige.onTrigger(z, 'check'); ok(heard(z, 'Paused: xi.effect is missing'), 'check names it')
X.paused, X.problems = nil, {}
-- the rival's moves are in a list the server reads (data/mob_skill_lists.yaml; the old sql table is not read any more)
do
    local src = io.open('mod/files/prestige/lua/prestige.lua'):read('*a'); local list = src:match('local BODY = {[^}]*skills = (%d+)')
    local here, found = false, {}
    for l in io.lines(SV .. '/data/mob_skill_lists.yaml') do local id = l:match('^%s+id:%s*(%d+)'); if id then here = id == list elseif here then local s = l:match('^%s+%- ([%w_]+)'); if s then found[s] = true end end end
    for _, s in ipairs({ 'grim_halo', 'netherspikes', 'dancing_chains' }) do ok(found[s], 'the rival has ' .. s .. ' in list ' .. tostring(list)) end
end
-- 0.5.0: the four optional jobs (Forever v0.5.10). The tests above ran with both switches off: nothing of them may show there
do
    local main, X = xi.settings.main, xi.prestige
    main.ENABLE_SCH_DNC, main.ENABLE_GEO_RUN = nil, nil
    local four = { DNC = 19, SCH = 20, GEO = 21, RUN = 22 }
    local o = entity(1, 300, 'Optional'); o.hpp = 100; o.getHPP = function() return 100 end
    local function all(cmd, arg) o.said = {}; cmds.prestige.onTrigger(o, cmd, arg); run(); return table.concat(o.said, '\n') end
    o.jobs = { [8] = 75, [19] = 75, [20] = 75, [21] = 75, [22] = 75 }; o.vars.PRESTIGE_DNC, o.vars.PRESTIGE_RUN = 5, 5
    X.refresh(o); ok(next(o.mods) == nil, 'switched off: their bonuses rest'); ok(X.prestiged(o) == 0, 'and they are not counted')
    o.mjob = 19; ok(tostring(X.refusal(o)):find('can\'t be prestiged', 1, true), 'nor prestiged'); o.mjob = 8
    ok(not all('rewards'):find('DNC', 1, true) and all('mg'):match('%[MG:P%]R|1|([%d,-]+)|') == '0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0', 'only the 18 are told')
    o.said = {}; cmds.setprestige.onTrigger(o, 'SCH', 2); ok(not o.vars.PRESTIGE_SCH, 'a GM can\'t rank a closed job')
    -- only Geomancer and Rune Fencer: Dancer and Scholar are a gap (-1)
    main.ENABLE_GEO_RUN = 1; X.refresh(o); ok(o.mods[xi.mod.STATUS_MEVA] == 25 and o.mods[xi.mod.INQUARTATA] == 3 and not o.mods[xi.mod.AGI], 'RUN counts, DNC not')
    local r = all('mg'); ok(r:find('|0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,5|', 1, true) and r:find(',-1,-1,75,75|', 1, true), 'the gap is marked: ' .. r)
    main.ENABLE_SCH_DNC = true; X.refresh(o); ok(o.mods[xi.mod.AGI] == 10 and o.mods[xi.mod.CHR] == 10 and o.mods[xi.mod.CONSERVE_TP] == 10, 'DNC counts')
    local full = all('mgfull'); for name in pairs(four) do ok(full:find('[MG:P]J|' .. name, 1, true) and full:find('[MG:P]C|' .. name, 1, true), 'told: ' .. name) end
    ok(all('rewards'):find('RUN: Resist harmful effects +5/10/15/20/25; at 5: Parry rate +3%', 1, true), 'the reward list'); ok(all('bonuses'):find('DNC capstone: Conserve TP +10', 1, true), 'your bonuses')
    -- the whole way: every one is prestiged, spends a point, gets its milestones and meets its rival; every command works
    local HAVE_ZONE, looks = GetZone, {}
    for name, job in pairs(four) do
        local v = entity(1, 300 + job, name); v.mjob = job; v.jobs = { [job] = 75 }; v.getHPP = function() return 100 end
        ok(X.refusal(v) == nil, name .. ' can be prestiged'); local pv = table.concat(X.preview(v), ' / '); ok(pv:find('300 Battle Marks', 1, true), pv); ok(X.start(v, job, 0), name)
        ok(v.vars['PRESTIGE_' .. name] == 1 and v.jobs[job] == 1 and X.running(v) and next(v.mods), name .. ' is on its run'); ok(X.choosePerk(v, job, 1), 'a perk for ' .. name)
        v.jobs[job] = 40; xi.player.onGameIn(v); run(); ok(X.milestone(v, job) == 30, 'milestones of ' .. name); ok(X.rivalName(job) and X.rivalDue(v), 'a rival for ' .. name)
        for _, c in ipairs({ '', 'perks', 'rival', 'history', 'rewards', 'bonuses', 'mg', 'mgfull', 'page', 'check' }) do v.said = {}; cmds.prestige.onTrigger(v, c); run(); v.menu = nil end
        PLACED.onTrigger(v); v.menu = nil; v.jobs[job] = 75; X.levelUp(v); run(); ok(heard(v, name .. ' is back to 75') and X.finished(v, job), name .. ' finished its run')
    end
    main.ENABLE_GEO_RUN, main.ENABLE_SCH_DNC = nil, nil
    -- settings files from before: the four are added, an owner's empty perk list stays off, and a file at 3 is used as written
    local function load(change) local f = dofile(LUA .. 'prestige_settings.lua'); for name in pairs(four) do f.BONUSES[name], f.CAPSTONES[name], f.PERKS[name] = nil, nil, nil end; f.BONUS_SET = 2; change(f)
        package.loaded['modules/prestige/lua/prestige_settings'] = f; dofile(LUA .. 'prestige.lua'); return f end
    local f = load(function() end); for name in pairs(four) do ok(eq(f.BONUSES[name], S.BONUSES[name]) and eq(f.CAPSTONES[name], S.CAPSTONES[name]) and eq(f.PERKS[name], S.PERKS[name]) and f.BONUSES[name] and f.PERKS[name], 'added to an old file: ' .. name) end
    f = load(function(t) t.PERKS = {}; t.BONUSES.DNC = { { 'STR', 'STR +%d', { 1, 1, 1, 1, 1 } } } end); ok(next(f.PERKS) == nil and f.BONUSES.DNC[1][1] == 'STR', 'perks turned off stay off, an own bonus stays')
    f = load(function(t) t.BONUS_SET = 3 end); ok(f.BONUSES.DNC == nil, 'at 3 the file is used as written')
end
do -- the Time Mage of the Altonis mod: job 24, 23 is empty, and the four optional jobs are open there though the switches are off
    local main, X = xi.settings.main, xi.prestige; main.ENABLE_SCH_DNC, main.ENABLE_GEO_RUN = nil, nil
    package.loaded['modules/prestige/lua/prestige_settings'] = dofile(LUA .. 'prestige_settings.lua'); dofile(LUA .. 'prestige.lua'); X = xi.prestige
    for _, c in ipairs(xi.module.commandRegistry) do cmds[c.name] = c.command end
    local o = entity(1, 400, 'Clock'); o.hpp = 100; o.getHPP = function() return 100 end; o.mjob = 24; o.jobs = { [8] = 75, [19] = 75, [24] = 75 }; o.vars.PRESTIGE_TIM, o.vars.PRESTIGE_DNC = 5, 5
    local function all(cmd, arg) o.said = {}; cmds.prestige.onTrigger(o, cmd, arg); run(); return table.concat(o.said, '\n') end
    X.refresh(o); ok(next(o.mods) == nil and X.prestiged(o) == 0 and X.rank(o, 24) == 0, 'without Altonis: nothing of it'); ok(X.refusal(o), 'and it can\'t be prestiged')
    ok(not all('rewards'):find('TIM', 1, true) and not all('mgfull'):find('TIM', 1, true), 'nor told')
    xi.job.TIM = 24                              -- (set after our module was loaded: load order doesn't matter)
    X.refresh(o); ok(X.prestiged(o) == 2 and o.mods[xi.mod.MACC] == 10 and o.mods[xi.mod.SNAPSHOT] == 5 and o.mods[xi.mod.CHR] == 10, 'Time Mage and Dancer count, all switches off')
    local r = all('mg'); ok(r:find('0,0,5,0,0,0,0,5|', 1, true) and r:find('75,0,0,0,-1,75|', 1, true), 'number 23 is a gap: ' .. r)
    for _, l in ipairs(o.said) do ok(#l < 200, 'fits a chat line: ' .. #l .. ' ' .. l) end
    local worst = entity(1, 401, 'Longest'); worst.mjob = 24; worst.getHPP = o.getHPP; worst.vars.XIFO_BATTLE_MARKS = 123456; for j = 1, 24 do worst.jobs[j] = 75 end; local before = xi.settings.map.EXP_RATE; xi.settings.map.EXP_RATE = 7.35
    cmds.prestige.onTrigger(worst, 'mg'); run(); for _, l in ipairs(worst.said) do ok(#l < 200, 'the longest line fits: ' .. #l) end; xi.settings.map.EXP_RATE = before
    ok(all('rewards'):find('TIM: Magic Accuracy +2/4/6/8/10; at 5: Snapshot +5%', 1, true), 'the reward list'); ok(all('bonuses'):find('TIM capstone: Snapshot +5%', 1, true), 'its bonuses'); ok(all('mgfull'):find('[MG:P]C|TIM|', 1, true), 'told')
    cmds.setprestige.onTrigger(o, 'TIM', 2); ok(o.vars.PRESTIGE_TIM == 2, 'a GM can rank it')
    local HAVE = GetZone
    local v = entity(1, 424, 'Hourhand'); v.mjob = 24; v.jobs = { [24] = 75 }; v.getHPP = o.getHPP
    ok(X.refusal(v) == nil, 'it can be prestiged'); X.preview(v); ok(X.start(v, 24, 0) and v.jobs[24] == 1 and v.vars.PRESTIGE_TIM == 1 and X.running(v), 'on its run, without a title')
    for i = 1, 3 do local w = entity(1, 430 + i, 'Perk'); w.mjob = 24; w.jobs = { [24] = 10 }; w.vars.PRESTIGE_TIM = 5; w.getHPP = o.getHPP; ok(X.choosePerk(w, 24, i), 'perk ' .. i); X.refresh(w)
        ok(w.mods[({ xi.mod.ENH_MAGIC_DURATION, xi.mod.RAPID_SHOT, xi.mod.DOUBLE_ATTACK })[i]] == ({ 10, 5, 2 })[i], 'perk ' .. i .. ' works') end
    v.jobs[24] = 40; xi.player.onGameIn(v); run(); ok(X.milestone(v, 24) == 30, 'milestones'); ok(X.rivalName(24) and X.rivalDue(v), 'a rival')
    for _, c in ipairs({ '', 'perks', 'rival', 'history', 'rewards', 'bonuses', 'mg', 'mgfull', 'page', 'check' }) do v.said = {}; cmds.prestige.onTrigger(v, c); run(); v.menu = nil end
    v.jobs[24] = 75; X.levelUp(v); run(); ok(heard(v, 'TIM is back to 75') and X.finished(v, 24), 'finished its run')
    -- a settings file from 0.6.0
    local function load(change) local f = dofile(LUA .. 'prestige_settings.lua'); f.BONUSES.TIM, f.CAPSTONES.TIM, f.PERKS.TIM, f.BONUS_SET = nil, nil, nil, 3; change(f); package.loaded['modules/prestige/lua/prestige_settings'] = f; dofile(LUA .. 'prestige.lua'); return f end
    local f = load(function() end); ok(eq(f.BONUSES.TIM, S.BONUSES.TIM) and eq(f.CAPSTONES.TIM, S.CAPSTONES.TIM) and eq(f.PERKS.TIM, S.PERKS.TIM) and f.PERKS.TIM, 'added to a 0.6.0 file, the same as in the new one')
    f = load(function(t) t.PERKS = {} end); ok(next(f.PERKS) == nil, 'perks turned off stay off'); f = load(function(t) t.BONUS_SET = 4 end); ok(f.PERKS.TIM == nil, 'at 4 the file is used as written')
    xi.job.TIM = nil
end
do -- the AF Exchange: only where no battle_marks module is; every piece can be bought once, for its price
    local f, all = dofile(LUA .. 'prestige_settings.lua'), {}
    package.loaded['modules/prestige/lua/prestige_settings'] = f; package.loaded['modules/prestige/lua/prestige_af'] = nil
    package.preload['modules/prestige/lua/prestige_af'] = function() return dofile(LUA .. 'prestige_af.lua') end
    GetZone = function(id) return id == 243 and { insertDynamicEntity = function(_, t) all[t.name] = t; return {} end } or nil end
    local hook
    local function start(registry, change)
        all = {}; if change then change(f) end; xi.battleMarks = registry[1] and true or nil; xi.module.registry = {}; xi.server.onServerStart = function() end; local made = dofile(LUA .. 'prestige.lua')
        for _, o in ipairs(made.overrides) do if (o[1] or o.name) == 'xi.server.onServerStart' then hook = o end end; local fn = hook[2] or hook.func; setfenv(fn, setmetatable({ super = function() end }, { __index = _G })); fn(); return all['AF Exchange']
    end
    ok(not start({ { name = 'battle_marks', enabled = true } }) and all.Emeritus and xi.prestige.hasMarks(), 'a server with its own vendors gets no second one')
    local npc = start({}); ok(npc and all.Emeritus and xi.prestige.hasMarks(), 'the vendor stands there'); ok(npc.z == -8.73 and npc.x == 6.24, 'in the row')
    local b = entity(1, 900, 'Buyer'); b.mjob = 7; b.jobs = { [7] = 75 }; b.items, b.free = {}, 5
    function b:hasItem(i) return self.items[i] or false end  function b:getFreeSlotsCount() return self.free end  function b:addItem(i) if self.refuse then return false end; self.items[i] = true; return true end
    npc.onTrigger(b); ok(b.menu.title == 'Battle Marks: 0', 'your marks'); pick(b, 'Armor for PLD'); ok(b.menu.options[1][1]:find(': 300', 1, true), 'the price: ' .. b.menu.options[1][1])
    pick(b, b.menu.options[1][1]); pick(b, 'Buy it'); ok(next(b.items) == nil and heard(b, 'You have 0.'), 'not without marks')
    local af, count = dofile(LUA .. 'prestige_af.lua'), 0
    for job, list in pairs(af) do for _, piece in ipairs(list) do
        count = count + 1; local price = piece[3] and 750 or 300
        b.vars.XIFO_BATTLE_MARKS = price - 1; ok(not xi.prestige.buyAf(b, piece), 'one short'); b.vars.XIFO_BATTLE_MARKS = price + 5
        b.free = 0; ok(not xi.prestige.buyAf(b, piece), 'no room'); b.free = 5; b.refuse = true; ok(not xi.prestige.buyAf(b, piece) and b.vars.XIFO_BATTLE_MARKS == price + 5, 'refused: nothing paid'); b.refuse = nil
        ok(xi.prestige.buyAf(b, piece) and b.vars.XIFO_BATTLE_MARKS == 5 and b.items[piece[1]], 'bought'); b.vars.XIFO_BATTLE_MARKS = 5000; ok(not xi.prestige.buyAf(b, piece) and b.vars.XIFO_BATTLE_MARKS == 5000, 'not twice')
    end end
    ok(count > 100, 'all pieces: ' .. count)
    for job = 1, 22 do if af[job] then b.mjob = job; npc.onTrigger(b); pick(b, 'Armor for '); for _ = 1, 8 do if b.menu.options[#b.menu.options - 1][1] == 'More...' then pick(b, 'More...') end end end end -- (every page fits)
    npc.onTrigger(b); pick(b, 'another job'); for _ = 1, 9 do if b.menu.options[#b.menu.options - 1][1] == 'More...' then pick(b, 'More...') end end; pick(b, 'Back to the start'); pick(b, 'MNK'); pick(b, 'Back'); b.said = {}; pick(b, 'How do I earn'); ok(heard(b, '300, 500, 750, 1000, 1500'), 'how')
    local function forSale(job) b.mjob = job; npc.onTrigger(b); b.said = {}; pick(b, 'Armor for '); local none = heard(b, 'There is no Artifact armor'); b.menu = nil; return not none end
    ok(forSale(19) and forSale(20), 'Dancer and Scholar armor is sold'); xi.job.TIM = 24; ok(not forSale(19) and not forSale(20) and forSale(8) and not forSale(24), 'not where Altonis has quests for it')
    npc.onTrigger(b); pick(b, 'another job'); for _ = 1, 9 do for _, c in ipairs(b.menu.options) do ok(c[1] ~= 'DNC' and c[1] ~= 'SCH', 'not on the list either') end; if b.menu.options[#b.menu.options - 1][1] == 'More...' then pick(b, 'More...') end end
    b.menu = nil; xi.job.TIM = nil
    local w = entity(1, 901, 'Winner'); w.jobs = { [8] = 75 }; ok(xi.prestige.start(w, 8, 0) and w.vars.XIFO_BATTLE_MARKS == 300, 'Prestige 1 pays on such a server')
    ok(not start({}, function(t) t.AF_VENDOR = false end) and not xi.prestige.hasMarks(), 'turned off')
    ok(start({}, function(t) t.AF_VENDOR, t.AF_COST, t.AF_PLUS_COST, t.AF_NPC = nil, nil, nil, nil end) and f.AF_COST == 300 and f.AF_PLUS_COST == 750, 'a settings file from before gets it too')
    start({}, function(t) t.NPC = { name = 'Emeritus', zone = 'UPPER_JEUNO', x = -96.0, y = 0.0, z = 167.5, rot = 128 } end); ok(f.NPC.zone == 'RULUDE_GARDENS' and all.Emeritus.x == -6.28, 'an old file: Emeritus moves along')
    start({}, function(t) t.NPC = { name = 'Emeritus', zone = 'UPPER_JEUNO', x = -90, y = 0, z = 160, rot = 1 } end); ok(f.NPC.x == -90, 'a spot of the owner\'s own stays'); f.NPC = nil
    package.preload['modules/prestige/lua/prestige_af'] = function() error('gone') end; package.loaded['modules/prestige/lua/prestige_af'] = nil
    ok(not start({}) and all.Emeritus and not xi.prestige.hasMarks(), 'without its list: no vendor, no marks, the rest works')
end
do -- gear memory, racing your fastest run, what next, and the perk reminder (0.8.0)
    package.preload['modules/prestige/lua/prestige_af'] = nil
    local f = dofile(LUA .. 'prestige_settings.lua'); package.loaded['modules/prestige/lua/prestige_settings'] = f
    xi.battleMarks = true; xi.server.onServerStart = function() end; xi.module.commandRegistry = {}
    local X, before = nil, xi.player.onGameIn; local made = dofile(LUA .. 'prestige.lua'); X = xi.prestige
    local cmd; for _, c in ipairs(xi.module.commandRegistry) do if c.name == 'prestige' then cmd = c.command end end
    local gameIn; for _, o in ipairs(made.overrides) do if (o[1] or o.name) == 'xi.player.onGameIn' then gameIn = o[2] or o.func end end
    setfenv(gameIn, setmetatable({ super = function() end }, { __index = _G }))
    GetReadOnlyItem = function(id) return { getName = function() return id == 500 and 'abyss_burgeonet' or 'thing_' .. id end } end
    local id = 2000
    local function dressed(jobs, bags, on)
        id = id + 1; local e = entity(1, id, 'Dressed'); e.mjob, e.jobs, e.bags, e.on, e.hp, e.calls = 8, jobs, bags, on, 100, 0
        function e:getHP() return self.hp end
        function e:getEquipID(s) return self.on[s] and self.on[s][1] or 0 end
        function e:getEquippedItem(s) local w = self.on[s]; return w and { getLocationID = function() return w[2] end } or nil end
        function e:findItem(i, bag) return self.bags[bag] and self.bags[bag][i] and {} or nil end
        function e:findItems(i, bag) local t = {}; for n = 1, self.bags[bag] and self.bags[bag][i] or 0 do t[n] = {} end return t end
        function e:canEquipItem(i) return self:getMainLvl() >= (self.need and self.need[i] or 75) end
        function e:equipItem(i, bag, s) assert(self.bags[bag][i], 'not in that bag'); assert(not self.fighting, 'in a fight'); self.calls = self.calls + 1; if i ~= self.clash then self.on[s] = { i, bag } end end
        function e:setLevel(l) self.jobs[self.mjob] = l; self.on = {} end
        return e
    end
    local function to(e, l) e.jobs[8] = l; X.levelUp(e) end
    local function full() return { [0] = { [100] = 1, [500] = 1, [700] = 1 }, [8] = { [600] = 1 }, [10] = { [700] = 1 } } end
    local function worn() return { [0] = { 100, 0 }, [4] = { 500, 0 }, [5] = { 600, 8 }, [13] = { 700, 0 }, [14] = { 700, 10 } } end
    -- there and back
    local e = dressed({ [8] = 75 }, full(), worn()); ok(X.start(e, 8, 0) and next(e.on) == nil and heard(e, 'is remembered'), 'taken off, remembered'); run()
    local g = X.gearOf(e, 8); ok(g[0] == 100 and g[4] == 500 and g[5] == 600 and g[13] == 700 and g[14] == 700 and g[1] == 0, 'every slot kept')
    for k, v in pairs(e.vars) do ok(v >= 0 and v < 2 ^ 31, 'fits in a char var: ' .. k) end
    for l = 2, 74 do to(e, l); run() end; ok(e.calls == 0, 'nothing on the way')
    e.on = { [4] = { 9, 0 }, [6] = { 11, 0 } }; e.fighting = true; to(e, 75)
    for _ = 1, 5 do local t = table.remove(TIMERS, 1); t[2](t[1]) end; ok(e.calls == 0 and #TIMERS == 1, 'waits for the fight to end')
    e.fighting = nil; e.said = {}; run(); ok(e.on[0][1] == 100 and e.on[4][1] == 500 and e.on[5][2] == 8 and e.on[13][2] == 0 and e.on[14][2] == 10, 'all back on, two of the same ring from two bags')
    ok(e.on[6][1] == 11, 'a slot that was empty then stays as it is'); ok(heard(e, 'gear from before: 5 pieces on') and not heard(e, 'Not with you'), 'says so'); ok(e.vars.PRESTIGE_DRK_GP == 0, 'once')
    local c = e.calls; X.gearAgain(e); run(); ok(e.calls == c, 'not again at a zone line'); cmd.onTrigger(e, 'gear'); ok(e.calls == c, 'nothing to do when it is all on')
    -- pieces that are gone, too high, or refused by the game
    e = dressed({ [8] = 75 }, full(), worn()); X.start(e, 8, 0); run(); e.bags[0][500] = nil; e.bags[10] = nil; e.need = { [600] = 99 }; e.clash = 100; e.said = {}; to(e, 75); run()
    ok(heard(e, 'Not with you: Abyss Burgeonet, Thing 700.') and heard(e, 'right now: Thing 600.') and heard(e, '1 piece on'), 'names what is missing'); ok(e.on[13][1] == 700 and not e.on[14], 'one ring is not worn twice')
    e.bags[0][500] = 1; cmd.onTrigger(e, 'gear'); ok(e.on[4][1] == 500, 'fetched, and asked for')
    e = dressed({ [8] = 75 }, { [0] = { [700] = 2 } }, { [13] = { 700, 0 }, [14] = { 700, 0 } }); X.start(e, 8, 0); to(e, 75); run(); ok(e.on[13] and e.on[14] and heard(e, '2 pieces on'), 'two of the same ring from one bag')
    -- a zone line while it waits; another job by then
    e = dressed({ [8] = 75, [1] = 75 }, full(), worn()); X.start(e, 8, 0); run(); e.fighting = true; to(e, 75); TIMERS, e.loc, e.fighting = {}, {}, nil; e.mjob = 1; gameIn(e, false, true); run(); ok(e.calls == 0 and e.vars.PRESTIGE_DRK_GP == 1, 'not on another job')
    e.mjob, e.loc = 8, {}; gameIn(e, false, true); run(); ok(e.on[0][1] == 100 and e.vars.PRESTIGE_DRK_GP == 0, 'later, on that job')
    -- turned off, by the player or the server; an auto-gear add-on; nothing worn
    e = dressed({ [8] = 75 }, full(), worn()); cmd.onTrigger(e, 'gear', 'off'); X.start(e, 8, 0); to(e, 75); run(); ok(e.calls == 0, 'off'); cmd.onTrigger(e, 'gear', 'on'); ok(e.vars.PRESTIGE_GEAR_OFF == 0, 'on'); cmd.onTrigger(e, 'gear'); ok(e.on[0][1] == 100, 'still by hand')
    f.GEAR_BACK = false; e = dressed({ [8] = 75 }, full(), worn()); X.start(e, 8, 0); ok(not X.gearOf(e, 8), 'off for the server'); f.GEAR_BACK = true
    xi.autoGear = { isOff = function(q) return q.agOff end }; e = dressed({ [8] = 75 }, full(), worn()); X.start(e, 8, 0); to(e, 75); run(); ok(e.calls == 0 and heard(e, 'Auto-gear picks'), 'auto-gear goes first'); e.agOff = true; X.start(e, 8, 1)
    e = dressed({ [8] = 75 }, full(), worn()); e.agOff = true; X.start(e, 8, 0); to(e, 75); run(); ok(e.on[0][1] == 100, 'auto-gear off for this player'); xi.autoGear = nil
    e = dressed({ [8] = 75 }, full(), {}); X.start(e, 8, 0); ok(not X.gearOf(e, 8) and not heard(e, 'remembered'), 'nothing worn'); cmd.onTrigger(e, 'gear'); ok(heard(e, 'No gear is remembered'), 'says why')
    e = dressed({ [8] = 75 }, full(), worn()); e.getEquipID = nil; ok(X.start(e, 8, 0) and e.vars.PRESTIGE_DRK == 1, 'a server without it still prestiges'); to(e, 75); run()

    -- racing: only against the fastest run of the same rank
    local function race(q, job, times) q.mjob = job; q.jobs[job] = 75; assert(X.start(q, job, X.rank(q, job))); local t0 = CLOCK
        for i, l in ipairs({ 15, 30, 45, 60, 75 }) do CLOCK = t0 + times[i]; q.jobs[job] = l; q.said = {}; X.levelUp(q); X.levelUp(q); q['at' .. l] = q.said end; run() end
    local r = dressed({ [8] = 75, [1] = 75, [7] = 75, [2] = 75 }, {}, {})
    local function at(l, t) r.said = r['at' .. l]; return heard(r, t) end
    race(r, 8, { 600, 1200, 1800, 2400, 3600 }); ok(at(15, 'DRK level 15 after 10m of play.') and not at(30, 'fastest') and not at(75, 'fastest'), 'the first run has nothing to race')
    race(r, 1, { 300, 1210, 2400, 2500, 3000 }); ok(at(15, '5m faster than your fastest Prestige 1 run') and at(30, 'level with') and at(45, '10m slower than') and at(75, '10m faster than your fastest Prestige 1 run so far (DRK, 1h 00m)'), 'against the first')
    race(r, 7, { 420, 1210, 2400, 2500, 4000 }); ok(at(15, '2m slower than') and at(75, '16m slower than your fastest Prestige 1 run so far (WAR, 50m)'), 'the fastest is the one to beat')
    race(r, 2, { 200, 1210, 2400, 2500, 4000 }); ok(at(15, '1m faster than'), 'a slower run did not replace it')
    race(r, 8, { 900, 1800, 2700, 3600, 9000 }); ok(not at(15, 'fastest') and not at(75, 'fastest'), 'another rank is not compared')
    local n15 = 0; for _, t in ipairs(r.at15) do if t:find('of play', 1, true) then n15 = n15 + 1 end end; ok(n15 == 1, 'said once')
    -- a run begun before this version, past 15 already
    r = dressed({ [8] = 40 }, {}, {}); r.vars.PRESTIGE_DRK, r.vars.PRESTIGE_DRK_RUN = 1, CLOCK - 99; X.levelUp(r); ok(not heard(r, 'of play') and not r.vars.PRESTIGE_DRK_S15, 'no made-up times'); to(r, 45); ok(heard(r, 'DRK level 45 after'), 'the next one counts')

    -- what next
    local w = dressed({ [8] = 75, [1] = 75, [7] = 34, [2] = 60, [3] = 12, [4] = 1 }, {}, {}); w.vars.PRESTIGE_DRK, w.vars.PRESTIGE_DRK_DONE, w.vars.PRESTIGE_PLD = 1, 1, 1; w.said = {}; cmd.onTrigger(w, 'next')
    ok(heard(w, 'Ready now: WAR (Prestige 1), DRK (Prestige 2). See Emeritus') and heard(w, 'On the way back to 75: PLD 34.') and heard(w, 'Closest to 75 after that: MNK 60, WHM 12, BLM 1.') and heard(w, 'next star comes at 3 prestiged jobs. You have 2.'), 'where every job stands')
    w.vars.PRESTIGE_DRK, w.vars.PRESTIGE_DRK_DONE, w.jobs[1] = 2, 2, 50; w.said = {}; cmd.onTrigger(w, 'next'); ok(heard(w, 'No job is ready') and heard(w, 'DRK (Prestige 3: 5 jobs). You have 2, so 3 more'), 'waiting for more jobs')
    w.vars.PRESTIGE_DRK = 5; w.said = {}; cmd.onTrigger(w, 'next'); ok(heard(w, 'All five ranks: DRK.'), 'done'); X.menu(w); pick(w, 'More'); pick(w, 'What can I do next'); ok(not w.menu, 'also at the NPC')
    for job = 1, 18 do w.jobs[job] = 75 end; w.vars = {}; w.said = {}; cmd.onTrigger(w, 'next'); for _, t in ipairs(w.said) do ok(#t < 420, 'not too long for the chat: ' .. #t) end
    -- perk points
    local q = dressed({ [8] = 75, [1] = 75, [7] = 75 }, {}, {}); q.vars.PRESTIGE_DRK, q.vars.PRESTIGE_WAR, q.vars.PRESTIGE_WAR_PERKS = 2, 3, 100
    local function login(zoning) q.loc, q.said = {}, {}; gameIn(q, false, zoning); run() end
    login(false); ok(heard(q, 'DRK has 2 perk points') and heard(q, 'other jobs: WAR 2.'), 'at a log in, all jobs'); login(true); ok(not heard(q, 'perk point'), 'not at every zone line')
    q.mjob = 1; login(true); ok(heard(q, 'WAR has 2 perk points') and not heard(q, 'other jobs'), 'after a job change'); login(true); ok(not heard(q, 'perk point'), 'once'); q.mjob = 7; login(true); ok(not heard(q, 'perk point'), 'a job without any'); q.mjob = 1; login(true); ok(heard(q, 'WAR has 2'), 'and back')
end
-- 0.9.0: job groups
do
    local X, S, M, cmd = xi.prestige, package.loaded['modules/prestige/lua/prestige_settings'], xi.mod, cmds.prestige
    local main = xi.settings.main; local sd, gr = main.ENABLE_SCH_DNC, main.ENABLE_GEO_RUN; main.ENABLE_SCH_DNC, main.ENABLE_GEO_RUN = nil, nil
    local seen = {}; for _, g in ipairs(S.GROUPS) do for _, j in ipairs(g.jobs) do ok(S.BONUSES[j] and not seen[j], 'one group each: ' .. j); seen[j] = true end
        for _, b in ipairs(g.bonuses) do ok(xi.mod[b[1]] and #b[3] == #S.GROUP_STEPS, g.key) end; ok(xi.mod[g.top[1]], g.key) end
    for j in pairs(S.BONUSES) do ok(seen[j], 'in a group: ' .. j) end
    ok(eq(old3.GROUPS, S.GROUPS) and eq(old3.GROUP_STEPS, S.GROUP_STEPS), 'an old settings file gets them too')
    local function who(vars, job) local q = entity(1, 900, 'Group'); q.mjob = job or 1; q.hpp = 100; for i = 1, 18 do q.jobs[i] = 75 end; for k, r in pairs(vars) do q.vars['PRESTIGE_' .. k] = r end; q.vars.XIFO_BATTLE_MARKS = 0; return q end
    local function step(q, key) for _, g in ipairs(X.groups(q)) do if g.group.key == key then return g.step, g.ranks, g.jobs end end end
    for _, c in ipairs({ { 0 }, { 0, WAR = 5 }, { 0, WAR = 1, MNK = 1 }, { 1, WAR = 2, MNK = 1 }, { 1, WAR = 5, MNK = 5 }, { 2, WAR = 4, MNK = 1, THF = 1 }, { 3, WAR = 5, MNK = 4, THF = 1 }, { 3, WAR = 5, MNK = 5, THF = 4 }, { 4, WAR = 5, MNK = 5, THF = 5 } }) do
        local want = c[1]; c[1] = nil; ok(step(who(c), 'MELEE') == want, 'step ' .. want) end
    for _, c in ipairs({ { 'RANGED', RNG = 5, COR = 5, BST = 5 }, { 'SUPPORT', WHM = 5, RDM = 5, BRD = 5 }, { 'NUKE', BLM = 5, SMN = 5, BLU = 5 } }) do local key = c[1]; c[1] = nil; ok(step(who(c), key) == 4, 'can be finished with 18 jobs: ' .. key) end
    -- played: the third rank of two jobs brings step 1, paid and told once, on at once and only once
    local q = who({ MNK = 2 }); X.refresh(q); ok((q.mods[M.ATT] or 0) == 0, 'nothing yet'); AREA = {}
    local seenStep; for _, l in ipairs(X.preview(q)) do seenStep = seenStep or l:find('Step 1 of the Melee group, on every job: Attack +5', 1, true) end; ok(seenStep, 'shown before you say yes')
    ok(X.start(q, 1, 0), 'prestiged'); run(); ok(q.mods[M.ATT] == 5 and heard(q, 'Melee group: step 1 of 4! On every job, for good: Attack +5.') and heard(q, 'You earned 150 Battle Marks (450 now)'), 'step 1')
    local news; for _, a in ipairs(AREA) do news = news or a:find('step 1 of the Melee group', 1, true) end; ok(news, 'the server hears')
    q.said = {}; X.payGroups(q); X.refresh(q); xi.player.onGameIn(q, false, true); run(); ok(q.vars.XIFO_BATTLE_MARKS == 450 and not heard(q, 'group: step') and q.mods[M.ATT] == 5, 'once')
    local far; for _, l in ipairs(X.preview(who({}, 4))) do far = far or l:find('A rank for the Nuke group: 1 of 3', 1, true) end; ok(far, 'progress shown')
    -- ranks from before this version: given at the next log in, without news
    AREA = {}; q = who({ WHM = 5, RDM = 5, BRD = 5 }); xi.player.onGameIn(q, false, false); run(); ok(q.vars.XIFO_BATTLE_MARKS == 1950 and heard(q, 'Support group: step 4 of 4!') and #AREA == 0, 'paid for old ranks, quietly')
    ok(q.mods[M.HP] == 40 and q.mods[M.MP] == 40 and q.mods[M.ENH_MAGIC_DURATION] == 10, 'all four steps and the top')
    q.said = {}; cmd.onTrigger(q, 'bonuses'); ok(heard(q, 'Support group, step 4: Max HP +40, Max MP +40, Enhancing'), 'in the list')
    q.said = {}; cmd.onTrigger(q, 'groups'); ok(heard(q, 'Support, step 4 of 4 (WHM 5, RDM 5, BRD 5)') and heard(q, 'All steps done!') and heard(q, 'Next: Attack +5, with 3 more ranks and 2 more different jobs.'), '!prestige groups')
    for _, l in ipairs(q.said) do ok(#l < 200, 'short enough') end
    q.said = {}; X.menu(q); pick(q, 'More'); pick(q, 'My job groups'); ok(heard(q, 'Support, step 4'), 'at the NPC'); X.menu(q); pick(q, 'More'); pick(q, 'History and'); pick(q, 'My history'); ok(heard(q, 'WHM: P1'), 'history still there')
    -- a GM's rank pays nothing, now or later, and a lower one takes the bonus off again
    q = who({ WAR = 2 }, 18); cmds.setprestige.onTrigger(q, 'MNK', 1); xi.player.onGameIn(q, false, false); run(); ok(q.vars.XIFO_BATTLE_MARKS == 0 and q.mods[M.ATT] == 5, 'GM'); cmds.setprestige.onTrigger(q, 'MNK', 0); ok(q.mods[M.ATT] == 0, 'off again'); cmds.setprestige.onTrigger(q, 'MNK', 1); ok(q.mods[M.ATT] == 5 and q.vars.XIFO_BATTLE_MARKS == 0, 'not paid twice')
    -- optional jobs count only while switched on; bots get nothing; groups off
    q = who({ BLM = 2, SCH = 1 }); q.jobs[20] = 75; ok(step(q, 'NUKE') == 0, 'SCH off'); main.ENABLE_SCH_DNC = 1; ok(step(q, 'NUKE') == 1, 'SCH on'); main.ENABLE_SCH_DNC = nil
    local b = who({ WAR = 5, MNK = 5, THF = 5 }); b.vars['[Bot]Started'] = 1; xi.player.onGameIn(b); run(); ok(next(b.mods) == nil and not b.vars.PRESTIGE_GROUP_MELEE, 'bots')
    local groups = S.GROUPS; S.GROUPS = {}; q = who({ WAR = 2, MNK = 2 }); X.refresh(q); X.payGroups(q); q.said = {}; cmd.onTrigger(q, 'groups'); ok((q.mods[M.ATT] or 0) == 0 and heard(q, 'switched off') and X.start(q, 1, 2), 'off'); run(); S.GROUPS = groups
    -- what Mistglass gets
    q = who({ MNK = 2, WHM = 5, RDM = 5, BRD = 5 }); q.vars.PRESTIGE_GROUP_SUPPORT = 4; q.loc.PRESTIGE_MG = 1; X.start(q, 1, 0); run(); local new, grp; for i, l in ipairs(q.said) do if l:find('[MG:P]NEW|WAR', 1, true) then new = i elseif l == '[MG:P]GROUP|Melee|1|4' then grp = i end end; ok(new and grp and grp > new, 'the banner lines, in order')
    ok(not heard(q, 'GROUP|Support'), 'only the new one')
    q.said = {}; X.sendData(q, false); ok(heard(q, '[MG:P]G|1|4|Melee|1|4|3|2|6|3|Attack +5|Attack +10|WAR,MNK,') and heard(q, '[MG:P]G|3|4|Support|4|4|15|3|0|0|Max HP +40, Max MP +40, Enhancing magic lasts 10% longer||WHM,'), 'the group lines'); for _, l in ipairs(q.said) do ok(#l < 220, 'fits: ' .. #l) end
    main.ENABLE_SCH_DNC, main.ENABLE_GEO_RUN = sd, gr
end
io.write('ALL PASSED: ', n, ' checks\n')
