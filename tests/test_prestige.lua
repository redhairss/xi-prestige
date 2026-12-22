-- luajit tests/test_prestige.lua <server folder>    No server, no database: the module against a pretend world, with the
-- server's own module_utils.lua (overrides), stat list, job list and exp formula.
local SV = arg[1]; assert(SV, 'usage: test_prestige.lua <server folder>')
local LUA = 'mod/files/prestige/lua/'
local n = 0; local function ok(c, what) n = n + 1; if not c then error('FAILED: ' .. what, 2) end end
local LOG = {}; print = function(...) LOG[#LOG + 1] = table.concat({ ... }, ' ') end
xi = { objType = { NPC = 0, PC = 1, TRUST = 2, MOB = 3 }, msg = { channel = { SYSTEM_3 = 1 }, area = { SYSTEM = 4 } }, title = { PARAGON_OF_DARK_KNIGHT_EXCELLENCE = 198, PARAGON_OF_WARRIOR_EXCELLENCE = 218 }, zone = { UPPER_JEUNO = 244 }, settings = { main = { BOOK_EXP_RATE = 20, EXP_RATE = 20 }, map = { EXP_RATE = 20 } },
    keyItem = {}, region = {}, mobDifficulty = { DECENT_CHALLENGE = 3 }, mobMod = { EXP_BONUS = 28 }, effect = { LEVEL_SYNC = 1, LEVEL_RESTRICTION = 2, DEDICATION = 3, SIGNET = 4, SANCTION = 5, RERAISE = 113 }, player = {}, server = {}, mob = {}, regime = {} }
utils = { clamp = function(v, a, b) return math.max(a, math.min(b, v)) end, splitStr = function(s) local t = {}; for p in s:gmatch('[^.]+') do t[#t + 1] = p end return t end }
npcUtil = {}
dofile(SV .. '/scripts/enum/mod.codegen.lua'); dofile(SV .. '/scripts/enum/job.codegen.lua')
package.loaded['modules/module_utils'] = true; dofile(SV .. '/modules/module_utils.lua')
package.loaded['modules/prestige/lua/prestige_settings'] = dofile(LUA .. 'prestige_settings.lua')
local S = package.loaded['modules/prestige/lua/prestige_settings']

-- the world
local PLACED, TIMERS = nil, {}
GetZone = function(id) return id == 244 and { insertDynamicEntity = function(_, t) PLACED = t; return {} end } or nil end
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
function E:timer(ms, fn) TIMERS[#TIMERS + 1] = { self, fn } end
function E:customMenu(t) self.menu = t; assert(#t.options <= 4); for _, o in ipairs(t.options) do assert(#o[1] <= 40, o[1]) end end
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
xi.module.registry, xi.module.commandRegistry = { { name = 'battle_marks', enabled = true } }, {}
local mod = dofile(LUA .. 'prestige.lua')
local cmds = {}; for _, c in ipairs(xi.module.commandRegistry) do cmds[c.name] = c.command end
ok(cmds.prestige and cmds.setprestige and cmds.setprestige.cmdprops.permission == 1, 'commands')
local applied = 0
for _, o in ipairs(mod.overrides) do
    local name, fn = o[1] or o.name, o[2] or o.func
    local parts = utils.splitStr(name); local t = _G; for i = 1, #parts - 1 do t = t[parts[i]] end
    applyOverride(t, parts[#parts], fn, name, 'prestige.lua'); applied = applied + 1
end
ok(applied == 4, 'four overrides'); xi.server.onServerStart()
ok(PLACED and PLACED.name == 'Emeritus' and PLACED.x == -96, 'the NPC stands in Upper Jeuno')
for _, l in ipairs(LOG) do ok(not l:find('no stat', 1, true), l) end
-- settings make sense: 18 jobs, five steps each, never going down
local jobs = 0; for name, list in pairs(S.BONUSES) do jobs = jobs + 1; ok(xi.job[name] and xi.job[name] <= 18, name); for _, b in ipairs(list) do ok(xi.mod[b[1]] and #b[3] == 5, name .. ' ' .. b[1]); for i = 2, 5 do ok(b[3][i] >= b[3][i - 1], name) end end end
ok(jobs == 18, '18 jobs')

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
cmds.setprestige.onTrigger(p, 'pld', 5); ok(p.mods[M.DMGPHYS] == -500 and p.mods[M.DEF] == 30, 'PLD: -5% physical damage taken')
cmds.setprestige.onTrigger(p, 'pld', 4); ok(p.mods[M.DMGPHYS] == 0 and p.mods[M.DEF] == 20, 'and off at 4'); cmds.setprestige.onTrigger(p, 'pld', 0)
cmds.setprestige.onTrigger(p, 'pup', 5); ok(p.eff[113] and p.raised == 1, 'PUP 5: Reraise on'); xi.prestige.refresh(p); ok(p.raised == 1, 'not again while it is on')
p.eff[113] = nil; xi.prestige.refresh(p); ok(p.eff[113] and p.raised == 2, 'back after it was used'); cmds.setprestige.onTrigger(p, 'pup', 0); p.eff[113] = nil
-- what Mistglass gets: the whole list once, and the page
p.said = {}; cmds.prestige.onTrigger(p, 'mgfull'); local j, c = 0, 0
for _, t in ipairs(p.said) do if t:find('[MG:P]J|', 1, true) then j = j + 1 elseif t:find('[MG:P]C|', 1, true) then c = c + 1 end end
ok(j == 20 and c == 18 and heard(p, '[MG:P]J|DRK|Attack +%d|5,10,15,20,25') and heard(p, '[MG:P]C|PUP|Auto-Reraise'), 'bonus lines')
p.said = {}; cmds.prestige.onTrigger(p, 'mg'); local rl = 0; for _, l in ipairs(p.said) do if l:find('[MG:P]R|', 1, true) then rl = rl + 1 end end; ok(rl == 1 and heard(p, '|1,3,5,8,12|75|1,3,6,10,18|8|') and heard(p, '|8,6,5,4,3|20'), 'one line, with the rates')
-- a server without Battle Marks: none paid, and Mistglass told there are none
xi.module.registry = {}; p.said = {}; cmds.prestige.onTrigger(p, 'mg'); ok(heard(p, '|8|-1|'), 'no marks to show')
local nomarks = entity(1, 78, 'NoMarks'); nomarks.jobs = { [8] = 75 }; nomarks.vars.XIFO_BATTLE_MARKS = 0; ok(xi.prestige.start(nomarks, 8, 0) and nomarks.vars.XIFO_BATTLE_MARKS == 0 and not heard(nomarks, 'Battle Marks'), 'no marks paid')
xi.module.registry = { { name = 'battle_marks', enabled = true } }
p.said = {}; cmds.prestige.onTrigger(p, 'page'); ok(heard(p, '[MG:P]OPEN'), 'the page')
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
local old = entity(1, 71, 'Old'); old.jobs = { [8] = 75 }; old.vars.PRESTIGE_DRK = 1; xi.player.onPlayerLevelUp(old)
ok(heard(old, 'Your Prestige 1 run is done.') and not old.vars.PRESTIGE_DRK_T1, 'an untimed run')
-- not a bot, not another job, not a job never prestiged
local bot = entity(1, 72, 'Bot'); bot.jobs = { [8] = 75 }; bot.vars.PRESTIGE_DRK = 1; bot.vars['[Bot]Started'] = 1; ok(not X.levelUp(bot), 'not a bot')
local fresh = entity(1, 73, 'Fresh'); fresh.jobs = { [8] = 75 }; ok(not X.levelUp(fresh), 'never prestiged')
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
io.write('ALL PASSED: ', n, ' checks\n')
