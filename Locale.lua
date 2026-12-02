-- Totems of Azeroth by DinX: translations. Code uses English strings as keys: L["Text"].
local _, ns = ...
local ToA = ns.ToA

local NL = {}
ToA.translations = { nlNL = NL }

ToA.L = setmetatable({}, {
	__index = function(_, key)
		local lang = ToA.db and ToA.db.language or "auto"
		if lang == "auto" then -- follow Casters of Azeroth, else the client
			local c = ToA.Casters and ToA:Casters()
			lang = (c and c.db and c.db.language ~= "auto" and c.db.language) or (GetLocale() == "nlNL" and "nlNL") or "enUS"
		end
		local t = ToA.translations[lang]
		return t and t[key] or key
	end,
})

for k, v in pairs({
	["At the end of the bar, with a yellow border while you are a wolf."] = "Aan het einde van de balk, met een gele rand zolang je een wolf bent.",
	["Auto"] = "Auto",
	["Auto picks the set from your target and group: boss, many enemies (AoE), group, elite, else solo."] = "Auto kiest de set op basis van je doelwit en groep: baas, veel vijanden (AoE), groep, elite, anders solo.",
	["Blizzard's totem bar and the totem timers under your player frame. Turning this off needs a reload."] = "Blizzards totembalk en de totemtimers onder je spelerkader. Uitzetten vraagt een reload.",
	["Click: cast it and use it in the set %s. Right-click: make it this element's right-click totem."] = "Klik: zet hem neer en gebruik hem in de set %s. Rechtsklik: maak hem de rechtsklik-totem van dit element.",
	["Click: cast it and use it in the set %s."] = "Klik: zet hem neer en gebruik hem in de set %s.",
	["Click: use it in the set %s (nothing is placed)."] = "Klik: gebruik hem in de set %s (er wordt niets neergezet).",
	["Click: put it in Call of the Elements (nothing is placed)."] = "Klik: steek hem in Call of the Elements (er wordt niets neergezet).",
	["Right-click: make it this element's right-click totem."] = "Rechtsklik: maak hem de rechtsklik-totem van dit element.",
	["Empty this element's slot in Call of the Elements."] = "Maak het vakje van dit element in Call of the Elements leeg.",
	["This set is what Blizzard's Call of the Elements holds. Picking a totem here changes Call of the Elements; nothing is placed."] = "Deze set is wat in Blizzards Call of the Elements zit. Een totem kiezen verandert Call of the Elements; er wordt niets neergezet.",
	["The list on the bar only picks"] = "Het lijstje op de balk kiest alleen",
	["A click on a totem in an element's list picks it for the set without placing it. Off: the click also puts it down."] = "Een klik op een totem in het lijstje van een element kiest hem voor de set zonder hem neer te zetten. Uit: de klik zet hem ook neer.",
	["Your own sets, the Call of the Elements set and hiding sets: shift-click the set button on the bar (the window Totem sets)."] = "Eigen sets, de set Call of the Elements en sets verbergen: shift-klik op de setknop van de balk (het venster Totemsets).",
	["+ New set"] = "+ Nieuwe set",
	["A set of your own with a name you choose, e.g. Raid or PvP. It joins the set button's cycle; auto never picks it."] = "Een eigen set met een naam naar keuze, bv. Raid of PvP. Hij komt in de cyclus van de setknop; auto kiest hem nooit.",
	["Name of the new totem set:"] = "Naam van de nieuwe totemset:",
	["New name for the set %s:"] = "Nieuwe naam voor de set %s:",
	["Delete the set %s?"] = "De set %s verwijderen?",
	["Rename"] = "Hernoemen",
	["Delete this set"] = "Deze set verwijderen",
	["In the set button's cycle"] = "In de cyclus van de setknop",
	["Off: the set button skips it and auto never picks it. Its totems stay as they are."] = "Uit: de setknop slaat hem over en auto kiest hem nooit. Zijn totems blijven zoals ze zijn.",
	["Not in combat."] = "Niet in een gevecht.",
	["Click: choose; it goes straight into Call of the Elements."] = "Klik: kiezen; hij gaat meteen in Call of the Elements.",
	["Click a square: pick its totem or leave the element out. Right-click: back to the default. The tick: in the set button's cycle. In combat the bar follows after the fight."] = "Klik op een vakje: kies de totem of laat het element weg. Rechtsklik: terug naar de standaard. Het vinkje: in de cyclus van de setknop. In een gevecht volgt de balk na het gevecht.",
	["Click: next set. Right-click: previous. Pick a totem in an element's list to change the set shown."] = "Klik: volgende set. Rechtsklik: vorige. Kies een totem in het lijstje van een element om de getoonde set aan te passen.",
	["Drag: make it bigger so more fits. Double-click: default size."] = "Slepen: groter maken zodat er meer in past. Dubbelklik: standaardgrootte.",
	["Drop all"] = "Alles neerzetten",
	["Each click puts down the next totem of your set: earth, fire, water, air. Starts over after 15 seconds without a click."] = "Elke klik zet de volgende totem van je set neer: aarde, vuur, water, lucht. Begint opnieuw na 15 seconden zonder klik.",
	["Ghost Wolf button"] = "Knop voor Ghost Wolf",
	["Glow for the suggested totem"] = "Gloed voor de voorgestelde totem",
	["Hide Blizzard totem bar"] = "Blizzards totembalk verbergen",
	["Holds your set."] = "Bevat je set.",
	["Hover out of combat to pick another totem."] = "Beweeg erover buiten een gevecht om een andere totem te kiezen.",
	["Leave this element out of the set %s: the rotation helper will not suggest it there."] = "Laat dit element weg uit de set %s: de rotatiehulp stelt het daar niet voor.",
	["Minimap button"] = "Minimapknop",
	["Not your set (%s) yet: %s should be %s."] = "Nog niet je set (%s): %s moet %s worden.",
	["One button per element with the totem you picked; hover out of combat to pick another. The time it still stands is on the button."] = "Eén knop per element met de totem die je koos; beweeg erover buiten een gevecht om een andere te kiezen. Hoelang hij nog staat, zie je op de knop.",
	["One click puts down all totems of Call of the Elements."] = "Eén klik zet alle totems van Call of the Elements neer.",
	["Out of reach warning"] = "Waarschuwing buiten bereik",
	["Right-click totem now."] = "Nu je rechtsklik-totem.",
	["Right-click: %s"] = "Rechtsklik: %s",
	["Right-click: settings"] = "Rechtsklik: instellingen",
	["Shift-click: put your set in, one element per click (out of combat)."] = "Shift-klik: je set erin zetten, één element per klik (buiten een gevecht).",
	["Takes effect after /reload when you turn it off."] = "Uitzetten werkt na /reload.",
	["The button turns red when you are more than 20 yards from where you put the totem down."] = "De knop wordt rood als je meer dan 20 yards van de plek bent waar je de totem neerzette.",
	["Totem bar"] = "Totembalk",
	["Totem set"] = "Totemset",
	["Totemic Call button"] = "Knop voor Totemic Call",
	["Totemic Recall button"] = "Knop voor Totemic Recall",
	["Totems"] = "Totems",
	["UI scale (all Addons of Azeroth)"] = "UI-schaal (alle Addons of Azeroth)",
	["Like ElvUI's UI scale: every window and bar of our add-ons follows it."] = "Zoals de UI-schaal van ElvUI: elk venster en elke balk van onze add-ons volgt ze.",
	["Set in Casters of Azeroth (General)"] = "In te stellen in Casters of Azeroth (Algemeen)",
	["Use Call of the Elements"] = "Call of the Elements gebruiken",
	["When you know it, drop all casts Call of the Elements: one click, all totems. Its slots follow your set; while they differ the button has a yellow border and shift-click puts your set in, one element per click."] = "Ken je het, dan zet 'alles neerzetten' Call of the Elements: één klik, alle totems. De vakjes volgen je set; zolang ze verschillen heeft de knop een gele rand en zet shift-klik je set erin, één element per klik.",
	["empty"] = "leeg",
	["left out"] = "niet in deze set",
	-- set and element names
	["Solo"] = "Solo",
	["Elite"] = "Elite",
	["Boss"] = "Baas",
	["Group"] = "Groep",
	["AoE"] = "AoE",
	["Earth"] = "Aarde",
	["Fire"] = "Vuur",
	["Water"] = "Water",
	["Air"] = "Lucht",
	-- new in Totems of Azeroth
	["/toa: your totem sets. /toa config: settings. /toa unlock or lock: move the bar."] = "/toa: je totemsets. /toa config: instellingen. /toa unlock of lock: de balk verplaatsen.",
	["A totem bar for shamans: one button per element, sets per situation, Call of the Elements, Totemic Recall and Call, Ghost Wolf. Your own clicks only: one click is one cast."] = "Een totembalk voor shamans: één knop per element, sets per situatie, Call of the Elements, Totemic Recall en Call, Ghost Wolf. Alleen je eigen klikken: één klik is één cast.",
	["Always the set %s."] = "Altijd de set %s.",
	["Bar locked."] = "Balk vastgezet.",
	["Bar unlocked: drag it where you want it, then /toa lock."] = "Balk los: sleep hem waar je wilt, daarna /toa lock.",
	["Call of the Elements holds your set."] = "Call of the Elements bevat je set.",
	["Call of the Elements: not your set yet (%s should be %s). Shift-click the drop-all button on the bar, one element per click."] = "Call of the Elements: nog niet je set (%s moet %s worden). Shift-klik op de knop 'alles neerzetten' op de balk, één element per klik.",
	["Click a square: pick its totem or leave the element out. Right-click: back to the default. In combat the bar follows after the fight."] = "Klik op een vakje: kies de totem of laat het element weg. Rechtsklik: terug naar de standaard. In een gevecht volgt de balk na het gevecht.",
	["Click: choose. Right-click: back to the default."] = "Klik: kiezen. Rechtsklik: terug naar de standaard.",
	["Click: your totem sets"] = "Klik: je totemsets",
	["Leave this element out"] = "Dit element weglaten",
	["Move the bar"] = "De balk verplaatsen",
	["Open your totem sets"] = "Je totemsets openen",
	["Right-click on the bar"] = "Rechtsklik op de balk",
	["Sets per situation (solo, elite, boss, group, AoE): the button on the left shows which one. Auto follows your target and group; with Casters of Azeroth the rotation helper suggests the totems of that set."] = "Sets per situatie (solo, elite, baas, groep, AoE): de knop links toont welke. Auto volgt je doelwit en groep; met Casters of Azeroth stelt de rotatiehulp de totems van die set voor.",
	["Shift-click: all your sets in one window."] = "Shift-klik: al je sets in één venster.",
	["Shift-click: move the bar"] = "Shift-klik: de balk verplaatsen",
	["The bar uses"] = "De balk gebruikt",
	["The default for this set."] = "De standaard voor deze set.",
	["Totem sets"] = "Totemsets",
	["With Casters of Azeroth: the element the rotation helper suggests glows."] = "Met Casters of Azeroth: het element dat de rotatiehulp voorstelt, licht op.",
	["auto"] = "auto",
	["nothing"] = "niets",
}) do NL[k] = v end
