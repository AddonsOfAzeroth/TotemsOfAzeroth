-- Totems of Azeroth by DinX: the totem bar. One button per element
-- with the totem you picked for it (hover out of combat to pick another), how
-- long the totem still stands, a "drop all" button that puts down the next
-- totem of your set with every click, a warning when you walked out of a
-- totem's reach, a glow on the element the rotation helper suggests, and
-- Totemic Recall. With Call of the Elements the "drop all" button casts it and
-- its slots follow your set; a Ghost Wolf button at the end. Your own clicks
-- only: one click is one cast or one slot change.
local _, ns = ...
local CK = ns.ToA -- (named CK: this code came from Casters of Azeroth)
local L = CK.L
local S = CK.Style
local Safe = CK.Safe

local T = CK:NewModule("Totems")

local LBG = LibStub and LibStub("LibButtonGlow-1.0", true)
local SIZE, GAP = 30, 3
local RANGE = 20 -- yards a totem reaches

-- slots as GetTotemInfo numbers them: 1 fire, 2 earth, 3 water, 4 air
local ELEMENTS = {
	{ slot = 2, key = "earth", color = { 0.75, 0.55, 0.3 }, list = { "Strength of Earth Totem", "Stoneskin Totem",
		"Tremor Totem", "Earthbind Totem", "Stoneclaw Totem", "Earth Elemental Totem" } },
	{ slot = 1, key = "fire", color = { 1, 0.4, 0.2 }, list = { "Totem of Wrath", "Searing Totem", "Flametongue Totem",
		"Magma Totem", "Fire Nova Totem", "Frost Resistance Totem", "Fire Elemental Totem" } },
	{ slot = 3, key = "water", color = { 0.3, 0.65, 1 }, list = { "Mana Spring Totem", "Healing Stream Totem",
		"Cleansing Totem", "Poison Cleansing Totem", "Disease Cleansing Totem", "Fire Resistance Totem", "Mana Tide Totem" } },
	{ slot = 4, key = "air", color = { 0.7, 0.9, 1 }, list = { "Wrath of Air Totem", "Windfury Totem", "Grace of Air Totem",
		"Grounding Totem", "Nature Resistance Totem", "Windwall Totem", "Tranquil Air Totem", "Sentry Totem" } },
}
T.ELEMENTS = ELEMENTS
local RECALL = "Totemic Recall"
local TOTEMIC_CALL = "Totemic Call" -- a different spell from Totemic Recall in this client: its own button
local CALL = "Call of the Elements" -- one cast puts down the totems in its four slots
local GHOST = "Ghost Wolf"
T.CALL, T.GHOST = CALL, GHOST
local function secret(v) return issecretvalue and issecretvalue(v) or false end

-- how long a totem stands when the client hides it (seconds; most last 2 minutes)
local DURATION = {
	["Searing Totem"] = 55, ["Fire Nova Totem"] = 5, ["Magma Totem"] = 20, ["Stoneclaw Totem"] = 15,
	["Earthbind Totem"] = 45, ["Healing Stream Totem"] = 60, ["Mana Spring Totem"] = 60, ["Mana Tide Totem"] = 12,
	["Grounding Totem"] = 45, ["Sentry Totem"] = 300,
}
T.DURATION = DURATION

local elementOf = {} -- totem name -> element
for _, e in ipairs(ELEMENTS) do
	for _, n in ipairs(e.list) do elementOf[n] = e end
end
T.elementOf = elementOf

local function cfg() return CK.char.totems end

---------------------------------------------------------------------------
-- Which totem stands where, and for how long
---------------------------------------------------------------------------
local placed = {} -- [slot] = { name, at, dur, y, x } from your own casts
T.placed = placed

local function position()
	if not UnitPosition then return end
	local ok, y, x = pcall(UnitPosition, "player")
	if not ok then return end
	y, x = Safe(y, nil), Safe(x, nil)
	if type(y) == "number" and type(x) == "number" then return y, x end
end
T.Position = position

