-- Totems of Azeroth by DinX: all your totem sets in one window. A grid: one row
-- per set (solo, elite, boss, group, AoE, Call of the Elements, your own sets),
-- one column per element. Click a square to pick its totem (or leave the element
-- out), right-click for the default. Above: which set the bar uses (auto or one
-- you fix); below: the totem each element's right-click puts down.
-- The built-in sets have a tick: off = not in the set button's cycle and auto
-- skips it (solo always stays). Your own sets: + New set, rename, delete.
-- The Call of the Elements row is Blizzard's four slots: a pick there is one
-- secure click that changes that slot (out of combat). Nothing here casts.
local _, ns = ...
local ToA = ns.ToA
local L = ToA.L
local S = ToA.Style

local W = ToA:NewModule("Sets")

local CELL, GAP, PAD, LABEL_W, TICK, TOOL = 38, 6, 12, 110, 16, 20
local PASS = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"
local WIDTH = PAD * 2 + LABEL_W + 4 * (CELL + GAP) + 2 * TOOL + 4

local function T() return ToA.Totems end
local function clear(t) for k in pairs(t) do t[k] = nil end end
local function cfg() return ToA.char.totems end

-- what a square holds: the totem name, false (left out) or nil (the default)
function W:Stored(set, e)
	local s = cfg().sets[set]
	if s == nil then return nil end
	return s[e.key]
end

-- pick a totem for a square: name, false = leave out, nil = back to the default
function W:Choose(set, e, value)
	local c = cfg()
	if set == "alt" then
		c.alt[e.key] = value or nil
	else
		c.sets[set] = c.sets[set] or {}
		c.sets[set][e.key] = value
	end
	ToA:Fire("SETTINGS", "totems")
	self:Render()
end

function W:SetMode(mode)
	cfg().mode = mode
	ToA:Fire("SETTINGS", "totems")
	self:Render()
end

-- your own sets (also called by the name popups)
function W:NewSet(name)
	local key = T():AddCustom(name)
	if key then ToA:Fire("SETTINGS", "totems") self:Render() end
	return key
end

function W:Rename(key, name)
	if T():RenameCustom(key, name) then ToA:Fire("SETTINGS", "totems") self:Render() end
end

function W:Delete(key)
	if T():DeleteCustom(key) then ToA:Fire("SETTINGS", "totems") self:Render() end
end

function W:ToggleHidden(key)
	local Tm = T()
	Tm:SetHidden(key, not Tm:Hidden(key))
	ToA:Fire("SETTINGS", "totems")
	self:Render()
end

---------------------------------------------------------------------------
-- Name popups (Blizzard's StaticPopup with a text box)
---------------------------------------------------------------------------
local function popupText(dlg)
	local box = dlg.editBox or dlg.EditBox or (dlg.GetEditBox and dlg:GetEditBox())
	return box and box:GetText() or ""
end

local function definePopups()
	if not StaticPopupDialogs or StaticPopupDialogs.TOTEMSOFAZEROTH_SETNAME then return end
	StaticPopupDialogs.TOTEMSOFAZEROTH_SETNAME = {
		text = "%s", button1 = OKAY or "OK", button2 = CANCEL or "Cancel",
		hasEditBox = true, maxLetters = 24, timeout = 0, whileDead = true, hideOnEscape = true,
		OnShow = function(dlg, data)
			local box = dlg.editBox or dlg.EditBox
			if box then box:SetText(data and data.name or "") box:HighlightText() box:SetFocus() end
		end,
		OnAccept = function(dlg, data)
			if data and data.key then W:Rename(data.key, popupText(dlg)) else W:NewSet(popupText(dlg)) end
		end,
		EditBoxOnEnterPressed = function(box)
			local dlg = box:GetParent()
			local data = dlg.data
			if data and data.key then W:Rename(data.key, box:GetText()) else W:NewSet(box:GetText()) end
			dlg:Hide()
		end,
		EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
	}
	StaticPopupDialogs.TOTEMSOFAZEROTH_DELSET = {
		text = "%s", button1 = YES or "Yes", button2 = NO or "No",
		timeout = 0, whileDead = true, hideOnEscape = true,
		OnAccept = function(_, data) if data then W:Delete(data.key) end end,
	}
end

function W:AskName(key)
	definePopups()
	local s = key and T():CustomOf(key)
	local text = s and L["New name for the set %s:"]:format(s.name) or L["Name of the new totem set:"]
	if StaticPopup_Show then StaticPopup_Show("TOTEMSOFAZEROTH_SETNAME", text, nil, { key = key, name = s and s.name }) end
end

function W:AskDelete(key)
	definePopups()
	local s = T():CustomOf(key)
	if s and StaticPopup_Show then
		StaticPopup_Show("TOTEMSOFAZEROTH_DELSET", L["Delete the set %s?"]:format(s.name), nil, { key = key })
	end
end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
local function button(parent, w, h, label)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(w, h)
	S:Backdrop(b, 1)
	b.text = S:Font(b, 11)
	b.text:SetPoint("CENTER")
	b.text:SetText(label or "")
	b:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(unpack(self.border or { 0, 0, 0, 1 }))
		GameTooltip:Hide()
	end)
	return b
