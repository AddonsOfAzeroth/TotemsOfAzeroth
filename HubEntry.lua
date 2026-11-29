-- Totems of Azeroth by DinX: its line in the "Addons of Azeroth" minimap list (Hub.lua).
-- Only for shamans: other classes have no totems.
local ADDON, ns = ...

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
	C_Timer.After(0, function()
		local hub = _G.AddonsOfAzerothHub
		if not hub or select(2, UnitClass("player")) ~= "SHAMAN" then return end
		local ToA = ns.ToA
		local L = ToA.L
		hub:Register({
			key = "totems", addon = ADDON,
			click = function() SlashCmdList.TOTEMSOFAZEROTH("") end,
			right = function() SlashCmdList.TOTEMSOFAZEROTH("config") end,
			shift = function() ToA:SetFramesLocked(not ToA.char.bars.locked) end,
			tip = function(tt)
				tt:AddLine(L["Click: your totem sets"], 1, 1, 1)
				tt:AddLine(L["Shift-click: move the bar"], 1, 1, 1)
				tt:AddLine(L["Right-click: settings"], 1, 1, 1)
			end,
			minimap = function() return ToA.db and ToA.db.minimap end,
		})
	end)
end)
