-- Stats.lua
-- Statistics per spell, saved per character: casts, hits and crits that
-- DotColors counts itself, and damage from the game's built-in damage meter.
--
-- Damage amounts in combat are secret values and can't be added up. The
-- damage meter (C_DamageMeter) however reports each finished fight's damage
-- per spell as plain numbers. The game keeps those fights through /reload,
-- so we remember how much of each fight is already counted and add only
-- what is new. At login everything the meter already holds counts as seen.

local _, ns = ...
local L = ns.L

-- hits: every matched hit; directHits: the part of them that was a DoT's
-- initial damage (Immolate) rather than a tick.
local COUNTERS = { "casts", "hits", "directHits", "crits", "damage" }

local counted = {}         -- fight (session ID) -> spell ID -> damage already added
local baselineTaken = false

-- totalDamage: all damage of the player and their pet, for each spell's share.
local function newStats()
  return { since = time(), totalDamage = 0, spells = {} }
end

--- Loads the saved statistics into ns.stats.
--- Counters added in later versions start at zero.
function ns.loadStats()
  DotColorsStats = DotColorsStats or newStats()
  DotColorsStats.totalDamage = DotColorsStats.totalDamage or 0
  for _, counters in pairs(DotColorsStats.spells) do
    for _, name in ipairs(COUNTERS) do counters[name] = counters[name] or 0 end
  end
  ns.stats = DotColorsStats
end

--- Starts counting from zero.
function ns.resetStats()
  DotColorsStats = newStats()
  ns.stats = DotColorsStats
end

--- The counters of one hit type, created on first use.
function ns.spellStats(kind)
  local spells = ns.stats.spells
  if not spells[kind] then
    spells[kind] = {}
    for _, name in ipairs(COUNTERS) do spells[kind][name] = 0 end
  end
  return spells[kind]
end

function ns.countCast(kind)
  local stats = ns.spellStats(kind)
  stats.casts = stats.casts + 1
end

function ns.countHit(kind, isCrit, isDirectHit)
  local stats = ns.spellStats(kind)
  stats.hits = stats.hits + 1
  if isCrit then stats.crits = stats.crits + 1 end
  if isDirectHit then stats.directHits = stats.directHits + 1 end
end

--- How many of the ticks the DoT's casts could have made actually arrived (0-1),
--- or nil for hit types that aren't DoTs or weren't cast yet.
--- Wrack's faster ticks can push it above 1.
function ns.ticksUsed(kind, stats)
  local dot = ns.DOTS[kind]
  if not dot or stats.casts == 0 then return nil end
  local ticksPerCast = dot.duration / dot.interval
  return (stats.hits - stats.directHits) / (stats.casts * ticksPerCast)
end

---------------------------------------------------------------------------
-- Damage from the game's damage meter
---------------------------------------------------------------------------

local function isMeterAvailable()
  return C_DamageMeter and C_DamageMeter.GetAvailableCombatSessions and C_DamageMeter.GetCombatSessionSourceFromID
    and Enum and Enum.DamageMeterType and Enum.DamageMeterType.DamageDone and true or false
end

--- The player's own hit type this spell belongs to, or nil.
local function ownKindOf(spellID)
  local name = ns.spellName(spellID)
  if not name then return nil end
  return ns.DOT_BY_SPELL_NAME[name] or ns.PET_HIT_BY_SPELL_NAME[name] or ns.CHANNELED_SPELL_NAMES[name]
end

--- Calls fn(spell) for every spell the player or their pet used in one fight.
--- spell holds at least spellID and totalAmount.
local function forEachSpellInFight(sessionID, fn)
  for _, unit in ipairs({ "player", "pet" }) do
    local guid = ns.safeCall(UnitGUID, unit)
    local source = guid and ns.safeCall(C_DamageMeter.GetCombatSessionSourceFromID,
      sessionID, Enum.DamageMeterType.DamageDone, guid)
    if source and type(source.combatSpells) == "table" then
      for _, spell in ipairs(source.combatSpells) do fn(spell) end
    end
  end
end

--- The IDs of the fights the damage meter still holds.
local function heldFights()
  local ids = {}
  for _, session in pairs(ns.safeCall(C_DamageMeter.GetAvailableCombatSessions) or {}) do
    local id = tonumber(session.sessionID)
    if id and id > 0 then ids[#ids + 1] = id end
  end
  return ids
end

--- A number from the meter, or nil while it is secret.
local function readable(value)
  if ns.isSecret(value) then return nil end
  return tonumber(value) or 0
end

--- Reads every fight the meter holds and adds damage that wasn't counted yet.
--- With addToStats false the damage is only marked as counted.
local function readDamageMeter(addToStats)
  if not isMeterAvailable() then return end
  local held = {}
  for _, id in ipairs(heldFights()) do
    held[id] = true
    counted[id] = counted[id] or {}
    forEachSpellInFight(id, function(spell)
      local damage = readable(spell.totalAmount)
      if not damage or ns.isSecret(spell.spellID) then return end
      local before = counted[id][spell.spellID] or 0
      if addToStats and damage > before then
        ns.stats.totalDamage = ns.stats.totalDamage + damage - before
        local kind = ownKindOf(spell.spellID)
        if kind then
          local stats = ns.spellStats(kind)
          stats.damage = stats.damage + damage - before
        end
      end
      counted[id][spell.spellID] = math.max(before, damage)
    end)
  end
  for id in pairs(counted) do
    if not held[id] then counted[id] = nil end
  end
end

--- Marks everything the meter holds at login or /reload as already counted.
function ns.takeDamageMeterBaseline()
  if baselineTaken then return end
  baselineTaken = true
  readDamageMeter(false)
end

--- Adds the damage of fights that finished since the last read.
function ns.collectDamage()
  if baselineTaken and not InCombatLockdown() then readDamageMeter(true) end
end

--- Prints what the damage meter reports for the latest fight (/dc meter),
--- to check which spells and fields it delivers.
function ns.printDamageMeter()
  if not isMeterAvailable() then
    ns.print(L["The damage meter is not available."])
    return
  end
  local ids = heldFights()
  table.sort(ids)
  local latest = ids[#ids]
  ns.print(string.format(L["Damage meter: %d fights held, latest %s"], #ids, tostring(latest)))
  if not latest then return end
  forEachSpellInFight(latest, function(spell)
    local fields = {}
    for field in pairs(spell) do fields[#fields + 1] = field end
    table.sort(fields)
    local amount = ns.isSecret(spell.totalAmount) and "<secret>" or tostring(spell.totalAmount)
    print(string.format("  %s (%s) = %s -> %s | %s", tostring(ns.spellName(spell.spellID)), tostring(spell.spellID),
      amount, tostring(ownKindOf(spell.spellID)), table.concat(fields, ", ")))
  end)
end