end

local function iconize(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.tag = S:Font(b, 9)
	b.tag:SetPoint("BOTTOMRIGHT", -2, 2)
	return b
end

local function cell(parent)
	local b = button(parent, CELL, CELL)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.text:SetText("")
	return iconize(b)
end

local function tip(self, title, text)
	self:SetBackdropBorderColor(unpack(S.colors.accent))
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:AddLine(title, 1, 1, 1)
	if text then GameTooltip:AddLine(text, 0.8, 0.8, 0.8, true) end
	GameTooltip:Show()
end

function W:Build()
	local f = CreateFrame("Frame", "TotemsOfAzerothSets", UIParent, "BackdropTemplate")
	S:Backdrop(f)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	-- the UI scale; after a change its saved spot follows
	S:Scaled(f, nil, function(fr) ToA.char.points.sets = S:PointOf(fr) end)
	f:Hide()
	tinsert(UISpecialFrames, "TotemsOfAzerothSets") -- Escape closes it
	f:SetWidth(WIDTH)

	-- title bar: drag to move
	local title = CreateFrame("Frame", nil, f)
	title:SetPoint("TOPLEFT")
	title:SetPoint("TOPRIGHT")
	title:SetHeight(26)
	title:EnableMouse(true)
	title:RegisterForDrag("LeftButton")
	title:SetScript("OnDragStart", function() f:StartMoving() end)
	title:SetScript("OnDragStop", function()
		f:StopMovingOrSizing()
		local p, _, rp, x, y = f:GetPoint()
		ToA.char.points.sets = { p, "UIParent", rp, math.floor(x + 0.5), math.floor(y + 0.5) }
	end)
	local t = S:Font(title, 14)
	t:SetPoint("LEFT", PAD, 0)
	t:SetText(L["Totem sets"])
	t:SetTextColor(unpack(S.colors.accent))
	local close = button(title, 20, 20, "x")
	close:SetPoint("RIGHT", -4, 0)
	close:SetScript("OnClick", function() f:Hide() end)

	f.useLabel = S:Font(f, 11)
	f.useLabel:SetTextColor(unpack(S.colors.muted))
	f.useLabel:SetText(L["The bar uses"])
	f.modePool, f.modes = {}, {}
	f.heads = {}
	for i, e in ipairs(T().ELEMENTS) do
		local h = S:Font(f, 11)
		h:SetText(L[T().LABEL[e.key]])
		h:SetTextColor(e.color[1], e.color[2], e.color[3])
		f.heads[i] = h
	end
	f.rowPool, f.rows = {}, {}

	-- + New set
	f.add = button(f, 110, 22, L["+ New set"])
	f.add:SetScript("OnClick", function() W:AskName(nil) end)
	f.add:SetScript("OnEnter", function(self) tip(self, L["+ New set"], L["A set of your own with a name you choose, e.g. Raid or PvP. It joins the set button's cycle; auto never picks it."]) end)

	f.call = S:Font(f, 11)
	f.call:SetWidth(WIDTH - PAD * 2)
	f.call:SetJustifyH("LEFT")
	f.note = S:Font(f, 10)
	f.note:SetWidth(WIDTH - PAD * 2)
	f.note:SetJustifyH("LEFT")
	f.note:SetTextColor(unpack(S.colors.muted))
	f.note:SetText(L["Click a square: pick its totem or leave the element out. Right-click: back to the default. The tick: in the set button's cycle. In combat the bar follows after the fight."])

	-- the picker: the totems you know of one element (plain buttons: nothing casts)
	local p = CreateFrame("Frame", nil, f, "BackdropTemplate")
	S:Backdrop(p, 1)
	p:SetFrameStrata("FULLSCREEN_DIALOG")
	p:EnableMouse(true)
	p:Hide()
	p.buttons = {}
	f.picker = p
	-- the Call of the Elements picker: secure buttons (one click changes one of
	-- Blizzard's slots). Its own frame on UIParent, so the window never holds a
	-- secure frame; hidden when combat starts and whenever the window closes.
	local cp = CreateFrame("Frame", "TotemsOfAzerothCallPicker", UIParent, "BackdropTemplate")
	S:Backdrop(cp, 1)
	cp:SetFrameStrata("FULLSCREEN_DIALOG")
	cp:EnableMouse(true)
	cp:Hide()
	cp.buttons = {}
	f.callPicker = cp

	self.frame = f
	local pt = ToA.char.points.sets
	if pt then f:SetPoint(pt[1], UIParent, pt[3], pt[4], pt[5]) else f:SetPoint("CENTER", 0, 60) end
	f:SetScript("OnHide", function() W:HidePicker() end)
end

-- a row of the grid (made once, reused): label, tick, four squares, rename and delete
function W:Row(i)
	local f = self.frame
	local row = f.rowPool[i]
	if row then return row end
	row = { cells = {} }
	row.label = S:Font(f, 12)
	row.label:SetWidth(LABEL_W - TICK - 8)
	row.label:SetJustifyH("LEFT")
	row.tick = button(f, TICK - 2, TICK - 2)
	row.tick.check = row.tick:CreateTexture(nil, "OVERLAY")
	row.tick.check:SetAllPoints()
	row.tick.check:SetTexture(CHECK)
	row.tick:SetScript("OnClick", function() W:ToggleHidden(row.set) end)
	row.tick:SetScript("OnEnter", function(self)
		tip(self, L["In the set button's cycle"], L["Off: the set button skips it and auto never picks it. Its totems stay as they are."])
	end)
	for k, e in ipairs(T().ELEMENTS) do
		local b = cell(f)
		b.element = e
		b:SetScript("OnClick", function(self, mouse)
			if mouse == "RightButton" then
				if self.set == "call" then return end -- Blizzard's slots have no default
				W:HidePicker()
				W:Choose(self.set, self.element, nil)
			else
				W:OpenPicker(self)
			end
		end)
		b:SetScript("OnEnter", function(self) W:CellTooltip(self) end)
		row.cells[k] = b
	end
	row.rename = button(f, TOOL, TOOL, "R")
	row.rename:SetScript("OnClick", function() W:AskName(row.set) end)
	row.rename:SetScript("OnEnter", function(self) tip(self, L["Rename"]) end)
	row.delete = button(f, TOOL, TOOL, "x")
	row.delete:SetScript("OnClick", function() W:AskDelete(row.set) end)
	row.delete:SetScript("OnEnter", function(self) tip(self, L["Delete this set"]) end)
	f.rowPool[i] = row
	return row
end

function W:ModeButton(i)
	local f = self.frame
	local b = f.modePool[i]
	if b then return b end
	b = button(f, 46, 22, "")
	b:SetScript("OnClick", function(self) W:SetMode(self.mode) end)
	b:SetScript("OnEnter", function(self)
		local Tm = T()
		if self.mode == "auto" then
			tip(self, L["Auto"], L["Auto picks the set from your target and group: boss, many enemies (AoE), group, elite, else solo."])
		elseif self.mode == "call" then
			tip(self, L["Always the set %s."]:format(Tm:SetName("call")), L["This set is what Blizzard's Call of the Elements holds. Picking a totem here changes Call of the Elements; nothing is placed."])
		else
			tip(self, L["Always the set %s."]:format(Tm:SetName(self.mode)))
		end
	end)
	f.modePool[i] = b
	return b
end

---------------------------------------------------------------------------
-- Tooltips and the pickers
---------------------------------------------------------------------------
function W:CellTooltip(b)
	local Tm = T()
	b:SetBackdropBorderColor(unpack(S.colors.accent))
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	local e = b.element
	local name
	if b.set == "alt" then
		name = cfg().alt[e.key]
		GameTooltip:AddLine(L["Right-click on the bar"] .. " - " .. L[Tm.LABEL[e.key]], 1, 1, 1)
		GameTooltip:AddLine(name or L["nothing"], 0.8, 0.8, 0.8)
	else
		name = Tm:Pick(e, b.set)
		GameTooltip:AddLine(Tm:SetName(b.set) .. " - " .. L[Tm.LABEL[e.key]], 1, 1, 1)
		GameTooltip:AddLine(name or (b.set == "call" and L["empty"] or L["left out"]), 0.8, 0.8, 0.8)
		if b.set ~= "call" and self:Stored(b.set, e) == nil and Tm.SET_DEFAULT[b.set] then
			GameTooltip:AddLine(L["The default for this set."], 0.6, 0.65, 0.71)
		end
	end
	if b.set == "call" then
		GameTooltip:AddLine(InCombatLockdown() and L["Not in combat."] or L["Click: choose; it goes straight into Call of the Elements."], 0.4, 0.8, 1, true)
	else
		GameTooltip:AddLine(L["Click: choose. Right-click: back to the default."], 0.4, 0.8, 1, true)
	end
	GameTooltip:Show()
end

function W:HidePicker()
	local f = self.frame
	if not f then return end
	f.picker:Hide()
	f.picker.owner = nil
	if not InCombatLockdown() then f.callPicker:Hide() f.callPicker.owner = nil end
end

local function placeChoices(p, owner, choices)
	local per = 4
	local cols = math.min(per, #choices)
	local rows = math.ceil(#choices / per)
	p:SetSize(8 + cols * (CELL + 3) - 3, 8 + rows * (CELL + 3) - 3)
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
	p.owner = owner
	p:Show()
	return per
end

function W:OpenPicker(owner)
	if owner.set == "call" then return self:OpenCallPicker(owner) end
	local Tm = T()
	local p = self.frame.picker
	if p:IsShown() and p.owner == owner then return self:HidePicker() end
	self:HidePicker()
	local e = owner.element
	local choices = {}
	for _, n in ipairs(Tm:Known(e)) do choices[#choices + 1] = n end
	choices[#choices + 1] = false -- leave out / nothing
	local current = owner.set == "alt" and (cfg().alt[e.key] or false) or (Tm:Pick(e, owner.set) or false)
	local per = placeChoices(p, owner, choices)
	for i, n in ipairs(choices) do
		local b = p.buttons[i]
		if not b then
			b = cell(p)
			b:SetScript("OnClick", function(self)
				W:HidePicker()
				W:Choose(self.set, self.element, self.value)
			end)
			b:SetScript("OnEnter", function(self)
				self:SetBackdropBorderColor(unpack(S.colors.accent))
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				if self.value then
					local id = ToA:SpellID(self.value)
					if id and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(id) else GameTooltip:AddLine(self.value, 1, 1, 1) end
				else
					GameTooltip:AddLine(self.set == "alt" and L["nothing"] or L["Leave this element out"], 1, 1, 1)
				end
				GameTooltip:Show()
			end)
			p.buttons[i] = b
		end
		b.set, b.element, b.value = owner.set, e, n
		b.icon:SetTexture(n and ToA:SpellTexture(n) or PASS)
		b.border = n == current and S.colors.hint or { 0, 0, 0, 1 }
		b:SetBackdropBorderColor(unpack(b.border))
		b:ClearAllPoints()
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		b:SetPoint("TOPLEFT", 4 + col * (CELL + 3), -4 - row * (CELL + 3))
		b:Show()
	end
	for i = #choices + 1, #p.buttons do p.buttons[i]:Hide() end
end

-- Call of the Elements: each choice is a secure button that puts that totem in
-- Blizzard's slot (type "multispell"); out of combat only
function W:OpenCallPicker(owner)
	if InCombatLockdown() then return end
	local Tm = T()
	local cp = self.frame.callPicker
	if cp:IsShown() and cp.owner == owner then return self:HidePicker() end
	self:HidePicker()
	local base = Tm.CallBase and Tm:CallBase()
	if not base then return end
	local e = owner.element
	local choices = {}
	for _, n in ipairs(Tm:Known(e)) do choices[#choices + 1] = n end
	choices[#choices + 1] = false -- empty the slot
	local current = Tm.callSlots[e.slot] or false
	local per = placeChoices(cp, owner, choices)
	for i, n in ipairs(choices) do
		local b = cp.buttons[i]
		if not b then
			b = iconize(CreateFrame("Button", "TotemsOfAzerothCallPick" .. i, cp, "SecureActionButtonTemplate,BackdropTemplate"))
			b:SetSize(CELL, CELL)
			S:Backdrop(b, 1)
			b:RegisterForClicks("AnyUp", "AnyDown")
			b:SetAttribute("type", "multispell")
			b:SetScript("OnEnter", function(self)
				self:SetBackdropBorderColor(unpack(S.colors.accent))
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				if self.value then
					local id = ToA:SpellID(self.value)
					if id and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(id) else GameTooltip:AddLine(self.value, 1, 1, 1) end
				else
					GameTooltip:AddLine(L["Empty this element's slot in Call of the Elements."], 1, 1, 1)
				end
				GameTooltip:Show()
			end)
			b:SetScript("OnLeave", function(self)
				self:SetBackdropBorderColor(unpack(self.border or { 0, 0, 0, 1 }))
				GameTooltip:Hide()
			end)
			b:SetScript("PostClick", function()
				W:HidePicker()
				-- Blizzard changes the slot: read it back a moment later
				C_Timer.After(0.3, function()
					if InCombatLockdown() then return end
					T():ReadCall()
					ToA:Fire("SETTINGS", "totems")
					W:Render()
				end)
			end)
			cp.buttons[i] = b
		end
		b.element, b.value = e, n
		b:SetAttribute("action", base + e.slot)
		b:SetAttribute("spell", n and ToA:SpellID(n) or 0)
		b.icon:SetTexture(n and ToA:SpellTexture(n) or PASS)
		b.border = n == current and S.colors.hint or { 0, 0, 0, 1 }
		b:SetBackdropBorderColor(unpack(b.border))
		b:ClearAllPoints()
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		b:SetPoint("TOPLEFT", 4 + col * (CELL + 3), -4 - row * (CELL + 3))
		b:Show()
	end
	for i = #choices + 1, #cp.buttons do cp.buttons[i]:Hide() end
end

---------------------------------------------------------------------------
-- Showing what is set
---------------------------------------------------------------------------
-- the rows in order: the built-in sets, Call of the Elements, your own, then right-click
function W:RowKeys()
	local Tm = T()
	local out = {}
	for _, k in ipairs(Tm.SETS) do out[#out + 1] = k end
	if Tm:HasCall() then out[#out + 1] = "call" end
	for _, s in ipairs(Tm:Custom()) do out[#out + 1] = s.key end
	out[#out + 1] = "alt"
	return out
end

function W:Render()
	local f = self.frame
	if not (f and f:IsShown()) then return end
	local Tm = T()
	local c = cfg()
	local mode = c.mode or "auto"
	local R = ToA:RotationModule()
	if Tm:HasCall() and not InCombatLockdown() then Tm:ReadCall() end
	local now = Tm:SetKey(R and R.ctx)
	local y = -32

	-- which set the bar uses: one button per set in the cycle, wrapping
	f.useLabel:ClearAllPoints()
	f.useLabel:SetPoint("TOPLEFT", PAD, y)
	y = y - 18
	clear(f.modes)
	local x = PAD
	for i, m in ipairs(Tm:Modes()) do
		local b = self:ModeButton(i)
		local label = m == "auto" and L["Auto"] or Tm:SetName(m)
		local w = math.max(40, #label * 7 + 14)
		if x + w > WIDTH - PAD then x, y = PAD, y - 25 end
		b:SetSize(w, 22)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", x, y)
		b.mode = m
		b.text:SetText(label)
		b.border = m == mode and S.colors.accent or { 0, 0, 0, 1 }
		b:SetBackdropBorderColor(unpack(b.border))
		b.text:SetTextColor(unpack(m == mode and S.colors.accent or S.colors.text))
		b:Show()
		f.modes[i] = b
		x = x + w + 3
	end
	for i = #f.modes + 1, #f.modePool do f.modePool[i]:Hide() end
	y = y - 34

	-- element headers
	for i, h in ipairs(f.heads) do
		h:ClearAllPoints()
		h:SetPoint("TOP", f, "TOPLEFT", PAD + LABEL_W + (i - 1) * (CELL + GAP) + CELL / 2, y)
	end
	y = y - 16

	-- the rows
	clear(f.rows)
	for i, set in ipairs(self:RowKeys()) do
		local row = self:Row(i)
		row.set = set
		if set == "alt" or set == "call" then y = y - 8 end
		local builtin = Tm.SET_DEFAULT[set] ~= nil
		local custom = Tm:CustomOf(set) ~= nil
		local hidden = builtin and Tm:Hidden(set)
		-- tick: built-in sets except solo
		row.tick:ClearAllPoints()
		row.tick:SetPoint("TOPLEFT", PAD, y - CELL / 2 + 8)
		row.tick:SetShown(builtin and set ~= "solo")
		row.tick.check:SetShown(not hidden)
		row.label:ClearAllPoints()
		row.label:SetPoint("TOPLEFT", PAD + TICK + 4, y - CELL / 2 + 7)
		if set == "alt" then
			row.label:SetText(L["Right-click on the bar"])
			row.label:SetTextColor(unpack(S.colors.muted))
		else
			local active = set == now
			row.label:SetText((active and "> " or "") .. Tm:SetName(set))
			row.label:SetTextColor(unpack(active and S.colors.hint or hidden and S.colors.muted or S.colors.text))
		end
		row.label:Show()
		for k, b in ipairs(row.cells) do
			local e = b.element
			b.set = set
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", PAD + LABEL_W + (k - 1) * (CELL + GAP), y)
			local known = #Tm:Known(e) > 0
			local name, isDefault
			if set == "alt" then
				name = c.alt[e.key]
				if name and not ToA:Known(name) then name = nil end
			else
				name = Tm:Pick(e, set)
				isDefault = builtin and self:Stored(set, e) == nil
			end
			if name then
				b.icon:SetTexture(ToA:SpellTexture(name))
				b.icon:SetDesaturated(false)
				b.icon:Show()
			elseif set ~= "alt" and known then
				b.icon:SetTexture(PASS) -- left out (or an empty slot of Call of the Elements)
				b.icon:SetDesaturated(false)
				b.icon:Show()
			else
				b.icon:Hide()
			end
			b.tag:SetText(isDefault and name and L["auto"] or "")
			b.tag:SetTextColor(unpack(S.colors.muted))
			local usable = known and not (set == "call" and InCombatLockdown())
			b:SetEnabled(usable)
			b:SetAlpha(usable and (hidden and 0.6 or 1) or 0.4)
			b.border = (set == now and name) and { e.color[1], e.color[2], e.color[3], 1 } or { 0, 0, 0, 1 }
			b:SetBackdropBorderColor(unpack(b.border))
			b:Show()
		end
		local tx = PAD + LABEL_W + 4 * (CELL + GAP)
		row.rename:ClearAllPoints()
		row.rename:SetPoint("TOPLEFT", tx, y - (CELL - TOOL) / 2)
		row.delete:ClearAllPoints()
		row.delete:SetPoint("TOPLEFT", tx + TOOL + 2, y - (CELL - TOOL) / 2)
		row.rename:SetShown(custom)
		row.delete:SetShown(custom)
		f.rows[i] = row
		y = y - CELL - GAP
	end
	for i = #f.rows + 1, #f.rowPool do
		local row = f.rowPool[i]
		row.label:Hide() row.tick:Hide() row.rename:Hide() row.delete:Hide()
		for _, b in ipairs(row.cells) do b:Hide() end
	end

	-- + New set
	y = y - 4
	f.add:ClearAllPoints()
	f.add:SetPoint("TOPLEFT", PAD, y)
	y = y - 30

	-- Call of the Elements: does it hold the set the bar uses?
	if Tm:HasCall() and c.callElements ~= false and now ~= "call" then
		local e, want = Tm:CallDiff()
		if e then
			f.call:SetText(L["Call of the Elements: not your set yet (%s should be %s). Shift-click the drop-all button on the bar, one element per click."]:format(
				L[Tm.LABEL[e.key]], want or L["empty"]))
			f.call:SetTextColor(unpack(S.colors.hint))
		else
			f.call:SetText(L["Call of the Elements holds your set."])
			f.call:SetTextColor(unpack(S.colors.muted))
		end
		f.call:ClearAllPoints()
		f.call:SetPoint("TOPLEFT", PAD, y)
		f.call:Show()
		y = y - math.max(16, f.call:GetStringHeight() + 6)
	else
		f.call:Hide()
	end
	f.note:ClearAllPoints()
	f.note:SetPoint("TOPLEFT", PAD, y)
	y = y - math.max(16, f.note:GetStringHeight() + 6)
	f:SetHeight(-y + PAD)
end

function W:Toggle()
	if not self.frame then self:Build() end
	if self.frame:IsShown() then self.frame:Hide() return end
	self.frame:Show()
	self:Render()
end

function W:OnEnable()
	ToA:Listen("SETTINGS", function(group) if group == "totems" or group == "totems-call" then W:Render() end end)
	ToA:Listen("SPELLS", function() W:Render() end)
	for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }) do
		ToA:On(ev, function() W:Render() end)
	end
	-- the secure Call of the Elements picker may not stay open into combat
	ToA:On("PLAYER_REGEN_DISABLED", function()
		local f = W.frame
		if f and f.callPicker then f.callPicker:Hide() f.callPicker.owner = nil end
		W:Render()
	end)
end