-- the totems you know of an element, in list order
function T:Known(e)
	local out = {}
	for _, n in ipairs(e.list) do if CK:Known(n) then out[#out + 1] = n end end
	return out
end

---------------------------------------------------------------------------
-- Sets: which totem per element in which situation. An entry is a totem name,
-- false (that element is left out) or missing (the defaults below).
---------------------------------------------------------------------------
local SETS = { "solo", "elite", "boss", "group", "aoe" }
T.SETS = SETS
local EARTH = { "Strength of Earth Totem", "Stoneskin Totem" }
local FIRE = { "Totem of Wrath", "Searing Totem" }
local AIR = { "Wrath of Air Totem", "Windfury Totem", "Grace of Air Totem" }
local SET_DEFAULT = {
	solo = { fire = { "Searing Totem" } },
	elite = { earth = EARTH, fire = FIRE, water = { "Healing Stream Totem", "Mana Spring Totem" } },
	boss = { earth = EARTH, fire = FIRE, water = { "Mana Spring Totem", "Healing Stream Totem" }, air = AIR },
	group = { earth = EARTH, fire = FIRE, water = { "Mana Spring Totem", "Healing Stream Totem" }, air = AIR },
	aoe = { earth = EARTH, fire = { "Magma Totem", "Fire Nova Totem", "Searing Totem" }, water = { "Healing Stream Totem" } },
}
T.SET_DEFAULT = SET_DEFAULT

-- the situation right now: your fixed choice (a set, one of your own, or Call of the
-- Elements), or (auto) boss, many enemies, group, elite, solo; auto skips sets you hid
function T:SetKey(ctx)
	local mode = cfg().mode
	if mode and mode ~= "auto" and self:IsSet(mode) then return mode end
	local class = UnitExists("target") and Safe(UnitClassification("target"), nil)
	local lvl = UnitExists("target") and Safe(UnitLevel("target"), nil)
	local function on(k) return not self:Hidden(k) end
	if (class == "worldboss" or lvl == -1 or (ctx and ctx.targetIsBoss)) and on("boss") then return "boss" end
	if ctx and ctx.aoe and on("aoe") then return "aoe" end
	if IsInGroup and IsInGroup() and on("group") then return "group" end
	if (class == "elite" or class == "rareelite") and on("elite") then return "elite" end
	return "solo"
end

-- the totem of an element in a set, or nil when the set leaves that element out
function T:Pick(e, key)
	if key == "call" then
		local n = self.callSlots[e.slot]
		return n or nil
	end
	local c = cfg()
	local set = c.sets[key]
	local v = set and set[e.key]
	if v == false then return end
	if type(v) == "string" and CK:Known(v) then return v end
	local d = SET_DEFAULT[key] and SET_DEFAULT[key][e.key]
	if not d then return end
	for _, n in ipairs(d) do if CK:Known(n) then return n end end
	local old = c.chosen[e.key] -- the single pick from before sets
	if old and CK:Known(old) then return old end
	return self:Known(e)[1]
end

-- the totem on an element's button: the set's pick, else the first you know (the button always works)
function T:Chosen(e)
	return self:Pick(e, self.setKey or "solo") or self:Known(e)[1]
end

-- what the rotation helper puts down in this situation
function T:ForRotation(ctx)
	local key, out = self:SetKey(ctx), {}
	for _, e in ipairs(ELEMENTS) do
		local n = self:Pick(e, key)
		if n then out[#out + 1] = { name = n, slot = e.slot } end
	end
	return out, key
end

-- name and seconds left of the totem in a slot (nil when none stands)
function T:Remaining(slot, now)
	now = now or GetTime()
	if GetTotemInfo then
		local ok, have, name, start, dur = pcall(GetTotemInfo, slot)
		if ok then
			have, name, start, dur = Safe(have, nil), Safe(name, nil), Safe(start, nil), Safe(dur, nil)
			if have == false or name == "" then placed[slot] = nil return end
			if have and type(name) == "string" and type(start) == "number" and type(dur) == "number" and dur > 0 then
				local left = start + dur - now
				if left <= 0 then return end
				return name, left, dur
			end
		end
	end
	-- hidden: count from your own cast
	local p = placed[slot]
	if not p then return end
	local left = p.at + p.dur - now
	if left <= 0 then placed[slot] = nil return end
	return p.name, left, p.dur
end

-- yards from where you put the totem down (nil when unknown)
function T:Distance(slot)
	local p = placed[slot]
	if not (p and p.y) then return end
	local y, x = position()
	if not y then return end
	local dy, dx = y - p.y, x - p.x
	return math.sqrt(dy * dy + dx * dx)
end

function T:Placed(name, now)
	local e = elementOf[name]
	if not e then return end
	local y, x = position()
	placed[e.slot] = { name = name, at = now or GetTime(), dur = DURATION[name] or 120, y = y, x = x }
end

function T:Recalled()
	for k in pairs(placed) do placed[k] = nil end
end

-- the element of the totem the rotation helper suggests first
function T:Suggested()
	local R = CK:RotationModule()
	local list = R and R.current
	for i = 1, math.min(2, list and #list or 0) do
		local n = list[i] and list[i].name
		if n == CALL then return "all" end
		local e = n and elementOf[n]
		if e then return e end
	end
end

-- the set for "drop all": the set's pick per element, earth fire water air
function T:Set()
	local out, key = {}, self.setKey or "solo"
	for _, e in ipairs(ELEMENTS) do
		local n = self:Pick(e, key)
		if n then out[#out + 1] = n end
	end
	return out
end

local MODES = { "auto", "solo", "elite", "boss", "group", "aoe" }
local LABEL = { auto = "Auto", solo = "Solo", elite = "Elite", boss = "Boss", group = "Group", aoe = "AoE",
	earth = "Earth", fire = "Fire", water = "Water", air = "Air" }
local SHORT = { auto = "A", solo = "S", elite = "E", boss = "B", group = "G", aoe = "AoE", call = "CotE" }
T.MODES = MODES
T.LABEL = LABEL

---------------------------------------------------------------------------
-- Your own sets ({ key = "c1", name = "Raid" }, in the order you made them),
-- the Call of the Elements set (Blizzard's four slots are the set), and
-- built-in sets you hid (not in the cycle, auto skips them; solo always stays)
---------------------------------------------------------------------------
local MAX_NAME = 24

function T:Custom()
	local c = cfg()
	if type(c.custom) ~= "table" then c.custom = {} end
	return c.custom
end

function T:CustomOf(key)
	for _, s in ipairs(self:Custom()) do if s.key == key then return s end end
end

function T:Hidden(key)
	local h = cfg().hidden
	return key ~= "solo" and SET_DEFAULT[key] ~= nil and type(h) == "table" and h[key] == true
end

function T:IsSet(key)
	if SET_DEFAULT[key] then return true end
	if key == "call" then return self:HasCall() end
	return self:CustomOf(key) ~= nil
end

-- the name people read: "Solo", "Call of the Elements", "Raid"
function T:SetName(key)
	if key == "call" then return CALL end
	local s = self:CustomOf(key)
	if s then return s.name end
	return L[LABEL[key] or key]
end

-- short, for the set button: "S", "CotE", "Rai"
function T:Short(key)
	if SHORT[key] then return SHORT[key] end
	local s = self:CustomOf(key)
	return s and s.name:sub(1, 3) or "?"
end

-- the sets the set button cycles through, in order
function T:Modes()
	local out = { "auto" }
	for _, k in ipairs(SETS) do if not self:Hidden(k) then out[#out + 1] = k end end
	if self:HasCall() then out[#out + 1] = "call" end
	for _, s in ipairs(self:Custom()) do out[#out + 1] = s.key end
	return out
end

local function cleanName(name)
	name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if #name > MAX_NAME then name = name:sub(1, MAX_NAME) end
	return name ~= "" and name or nil
end
T.CleanName = cleanName

-- a new set of your own (every element left out until you pick); returns its key
function T:AddCustom(name)
	name = cleanName(name)
	if not name then return end
	local c = cfg()
	c.nextCustom = (tonumber(c.nextCustom) or 0) + 1
	local key = "c" .. c.nextCustom
	local list = self:Custom()
	list[#list + 1] = { key = key, name = name }
	c.sets[key] = {}
	return key
end

function T:RenameCustom(key, name)
	local s, n = self:CustomOf(key), cleanName(name)
	if s and n then s.name = n return true end
end

function T:DeleteCustom(key)
	local list, c = self:Custom(), cfg()
	for i, s in ipairs(list) do
		if s.key == key then
			table.remove(list, i)
			c.sets[key] = nil
			if c.mode == key then c.mode = "auto" end
			return true
		end
	end
end

function T:SetHidden(key, hide)
	if key == "solo" or not SET_DEFAULT[key] then return end
	local c = cfg()
	if type(c.hidden) ~= "table" then c.hidden = {} end
	c.hidden[key] = hide and true or nil
	if hide and c.mode == key then c.mode = "auto" end
end

-- the set button: auto, or one set you fix (out of combat: the buttons change)
function T:CycleMode(dir)
	if InCombatLockdown() then return end
	local c = cfg()
	local modes = self:Modes()
	local i = 1
	for k, m in ipairs(modes) do if m == (c.mode or "auto") then i = k end end
	c.mode = modes[(i - 1 + dir) % #modes + 1]
	self:Layout()
	self:Update()
end

function T:SetTooltip(owner)
	local c = cfg()
	local key = self.setKey or "solo"
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	if (c.mode or "auto") == "auto" then
		GameTooltip:AddLine(L["Totem set"] .. ": " .. L["Auto"] .. " (" .. self:SetName(key) .. ")", 1, 1, 1)
		GameTooltip:AddLine(L["Auto picks the set from your target and group: boss, many enemies (AoE), group, elite, else solo."], 0.8, 0.8, 0.8, true)
	else
		GameTooltip:AddLine(L["Totem set"] .. ": " .. self:SetName(key), 1, 1, 1)
		if key == "call" then
			GameTooltip:AddLine(L["This set is what Blizzard's Call of the Elements holds. Picking a totem here changes Call of the Elements; nothing is placed."], 0.8, 0.8, 0.8, true)
		end
	end
	for _, e in ipairs(ELEMENTS) do
		local n = self:Pick(e, key)
		GameTooltip:AddDoubleLine(L[LABEL[e.key]], n or L["left out"], e.color[1], e.color[2], e.color[3], 1, 1, 1)
	end
	GameTooltip:AddLine(L["Click: next set. Right-click: previous. Pick a totem in an element's list to change the set shown."], 0.4, 0.8, 1, true)
	GameTooltip:AddLine(L["Shift-click: all your sets in one window."], 0.4, 0.8, 1, true)
	GameTooltip:Show()
end

function T:DropAllMacro()
	local set = self:Set()
	if #set == 0 then return end
	return "/castsequence reset=15 " .. table.concat(set, ", ")
end

---------------------------------------------------------------------------
-- Call of the Elements: the "drop all" button casts it when you know it, and
-- its four slots follow your set (shift-click puts in one element per click)
---------------------------------------------------------------------------
T.callSlots = {} -- [slot] = totem in Call of the Elements, false = empty (read out of combat, kept for combat)

local function callBase()
	if not (C_ActionBar and C_ActionBar.GetMultiCastBarIndex) then return end
	local ok, i = pcall(C_ActionBar.GetMultiCastBarIndex)
	i = ok and Safe(i, nil)
	if type(i) == "number" and i > 0 then return (i - 1) * (NUM_ACTIONBAR_BUTTONS or 12) end
end

-- the action slot before Call of the Elements' four (nil: the client has none)
function T:CallBase() return callBase() end

function T:HasCall()
	return CK:Known(CALL) and callBase() ~= nil
end

function T:ReadCall()
	local base = callBase()
	if not base or not GetActionInfo then return end
	for _, e in ipairs(ELEMENTS) do
		local ok, kind, id = pcall(GetActionInfo, base + e.slot)
		if ok and not secret(kind) and not secret(id) then
			local name = kind == "spell" and type(id) == "number" and CK.GetSpellName and CK.GetSpellName(id) or nil
			self.callSlots[e.slot] = name or false
		end
	end
	return base
end

-- the first element where Call of the Elements differs from your set: element, the totem it should hold (nil = empty)
function T:CallDiff()
	local key = self.setKey or "solo"
	if key == "call" then return end
	for _, e in ipairs(ELEMENTS) do
		local want = self:Pick(e, key) or false
		local have = self.callSlots[e.slot] or false
		if want ~= have then return e, want or nil end
	end
end

-- out of combat: shift-click on the button puts the next differing element in
function T:SyncCall()
	local all = self.bar and self.bar.all
	if not (all and all.call) or InCombatLockdown() then return end
	local base = self:ReadCall()
	local e, want = self:CallDiff()
	all.diff = e and { e = e, want = want } or nil
	if e and base then
		all:SetAttribute("shift-type1", "multispell")
		all:SetAttribute("shift-action1", base + e.slot)
		all:SetAttribute("shift-spell1", want and CK:SpellID(want) or 0)
	else
		all:SetAttribute("shift-type1", "macro")
		all:SetAttribute("shift-macrotext1", "/stopmacro")
	end
end

-- the rotation helper: one Call of the Elements instead of these totems?
function T:CallCovers(names)
	local all = self.bar and self.bar.all
	if not (all and all.call and all:IsShown()) or #names < 2 then return false end
	local inCall = {}
	for _, n in pairs(self.callSlots) do if n then inCall[n] = true end end
	for _, n in ipairs(names) do if not inCall[n] then return false end end
	return true
end

-- Ghost Wolf is a shaman's only form
function T:InWolf()
	if not GetShapeshiftForm then return false end
	local ok, i = pcall(GetShapeshiftForm)
	i = ok and Safe(i, nil)
	return type(i) == "number" and i > 0
end

function T:AllTooltip(owner)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	if owner.call then
		GameTooltip:AddLine(CALL, 1, 1, 1)
		GameTooltip:AddLine(L["One click puts down all totems of Call of the Elements."], 0.8, 0.8, 0.8, true)
		for _, e in ipairs(ELEMENTS) do
			GameTooltip:AddDoubleLine(L[LABEL[e.key]], self.callSlots[e.slot] or L["empty"], e.color[1], e.color[2], e.color[3], 1, 1, 1)
		end
		local d = owner.diff
		if d then
			GameTooltip:AddLine(L["Not your set (%s) yet: %s should be %s."]:format(self:SetName(self.setKey or "solo"),
				L[LABEL[d.e.key]], d.want or L["empty"]), 1, 0.8, 0.2, true)
			GameTooltip:AddLine(L["Shift-click: put your set in, one element per click (out of combat)."], 0.4, 0.8, 1, true)
		else
			GameTooltip:AddLine(L["Holds your set."], 0.4, 0.8, 1)
		end
	else
		GameTooltip:AddLine(L["Drop all"], 1, 1, 1)
		GameTooltip:AddLine(L["Each click puts down the next totem of your set: earth, fire, water, air. Starts over after 15 seconds without a click."], 0.8, 0.8, 0.8, true)
	end
	GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------
local function clock(s)
	if s >= 60 then return ("%d:%02d"):format(math.floor(s / 60), math.floor(s % 60)) end
	return ("%d"):format(math.floor(s + 0.5))
end
T.Clock = clock

-- where a tooltip goes: above the button, but beside the flyout while one is open
-- (the flyout opens above its button; the tooltip would cover it): right of the
-- flyout column, or left of it near the right edge of the screen
local function placeTooltip(self)
	local fly = T.bar and T.bar.fly
	local col = fly and fly:IsShown() and (self == fly.owner or self.inFlyout) and fly or nil
	if not col then
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		return
	end
	GameTooltip:SetOwner(self, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	local right = col.GetRight and col:GetRight()
	local screen = UIParent.GetRight and UIParent:GetRight()
	local scale = (col.GetEffectiveScale and col:GetEffectiveScale() or 1) / (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
	if right and screen and right * scale + 320 > screen then
		GameTooltip:SetPoint("BOTTOMRIGHT", col, "BOTTOMLEFT", -GAP, 0)
	else
		GameTooltip:SetPoint("BOTTOMLEFT", col, "BOTTOMRIGHT", GAP, 0)
	end
end
T.PlaceTooltip = placeTooltip

local function spellTooltip(self)
	placeTooltip(self)
	local n = self:GetAttribute("spell")
	local id = n and CK:SpellID(n)
	if id and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(id) elseif n then GameTooltip:AddLine(n, 1, 1, 1) end
	if self.hint then GameTooltip:AddLine(self.hint, 0.4, 0.8, 1, true) end
	GameTooltip:Show()
end

local function newButton(parent, name)
	local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate,BackdropTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp", "AnyDown")
	S:Backdrop(b, 1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return b
end

function T:Build()
	local bar = CreateFrame("Frame", "TotemsOfAzerothBar", UIParent)
	bar:SetSize(7 * (SIZE + GAP) - GAP, SIZE)
	bar.elements = {}
	-- the set in use (not a cast: a plain button)
	local mode = CreateFrame("Button", "TotemsOfAzerothSet", bar, "BackdropTemplate")
	mode:SetSize(SIZE, SIZE)
	mode:SetPoint("LEFT", 0, 0)
	S:Backdrop(mode, 1)
	mode.text = S:Font(mode, 10)
	mode.text:SetPoint("CENTER")
	mode:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mode:SetScript("OnClick", function(_, button)
		if IsShiftKeyDown() then return CK.Sets and CK.Sets:Toggle() end
		T:CycleMode(button == "RightButton" and -1 or 1)
	end)
	mode:SetScript("OnEnter", function(self) T:SetTooltip(self) end)
	mode:SetScript("OnLeave", GameTooltip_Hide)
	bar.mode = mode
	for i, e in ipairs(ELEMENTS) do
		local b = newButton(bar, "TotemsOfAzerothTotem" .. e.key)
		b:SetPoint("LEFT", (i - 1) * (SIZE + GAP), 0)
		b:SetAttribute("type", "spell")
		b.element = e
		b.hint = L["Hover out of combat to pick another totem."]
		b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
		b.cd:SetAllPoints(b.icon)
		b.cd:SetDrawEdge(false)
		if b.cd.SetHideCountdownNumbers then b.cd:SetHideCountdownNumbers(true) end
		b.time = S:Font(b, 11)
		b.time:SetPoint("BOTTOM", b, "BOTTOM", 0, 2)
		b.strip = b:CreateTexture(nil, "OVERLAY")
		b.strip:SetPoint("TOPLEFT", 1, -1)
		b.strip:SetPoint("TOPRIGHT", -1, -1)
		b.strip:SetHeight(3)
		b.strip:SetColorTexture(e.color[1], e.color[2], e.color[3], 1)
		b:SetScript("OnEnter", function(self)
			T:OpenFlyout(self)
			spellTooltip(self)
		end)
		b:SetScript("OnLeave", function()
			GameTooltip_Hide()
			T:CloseFlyoutSoon()
		end)
		bar.elements[i] = b
	end
	-- drop all: every click the next totem of your set
	local all = newButton(bar, "TotemsOfAzerothAll")
	all:SetPoint("LEFT", 4 * (SIZE + GAP), 0)
	all:SetAttribute("type", "macro")
	all.icon:SetTexture(136232) -- Spell_Nature_StoneClawTotem
	all.key = "all"
	all:SetScript("OnEnter", function(self) T:AllTooltip(self) end)
	all:SetScript("OnLeave", GameTooltip_Hide)
	bar.all = all
	-- Totemic Recall
	local recall = newButton(bar, "TotemsOfAzerothRecall")
	recall:SetPoint("LEFT", 5 * (SIZE + GAP), 0)
	recall:SetAttribute("type", "spell")
	recall:SetScript("OnEnter", spellTooltip)
	recall:SetScript("OnLeave", GameTooltip_Hide)
	bar.recall = recall
	-- Totemic Call
	local tcall = newButton(bar, "TotemsOfAzerothTotemicCall")
	tcall:SetAttribute("type", "spell")
	tcall:SetScript("OnEnter", spellTooltip)
	tcall:SetScript("OnLeave", GameTooltip_Hide)
	bar.tcall = tcall
	-- Ghost Wolf
	local wolf = newButton(bar, "TotemsOfAzerothGhostWolf")
	wolf:SetAttribute("type", "spell")
	wolf.key = "wolf"
	wolf:SetScript("OnEnter", spellTooltip)
	wolf:SetScript("OnLeave", GameTooltip_Hide)
	bar.wolf = wolf

	-- the flyout: the totems you know of one element, above its button
	local fly = CreateFrame("Frame", "TotemsOfAzerothFlyout", bar, "BackdropTemplate")
	fly:SetFrameStrata("DIALOG")
	fly:Hide()
	fly.buttons = {}
	fly:SetScript("OnLeave", function() T:CloseFlyoutSoon() end)
	bar.fly = fly

	S:RegisterMover(bar, "totems", L["Totem bar"], function(fr)
		fr:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 230)
	end)
	self.bar = bar
end

function T:FlyoutButton(i)
	local fly = self.bar.fly
	local b = fly.buttons[i]
	if b then return b end
	b = newButton(fly, "TotemsOfAzerothPick" .. i)
	b.inFlyout = true
	b:SetAttribute("type", "spell")
	-- right-click only marks it, it does not cast
	b:SetAttribute("type2", "macro")
	b:SetAttribute("macrotext2", "/stopmacro")
	b:SetScript("OnEnter", function(self)
		spellTooltip(self)
		T.keepFlyout = true
	end)
	b:SetScript("OnLeave", function()
		GameTooltip_Hide()
		T.keepFlyout = nil
		T:CloseFlyoutSoon()
	end)
	b:SetScript("PostClick", function(self, button)
		local fly = T.bar.fly
		local e = fly.owner and fly.owner.element
		if not e then return end
		local c = cfg()
		local key = T.setKey or "solo"
		local n = self:GetAttribute("spell")
		if key == "call" and button ~= "RightButton" then
			-- the click put it in Call of the Elements (Blizzard's slot): read it back
			C_Timer.After(0.3, function()
				CK:OutOfCombat("totems-layout", function() T:ReadCall() T:Layout() T:Update() CK:Fire("SETTINGS", "totems-call") end)
			end)
			return
		end
		if self.none then
			c.sets[key] = c.sets[key] or {}
			c.sets[key][e.key] = false
		elseif button == "RightButton" then
			c.alt[e.key] = n
		else
			c.sets[key] = c.sets[key] or {}
			c.sets[key][e.key] = n
		end
		CK:OutOfCombat("totems-layout", function() T:Layout() T:Update() end)
	end)
	fly.buttons[i] = b
	return b
end

-- flyouts are secure buttons: they can only open and close out of combat
function T:OpenFlyout(owner)
	if InCombatLockdown() or not cfg().enabled then return end
	local e = owner.element
	local fly = self.bar.fly
	local known = self:Known(e)
	if #known < 1 then return end
	local key = self.setKey or "solo"
	local pick, alt = self:Pick(e, key), cfg().alt[e.key]
	local setName = self:SetName(key)
	local base = key == "call" and callBase()
	local pickOnly = cfg().pickOnly ~= false
	-- what a left click does: put it in Call of the Elements, only choose it, or cast and choose it
	local function leftClick(b, n)
		if base then
			b:SetAttribute("type", "multispell")
			b:SetAttribute("action", base + e.slot)
			b:SetAttribute("spell", n and CK:SpellID(n) or 0) -- multispell: the slot gets this spell id, 0 = empty
		elseif pickOnly or not n then
			b:SetAttribute("type", "macro")
			b:SetAttribute("macrotext", "/stopmacro")
			b:SetAttribute("spell", n)
		else
			b:SetAttribute("type", "spell")
			b:SetAttribute("spell", n)
		end
	end
	local hint = base and L["Click: put it in Call of the Elements (nothing is placed)."]
		or pickOnly and L["Click: use it in the set %s (nothing is placed)."]:format(setName)
		or L["Click: cast it and use it in the set %s."]:format(setName)
	for i, n in ipairs(known) do
		local b = self:FlyoutButton(i)
		b.none = nil
		leftClick(b, n)
		b.icon:SetTexture(CK:SpellTexture(n))
		b.hint = hint .. " " .. L["Right-click: make it this element's right-click totem."]
			.. (n == alt and ("\n" .. L["Right-click totem now."]) or "")
		b:ClearAllPoints()
		b:SetPoint("BOTTOM", fly, "BOTTOM", 0, (i - 1) * (SIZE + GAP))
		b:SetBackdropBorderColor(unpack(n == pick and S.colors.hint or n == alt and { 0.4, 0.8, 1 } or { 0, 0, 0, 1 }))
		b:Show()
	end
	-- last: leave this element out of the set
	local none = self:FlyoutButton(#known + 1)
	none.none = true
	leftClick(none, nil)
	none.icon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
	none.hint = base and L["Empty this element's slot in Call of the Elements."]
		or L["Leave this element out of the set %s: the rotation helper will not suggest it there."]:format(setName)
	none:ClearAllPoints()
	none:SetPoint("BOTTOM", fly, "BOTTOM", 0, #known * (SIZE + GAP))
	none:SetBackdropBorderColor(unpack(pick == nil and S.colors.hint or { 0, 0, 0, 1 }))
	none:Show()
	for i = #known + 2, #fly.buttons do fly.buttons[i]:Hide() end
	fly:SetSize(SIZE, (#known + 1) * (SIZE + GAP) - GAP)
	fly:ClearAllPoints()
	fly:SetPoint("BOTTOM", owner, "TOP", 0, GAP)
	fly.owner = owner
	fly:Show()
	self.flyCloseAt = nil
end

function T:CloseFlyoutSoon()
	self.flyCloseAt = GetTime() + 0.4
end

function T:CheckFlyout(now)
	local fly = self.bar and self.bar.fly
	if not (fly and fly:IsShown() and self.flyCloseAt) or now < self.flyCloseAt then return end
	if self.keepFlyout or (fly.owner and fly.owner:IsMouseOver()) or fly:IsMouseOver() then
		self.flyCloseAt = nil
		return
	end
	if not InCombatLockdown() then fly:Hide() end
	self.flyCloseAt = nil
end

-- which buttons and spells: out of combat only (secure attributes)
function T:Layout()
	local bar = self.bar
	if not bar or InCombatLockdown() then return end
	local c = cfg()
	if self:HasCall() then self:ReadCall() end
	self.setKey = self:SetKey()
	local n = 1 -- the set button comes first
	for _, b in ipairs(bar.elements) do
		local pick = self:Chosen(b.element)
		b:SetShown(pick ~= nil)
		if pick then
			b.off = self:Pick(b.element, self.setKey) == nil
			b:SetAttribute("spell", pick)
			b.icon:SetTexture(CK:SpellTexture(pick))
			-- right-click: this element's second totem
			local alt = c.alt[b.element.key]
			if alt and alt ~= pick and CK:Known(alt) then
				b:SetAttribute("type2", "spell")
				b:SetAttribute("spell2", alt)
				b.hint = L["Hover out of combat to pick another totem."] .. "\n" .. L["Right-click: %s"]:format(alt)
			else
				b:SetAttribute("type2", nil)
				b:SetAttribute("spell2", nil)
				b.hint = L["Hover out of combat to pick another totem."]
			end
			b:ClearAllPoints()
			b:SetPoint("LEFT", n * (SIZE + GAP), 0)
			n = n + 1
		end
	end
	local call = c.dropAll and c.callElements ~= false and self:HasCall()
	local macro = c.dropAll and not call and self:DropAllMacro()
	bar.all.call = call or nil
	bar.all:SetShown((call or (macro and n > 1)) and true or false)
	if bar.all:IsShown() then
		if call then
			bar.all:SetAttribute("type", "spell")
			bar.all:SetAttribute("spell", CALL)
			bar.all.icon:SetTexture(CK:SpellTexture(CALL))
		else
			bar.all:SetAttribute("type", "macro")
			bar.all:SetAttribute("spell", nil)
			bar.all:SetAttribute("macrotext", macro)
			bar.all:SetAttribute("shift-type1", nil)
			bar.all.diff = nil
			bar.all.icon:SetTexture(136232) -- Spell_Nature_StoneClawTotem
		end
		bar.all:ClearAllPoints()
		bar.all:SetPoint("LEFT", n * (SIZE + GAP) + 6, 0)
		n = n + 1
	end
	local recall = c.recall and CK:Known(RECALL)
	bar.recall:SetShown(recall and true or false)
	if recall then
		bar.recall:SetAttribute("spell", RECALL)
		bar.recall.icon:SetTexture(CK:SpellTexture(RECALL))
		bar.recall:ClearAllPoints()
		bar.recall:SetPoint("LEFT", n * (SIZE + GAP) + 6, 0)
		n = n + 1
	end
	-- Totemic Call: a spell of its own in this client, next to Totemic Recall
	local tcall = c.totemicCall ~= false and CK:Known(TOTEMIC_CALL)
	bar.tcall:SetShown(tcall and true or false)
	if tcall then
		bar.tcall:SetAttribute("spell", TOTEMIC_CALL)
		bar.tcall.icon:SetTexture(CK:SpellTexture(TOTEMIC_CALL))
		bar.tcall:ClearAllPoints()
		bar.tcall:SetPoint("LEFT", n * (SIZE + GAP) + 6, 0)
		n = n + 1
	end
	local wolf = c.ghostWolf ~= false and CK:Known(GHOST)
	bar.wolf:SetShown(wolf and true or false)
	if wolf then
		bar.wolf:SetAttribute("spell", GHOST)
		bar.wolf.icon:SetTexture(CK:SpellTexture(GHOST))
		bar.wolf:ClearAllPoints()
		bar.wolf:SetPoint("LEFT", n * (SIZE + GAP) + 12, 0)
		n = n + 1
	end
	if call then self:SyncCall() end
	bar:SetWidth(math.max(SIZE, n * (SIZE + GAP) + 12))
	bar.count = n
end

function T:Update(now)
	local bar = self.bar
	if not (bar and bar:IsShown()) then return end
	now = now or GetTime()
	local c = cfg()
	local glowFor = c.glow and self:Suggested()
	-- the set the rotation helper uses right now (in combat too)
	local R = CK:RotationModule()
	local key = self:SetKey(R and R.ctx)
	local auto = (c.mode or "auto") == "auto"
	bar.mode.text:SetText(auto and ("A:" .. self:Short(key)) or self:Short(key))
	for _, b in ipairs(bar.elements) do
		if b:IsShown() then
			local slot = b.element.slot
			local name, left, dur = self:Remaining(slot, now)
			if name then
				b.icon:Show()
				b.time:SetText(clock(left))
				pcall(CooldownFrame_Set, b.cd, now - (dur - left), dur, 1)
				-- the totem that stands, when it is not your pick
				local tex = CK:SpellTexture(name)
				if tex then b.icon:SetTexture(tex) end
			else
				-- nothing stands: a dark tile with only the element's colour strip
				b.icon:Hide()
				b.time:SetText("")
				b.cd:Hide()
			end
			-- an element left out of the set: a fainter strip
			b.strip:SetAlpha(b.off and 0.35 or 1)
			local far = name and c.range and (self:Distance(slot) or 0) > RANGE
			if far then
				b:SetBackdropBorderColor(unpack(S.colors.warn))
				b.time:SetTextColor(unpack(S.colors.warn))
			else
				b:SetBackdropBorderColor(0, 0, 0, 1)
				b.time:SetTextColor(unpack(S.colors.text))
			end
			local glow = glowFor == b.element
			if LBG then
				if glow and not b.glowing then LBG.ShowOverlayGlow(b) b.glowing = true
				elseif not glow and b.glowing then LBG.HideOverlayGlow(b) b.glowing = nil end
			end
		end
	end
	-- Call of the Elements: yellow border while it does not hold your set
	local all = bar.all
	if all.call and all:IsShown() then
		if not InCombatLockdown() then self:SyncCall() end
		if all.diff then all:SetBackdropBorderColor(unpack(S.colors.hint)) else all:SetBackdropBorderColor(0, 0, 0, 1) end
	end
	if LBG and all:IsShown() then
		local glow = glowFor == "all"
		if glow and not all.glowing then LBG.ShowOverlayGlow(all) all.glowing = true
		elseif not glow and all.glowing then LBG.HideOverlayGlow(all) all.glowing = nil end
	end
	-- Ghost Wolf: yellow border while you are a wolf
	if bar.wolf:IsShown() then
		if self:InWolf() then bar.wolf:SetBackdropBorderColor(unpack(S.colors.hint)) else bar.wolf:SetBackdropBorderColor(0, 0, 0, 1) end
	end
	self:CheckFlyout(now)
end

---------------------------------------------------------------------------
-- Showing and hiding
---------------------------------------------------------------------------
function T:Apply()
	if InCombatLockdown() or not self.bar then return end
	local c = cfg()
	self:Layout()
	local on = c.enabled and CK.playerClass == "SHAMAN" and (self.bar.count or 0) > 0
	self.bar:SetShown(on)
	if not on then self.bar.fly:Hide() end
	-- Blizzard's totem bar and the totem timers under the player frame: this bar shows both
	if on and c.hideBlizzard and not self.blizzardHidden then
		local hider = CreateFrame("Frame")
		hider:Hide()
		for _, name in ipairs({ "MultiCastActionBarFrame", "TotemFrame" }) do
			local f = _G[name]
			if f then
				f:UnregisterAllEvents()
				CK.HideBlizzardFrame(f, hider)
			end
		end
		self.blizzardHidden = true
	end
	local m = S.movers.totems
	if m then
		m.hidden = not on
		S:ApplyPoint(m.frame, "totems")
	end
	S:UpdateMovers()
	self:Update()
end

function T:OnEnable()
	if CK.playerClass ~= "SHAMAN" then return end
	local c = cfg()
	for _, k in ipairs({ "chosen", "sets", "alt", "custom", "hidden" }) do
		if type(c[k]) ~= "table" then c[k] = {} end
	end
	c.mode = c.mode or "auto"
	CK:OutOfCombat("totems-build", function()
		self:Build()
		self:Apply()
	end)
	CK:Listen("SETTINGS", function(group)
		if group == "totems" then CK:OutOfCombat("totems-apply", function() self:Apply() end) end
	end)
	CK:On("SPELLS_CHANGED", function() CK:OutOfCombat("totems-apply", function() self:Apply() end) end)
	CK:On("PLAYER_TOTEM_UPDATE", function() self:Update() end)
	CK:On("ACTIONBAR_SLOT_CHANGED", function()
		if self.bar and not InCombatLockdown() and self:HasCall() then
			self:ReadCall()
			if self.setKey == "call" then self:Layout() self:Update() end
			CK:Fire("SETTINGS", "totems-call")
		end
	end)
	CK:On("UPDATE_SHAPESHIFT_FORM", function() self:Update() end)
	-- a new target or group out of combat: the buttons follow the set
	local function follow()
		if self.bar and not InCombatLockdown() and self:SetKey() ~= self.setKey then
			self:Layout()
			self:Update()
		end
	end
	for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }) do CK:On(ev, follow) end
	CK:On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
		if unit ~= "player" then return end
		local id = Safe(spellID, nil)
		local name = id and CK.GetSpellName and CK.GetSpellName(id)
		if not name then return end
		if name == RECALL then self:Recalled()
		elseif name == CALL then
			for _, n in pairs(self.callSlots) do if n then self:Placed(n) end end
		else self:Placed(name) end
		self:Update()
	end)
	C_Timer.NewTicker(0.2, function() pcall(self.Update, self) end)
end
