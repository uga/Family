-- Family - an alt manager for World of Warcraft Classic
-- Copyright (C) 2026 Alberto Pittaluga
--
-- This program is free software: you can redistribute it and/or modify it under the
-- terms of the GNU General Public License as published by the Free Software
-- Foundation, either version 3 of the License, or (at your option) any later version.
-- See the LICENSE file at the root of this repository.

-- Addressing a letter to one of the family (backlog 116).
--
-- Alberto's request, 2026-12-03: *whenever we send a mail to a char in family, the char name is
-- automatically completed with its realm name (and if you have more characters with the same name
-- on n different realms, the systems shows you them all and asks you to choose)*, and the
-- three-second dialog the send window puts up before a letter to anybody but your own character on
-- your own realm is not shown for one of the family.
--
-- **What was read on Classic Era 2026-12-03, and what this stands on.** A bare name is sent to the
-- character of that name on the sender's realm. `Name-Realm`, the realm as the client spells it
-- with its space, delivers. The dialog appears for a full `Name-Realm` too, and it does not appear
-- when `SendMail` is called directly - so it belongs to the window's Send button, not to the
-- server. And the window sets the gold typed into it only when Send is pressed: with one gold
-- typed, `GetSendMailMoney` answered nought. So a send of Family's own sets the gold, by the
-- choice the player made between sending it and asking it on delivery, before it calls `SendMail`.
-- **Which does not keep the dialog away** (read on Era 2026-12-07, backlog 116): from a fresh
-- session the window's Send shows it even when this file's `OnClick` sends the letter itself. Where
-- it comes from is not yet read.
--
-- **Only for the family.** A recipient Family does not hold as one of its own or as a member a
-- linked family shares goes to the window's own Send, dialog and all: that dialog is there for
-- letters to strangers and it is not Family's to take away from them.

local _, UI = ...

local Family = _G.Family

local MailAddress = {}
UI.MailAddress = MailAddress

-- Capitals folded in every alphabet the shipped languages use, not only ASCII (L-036): a name
-- the game spells *Élodie* or *Ярослав* is typed in lower case as readily as *Pippo* is.
local function lower(text) return type(text) == "string" and Family.Fold(text) or "" end

local function trim(text)
	if type(text) ~= "string" then return "" end
	return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function myRealm() return (Family:TryCall(GetRealmName)) end

-- What a character is addressed as from here: the bare name on this realm, and the name and the
-- realm as the client spells it everywhere else.
local function addressOf(name, realm)
	if not realm or realm == "" or lower(realm) == lower(myRealm()) then return name end
	return name .. "-" .. realm
end

-- Every family character a letter could go to, ours and those a linked family shares: by name,
-- with the realm they are on. A character of the other faction is left out, because the post does
-- not cross between them; one whose faction is not known is kept.
--
-- **And one on a realm the post does not reach.** Read on Classic Era 2026-12-05: from Milionario
-- on Pyrewood Village, Family completed *Eccebombo-Soulseeker* and the client refused the letter,
-- mail cannot go to that realm. Soulseeker is not in Pyrewood Village's connected group
-- (DATASOURCES §2, `GetAutoCompleteRealms`), while Nethergarde Keep is, and letters to Hooga there
-- went. So the realm is asked of `Guild:SameRealmGroup`, the test whispers already use, which
-- narrows a missing or empty answer to this realm alone. A character whose realm is not known is
-- kept, as one whose faction is not known is.
local function reachable(realm)
	if type(realm) ~= "string" or realm == "" then return true end
	local here = myRealm()
	if type(here) ~= "string" or not (Family.Guild and Family.Guild.SameRealmGroup) then return true end
	return Family.Guild:SameRealmGroup(realm, here)
end

