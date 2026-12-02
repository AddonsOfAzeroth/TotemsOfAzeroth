-- Totems of Azeroth by DinX: settings. One page, built with the same calls
-- (Header, Note, Check, Choice, Button) inside the Casters of Azeroth window when that
-- is loaded, else in Blizzard's own settings (AddOns tab).
local _, ns = ...
local ToA = ns.ToA
local L = ToA.L
local S = ToA.Style

local C = ToA:NewModule("Config")

local function setting(key)
	return function() return ToA.char.totems[key] ~= false end,
		function(v) ToA.char.totems[key] = v ToA:Fire("SETTINGS", "totems") end
end

function C.Build(p)
	p:Header("Totems of Azeroth")
	p:Note(L["A totem bar for shamans: one button per element, sets per situation, Call of the Elements, Totemic Recall and Call, Ghost Wolf. Your own clicks only: one click is one cast."])
	p:Button(L["Open your totem sets"], function() ToA.Sets:Toggle() end, 200)
	p:Button(L["Move the bar"], function() ToA:SetFramesLocked(not ToA.char.bars.locked) end, 200)
	p:Check(L["Minimap button"], L["Takes effect after /reload when you turn it off."], function() return not ToA.db.minimap.hide end,
		function(v) ToA.db.minimap.hide = not v if AddonsOfAzerothHub then AddonsOfAzerothHub:SetHidden(not v) end end)
	if S:ScaleFromCasters() then
		p:Note(L["UI scale (all Addons of Azeroth)"] .. ": " .. L["Set in Casters of Azeroth (General)"])
	else
		p:Choice(L["UI scale (all Addons of Azeroth)"], S:ScaleChoices(S:UIScale()), function() return S:UIScale() end,
			function(v) ToA.db.uiScale = v ToA:Fire("SETTINGS", "scale") end)
		p:Note(L["Like ElvUI's UI scale: every window and bar of our add-ons follows it."])
	end
	p:Gap()
	p:Header(L["Totem bar"])
	p:Check(L["Totem bar"], L["One button per element with the totem you picked; hover out of combat to pick another. The time it still stands is on the button."], setting("enabled"))
	p:Note(L["Sets per situation (solo, elite, boss, group, AoE): the button on the left shows which one. Auto follows your target and group; with Casters of Azeroth the rotation helper suggests the totems of that set."])
	p:Check("   " .. L["The list on the bar only picks"], L["A click on a totem in an element's list picks it for the set without placing it. Off: the click also puts it down."], setting("pickOnly"))
	p:Note("   " .. L["Your own sets, the Call of the Elements set and hiding sets: shift-click the set button on the bar (the window Totem sets)."])
	p:Check("   " .. L["Drop all"], L["Each click puts down the next totem of your set: earth, fire, water, air. Starts over after 15 seconds without a click."], setting("dropAll"))
	p:Check("   " .. L["Use Call of the Elements"], L["When you know it, drop all casts Call of the Elements: one click, all totems. Its slots follow your set; while they differ the button has a yellow border and shift-click puts your set in, one element per click."], setting("callElements"))
	p:Check("   " .. L["Totemic Recall button"], nil, setting("recall"))
	p:Check("   " .. L["Totemic Call button"], nil, setting("totemicCall"))
	p:Check("   " .. L["Ghost Wolf button"], L["At the end of the bar, with a yellow border while you are a wolf."], setting("ghostWolf"))
	p:Check("   " .. L["Out of reach warning"], L["The button turns red when you are more than 20 yards from where you put the totem down."], setting("range"))
	p:Check("   " .. L["Glow for the suggested totem"], L["With Casters of Azeroth: the element the rotation helper suggests glows."], setting("glow"))
	p:Check("   " .. L["Hide Blizzard totem bar"], L["Blizzard's totem bar and the totem timers under your player frame. Turning this off needs a reload."], setting("hideBlizzard"))
end

