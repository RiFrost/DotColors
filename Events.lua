-- Events.lua
-- Connects the game's events to the matcher and the display.

local ADDON, ns = ...
local L = ns.L

local FORGET_CHECK_INTERVAL = 15  -- seconds between clean-ups of old enemies
local DAMAGE_READ_DELAY = 1       -- seconds after combat until the damage meter has closed the fight

local events = CreateFrame("Frame")
local handlers = {}

function handlers.ADDON_LOADED(name)
  if name ~= ADDON then return end
  ns.loadSettings()
  ns.loadStats()
  ns.placeAnchor()
  events:RegisterEvent("PLAYER_LOGIN")
  events:RegisterEvent("UNIT_COMBAT")
  events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
  events:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
  events:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
  events:RegisterEvent("GROUP_ROSTER_UPDATE")
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  -- Only clients with the built-in damage meter know this event.
  pcall(events.RegisterEvent, events, "DAMAGE_METER_COMBAT_SESSION_UPDATED")
end

-- Joining or leaving a group or an instance can switch the group mode,
-- which changes which Blizzard numbers stay hidden.
function handlers.GROUP_ROSTER_UPDATE()
  ns.applyBlizzardNumbers()
end

function handlers.PLAYER_ENTERING_WORLD()
  ns.applyBlizzardNumbers()
  -- The damage meter is filled once the world is loaded.
  C_Timer.After(0, ns.takeDamageMeterBaseline)
end

function handlers.PLAYER_REGEN_ENABLED()
  ns.applyBlizzardNumbersAfterCombat()
  C_Timer.After(DAMAGE_READ_DELAY, ns.collectDamage)
end

function handlers.DAMAGE_METER_COMBAT_SESSION_UPDATED()
  ns.collectDamage()
end

function handlers.PLAYER_LOGIN()
  ns.loadSpellNames()  -- at login the game's spell data is sure to be ready
  ns.applyBlizzardNumbers()
  ns.createMinimapButton()
  if ns.registerSettingsPanel then pcall(ns.registerSettingsPanel) end
  ns.print(L["Loaded. Type /dc for options."])
end

function handlers.UNIT_SPELLCAST_SUCCEEDED(unit, _, spellID)
  local kind
  if unit == "player" then
    kind = ns.onPlayerCast(spellID)
  elseif unit == "pet" then
    kind = ns.onPetCast(spellID)
  end
  if kind then ns.countCast(kind) end
end

function handlers.UNIT_SPELLCAST_CHANNEL_START(unit, _, spellID)
  if unit ~= "player" then return end
  local kind = ns.onChannelStart(spellID)
  if kind then ns.countCast(kind) end
end

function handlers.UNIT_SPELLCAST_CHANNEL_STOP(unit)
  if unit == "player" then ns.onChannelStop() end
end

--- True if this nameplate belongs to the current target. The target's hits
--- arrive both as "target" and as its nameplate; only one may count.
local function isTargetsNameplate(unit)
  if not ns.safeCall(UnitExists, "target") then return false end
  local ok, same = pcall(UnitIsUnit, unit, "target")
  return not ok or ns.isSecret(same) or same
end

-- Damage taken by a unit. amount is a secret value and is only displayed.
function handlers.UNIT_COMBAT(unit, action, flag, amount, school)
  if action ~= "WOUND" then return end
  local isNameplate = unit:match("^nameplate%d+$") ~= nil
  if unit ~= "target" and not isNameplate then return end
  if isNameplate and isTargetsNameplate(unit) then return end

  local key = ns.enemyKey(unit)
  if not key then return end
  if ns.isSecret(school) then school = 0 end
  local isCrit = not ns.isSecret(flag) and flag == "CRITICAL"

  local now = GetTime()
  local kind, icon, offBy, isDirectHit = ns.classifyHit(key, school, now)
  ns.debug(string.format(L["%s | school %s | %s"], unit, tostring(school), ns.KIND_BY_KEY[kind].label)
    .. (offBy and string.format(L[" (off by %.2fs)"], offBy) or ""))

  local isOwn = ns.KIND_BY_KEY[kind].own
  if isOwn then ns.countHit(kind, isCrit, isDirectHit) end  -- counted even while its numbers are hidden

  if not ns.db.shown[kind] then return end
  -- In a group, anything not matched to the player's own casts may be someone else's.
  if ns.isGroupMode() and not isOwn then return end
  -- Out of combat, the player isn't hitting anything, so the hit is someone else's.
  -- Exception: the player's opening hit can land before the game flags them as in combat.
  if not isOwn and not InCombatLockdown() and not ns.castRecentlyAt(key, now) then return end

  ns.showNumber(kind, amount, isCrit, icon, ns.nameplateFor(unit))
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, ...)
  local ok, err = pcall(handlers[event], ...)
  if not ok then ns.debug(string.format(L["Error in %s: %s"], event, tostring(err))) end
end)

C_Timer.NewTicker(FORGET_CHECK_INTERVAL, ns.forgetOldEnemies)