function MailAddress:Characters()
	local mine = Family:TryCall(UnitFactionGroup, "player")
	local found, seen = {}, {}

	for _, member in ipairs(UI:EveryMember()) do
		local meta = member.meta or {}
		local name, realm = meta.name, meta.realm
		local faction = meta.faction
		local sameSide = type(mine) ~= "string" or type(faction) ~= "string" or faction == mine

		if type(name) == "string" and name ~= "" and sameSide and reachable(realm) then
			local address = addressOf(name, realm)
			if not seen[lower(address)] then
				seen[lower(address)] = true
				found[#found + 1] = { name = name, realm = realm, address = address }
			end
		end
	end

	table.sort(found, function(a, b) return lower(a.address) < lower(b.address) end)
	return found
end

-- The family characters a typed recipient can mean. A bare name is every one of that name; a name
-- with a realm is that one character or nobody.
function MailAddress:Candidates(typed)
	typed = trim(typed)
	if typed == "" then return {} end

	local name, realm = typed:match("^([^%-]+)%-(.+)$")
	local matches = {}

	for _, character in ipairs(self:Characters()) do
		if name then
			if lower(character.name) == lower(name)
				and lower(addressOf(character.name, character.realm)) == lower(addressOf(name, realm)) then
				matches[#matches + 1] = character
			end
		elseif lower(character.name) == lower(typed) then
			matches[#matches + 1] = character
		end
	end

	return matches
end

--------------------------------------------------------------------------------------------
-- The choice, when one name is several characters
--------------------------------------------------------------------------------------------

local menu

local function box() return _G.SendMailNameEditBox end

function MailAddress:HideChoice()
	if menu then menu:Hide() end
end

-- One row a character, under the recipient box: the name and the realm, the way it will be sent.
-- No sentence of Family's own, so nothing here is waiting on a translator.
--
-- Drawn like Family's other short lists (`ChoicePicker.lua`): a tooltip's border round an opaque
-- fill, and a row lit under the pointer. Seen on Era 2026-12-05 without them, the rows were text
-- on nothing, written over the subject box beneath.
local ROW, PADDING = 16, 8

function MailAddress:OfferChoice(candidates)
	local recipient = box()
	if not recipient then return false end

	if not menu then
		menu = CreateFrame("Frame", "FamilyMailAddressChoice", recipient,
			"TooltipBorderedFrameTemplate")
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu:EnableMouse(true)
		UI:PaintOpaque(menu)
		menu.rows = {}
	end

	local widest = 0
	for index, character in ipairs(candidates) do
		local row = menu.rows[index]
		if not row then
			row = CreateFrame("Button", nil, menu)
			row:SetHeight(ROW)
			row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
			row.label:SetJustifyH("LEFT")
			row.highlight = row:CreateTexture(nil, "BACKGROUND")
			row.highlight:SetAllPoints()
			row.highlight:SetColorTexture(1, 1, 1, 0.10)
			row.highlight:Hide()
			row:SetScript("OnEnter", function(self) self.highlight:Show() end)
			row:SetScript("OnLeave", function(self) self.highlight:Hide() end)
			row:RegisterForClicks("LeftButtonUp")
			row:SetScript("OnClick", function(self)
				local chosen = box()
				if chosen and self.address then chosen:SetText(self.address) end
				MailAddress:HideChoice()
			end)
			menu.rows[index] = row
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -(PADDING + ROW * (index - 1)))
		row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -(PADDING + ROW * (index - 1)))
		row.address = character.address
		row.label:SetText(character.address)
		widest = math.max(widest, tonumber((row.label:GetStringWidth())) or 0)
		row:Show()
	end

	for index = #candidates + 1, #menu.rows do menu.rows[index]:Hide() end

	-- As wide as the box the client sized, or the longest address and its margins if wider.
	local boxWidth = tonumber((recipient:GetWidth())) or 0
	menu:SetSize(math.max(boxWidth, widest + 24), ROW * #candidates + 2 * PADDING)
	menu:ClearAllPoints()
	-- Under the box the client sized, edge to edge (L-073).
	menu:SetPoint("TOPLEFT", recipient, "BOTTOMLEFT", 0, -2)
	menu:Show()
	return true
end

function MailAddress:ChoiceShown()
	return menu ~= nil and menu:IsShown() and true or false
end

--------------------------------------------------------------------------------------------
-- Completing the box
--------------------------------------------------------------------------------------------

-- Run as the player leaves the recipient box. One character of that name: the box becomes its
-- address. Several: they are offered and nothing is chosen for the player. None, or a name that
-- already carries its realm: the box is left as it was typed.
function MailAddress:Complete()
	local recipient = box()
	if not recipient then return nil end

	local typed = trim(recipient:GetText())
	if typed == "" or typed:find("-", 1, true) then return nil end

	local candidates = self:Candidates(typed)
	if #candidates == 1 then
		recipient:SetText(candidates[1].address)
		self:HideChoice()
		return candidates[1].address
	elseif #candidates > 1 then
		self:OfferChoice(candidates)
	end
	return nil
end

--------------------------------------------------------------------------------------------
-- Sending
--------------------------------------------------------------------------------------------

-- What Family would do with the letter in the window: "choose" when its recipient is a name several
-- family characters share, the letter itself when its recipient is one family character and Family
-- can send it the way the window would, and nil for anything else - no subject, a text box it cannot
-- read, a money call missing - which the window's own Send takes.
local function letterIn()
	local recipient = box()
	if not recipient then return nil end

	local candidates = MailAddress:Candidates(recipient:GetText())
	if #candidates > 1 then return "choose", candidates end
	if #candidates ~= 1 then return nil end

	local subjectBox, body = _G.SendMailSubjectEditBox, _G.MailEditBox
	if not subjectBox or not body or type(body.GetInputText) ~= "function" then return nil end

	local subject = trim(subjectBox:GetText())
	if subject == "" then return nil end

	local copper, set = 0, nil
	if _G.SendMailMoney then
		if type(_G.MoneyInputFrame_GetCopper) ~= "function" then return nil end
		copper = tonumber((Family:TryCall(_G.MoneyInputFrame_GetCopper, _G.SendMailMoney))) or 0
	end
	if copper > 0 then
		local onDelivery = _G.SendMailCODButton and _G.SendMailCODButton:GetChecked()
		set = onDelivery and _G.SetSendMailCOD or _G.SetSendMailMoney
		if type(set) ~= "function" then return nil end
	end

	return { address = candidates[1].address, subject = subject, copper = copper, set = set,
		body = body }
end

-- Sends the letter in the window when its recipient is one character of the family, and answers
-- whether it did. Several characters of that name are offered instead, and nothing is sent.
function MailAddress:Send()
	local letter, candidates = letterIn()
	if letter == nil then return false end
	if letter == "choose" then
		-- Which one is the player's to say; sending to either would be choosing for them.
		self:OfferChoice(candidates)
		return true
	end

	if letter.copper > 0 then letter.set(letter.copper) end

	box():SetText(letter.address)
	self:HideChoice()
	_G.SendMail(letter.address, letter.subject, (letter.body:GetInputText()) or "")
	return true
end

--------------------------------------------------------------------------------------------

local installed = false

-- Put on the window's own controls the first time a mailbox opens, because they are the client's
-- and are there by then. The Send button keeps its own handler for every letter that is not one of
-- the family's.
function MailAddress:Install()
	if installed then return true end

	local recipient, send = box(), _G.SendMailMailButton
	if not recipient or not send or type(_G.SendMail) ~= "function" then return false end

	recipient:HookScript("OnEditFocusLost", function() MailAddress:Complete() end)

	local original = send:GetScript("OnClick")
	send:SetScript("OnClick", function(self, ...)
		if MailAddress:Send() then return end
		if original then return original(self, ...) end
	end)

	installed = true
	return true
end

Family:OnDatabaseReady("ui.mailaddress", function()
	Family:RegisterEvent("MAIL_SHOW", "ui.mailaddress", function() MailAddress:Install() end)
	Family:RegisterEvent("MAIL_CLOSED", "ui.mailaddress", function() MailAddress:HideChoice() end)
end)