---------------------------------------------------------------------------
-- Standalone: a small page with the same calls, in Blizzard's settings
---------------------------------------------------------------------------
local Page = {}
Page.__index = Page

function Page:Header(text)
	local t = S:Font(self.frame, 14)
	t:SetPoint("TOPLEFT", 16, self.y)
	t:SetText(text)
	t:SetTextColor(unpack(S.colors.accent))
	self.y = self.y - 26
end

function Page:Note(text)
	local t = S:Font(self.frame, 11)
	t:SetPoint("TOPLEFT", 16, self.y)
	t:SetWidth(520)
	t:SetJustifyH("LEFT")
	t:SetTextColor(unpack(S.colors.muted))
	t:SetText(text)
	self.y = self.y - math.max(18, t:GetStringHeight() + 8)
end

function Page:Gap(h) self.y = self.y - (h or 8) end

function Page:Check(label, tip, get, set)
	local b = CreateFrame("CheckButton", nil, self.frame, "UICheckButtonTemplate")
	b:SetPoint("TOPLEFT", 12, self.y)
	b:SetChecked(get() and true or false)
	b:SetScript("OnClick", function(btn) set(btn:GetChecked() and true or false) end)
	local t = S:Font(self.frame, 12)
	t:SetPoint("LEFT", b, "RIGHT", 4, 0)
	t:SetText(label)
	if tip then
		b:SetScript("OnEnter", function(btn)
			GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
			GameTooltip:SetText(tip, 1, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	self.y = self.y - 28
end

-- a button that steps through the options
function Page:Choice(label, opts, get, set)
	local t = S:Font(self.frame, 12)
	t:SetPoint("TOPLEFT", 16, self.y - 4)
	t:SetText(label)
	local b
	local function paint()
		local cur = get()
		for _, o in ipairs(opts) do if o[1] == cur then b.text:SetText(o[2] .. "  >") end end
	end
	b = self:Button("", function()
		local cur, i = get(), 1
		for k, o in ipairs(opts) do if o[1] == cur then i = k end end
		set(opts[i % #opts + 1][1])
		paint()
	end, 160, 180)
	paint()
end

function Page:Button(label, onClick, width, x)
	local b = CreateFrame("Button", nil, self.frame, "BackdropTemplate")
	b:SetSize(width or 160, 22)
	b:SetPoint("TOPLEFT", x or 16, self.y)
	S:Backdrop(b, 1)
	b.text = S:Font(b, 12)
	b.text:SetPoint("CENTER")
	b.text:SetText(label)
	b:SetScript("OnEnter", function() b:SetBackdropBorderColor(unpack(S.colors.accent)) end)
	b:SetScript("OnLeave", function() b:SetBackdropBorderColor(0, 0, 0, 1) end)
	b:SetScript("OnClick", onClick)
	self.y = self.y - 30
	return b
end

local category
local function standalone()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
	local panel = CreateFrame("Frame")
	panel:Hide()
	C.Build(setmetatable({ frame = panel, y = -16 }, Page))
	category = Settings.RegisterCanvasLayoutCategory(panel, "Totems of Azeroth")
	Settings.RegisterAddOnCategory(category)
end

function ToA:ToggleConfig()
	local c = ToA:Casters()
	if c and c.ToggleConfig and type(c.Config) == "table" and c.Config.Show then
		pcall(c.ToggleConfig, c, true)
		if c.Config.pages and c.Config.pages.toa then pcall(c.Config.Show, c.Config, "toa") end
		return
	end
	if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID()) end
end

function C:OnEnable()
	local c = ToA:Casters()
	if c then
		c.configPages = type(c.configPages) == "table" and c.configPages or {}
		for _, d in ipairs(c.configPages) do if d.key == "toa" then return end end
		table.insert(c.configPages, { key = "toa", label = L["Totems"], group = "Totems of Azeroth", build = C.Build })
	else
		standalone()
	end
end
