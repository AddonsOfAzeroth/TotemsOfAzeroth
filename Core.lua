-- Totems of Azeroth by DinX: the totem bar for shamans, on its own. One button
-- per element, sets per situation (solo, elite, boss, group, AoE) made in one
-- grid window, Call of the Elements, Totemic Recall and Call, Ghost Wolf.
-- Works alone or with Casters of Azeroth (its rotation helper then suggests the
-- totems of your set, and the bar follows Casters' frame lock and settings window).
-- Your own clicks only: one click is one cast or one slot change.
local ADDON, ns = ...

local ToA = CreateFrame("Frame", "TotemsOfAzerothCore")
ns.ToA = ToA
_G.TotemsOfAzeroth = ToA

ToA.version = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "?"
ToA.modules = {}

local accountDefaults = {
	language = "auto",
	minimap = { angle = 200, hide = false }, -- the shared minimap button
	font = "roboto",
	fontOutline = false,
	uiScale = 1, -- used when Casters of Azeroth is not loaded
}
local charDefaults = {
	points = {},
	sizes = {},
	bars = { locked = true },
	totems = {
		enabled = true,
		dropAll = true,      -- one button that drops your set (castsequence, or Call of the Elements)
		callElements = true, -- with Call of the Elements: drop all casts it, its slots follow your set
		recall = true,       -- Totemic Recall button
		totemicCall = true,  -- Totemic Call button (its own spell in Forever)
		ghostWolf = true,    -- Ghost Wolf button at the end of the bar
		range = true,        -- red when you walked out of a totem's reach
		glow = true,         -- the element the rotation helper suggests glows
		hideBlizzard = true, -- Blizzard's own totem bar, where the client has one
		chosen = {},         -- [element key] = totem name (before sets)
		mode = "auto",       -- the set in use: auto, solo / elite / boss / group / aoe, call, or one of your own ("c1")
		pickOnly = true,     -- a click in an element's list on the bar only picks the totem (nothing is placed)
		custom = {},         -- your own sets: { key = "c1", name = "Raid" }, in order
		hidden = {},         -- [built-in set] = true: not in the cycle, auto skips it
		sets = {},           -- [set][element key] = totem name, or false = left out
		alt = {},            -- [element key] = right-click totem
	},
}

local function merge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			merge(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end
ToA.merge = merge

local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in pairs(v) do out[k] = copy(x) end
	return out
end
ToA.Copy = copy

function ToA:Print(...)
	print("|cff69ccf0Totems of Azeroth|r:", ...)
end

local handlers = {}
function ToA:On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		local ok = pcall(self.RegisterEvent, self, event)
		if not ok then handlers[event] = nil return end
	end
	table.insert(handlers[event], fn)
end

ToA:SetScript("OnEvent", function(self, event, ...)
	local list = handlers[event]
	if list then
		for i = 1, #list do
			local ok, err = pcall(list[i], event, ...)
			if not ok and not self.reported then
				self.reported = true
				self:Print("|cffff5555" .. event .. ":|r " .. tostring(err))
			end
		end
	end
end)

function ToA:NewModule(name)
	local m = { name = name }
	self.modules[#self.modules + 1] = m
	self[name] = m
	return m
end

local callbacks = {}
function ToA:Listen(msg, fn)
	callbacks[msg] = callbacks[msg] or {}
	table.insert(callbacks[msg], fn)
end
function ToA:Fire(msg, ...)
	for _, fn in ipairs(callbacks[msg] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok and not self.reported then
			self.reported = true
			self:Print("|cffff5555" .. msg .. ":|r " .. tostring(err))
		end
	end
end

local issecret = issecretvalue or function() return false end
ToA.IsSecret = issecret
function ToA.Safe(v, default)
	if issecret(v) then return default end
	if v == nil then return default end
	return v
end

-- secure attributes can only change out of combat: run now, or right after the fight
local afterCombat = {}
function ToA:OutOfCombat(key, fn)
	if not InCombatLockdown() then fn() else afterCombat[key] = fn end
end
ToA:On("PLAYER_REGEN_ENABLED", function()
	for k, fn in pairs(afterCombat) do
		afterCombat[k] = nil
		fn()
	end
end)

---------------------------------------------------------------------------
-- Your spellbook: which spells you know (name -> highest spell ID)
---------------------------------------------------------------------------
local known = {}
ToA.known = known

local function GetName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return (GetSpellInfo(id))
end
ToA.GetSpellName = GetName

local function addKnown(name, id)
	if not name or not id then return end
	if not known[name] or id > known[name] then known[name] = id end
end

function ToA:ScanSpellbook()
	wipe(known)
	if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
		local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
		for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
			if info and not info.shouldHide then
				for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
					local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
					if item and item.spellID and item.itemType == Enum.SpellBookItemType.Spell and not item.isOffSpec then
						addKnown(item.name, item.spellID)
					end
				end
			end
		end
	elseif GetNumSpellTabs then
		for tab = 1, GetNumSpellTabs() do
			local _, _, offset, num = GetSpellTabInfo(tab)
			for i = offset + 1, offset + num do
				local kind, id = GetSpellBookItemInfo(i, BOOKTYPE_SPELL)
				if kind == "SPELL" and id then addKnown(GetName(id), id) end
			end
		end
	end
	self:Fire("SPELLS")
end

function ToA:Known(name) return known[name] ~= nil end
function ToA:SpellID(name) return known[name] end
function ToA:SpellTexture(name)
	local id = known[name] or name
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	return GetSpellTexture(id)
end

function ToA.HideBlizzardFrame(frame, parent)
	if not frame then return end
	if frame.HideBase then frame:HideBase() else frame:Hide() end
	if parent then frame:SetParent(parent) end
end

---------------------------------------------------------------------------
-- Casters of Azeroth, when loaded: its rotation helper, frame lock and window
---------------------------------------------------------------------------
function ToA:Casters()
	local c = _G.CastersOfAzeroth or _G.CasterKit
	if type(c) == "table" and type(c.char) == "table" then return c end
end

-- Casters' rotation helper (its current suggestions and situation), or nil
function ToA:RotationModule()
	local c = self:Casters()
	return c and type(c.Rotation) == "table" and c.Rotation or nil
end

-- the bar can move while its own lock is off (/toa unlock) or Casters' frames are unlocked
function ToA:FramesLocked()
	local own = self.char.bars.locked ~= false
	local c = self:Casters()
	local casters = not (c and type(c.char.bars) == "table") or c.char.bars.locked ~= false
	return own and casters
end

function ToA:SetFramesLocked(locked)
	self.char.bars.locked = locked
	self:Fire("SETTINGS", "bars")
end

-- The totem bar used to live in Casters of Azeroth: take its settings and
-- position over once (Casters' own copy stays as it was).
local function migrate()
	local char = ToA.char
	if char.migrated then return end
	char.migrated = true
	local c = ToA:Casters()
	local old = c and type(c.char.totems) == "table" and c.char.totems
	if old then
		for k, v in pairs(old) do char.totems[k] = copy(v) end
		local pt = type(c.char.points) == "table" and c.char.points.totems
		if type(pt) == "table" and not char.points.totems then char.points.totems = copy(pt) end
	end
end

ToA:On("ADDON_LOADED", function(_, name)
	if name ~= ADDON then return end
	TotemsOfAzerothDB = type(TotemsOfAzerothDB) == "table" and TotemsOfAzerothDB or {}
	TotemsOfAzerothCharDB = type(TotemsOfAzerothCharDB) == "table" and TotemsOfAzerothCharDB or {}
	merge(TotemsOfAzerothDB, accountDefaults)
	merge(TotemsOfAzerothCharDB, charDefaults)
	ToA.db = TotemsOfAzerothDB
	ToA.char = TotemsOfAzerothCharDB
	migrate()
	local c = ToA:Casters()
	ToA.Style:LoadFont(c and c.db or ToA.db)
	for _, m in ipairs(ToA.modules) do
		if m.OnInit then pcall(m.OnInit, m) end
	end
end)

ToA:On("PLAYER_LOGIN", function()
	ToA.playerClass = select(2, UnitClass("player"))
	local okScan, errScan = pcall(ToA.ScanSpellbook, ToA) -- a failed read must not stop the bar from starting
	if not okScan then ToA:Print("|cffff5555spellbook:|r " .. tostring(errScan)) end
	-- Casters' frame lock: the bar's mover follows it
	local c = ToA:Casters()
	if c and c.Listen then
		pcall(c.Listen, c, "SETTINGS", function(group)
			if group == "bars" then ToA.Style:UpdateMovers() end
		end)
	end
	for _, m in ipairs(ToA.modules) do
		if m.OnEnable then
			local ok, err = pcall(m.OnEnable, m)
			if not ok then ToA:Print("|cffff5555" .. m.name .. ":|r " .. tostring(err)) end
		end
	end
end)
ToA:On("SPELLS_CHANGED", function() if ToA.playerClass then pcall(ToA.ScanSpellbook, ToA) end end)

SLASH_TOTEMSOFAZEROTH1 = "/toa"
SLASH_TOTEMSOFAZEROTH2 = "/totems"
SlashCmdList.TOTEMSOFAZEROTH = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	local L = ToA.L
	if msg == "" or msg == "sets" then
		ToA.Sets:Toggle()
	elseif msg == "config" or msg == "settings" then
		ToA:ToggleConfig()
	elseif msg == "lock" or msg == "unlock" then
		ToA:SetFramesLocked(msg == "lock")
		ToA:Print(msg == "lock" and L["Bar locked."] or L["Bar unlocked: drag it where you want it, then /toa lock."])
	else
		ToA:Print(L["/toa: your totem sets. /toa config: settings. /toa unlock or lock: move the bar."])
	end
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_ACTION_BLOCKED")
	f:RegisterEvent("ADDON_ACTION_FORBIDDEN")
	f:SetScript("OnEvent", function(_, event, addon, func)
		if addon ~= ADDON then return end
		C_Timer.After(3, function() ToA:Print("|cffff5555blocked:|r " .. tostring(func)) end)
	end)
end

---------------------------------------------------------------------------
-- Without Casters of Azeroth: one lock for all Addons of Azeroth.
-- /azeroth unlock (or the unlock of any one of them) frees every frame to
-- drag; /azeroth lock fixes them again. Not saved: locked after a reload.
-- With Casters of Azeroth its own lock is used, as before.
---------------------------------------------------------------------------
do
	local A = ToA
	local m = _G.AddonsOfAzerothMovers
	if type(m) ~= "table" then
		m = { locked = true, list = {} }
		_G.AddonsOfAzerothMovers = m
	end
	local function casters()
		local c = _G.CastersOfAzeroth or _G.CasterKit
		if type(c) == "table" and type(c.char) == "table" and type(c.char.bars) == "table" then return c end
	end
	function m.Set(locked)
		m.locked = locked and true or false
		local c = casters()
		if c then
			c.char.bars.locked = m.locked
			if c.Fire then pcall(c.Fire, c, "SETTINGS", "bars") end
		end
		for _, fn in ipairs(m.list) do pcall(fn) end
	end
	m.list[#m.list + 1] = function()
		if A.Fire then A:Fire("SETTINGS", "bars") end
		if A.Style and A.Style.UpdateMovers then A.Style:UpdateMovers() end
	end
	local ownLocked, ownSet = A.FramesLocked, A.SetFramesLocked
	function A:FramesLocked()
		local locked = ownLocked(self)
		if casters() then return locked end
		return locked and m.locked
	end
	if ownSet then
		function A:SetFramesLocked(locked)
			ownSet(self, locked)
			if not casters() and m.locked ~= (locked and true or false) then m.Set(locked) end
		end
	end
	SLASH_ADDONSOFAZEROTHMOVERS1 = "/azeroth"
	SlashCmdList.ADDONSOFAZEROTHMOVERS = function(msg)
		msg = (msg or ""):lower():match("^%s*(.-)%s*$")
		local nl = GetLocale and GetLocale() == "nlNL"
		if msg == "unlock" or msg == "lock" then
			if InCombatLockdown and InCombatLockdown() then
				return print("Addons of Azeroth: " .. (nl and "niet in gevecht." or "not in combat."))
			end
			m.Set(msg == "lock")
			if msg == "lock" then
				print("Addons of Azeroth: " .. (nl and "frames vast." or "frames locked."))
			else
				print("Addons of Azeroth: " .. (nl and "frames los: sleep ze waar je wilt, /azeroth lock als je klaar bent." or "frames unlocked: drag them where you like, /azeroth lock when done."))
			end
		else
			print("Addons of Azeroth: /azeroth unlock, /azeroth lock")
		end
	end
end
