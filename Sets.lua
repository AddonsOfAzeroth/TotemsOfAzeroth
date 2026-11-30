-- Totems of Azeroth by DinX: all your totem sets in one window. A grid: one row
-- per situation (solo, elite, boss, group, AoE), one column per element. Click
-- a square to pick its totem (or leave the element out), right-click for the
-- default. Above: which set the bar uses (auto or one you fix); below: the
-- totem each element's right-click puts down, and what Call of the Elements holds.
-- Plain frames: nothing here casts. The bar follows (after combat if needed).
local _, ns = ...
local ToA = ns.ToA
local L = ToA.L
local S = ToA.Style

local W = ToA:NewModule("Sets")

local CELL, GAP, PAD, LABEL_W = 38, 6, 12, 96
local PASS = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

local function T() return ToA.Totems end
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

local function cell(parent)
	local b = button(parent, CELL, CELL)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.tag = S:Font(b, 9)
	b.tag:SetPoint("BOTTOMRIGHT", -2, 2)
	b.text:SetText("")
	return b
end

function W:Build()
	local Tm = T()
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

	local width = PAD * 2 + LABEL_W + 4 * (CELL + GAP)
	f:SetWidth(math.max(width, 320))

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

	local y = -32
	-- which set the bar uses
	local useLabel = S:Font(f, 11)
	useLabel:SetPoint("TOPLEFT", PAD, y)
	useLabel:SetTextColor(unpack(S.colors.muted))
	useLabel:SetText(L["The bar uses"])
	y = y - 18
	f.modes = {}
	local x = PAD
	for _, m in ipairs(Tm.MODES) do
		local b = button(f, m == "auto" and 54 or 46, 22, L[Tm.LABEL[m]])
		b:SetPoint("TOPLEFT", x, y)
		b.mode = m
		b:SetScript("OnClick", function() W:SetMode(m) end)
		b:SetScript("OnEnter", function(self)
			self:SetBackdropBorderColor(unpack(S.colors.accent))
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if m == "auto" then
				GameTooltip:AddLine(L["Auto"], 1, 1, 1)
				GameTooltip:AddLine(L["Auto picks the set from your target and group: boss, many enemies (AoE), group, elite, else solo."], 0.8, 0.8, 0.8, true)
			else
				GameTooltip:AddLine(L["Always the set %s."]:format(L[Tm.LABEL[m]]), 1, 1, 1)
			end
			GameTooltip:Show()
		end)
		f.modes[#f.modes + 1] = b
		x = x + b:GetWidth() + 3
	end
	y = y - 34

	-- element headers
	for i, e in ipairs(Tm.ELEMENTS) do
		local h = S:Font(f, 11)
		h:SetPoint("TOP", f, "TOPLEFT", PAD + LABEL_W + (i - 1) * (CELL + GAP) + CELL / 2, y)
		h:SetText(L[Tm.LABEL[e.key]])
		h:SetTextColor(e.color[1], e.color[2], e.color[3])
	end
	y = y - 16

	-- one row per set, then the right-click row
	f.rows = {}
	local rows = {}
	for _, set in ipairs(Tm.SETS) do rows[#rows + 1] = set end
	rows[#rows + 1] = "alt"
	for _, set in ipairs(rows) do
		if set == "alt" then y = y - 8 end
		local row = { set = set, cells = {} }
		row.label = S:Font(f, 12)
		row.label:SetPoint("TOPLEFT", PAD, y - CELL / 2 + 7)
		row.label:SetWidth(LABEL_W - 6)
		row.label:SetJustifyH("LEFT")
		for i, e in ipairs(Tm.ELEMENTS) do
			local b = cell(f)
			b:SetPoint("TOPLEFT", PAD + LABEL_W + (i - 1) * (CELL + GAP), y)
			b.set, b.element = set, e
			b:SetScript("OnClick", function(self, mouse)
				if mouse == "RightButton" then
					W:HidePicker()
					W:Choose(self.set, self.element, nil)
				else
					W:OpenPicker(self)
				end
			end)
			b:SetScript("OnEnter", function(self) W:CellTooltip(self) end)
			row.cells[i] = b
		end
		f.rows[#f.rows + 1] = row
		y = y - CELL - GAP
	end

	-- Call of the Elements and a short note
	y = y - 4
	f.call = S:Font(f, 11)
	f.call:SetPoint("TOPLEFT", PAD, y)
	f.call:SetWidth(width - PAD * 2)
	f.call:SetJustifyH("LEFT")
	f.note = S:Font(f, 10)
	f.note:SetWidth(width - PAD * 2)
	f.note:SetJustifyH("LEFT")
	f.note:SetTextColor(unpack(S.colors.muted))
	f.note:SetText(L["Click a square: pick its totem or leave the element out. Right-click: back to the default. In combat the bar follows after the fight."])
	f.bottomY = y

	-- the picker: the totems you know of one element
	local p = CreateFrame("Frame", nil, f, "BackdropTemplate")
	S:Backdrop(p, 1)
	p:SetFrameStrata("FULLSCREEN_DIALOG")
	p:EnableMouse(true)
	p:Hide()
	p.buttons = {}
	f.picker = p

	self.frame = f
	local pt = ToA.char.points.sets
	if pt then f:SetPoint(pt[1], UIParent, pt[3], pt[4], pt[5]) else f:SetPoint("CENTER", 0, 60) end
	f:SetScript("OnHide", function() W:HidePicker() end)
end

---------------------------------------------------------------------------
-- Tooltips and the picker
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
		GameTooltip:AddLine(L[Tm.LABEL[b.set]] .. " - " .. L[Tm.LABEL[e.key]], 1, 1, 1)
		GameTooltip:AddLine(name or L["left out"], 0.8, 0.8, 0.8)
		if self:Stored(b.set, e) == nil then GameTooltip:AddLine(L["The default for this set."], 0.6, 0.65, 0.71) end
	end
	GameTooltip:AddLine(L["Click: choose. Right-click: back to the default."], 0.4, 0.8, 1, true)
	GameTooltip:Show()
end

function W:HidePicker()
	local p = self.frame and self.frame.picker
	if p then p:Hide() p.owner = nil end
end

function W:OpenPicker(owner)
	local Tm = T()
	local p = self.frame.picker
	if p:IsShown() and p.owner == owner then return self:HidePicker() end
	local e = owner.element
	local choices = {}
	for _, n in ipairs(Tm:Known(e)) do choices[#choices + 1] = n end
	choices[#choices + 1] = false -- leave out / nothing
	local current = owner.set == "alt" and (cfg().alt[e.key] or false) or (Tm:Pick(e, owner.set) or false)
	local per = 4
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
	local cols = math.min(per, #choices)
	local rows = math.ceil(#choices / per)
	p:SetSize(8 + cols * (CELL + 3) - 3, 8 + rows * (CELL + 3) - 3)
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
	p.owner = owner
	p:Show()
end

---------------------------------------------------------------------------
-- Showing what is set
---------------------------------------------------------------------------
function W:Render()
	local f = self.frame
	if not (f and f:IsShown()) then return end
	local Tm = T()
	local c = cfg()
	local mode = c.mode or "auto"
	local R = ToA:RotationModule()
	local now = Tm:SetKey(R and R.ctx)
	for _, b in ipairs(f.modes) do
		b.border = b.mode == mode and S.colors.accent or { 0, 0, 0, 1 }
		b:SetBackdropBorderColor(unpack(b.border))
		b.text:SetTextColor(unpack(b.mode == mode and S.colors.accent or S.colors.text))
	end
	for _, row in ipairs(f.rows) do
		if row.set == "alt" then
			row.label:SetText(L["Right-click on the bar"])
			row.label:SetTextColor(unpack(S.colors.muted))
		else
			local active = row.set == now
			row.label:SetText((active and "> " or "") .. L[Tm.LABEL[row.set]])
			row.label:SetTextColor(unpack(active and S.colors.hint or S.colors.text))
		end
		for _, b in ipairs(row.cells) do
			local e = b.element
			local known = #Tm:Known(e) > 0
			local name, isDefault
			if row.set == "alt" then
				name = c.alt[e.key]
				if name and not ToA:Known(name) then name = nil end
			else
				name = Tm:Pick(e, row.set)
				isDefault = self:Stored(row.set, e) == nil
			end
			if name then
				b.icon:SetTexture(ToA:SpellTexture(name))
				b.icon:SetDesaturated(false)
				b.icon:Show()
			elseif row.set ~= "alt" and known then
				b.icon:SetTexture(PASS) -- left out
				b.icon:SetDesaturated(false)
				b.icon:Show()
			else
				b.icon:Hide()
			end
			b.tag:SetText(isDefault and name and L["auto"] or "")
			b.tag:SetTextColor(unpack(S.colors.muted))
			b:SetEnabled(known)
			b:SetAlpha(known and 1 or 0.4)
			b.border = (row.set == now and name) and { e.color[1], e.color[2], e.color[3], 1 } or { 0, 0, 0, 1 }
			b:SetBackdropBorderColor(unpack(b.border))
		end
	end
	-- Call of the Elements: does it hold the set the bar uses?
	local y = f.bottomY
	if Tm.HasCall and Tm:HasCall() and c.callElements ~= false then
		Tm:ReadCall()
		local e, want = Tm:CallDiff()
		if e then
			f.call:SetText(L["Call of the Elements: not your set yet (%s should be %s). Shift-click the drop-all button on the bar, one element per click."]:format(
				L[Tm.LABEL[e.key]], want or L["empty"]))
			f.call:SetTextColor(unpack(S.colors.hint))
		else
			f.call:SetText(L["Call of the Elements holds your set."])
			f.call:SetTextColor(unpack(S.colors.muted))
		end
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
	ToA:Listen("SETTINGS", function(group) if group == "totems" then W:Render() end end)
	ToA:Listen("SPELLS", function() W:Render() end)
	for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }) do
		ToA:On(ev, function() W:Render() end)
	end
end
