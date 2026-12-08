-- Family - an alt manager for World of Warcraft Classic
-- Copyright (C) 2026 Alberto Pittaluga
--
-- This program is free software: you can redistribute it and/or modify it under the
-- terms of the GNU General Public License as published by the Free Software
-- Foundation, either version 3 of the License, or (at your option) any later version.
-- See the LICENSE file at the root of this repository.

-- One member's professions, and what each of them can make.
--
-- The distinction the scanner keeps is the one this panel has to show. A rank is always
-- known; a recipe list only exists if that profession's window has been opened, and is as
-- old as the last time it was. A profession with no recipes recorded says "never opened"
-- rather than showing an empty list, because those are different facts (§2.2).

local _, UI = ...

local Family = _G.Family
local L = Family.L

-- Twice the height a list row needs, because the icon is the useful part: a recipe is
-- recognised by its picture long before its name is read.
-- The recipe whose crafters are all showing, if any. On the panel rather than on a row,
-- because rows are pooled and a row would carry it into whatever is drawn next.
UI:OnFold("professions", function()
	UI.__openCrafters = nil
	-- And the expansion lines opened (`groupByLine`), by the same rule: shut again whenever
	-- the page changes.
	UI.__openLines = {}
	UI.__openRaces = {}
end)
UI.__openLines = {}

-- The least the caption beside the sort buttons may be squeezed to before the buttons
-- have to give way instead.
local NOTE_ROOM = 210

-- How tall the sort bar is when its caption fits on one line. It grows past this when the
-- caption wraps, which depends on the language and not on us.
local SORT_ROW = 22

local ROW = 32

-- Archaeology's skill line. It makes nothing, so it has no recipes; what it has is races, each
-- with a project in progress and a history of artifacts solved (backlog 104).
local ARCHAEOLOGY = 794

-- What the "who can make it" column gets in a whole-family search. Two hundred and fifty left
-- a recipe eight characters know running off the right-hand edge mid-name, and the recipe's
-- own name is a short line with room going spare beside it.
local NOTE_WIDTH = 420

-- **What a recipe is made of, on the right of its own row.**
--
-- Asked for 2026-09-12: *sulla destra la lista delle icone dei materiali richiesti + le quantità
-- richieste stampate sopra.* The materials are generated rather than asked of the client, because
-- the client will only answer for a window open on the character who knows the recipe and this
-- panel is usually about somebody else (`Family/RecipeReagents.lua`).
--
-- **Eight, because recipes use eight.** Counted on Burning Crusade: 725 recipes take three
-- materials and 81 take seven or eight, so a strip drawn for three would be short on a third of
-- the list. Right-aligned, so the column of counts lines up down the page whatever a recipe needs.
--
-- **The same size as the picture of the thing they make**, asked for 2026-09-12 on seeing the
-- first draw of it. Derived from `ROW` rather than written as a number beside it, which is the
-- whole point: the recipe's own icon is `ROW - 4`, and two constants that have to stay equal are
-- two constants that will not.
local MATERIAL_ICON = ROW - 4
local MATERIAL_GAP = 4
local MATERIALS_MAX = 8
local MATERIAL_ROOM = MATERIALS_MAX * (MATERIAL_ICON + MATERIAL_GAP)

-- **The strip is hard against the right-hand edge, and the note sits to its left.**
--
-- It was the other way round: the note kept a column on the far right and the strip moved in to
-- clear it whenever there was one. Asked from play 2026-09-12 off a screenshot of *Fine Leather
-- Belt*, whose two materials sat in the middle of the row with *can make 1* beyond them: *can
-- make n should stay on the LEFT of the icons, not on the right.* With the pictures always ending
-- at the same edge, the materials of every row line up down the page, which a strip that moved
-- whenever a row carried a note could never do.
local NOTE_ROOM = 150
local MATERIAL_INSET_BARE = 8
local NOTE_GAP = 8

-- **Where the note ends, asked of the number of pictures actually drawn.** A function rather than
-- an expression in the draw loop so the decision can be asked directly - the check once written
-- by driving a whole panel passed the number in by hand and so tested nothing about choosing it.
--
-- Right-aligned against the leftmost picture rather than against a fixed column, because a
-- recipe of two materials has six empty slots to its left, and a note parked beyond those would
-- sit a hand's width from the thing it is about.
local function noteOffsetFor(shown)
	shown = tonumber(shown) or 0
	if shown <= 0 then return MATERIAL_INSET_BARE end
	return MATERIAL_INSET_BARE + shown * (MATERIAL_ICON + MATERIAL_GAP) + NOTE_GAP
end

UI.__noteOffsetFor = noteOffsetFor

-- The profession buttons along the top. Wider than they were by what a picture takes, so that
-- "Leatherworking 375" lost no room to it - the same trade the tab strip made.
local SKILL_W = 158
local SKILL_STEP = SKILL_W + 2
local SKILL_ICON = 14
local SKILL_INSET = 20

-- The client's own words for how hard a recipe is, and what they are worth showing as. These
-- keys are not translated - they are the same on a German client - so they are safe to key on.
local DIFFICULTY = {
	optimal  = { colour = "|cffff8040", label = L["orange"], order = 1 },
	medium   = { colour = "|cffffff00", label = L["yellow"], order = 2 },
	easy     = { colour = "|cff40bf40", label = L["green"],  order = 3 },
	trivial  = { colour = "|cff808080", label = L["grey"],   order = 4 },
}

--------------------------------------------------------------------------------------------
-- Sorting
--
-- Three orders, because a recipe list is read for three different reasons: what will skill me
-- up, what is worth making, and what I will be able to make next.
--
-- The item level of what a recipe creates comes from the client by id, and is nil until it
-- has loaded that item - so a recipe whose item is not known yet sorts last rather than
-- sorting as zero, which would put every unloaded recipe above the ones worth seeing.
--------------------------------------------------------------------------------------------

local function craftedItemLevel(recipe)
	if not recipe.itemID then return nil end
	local _, _, _, level = Family:ItemInfo(recipe.itemID)
	return level
end

local ORDERS = {
	{
		id = "difficulty",
		label = L["Difficulty"],
		note = L["Hardest first. Within a colour, the ones that took the most skill to learn."],
		-- The colour is a band of four, and a band is a coarse answer: nine grey recipes are
		-- all "trivial" and are emphatically not all equally trivial. Ordered by name inside
		-- the band, Heavy Linen Bandage sat above Runecloth Bandage, which is alphabetical
		-- and reads as a difficulty order that is simply wrong.
		--
		-- So inside a band: the skill each one needed, highest first, where that is known;
		-- then the item level of what it makes, highest first, which is a decent stand-in
		-- and is known far more often; then the name, which orders nothing but at least does
		-- it the same way twice.
		sort = function(a, b)
			local orderA = (DIFFICULTY[a.difficulty] or {}).order or 9
			local orderB = (DIFFICULTY[b.difficulty] or {}).order or 9
			if orderA ~= orderB then return orderA < orderB end

			local skillA, skillB = a.minSkill, b.minSkill
			if skillA and skillB and skillA ~= skillB then return skillA > skillB end
			if skillA and not skillB then return true end
			if skillB and not skillA then return false end

			local levelA, levelB = craftedItemLevel(a), craftedItemLevel(b)
			if levelA and levelB and levelA ~= levelB then return levelA > levelB end
			if levelA and not levelB then return true end
			if levelB and not levelA then return false end

			return (Family.Names:Recipe(a) or "") < (Family.Names:Recipe(b) or "")
		end,
	},
	{
		id = "itemlevel",
		label = L["Item level"],
		note = L["Hardest first, then by the item level of what it makes."],
		sort = function(a, b)
			local orderA = (DIFFICULTY[a.difficulty] or {}).order or 9
			local orderB = (DIFFICULTY[b.difficulty] or {}).order or 9
			if orderA ~= orderB then return orderA < orderB end

			local levelA, levelB = craftedItemLevel(a), craftedItemLevel(b)
			if levelA and levelB and levelA ~= levelB then return levelA > levelB end
			if levelA and not levelB then return true end
			if levelB and not levelA then return false end
			return (Family.Names:Recipe(a) or "") < (Family.Names:Recipe(b) or "")
		end,
	},
	{
		id = "skill",
		label = L["Skill needed"],
		note = L["By the skill each one needs. Not yet known for every recipe - see below."],
		sort = function(a, b)
			local skillA, skillB = a.minSkill, b.minSkill
			if skillA and skillB and skillA ~= skillB then return skillA < skillB end
			if skillA and not skillB then return true end
			if skillB and not skillA then return false end
			return (Family.Names:Recipe(a) or "") < (Family.Names:Recipe(b) or "")
		end,
	},
}

-- **A row's picture: what the recipe makes, where it makes something.** Reported from play on
-- Era, 2026-09-13: Lesser Magic Wand, Runed Copper Rod and the oils drawn with enchanting's own
-- pictures. Their rows come from the Craft frame, which records the spell and an icon of its
-- choosing and no item; the product is asked of the recipe, as the tooltip already does
-- (`Recipes:Product`), and its picture of the client by id. Then what the window recorded, then
-- the spell's own - which is right for an enchant that makes nothing.
--
-- **The question mark a row was recorded with is no picture.** Midnight gives a tinker's row -
-- *Cardboard Assassin*, which makes no item - the question-mark file, 134400, and the game's own
-- window draws the spell's gear instead (`docs/MIDNIGHT.md` §59, §79). Taken as a picture, it
-- stopped the spell's from ever being asked.
local QUESTION_MARK_FILE = 134400

local function recipeIcon(recipe)
	local made = recipe.itemID or Family.Recipes:Product(recipe.spellID)
	local recorded = recipe.icon ~= QUESTION_MARK_FILE and recipe.icon or nil
	local icon = made and Family:ItemIcon(made) or recorded
	if not icon and recipe.spellID then
		icon = select(2, Family.Names:Spell(recipe.spellID))
	end
	return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end
UI.__recipeIcon = recipeIcon

--------------------------------------------------------------------------------------------
-- And the orders for the list that is about everybody
--
-- **None of the three above can be reused, and that was measured rather than assumed.**
-- `Family/Recipes.lua` builds a whole-family row as name, id, profession, icon, spellID,
-- itemID, members and listed. There is no difficulty on it, no skill needed and no item level,
-- and there could not be: those are properties of a recipe *as one character sees it*, and
-- across forty characters a recipe has forty of them. Simply showing the bar again would have
-- offered three orders that sort on nothing.
--
-- So these three are about the family's answer instead. Each is total, for the reason the
-- possessions search is: an order that stops at its first key leaves everything under it to
-- `table.sort`'s own arrangement, which is not one, and the same search draws a different page
-- twice.
--------------------------------------------------------------------------------------------

-- How long typed text in the recipe search waits for the next key before searching.
UI.SEARCH_SETTLE = 0.2

local function byRecipeName(a, b)
	-- The name the reader sees, not the one the record was written under. A family holds
	-- lists read on other people's clients, and sorting on what was recorded puts a page in
	-- an order that is alphabetical in a language nobody at this keyboard is reading.
	--
	-- **Which is `name` on the row**: `Recipes:Search` fills it with the name it resolved for
	-- the reader, and the row draws exactly that. This asked `Names:Recipe` again on every
	-- comparison, without the list's language, so on Era - where a recipe carries an item and
	-- no spell - every comparison asked the client for an item name, and read the item store
	-- on a miss: N log N of them a keystroke, for a word already on the row. One of the two
	-- *script ran too long* reports of 2026-09-13 stopped in that store read (data-path
	-- review, `docs/REVIEW-DATA-HANDOFF.md` §0 and §3 step 1).
	local first = tostring(a.name or "")
	local second = tostring(b.name or "")
	if first ~= second then return first < second end
	-- Two professions can hold a recipe of one name, and "who can make this" is a different
	-- answer for each of them - which is why the search keys them apart in the first place.
	return tostring(a.profession) < tostring(b.profession)
end

local FAMILY_ORDERS = {
	{
		id = "recipename",
		label = L["Name"],
		note = L["By name, which is the order the search itself comes back in."],
		sort = byRecipeName,
	},
	{
		id = "recipeprofession",
		label = L["Profession"],
		note = L["By profession, and inside each of them by name."],
		-- By the word the reader sees and not by the key it is filed under. A profession
		-- read on a French client is filed under "Couture" and one read here under its id,
		-- and sorting on the key puts one profession in two places on the same page.
		sort = function(a, b)
			local first = tostring(Family:ProfessionName(a.profession) or a.profession)
			local second = tostring(Family:ProfessionName(b.profession) or b.profession)
			if first ~= second then return first < second end
			return byRecipeName(a, b)
		end,
	},
	{
		id = "crafters",
		label = L["How many"],
		note = L["Most of the family first. A guild's crafters are counted separately."],
		-- The family's own and not the guild's. A guild row is somebody else's answer to
		-- the same question, drawn as its own group beside this one (§7.1), and adding the
		-- two together would order the page by a number no line on it shows.
		sort = function(a, b)
			local first, second = #(a.members or {}), #(b.members or {})
			if first ~= second then return first > second end
			return byRecipeName(a, b)
		end,
	},
}

-- "287/375", or nothing at all. Not every profession has a rank: a death knight's
-- runeforging is a window full of things they can make and no skill anywhere, and printing
-- it as 0/0 would be inventing a fact rather than reporting one.
local function rankText(skill)
	if not (skill and skill.rank and skill.maxRank) then return nil end
	return string.format("%d/%d", skill.rank, skill.maxRank)
end

-- **A profession in expansion lines, laid out as the game's window lays it out** (`docs/
-- MIDNIGHT.md` §62): each line under a heading with its own rank - *Kul Tiran Mining* 157/175,
-- *Classic Mining* 300/300 - and its recipes under their categories, *Mining Techniques*,
-- *Smelting*. Answers the recipes in their new order and, for each recipe that opens a heading,
-- the headings drawn above it, then the headings left after the last recipe; `nil` where there
-- is nothing to group, and the list is drawn flat as it always was.
--
-- **Only a record spanning two lines or more is grouped.** Mists reads through the same modern
-- reader and has one line per profession (§9); one heading over the whole list would say
-- nothing the status line does not.
--
-- Lines in the order the record keeps, which is the game's dropdown; a line it does not list
-- goes after, by id. Categories by name, and a recipe with none first, under its line alone.
-- Within a category, the order the list was already sorted in, which the player chose.
--
-- **Each line opens and shuts on a click of its heading**, asked for by Alberto 2026-09-24:
-- shut, it is one row with its rank and how many recipes it holds, so a profession opens as the
-- list of its expansions. `open` holds the lines opened; a search opens them all, because a
-- match hidden under a shut heading is a match not found.
local function groupByLine(shown, record, open, searching)
	open = open or {}
	local spanned, count = {}, 0
	for _, recipe in ipairs(record.recipes or {}) do
		if recipe.line and not spanned[recipe.line] then
			spanned[recipe.line] = true
			count = count + 1
		end
	end
	if count < 2 then return nil end

	local known, position = {}, {}
	for index, line in ipairs(record.lines or {}) do
		if type(line) == "table" and line.id and not position[line.id] then
			known[line.id], position[line.id] = line, index
		end
	end

	local buckets, order = {}, {}
	for _, recipe in ipairs(shown) do
		local line = recipe.line or false
		if not buckets[line] then
			buckets[line] = { categories = {}, names = {} }
			order[#order + 1] = line
		end
		local bucket = buckets[line]
		local category = recipe.category or false
		if not bucket.categories[category] then
			bucket.categories[category] = {}
			bucket.names[#bucket.names + 1] = category
			-- A heading with a skill of its own, a Pandaren *Way* under *Pandaria Cooking*.
			bucket.ranks = bucket.ranks or {}
			bucket.ranks[category] = rankText({ rank = recipe.categoryRank,
				maxRank = recipe.categoryMaxRank })
		end
		local list = bucket.categories[category]
		list[#list + 1] = recipe
	end

	local LAST = math.huge
	table.sort(order, function(a, b)
		if a == false or b == false then return b == false and a ~= false end
		local first, second = position[a] or LAST, position[b] or LAST
		if first ~= second then return first < second end
		return a < b
	end)

	-- A heading is `{ text, line }`: `line` only on a line's own heading, which is what a click
	-- opens and shuts. A shut line's heading has no recipe after it to be drawn above, so the
	-- headings wait in `pending` for the next recipe drawn, and whatever is left waits in `after`.
	local sorted, before, pending = {}, {}, {}
	for _, line in ipairs(order) do
		local bucket = buckets[line]
		table.sort(bucket.names, function(a, b)
			if a == false or b == false then return a == false and b ~= false end
			return a < b
		end)

		local shut = false
		if line ~= false then
			local entry = known[line] or {}
			local rank = rankText(entry)
			shut = not (open[line] or searching)
			local count = 0
			for _, category in ipairs(bucket.names) do count = count + #bucket.categories[category] end
			pending[#pending + 1] = { line = line,
				text = "|cffffd700" .. (shut and "+ " or "- ")
					.. Family:ProfessionName(line, entry.name) .. "|r"
					.. (rank and ("  |cff888888" .. rank .. "|r") or "")
					.. (shut and ("  |cff888888(" .. count .. ")|r") or "") }
		end

		if not shut then
			for _, category in ipairs(bucket.names) do
				local list = bucket.categories[category]
				if category ~= false then
					local rank = bucket.ranks and bucket.ranks[category]
					pending[#pending + 1] = { text = "    |cffbbbbbb" .. category .. "|r"
						.. (rank and ("  |cff888888" .. rank .. "|r") or "") }
				end
				if pending[1] then before[list[1]], pending = pending, {} end
				for _, recipe in ipairs(list) do sorted[#sorted + 1] = recipe end
			end
		end
	end

	return sorted, before, pending
end
UI.__groupByLine = groupByLine

--------------------------------------------------------------------------------------------
-- Opening a profession from here
--
-- Casting a spell is something the game will not let an addon do on its own - and it is
-- right not to. What it does allow is a button the player clicks themselves: a secure action
-- button carries the name of a spell and the game casts it, because the click came from a
-- hand on a mouse rather than from code deciding to cast something.
--
-- That is the whole trick. The button is set up out of combat - attributes cannot be changed
-- during a fight, which is the point of them - and clicking it casts the spell that opens the
-- profession, which for mining is Smelting and for blacksmithing is Blacksmithing. Family
-- knows that name because it wrote it down the last time the window was open.
--
-- The recipe that was clicked is remembered, and selected when the window arrives.
--------------------------------------------------------------------------------------------

local pending

--------------------------------------------------------------------------------------------
-- What the button was holding when it was clicked
--
-- Backlog 61, reported from play: clicking Leatherworking folds the page and opens no window,
-- while `CastSpellByName("Leatherworking")` typed by hand does open it. So the stored word is
-- good and the fault is somewhere between it and the cast - and every step of that is invisible
-- from outside. Arming answers false without saying so; an attribute that did not take reads
-- back as nil; a template that never applied leaves no mark at all.
--
-- Told once, on request, and from **inside** the click, which is the only place these can be
-- read. At file scope because a tab is built the first time it is looked at, and a door declared
-- inside the room it opens is not there until somebody has already been in (L-069).
--------------------------------------------------------------------------------------------

local tellNextClick

function UI:TellNextProfessionClick(fn)
	tellNextClick = type(fn) == "function" and fn or nil
end

local function toldAboutClick(button, record)
	if not tellNextClick then return end

	local told = tellNextClick
	tellNextClick = nil

	-- **Every `TryCall` here is parenthesised**, and it is not a style. `TryCall` returns the
	-- call's own returns, which for a call that returns nothing is *no values at all* rather
	-- than nil - and `type()` with no argument is an error, not an answer about nothing.
	local protected, explicit = Family:TryCall(button.IsProtected, button)

	Family:TryCall(told, {
		{ "openWith", tostring(record and record.openWith) },
		-- What `armButton` answered at the last draw, not what it would answer now.
		{ "armed", tostring(button.__armed) },
		{ "inCombat", tostring((Family:TryCall(InCombatLockdown)) and true or false) },
		{ "type", tostring((Family:TryCall(button.GetAttribute, button, "type"))) },
		{ "spell", tostring((Family:TryCall(button.GetAttribute, button, "spell"))) },
		-- The template *is* the casting: if this is not a function, the part of the button
		-- that casts is not there, and no attribute would ever have been acted on.
		{ "OnClick", type((Family:TryCall(button.GetScript, button, "OnClick"))) },
		-- **And which OnClick**, which is the question the line above cannot answer.
		--
		-- This button is made from two templates - `UIPanelButtonTemplate` for the look and
		-- `SecureActionButtonTemplate` for the casting - and only the second casts anything. If
		-- the first one's handler is the one that survived, everything else on this list still
		-- reads correctly: armed, secure, the right spell, an OnClick that is a function. And
		-- the click plays a sound and opens nothing, which is what was reported.
		-- Asked as *the global exists and this is it*, never as an equality on its own: where
		-- neither is there, `nil == nil` answers **true**, which would read as the one thing
		-- this line exists to rule out.
		{ "secureOnClick", tostring(_G.SecureActionButton_OnClick ~= nil
			and (Family:TryCall(button.GetScript, button, "OnClick"))
				== _G.SecureActionButton_OnClick) },
		{ "secureGlobal", type(_G.SecureActionButton_OnClick) },
		{ "unit", tostring((Family:TryCall(button.GetAttribute, button, "unit"))) },
		{ "protected", tostring(protected) },
		{ "explicit", tostring(explicit) },
	})
end

-- A button that will cast, or one that will not. Both have to be arranged out of combat, so
-- in a fight the button simply does nothing rather than doing something unpredictable.
--
-- Two things have to be true of a button for this to work, and neither of them shows up
-- anywhere if it is not: the button must have been made from SecureActionButtonTemplate, and
-- nothing may have replaced its OnClick script. The template *is* its OnClick script - that is
-- where the game does the casting - so SetScript("OnClick", ...) on one of these silently
-- throws away the only part that casts anything, leaving a button that arms itself perfectly
-- and does nothing when clicked. Family's own work goes in PostClick, which runs afterwards
-- and takes nothing away.
local function armButton(button, spellName)
	if Family:TryCall(InCombatLockdown) then return false end
	if not button.SetAttribute then return false end

	if spellName then
		button:SetAttribute("type", "spell")
		button:SetAttribute("spell", spellName)
		button:SetAttribute("unit", nil)
		return true
	end

	button:SetAttribute("type", nil)
	button:SetAttribute("spell", nil)
	return false
end

-- Clicking a recipe finds it in the window that is open, for the member being played.
function UI:SelectRecipe(memberKey, profession, recipeName)
	if not (memberKey and recipeName) then return false end
	if memberKey ~= Family:CurrentMember() then return false end

	-- Whatever window is open is searched by the recipe's own name, and the profession is
	-- not checked against it.
	--
	-- Checking it looked tidier and was wrong twice over. The craft frame is titled one
	-- thing and belongs to a skill line called another, so enchanting never matched itself;
	-- and a member scanned on a client of a different language has the profession under a
	-- different name again. The name of the recipe in the window in front of you is the
	-- thing that identifies it.
	local line = Family:TryCall(GetTradeSkillLine)
	if line and line ~= "UNKNOWN" then
		local count = Family:TryCall(GetNumTradeSkills) or 0
		for index = 1, count do
			local name, kind = Family:TryCall(GetTradeSkillInfo, index)
			if name == recipeName and kind ~= "header" then
				Family:TryCall(SelectTradeSkill, index)
				return true
			end
		end
	end

	-- The older Craft frame, where enchanting and poisons live.
	local craft = Family:TryCall(GetCraftName)
	if craft and craft ~= "UNKNOWN" then
		local count = Family:TryCall(GetNumCrafts) or 0
		for index = 1, count do
			local name = Family:TryCall(GetCraftInfo, index)
			if name == recipeName then
				Family:TryCall(SelectCraft, index)
				return true
			end
		end
	end

	-- Nothing open, or open on something else. The click may have been a cast that is
	-- about to open one, in which case this is remembered and done again when it arrives.
	return false
end

-- What was clicked while no window was open, so it can be selected when one appears.
function UI:RememberRecipe(memberKey, profession, recipeName)
	pending = { key = memberKey, profession = profession, name = recipeName,
		at = time() }
end

-- Whether this row is the one waiting. Asked by the drawing rather than kept on the row,
-- because rows are pooled and a mark left on one would reappear under a different recipe.
function UI:WaitingFor(memberKey, profession, recipeName)
	if not pending then return false end
	return pending.key == memberKey and pending.profession == profession
		and pending.name == recipeName
end

Family:OnDatabaseReady("professions.open", function()
	for _, event in ipairs { "TRADE_SKILL_SHOW", "CRAFT_SHOW" } do
		Family:RegisterEvent(event, "professions.open", function()
			if not pending then return end

			-- A click a minute ago was about something else. Only the one that just
			-- opened this window is worth acting on.
			if time() - pending.at > 20 then
				pending = nil
				UI:Refresh()
				return
			end

			local wanted = pending
			pending = nil
			UI:Refresh()

			-- After the window has filled itself in, which is not the moment it says
			-- it is showing.
			Family:After(0.5, "professions.open", function()
				UI:SelectRecipe(wanted.key, wanted.profession, wanted.name)
			end)
		end)
	end
end)

local function membersWithSkills()
	return UI:EveryMember(function(meta)
		return meta.skills and next(meta.skills) and true or false
	end)
end

--------------------------------------------------------------------------------------------

local function build(frame)
	local rows = {}
	local chosen                     -- which profession is open, by name
	local skillButtons = {}

	-- Declared first because the picker clears it; the other way round the closure would
	-- capture a global that is never set.
	local search

	local picker = UI:CreateMemberPicker(frame, 200, membersWithSkills, function()
		chosen = nil
		UI:FoldEverything()
		if search then search:SetText("") end
		frame:Refresh()
	end)
	picker:SetPoint("TOPLEFT", 0, -2)

	-- The label goes in front of the box rather than after it.
	--
	-- A caption to the right of the field it captions is read after the thing it was meant to
	-- explain, which is the wrong order for the one control here whose purpose is not obvious
	-- from looking at it. It also left the caption floating between this box and whatever came
	-- next, belonging to neither.
	local hint = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("LEFT", picker, "RIGHT", 16, 0)
	hint:SetText(L["search recipes"])

	search = CreateFrame("EditBox", "FamilyProfessionsSearch", frame, "InputBoxTemplate")
	search:SetPoint("LEFT", hint, "RIGHT", 10, 0)
	search:SetSize(200, 20)
	search:SetAutoFocus(false)
	UI:ReleaseFocusOnClick(search)
	-- **A moment after the last key, not on every key.** A whole-family search walks every
	-- recipe of every character, and typing *arcanite* ran it eight times in a row for the one
	-- answer anybody reads. Typed text waits until the keys stop for `UI.SEARCH_SETTLE`, under
	-- one `Family:After` key so each keystroke restarts the wait; text set from code - the
	-- escape key's clearing, a panel opened on a search - redraws at once, because nobody is
	-- still typing.
	search:SetScript("OnTextChanged", function(_, userInput)
		if userInput then
			Family:After(UI.SEARCH_SETTLE, "ui.professions.search", function() frame:Refresh() end)
		else
			frame:Refresh()
		end
	end)
	search:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)


	-- "Who can make this" is a different question from "what can this member make", and the
	-- answer needs a name against every line. It is also the question worth having an alt
	-- manager for: nobody remembers which of six characters took jewelcrafting.
	-- The same control the Character panel uses for the same idea, in the same place: a
	-- button at the top right that holds itself highlighted while it is on. It was a tick
	-- box and a caption, which is a second visual language for a thing that already had one
	-- three panels away - and "the whole family" beside a small square reads as a setting
	-- rather than as the switch between two ways of looking that it actually is.
	local wholeFamily = false

	-- The member filters, which only mean anything while the panel is about everybody: on
	-- one member there is nothing to narrow. Built here and shown or hidden below.
	local memberFilters = UI:CreateMemberFilters(frame, function() frame:Refresh() end)

	-- Away until the panel is about everybody. A pooled row is put back by whatever draws
	-- next; this is not pooled, so it starts hidden and Refresh decides from there.
	memberFilters:SetShown(false)

	-- Reachable, so that the harness can ask whether the row has an area and whether
	-- anything below it made room, and so that a `/run` can ask the same in the game.
	UI.__professionsFilters = memberFilters

	local everyone = CreateFrame("Button", "FamilyProfessionsEveryone", frame, "UIPanelButtonTemplate")
	everyone:SetSize(120, 22)
	everyone:SetPoint("TOPRIGHT", -4, -2)
	everyone:SetText(L["Whole family"])
	UI:FitButton(everyone, 120)
	everyone:SetScript("OnClick", function()
		wholeFamily = not wholeFamily

		-- Cleared with the switch, because a filter means a different thing either side
		-- of it: a realm over one character keeps them or empties the panel, and over
		-- forty it narrows. Asked for from play 2026-09-05.
		search:SetText("")
		if memberFilters and memberFilters.Reset then memberFilters:Reset() end

		-- The same as the possessions panel, for the same reason: this mode draws nothing
		-- until it is given something to look for, so the cursor goes where the answer has
		-- to be typed.
		if wholeFamily then search:SetFocus() else search:ClearFocus() end

		frame:Refresh()
	end)

	local skillBar = CreateFrame("Frame", nil, frame)
	skillBar:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -6)
	skillBar:SetPoint("RIGHT", -8, 0)
	skillBar:SetHeight(24)

	local order = ORDERS[1]
	local familyOrder = FAMILY_ORDERS[1]

	local sortBar = CreateFrame("Frame", nil, frame)
	sortBar:SetPoint("TOPLEFT", skillBar, "BOTTOMLEFT", 0, -4)
	sortBar:SetPoint("RIGHT", -8, 0)
	sortBar:SetHeight(SORT_ROW)

	local sortLabel = sortBar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	sortLabel:SetPoint("LEFT", 2, 0)
	sortLabel:SetText(L["|cffffd700Sort by|r"])

	-- Two rows of buttons on one bar, one shown at a time.
	--
	-- The orders above are about a recipe *as one member sees it* - its colour, the skill it
	-- needed, the level of what it makes - and none of the three survives the whole-family
	-- search: `Family/Recipes.lua` builds those rows without any of those fields, because
	-- across forty members a recipe has forty difficulties. So the family list gets its own
	-- three, and they are about the family's answer rather than one character's.
	--
	-- Built once each and shown by mode rather than relabelled on the way past: a button
	-- whose label and handler are rewritten is a button whose old handler fires if anything
	-- held a reference to it, and the two sets are choosing different variables.
	local sortButtons, sortRow, familySortRow = {}, {}, {}

	local function buildSortRow(list, into, choose)
		for _, entry in ipairs(list) do
			local button = CreateFrame("Button", nil, sortBar, "UIPanelButtonTemplate")
			button:SetHeight(20)
			button:SetText(entry.label)
			button:SetScript("OnClick", function()
				choose(entry)
				frame:Refresh()
			end)
			sortButtons[entry.id] = button
			into[#into + 1] = button
		end
	end

	buildSortRow(ORDERS, sortRow, function(entry) order = entry end)
	buildSortRow(FAMILY_ORDERS, familySortRow, function(entry) familyOrder = entry end)

	-- Placed after the caption rather than at a fixed 60 pixels, and each button as wide as
	-- its own label: "Skill needed" fits 110 pixels and "Compétence requise" does not, and a
	-- button that cannot hold its label draws it into the button beside it.
	-- Bounded by the room the bar has, less what the note beside it needs to be readable.
	-- A row free to grow as far as its labels like is a row that pushes the note off the
	-- right-hand edge of the panel, which is the same fault moved along one.
	local sortFrom = math.ceil(sortLabel:GetStringWidth() or 56) + 10
	local sortX = UI:LayOutRow(sortRow, 110, 4, sortFrom, nil,
		(UI.CONTENT_W or 740) - sortFrom - NOTE_ROOM)

	-- Parented to the panel rather than to the bar, because it is anchored across the bar's
	-- right-hand end. Which means hiding the bar does *not* hide this, and for a while it did
	-- not: the whole-family search put the bar away and left the note behind, describing a
	-- hardest-first order over a list that is alphabetical. A caption for controls that are
	-- not there is worse than no caption, because it is read as a description of what is on
	-- the screen. Reported from play, with a screenshot of it floating over thirteen recipes
	-- in name order.
	-- Given a width outright rather than anchored to both edges, because the height it needs
	-- has to be *asked for* and a font string cannot be asked how tall it will be until it
	-- knows how wide it is allowed to get.
	local sortNote = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	sortNote:SetPoint("LEFT", sortBar, "LEFT", sortX + 8, 0)
	sortNote:SetWidth(math.max(60, (UI.CONTENT_W or 740) - sortX - 16))
	sortNote:SetJustifyH("LEFT")

	-- Which row of buttons is on the bar, laid out on each draw rather than once.
	--
	-- The two rows are different widths - three words against three other words, in whatever
	-- language - and the caption starts after whichever is there. Anchored once to the wider
	-- of them, it floats away from the narrower with nothing to say why.
	local function layOutSort(present, away)
		for _, button in ipairs(away) do button:Hide() end
		for _, button in ipairs(present) do button:Show() end

		local after = UI:LayOutRow(present, 110, 4, sortFrom, nil,
			(UI.CONTENT_W or 740) - sortFrom - NOTE_ROOM)

		sortNote:ClearAllPoints()
		sortNote:SetPoint("LEFT", sortBar, "LEFT", after + 8, 0)
		sortNote:SetWidth(math.max(60, (UI.CONTENT_W or 740) - after - 16))
	end

	-- Which order is on, and which set of buttons says so.
	local function markSort(list, chosen)
		for _, entry in ipairs(list) do
			UI:MarkSelected(sortButtons[entry.id], entry.id == chosen.id)
		end
		sortNote:SetText("|cff888888" .. chosen.note .. "|r")

		-- And the bar grown to hold it, because the caption is a child of the panel rather
		-- than of the bar and a second line is therefore drawn *below* the bar - in the band
		-- where `status` is anchored. In English the two miss each other; the German for
		-- "Most of the family first. A guild's crafters are counted separately." is longer,
		-- and a layout that is only correct in one language is not correct. Seen on a
		-- screenshot with the caption already wrapping.
		sortBar:SetHeight(math.max(SORT_ROW,
			math.ceil(sortNote:GetStringHeight() or SORT_ROW) + 2))
	end

	-- TAB from the search box down into the level range, in the order they sit on the panel.
	UI:TabRing({ search, memberFilters.minBox, memberFilters.maxBox })

	-- Reachable, so that a check can ask whether the caption is still on the screen when the
	-- controls it describes are not, and which order the list is actually in.
	UI.__professionsSortNote = sortNote
	UI.__professionsSort = { bar = sortBar, note = sortNote, buttons = sortButtons }

	local status = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	status:SetPoint("TOPLEFT", sortBar, "BOTTOMLEFT", 2, -4)
	status:SetPoint("RIGHT", -8, 0)
	status:SetJustifyH("LEFT")

	-- Which professions were left out of the bar, and why. Without it a herbalist's panel
	-- would simply be missing a profession they know perfectly well they have, and there is
	-- no way to tell that from Family having lost it.
	local omitted = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	omitted:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -3)
	-- A width rather than a second anchor, because this line is measured: how much room it
	-- needs is asked of it below, and a string that knows its right edge only by where it is
	-- pinned cannot answer how many lines it will take.
	omitted:SetWidth((UI.CONTENT_W or 740) - 12)
	omitted:SetJustifyH("LEFT")
	omitted:SetHeight(0)

	-- Height as well as text, so that a member with nothing left out loses the gap too -
	-- and measured rather than assumed, because this line names professions and says why
	-- each is missing, and one line of it in English is two in French. It used to be a
	-- single line that did not wrap, so the half that fell off the right edge was the why.
	local function setOmitted(text)
		omitted:SetText(text or "")
		if not text or text == "" then
			omitted:SetHeight(0)
			return
		end
		omitted:SetHeight(math.max(14, math.ceil(omitted:GetStringHeight() or 14)))
	end

	-- Said when a recipe is clicked and there is no window open for it to be found in.
	--
	-- The click cannot open one: nothing inside the scrolling list may cast, and the button
	-- that can is the profession's, a few inches up. So the recipe is remembered and this
	-- says which button to press - one more click than clicking the recipe alone, and the
	-- alternative was a click that appeared to do nothing at all.
	-- The profession arrives as the skill line it is keyed by, which is a number. Naming it
	-- here rather than printing it: "Click 333 above" is not a sentence anybody can act on.
	local function announceOpener(recipeName, profession)
		status:SetText(string.format(L["|cffffd700%s|r is waiting. Click |cffffd700%s|r "
			.. "above to open the window and it will be selected there."],
			tostring(recipeName), tostring(Family:ProfessionName(profession))))
	end

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", omitted, "BOTTOMLEFT", -2, -6)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)

	local list = CreateFrame("Frame", nil, scroll)
	list:SetSize(1, 1)
	scroll:SetScrollChild(list)
	UI:MakeScrollable(scroll)

	-- **What this recipe is made of, drawn or put away.**
	--
	-- Rows are pooled, so a strip left over from a previous draw would follow a recipe that is
	-- no longer in it - every slot is written on every row, empty ones included.
	--
	-- The spell is what the table is keyed on. A Classic Era trade skill record carries the
	-- product and no spell at all (DATASOURCES §2), so where there is no spell the item is asked
	-- what makes it - which is the same fallback `Recipes:MadeBy` exists for.
	-- Called with no recipe to put the strip away, which is what the whole-family list does.
	local function showMaterials(r, recipe)
		recipe = recipe or {}
		local inset = MATERIAL_INSET_BARE
		local spell = recipe.spellID
			or (recipe.itemID and Family.Recipes:MadeBy(recipe.itemID)) or nil
		local parts = spell and Family.Recipes:Reagents(spell) or nil

		-- More than the strip holds is drawn as the last eight rather than the first: the
		-- expensive material is rarely the first one listed, and a strip that silently keeps
		-- the wrong end is worse than one that is plainly full.
		local held = parts and #parts or 0
		local from = math.max(1, held - MATERIALS_MAX + 1)
		local shown = held - from + 1

		for slot = 1, MATERIALS_MAX do
			local at = slot - (MATERIALS_MAX - shown)
			local part = at >= 1 and parts and parts[from + at - 1] or nil
			local cell = r.mats[slot]

			-- Re-anchored on every draw, because the inset is a property of what else is on
			-- this row rather than of the row: a strip that kept the place it was first given
			-- would sit under the note the moment one appeared.
			cell.icon:ClearAllPoints()
			cell.icon:SetPoint("RIGHT", r, "RIGHT",
				-(inset + (MATERIALS_MAX - slot) * (MATERIAL_ICON + MATERIAL_GAP)), 0)

			if part then
				cell.icon:SetTexture(Family:ItemIcon(part.item)
					or "Interface\\Icons\\INV_Misc_QuestionMark")
				cell.icon:Show()
				-- One of a thing needs no number on it, the way a bag draws a single item.
				cell.count:SetText(part.count > 1 and tostring(part.count) or "")
				cell.count:SetShown(part.count > 1)

				-- **Which material this slot is now showing**, written on every draw with
				-- everything else on it: the rows are pooled, so a slot that kept the item it
				-- held last time would describe the recipe above it on a scrolled list - the
				-- fault the strip itself was given an empty-slot pass for when it was built.
				cell.hit.itemID = part.item
				cell.hit:Show()
			else
				cell.icon:Hide()
				cell.count:Hide()
				cell.hit.itemID = nil
				cell.hit:Hide()
			end
		end

		-- **And the note goes to the left of whatever was drawn**, on every row this touches.
		-- Here rather than in each list, because the rows are pooled between the member list
		-- and the whole-family search, and a row that kept a note moved aside for somebody's
		-- materials would carry that into a list with no strip at all - where the note is a
		-- column of crafters' names that belongs hard against the edge.
		local drawn = math.min(held, MATERIALS_MAX)
		if r.note then
			r.note:ClearAllPoints()
			r.note:SetPoint("RIGHT", -noteOffsetFor(drawn), 0)
		end

		return held > 0, drawn
	end

	-- **A profession's tools and accessories, as one strip** between the headings and the recipes
	-- (Alberto 2026-09-28, on three rows that said only *empty*: a leading label and the boxes,
	-- the item level on the picture, the name on hover). The boxes are built as the gear grid's.
	local GEAR_BOX = ROW - 4
	local gearStrip = CreateFrame("Frame", nil, list)
	gearStrip:SetHeight(ROW)
	gearStrip.label = gearStrip:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	gearStrip.label:SetPoint("LEFT", 4, 0)
	gearStrip.label:SetText(L["Profession Accessories"])
	gearStrip.boxes = {}
	gearStrip:Hide()
	UI.__professionGearStrip = gearStrip

	local function gearBox(index)
		local existing = gearStrip.boxes[index]
		if existing then return existing end

		local box = CreateFrame("Button", nil, gearStrip)
		box:SetSize(GEAR_BOX, GEAR_BOX)
		box:SetPoint("LEFT", gearStrip.label, "RIGHT", 10 + (index - 1) * (GEAR_BOX + 4), 0)
		box.border = box:CreateTexture(nil, "BACKGROUND")
		box.border:SetAllPoints()
		box.icon = box:CreateTexture(nil, "ARTWORK")
		box.icon:SetPoint("TOPLEFT", 1, -1)
		box.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		box.level = box:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
		box.level:SetPoint("BOTTOMRIGHT", -1, 1)
		box:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")

		-- The worn piece by its link, which carries the level it was raised to; an empty box
		-- says it is one.
		UI:AttachTooltip(box, function(self)
			if self.gearLink then return "itemlink", self.gearLink, self.lines end
			return nil, nil, self.lines
		end)

		gearStrip.boxes[index] = box
		return box
	end

	local function row(index)
		local existing = rows[index]
		if existing then
			-- The one mark the archaeology page leaves that the recipe rows do not set
			-- themselves: left on, a recipe drawn in a row that was a race heading opened a
			-- race when clicked. The race heading sets it again after this.
			existing.toggleRace = nil
			return existing
		end

		-- An ordinary button, and nothing protected anywhere beneath it.
		--
		-- Nothing in this list may be secure, or have anything secure inside it. The rows
		-- live in a scroll frame's child and are moved on every draw, and a protected frame
		-- inside a scroll child cannot be anchored at all - the game refuses it with
		-- "cannot anchor protected frames to regions", not only in combat. Both shapes were
		-- tried in game: the row made secure, and then an ordinary row with a secure child
		-- over it, which fails the same way because a frame with a protected child is
		-- protected itself.
		--
		-- The profession buttons a few inches above are secure and are moved on every draw
		-- without complaint, which is what says the scroll frame is the difference and not
		-- the moving. So the casting lives up there, where it works, and a recipe clicked
		-- with nothing open is remembered for the button that can open it (below).
		local r = CreateFrame("Button", nil, list)
		r:SetHeight(ROW)

		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(ROW - 4, ROW - 4)
		r.icon:SetPoint("LEFT", 4, 0)

		-- The recipe that is waiting for a window to open in, marked so it can be found
		-- again. The highlight above follows the mouse, and the whole point of the message
		-- this goes with is that you are about to move the mouse somewhere else.
		r.waiting = r:CreateTexture(nil, "BACKGROUND")
		r.waiting:SetAllPoints()
		if r.waiting.SetColorTexture then r.waiting:SetColorTexture(1, 0.82, 0, 0.16) end
		r.waiting:Hide()

		r:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
		r:RegisterForClicks("LeftButtonUp")

		r:SetScript("OnClick", function(self)
			if UI:LinkToChat(self) then return end

			-- An archaeology race, opened and shut (backlog 104). Kept on the panel, as the
			-- crafters' fold is, so a pooled row carries none of it.
			if self.toggleRace then
				UI.__openRaces = UI.__openRaces or {}
				UI.__openRaces[self.toggleRace] = not UI.__openRaces[self.toggleRace] or nil
				frame:Refresh()
				return
			end

			-- A row in the whole-family search that has more crafters than it can show
			-- unfolds instead of casting. It has nothing to cast: the search is about
			-- everybody's recipes and this row is usually somebody else's, which is why
			-- it is disarmed there in the first place.
			if self.expandKey then
				UI.__openCrafters =
					(UI.__openCrafters ~= self.expandKey) and self.expandKey or nil
				if frame:IsShown() then frame:Refresh() end
				return
			end

			if UI:SelectRecipe(self.memberKey, self.profession, self.recipeName) then
				-- Family stays where it is. This opened nothing: it found the recipe in
				-- the window that was already in front of you and selected it there. The
				-- ordinary use of this panel is with a profession window open beside it,
				-- clicking one recipe after another - and closing Family after each one
				-- would end that after the first.
				return
			end

			-- Nothing open to find it in. Remembered, so that the profession button -
			-- which can cast and this cannot - selects it the moment the window arrives,
			-- and the panel says which button that is rather than looking broken.
			if self.canOpen then
				UI:RememberRecipe(self.memberKey, self.profession, self.recipeName)
				-- Drawn again so the row shows it is the one waiting: without this the
				-- only sign of it is a sentence, and the mouse is already leaving. Before
				-- the message rather than after, because drawing writes the status line
				-- and the message is what has to be left standing on it.
				if frame:IsShown() then frame:Refresh() end
				if self.announce then self.announce(self.recipeName, self.profession) end
			end
		end)

		r.text = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.text:SetPoint("LEFT", 4 + ROW, 0)
		r.text:SetJustifyH("LEFT")
		r.note = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.note:SetPoint("RIGHT", -8, 0)
		r.note:SetWidth(NOTE_ROOM)
		r.note:SetJustifyH("RIGHT")

		-- The materials strip, built once and hidden until a row has something to put in it.
		-- Right-aligned: slot eight is the rightmost, so a recipe of two hangs its two off the
		-- same edge as a recipe of eight and the counts line up down the page.
		r.mats = {}
		for slot = 1, MATERIALS_MAX do
			local icon = r:CreateTexture(nil, "ARTWORK")
			icon:SetSize(MATERIAL_ICON, MATERIAL_ICON)
			icon:Hide()

			-- **On the picture, as asked**, which is what the game does with a stack size and
			-- is why it is legible at sixteen pixels: an outlined number over the corner
			-- rather than a caption beside it, which at this size would be another column.
			local count = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
			count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, 0)
			count:Hide()

			-- **A picture cannot take the mouse, so a frame the size of it does.**
			--
			-- Alberto, 2026-09-17: the whole row answers with the tooltip of the thing being
			-- made, materials included, and hovering a material should describe **that**
			-- material. A texture has no scripts - it is drawn, not hovered - so the strip
			-- could never have answered for itself.
			--
			-- Anchored to the picture rather than positioned beside it, so the one place that
			-- works out where a material sits stays `showMaterials` and this follows whatever
			-- it decides. A second copy of that arithmetic is a second copy to keep in step.
			--
			-- **The click still belongs to the row.** A row is a button that selects the recipe
			-- in an open profession window, and a child taking the mouse takes its clicks with
			-- it - so an icon would have become a dead patch in the middle of the row. The
			-- child hands the click back to the row's own script rather than repeating what it
			-- does, and the row goes on highlighting while the pointer is over a picture,
			-- because the pointer is still on the row.
			-- **The materials end of the line belongs to the materials, edge to edge.**
			--
			-- Read from play 2026-09-18, with the pictures answering correctly and the strip
			-- still flickering: a box the size of its picture leaves everything around it
			-- belonging to the row, so dragging the pointer along the strip went material,
			-- crafted item, material - and on the whole-family *Made with* line, where the
			-- row itself describes nothing, material, nothing, material.
			--
			-- **Sideways**, two pictures are `MATERIAL_ICON + MATERIAL_GAP` apart, so a box of
			-- exactly that width leaves nothing between one and the next: each reaches half
			-- the gap and the two edges land on the same pixel. Taken from the gap rather
			-- than written as a number, so that moving the pictures closer or further apart
			-- keeps them touching without anybody remembering this line.
			--
			-- **Up and down**, the box takes the whole height of the row rather than the
			-- height of the picture, which is Alberto's call once the sideways gaps were
			-- closed: *once the mouse reaches the materials portion of the line, I want only
			-- material tooltips to come up. If the user wants to see the item tooltip, he can
			-- move back towards the left.* So the strip is a column and not a row of islands
			-- - the two pixels over a picture and the two under it used to answer about the
			-- thing being made, which is the same flicker one axis round.
			local hit = CreateFrame("Button", nil, r)
			hit:SetPoint("TOP", r, "TOP")
			hit:SetPoint("BOTTOM", r, "BOTTOM")
			hit:SetPoint("LEFT", icon, "LEFT", -MATERIAL_GAP / 2, 0)
			hit:SetPoint("RIGHT", icon, "RIGHT", MATERIAL_GAP / 2, 0)
			hit:Hide()
			hit:RegisterForClicks("LeftButtonUp")
			hit:SetScript("OnClick", function()
				if UI:LinkToChat(hit) then return end
				local click = r:GetScript("OnClick")
				if click then click(r) end
			end)

			-- The material and nothing else. Family's own block arrives underneath it the way
			-- it does on any item tooltip in the game, which is the answer somebody hovering a
			-- reagent is usually after: who already has these.
			UI:AttachTooltip(hit, function(self)
				if self.itemID then return "item", self.itemID end
				return nil
			end)

			hit:HookScript("OnEnter", function() Family:TryCall(r.LockHighlight, r) end)
			hit:HookScript("OnLeave", function() Family:TryCall(r.UnlockHighlight, r) end)

			r.mats[slot] = { icon = icon, count = count, hit = hit }
		end

		UI:NoWrap(r.text, r.note)

		-- **What it makes, where it makes anything; the recipe only where it makes nothing.**
		--
		-- CTRL used to swap the two: hover for the item, hold the key for the recipe. Asked for
		-- on 2026-09-05, and made redundant on 2026-09-12 by the bill of materials this row now
		-- draws as pictures - the recipe's one piece of information a player wanted was what it
		-- takes, and that is on the row itself. Alberto: *we should disable it, so that CTRL will
		-- be used here too to multiply quantities and calculate worth, like in all other places.*
		-- A key that does one thing everywhere but here is a key somebody has to remember the
		-- exception for.
		--
		-- So the item, which carries everything CTRL means elsewhere - the family's lot and what
		-- it is worth, and the materials under *Made with*. An enchant makes no item and keeps
		-- its spell, which is the only thing there is to describe.
		--
		-- **And "makes one" is asked of the recipe, not only of the record.** An enchanting
		-- recipe that makes a thing arrives from the Craft frame with a spell and no item, on
		-- Burning Crusade as on Era - reported from play with Lesser Magic Wand, whose row
		-- showed the spell and so carried none of what Family says about the wand.
		UI:AttachTooltip(r, function(self)
			local made = self.itemID or Family.Recipes:Product(self.spellID)
			if made then return "item", made, self.fallback end
			if self.spellID then return "spell", self.spellID, self.fallback end
			if self.fallback then return nil, nil, self.fallback end
			return nil
		end)

		rows[index] = r
		return r
	end

	-- **Kept reachable so the harness can fill a strip and read it back**, the same arrangement
	-- the tooltip's modern route uses. Reading the table these are built from would prove the
	-- table; what has to be proved is the row - that a slot with nothing in it is put away, and
	-- that the quantity ends up on the picture.
	UI.__recipeRowFor, UI.__showRecipeMaterials = row, showMaterials

	-- The headings of a profession laid out by expansion line (`groupByLine`). Not a row: a
	-- heading selects no recipe and describes nothing, so it has no tooltip to answer wrongly
	-- with. A line's own heading opens and shuts the line on a click; a category's does nothing.
	local headings = {}
	local function heading(index)
		if headings[index] then return headings[index] end
		local h = CreateFrame("Button", nil, list)
		h:SetHeight(ROW)
		h:RegisterForClicks("LeftButtonUp")
		h:SetScript("OnClick", function(self)
			if not self.line then return end
			UI.__openLines[self.line] = not UI.__openLines[self.line] or nil
			if frame:IsShown() then frame:Refresh() end
		end)
		h.text = h:CreateFontString(nil, "ARTWORK", "GameFontNormal")
		h.text:SetPoint("LEFT", 4, 0)
		h.text:SetJustifyH("LEFT")
		headings[index] = h
		return h
	end
	UI.__professionHeadingPool = headings

	-- The gap between two pictures, so that a check can say what *the boxes meet* means in
	-- the panel's own number rather than in one written again beside it.
	UI.__materialGap = MATERIAL_GAP

	local function skillButton(index)
		local existing = skillButtons[index]
		if existing then return existing end
		-- Secure, and moved on every draw without complaint - because this bar is an
		-- ordinary frame in the panel and not a scroll frame's child. That is the whole of
		-- the difference between here and the recipe list, and it is why the casting lives
		-- here and only here.
		local button = CreateFrame("Button", nil, skillBar,
			"UIPanelButtonTemplate,SecureActionButtonTemplate")
		button:SetSize(SKILL_W, 20)
		button:RegisterForClicks("LeftButtonUp")

		-- The profession's own picture, where the client hands one over.
		--
		-- Asked for by nothing: it arrives beside the rank, out of GetProfessionInfo, so it
		-- is the client's own answer for the profession this character actually has and it
		-- is right in every language. A table of paths keyed by "Blacksmithing" would be
		-- right in one (§2.1), which is why there isn't one.
		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetSize(SKILL_ICON, SKILL_ICON)
		button.icon:SetPoint("LEFT", 4, 0)

		button.label = button.GetFontString and button:GetFontString()

		skillButtons[index] = button
		return button
	end

	-- Selected by hand as far as the picker is concerned, because it was: somebody clicked
	-- that member's row, and the choice should stand until they choose otherwise.
	--
	-- Registered rather than declared here. `UI:ShowProfessionFor` has to exist before this
	-- panel has ever been opened - a tab is built the first time it is looked at, and the
	-- caller is a click on another panel - so the door is at the file's own scope and this is
	-- what it opens once the room behind it exists.
	UI.__selectProfession = function(key, profession)
		for _, entry in ipairs(membersWithSkills()) do
			if entry.key == key then
				picker:Select(entry)
				break
			end
		end

		if profession then chosen = profession end
		wholeFamily = false
		frame:Refresh()
	end

	function frame:Refresh()
		UI:MarkSelected(everyone, wholeFamily)
		-- Drawn by the one page that has gear, and put away by every other, boxes and all.
		gearStrip:Hide()
		for _, box in ipairs(gearStrip.boxes) do box:Hide() end

		-- A line of its own, with the bars below it moved down to make the room. The search
		-- box sits beside the member picker rather than under it, so anchoring to the box's
		-- bottom put this row through the skill bar and nothing reserved space for it.
		memberFilters.frame:ClearAllPoints()
		memberFilters.frame:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -6)
		memberFilters:SetShown(wholeFamily)

		-- Everything below hangs off the skill bar, so this one anchor moves the lot.
		skillBar:ClearAllPoints()
		skillBar:SetPoint("RIGHT", -8, 0)
		if wholeFamily then
			skillBar:SetPoint("TOPLEFT", memberFilters.frame, "BOTTOMLEFT", 0, -6)
		else
			skillBar:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -6)
		end
		local member = picker:Reconcile()

		-- Left where a check can read it, as `__contentsShowing` is and for its reason: the
		-- picker draws a name whether or not it was chosen, so looking for one on screen passes
		-- for a panel that ignored the request.
		UI.__professionsShowing = (not wholeFamily) and member and member.key or nil

		for _, button in ipairs(skillButtons) do button:Hide() end
		for index = 1, #rows do rows[index]:Hide() end
		-- Every heading too, on every draw: a profession laid out flat, the search, and a page
		-- with nothing on it draw none, and whichever draws some shows its own.
		for index = 1, #headings do headings[index]:Hide() end

		----------------------------------------------------------------------------------
		-- Searching everybody
		--
		-- One line per recipe rather than one per member holding it: the recipe is the
		-- thing being looked for, and who can make it is the answer beside it.
		----------------------------------------------------------------------------------

		if wholeFamily then
			picker:Hide()

			-- The bar stays, carrying the other row of buttons. It used to go away here,
			-- and the caption stayed behind it explaining an order the list was not in.
			sortBar:Show()
			sortNote:Show()
			layOutSort(familySortRow, sortRow)
			markSort(FAMILY_ORDERS, familyOrder)
			skillBar:SetHeight(1)
			setOmitted(nil)

			local needle = (search:GetText() or ""):lower()

			if #needle < 2 then
				status:SetText(L["|cff9d9d9dSearching every profession of every member. "
					.. "Type at least two letters in the box above.|r"])
				list:SetHeight(1)
				return
			end

			local found = Family.Recipes:Search(needle)

			-- Narrowed here rather than inside the search, which is the data layer's and
			-- knows nothing about a panel's pickers. A recipe left with nobody who passes
			-- the filters is dropped whole: a row saying a recipe exists and naming no one
			-- who can make it answers the opposite of the question it was asked.
			do
				local kept = {}
				for _, recipe in ipairs(found) do
					local members = {}
					for _, who in ipairs(recipe.members or {}) do
						local meta = UI:Meta(who.key)
						if memberFilters:Passes(meta or who) then
							members[#members + 1] = who
						end
					end

					recipe.members = members
					if #members > 0 then kept[#kept + 1] = recipe end
				end
				found = kept
			end

			-- And in the order the player chose. After the narrowing, because one of the
			-- three counts how many of the family can make each recipe and the answer to
			-- that is how many of them are still on the row.
			table.sort(found, (familyOrder or FAMILY_ORDERS[1]).sort)

			-- What was drawn, in the order it was drawn in, so a check can read the page
			-- rather than the pooled rows - which say what they were last given.
			UI.__professionsFound = found

			local used, y = 0, 0
			list:SetWidth(UI:ListWidth(scroll))

			for _, recipe in ipairs(found) do
				used = used + 1
				local r = row(used)
				r:SetPoint("TOPLEFT", 0, -y)
				r:SetPoint("TOPRIGHT", 0, -y)
				r:Show()
				y = y + ROW

				r.spellID, r.itemID = recipe.spellID, recipe.itemID
				r.memberKey, r.profession, r.recipeName = nil, nil, nil
				r.expandKey = nil
				-- A row about the whole family is about somebody else as often as not, so
				-- it is disarmed: rows are pooled, and one left armed from a previous draw
				-- would cast for a recipe it is no longer showing.
				r.canOpen = false

				-- The search groups by identity, so what it holds is a skill line rather
				-- than a word. Turned back into one here, in the reader's language.
				local profession = Family:ProfessionName(recipe.profession)

				r.fallback = { { recipe.name or "?" }, { profession } }

				r.icon:SetTexture(recipeIcon(recipe))

				r.text:SetText(string.format("%s   |cff888888%s|r", recipe.name or "?",
					profession))

				-- **Written here too, and not because this list was asked for.** Rows are
				-- pooled between the two lists, so a strip left on one by the member list
				-- would follow a recipe in the search that has nothing to do with it.
				-- **No strip on this list at all**, and the row is put away rather than
				-- merely not filled: rows are pooled between the two lists, so one left over
				-- from the member list would follow a recipe here that has nothing to do
				-- with it.
				--
				-- It was drawn here for one draw and reported from play at once, with a
				-- screenshot: the strip went straight through the column of crafter names
				-- and the recipe names were cut to *Black Ma...*. Clearing the names column
				-- was not the answer either - this row already carries a recipe, a picture,
				-- and up to four characters with their ranks, and eight more pictures is
				-- more than it has. **The question this list answers is who can make a
				-- thing**; what it is made of is the member list's question, and there the
				-- row has the room.
				showMaterials(r, nil)
				r.text:SetWidth(math.max(60, UI:ListWidth(scroll) - NOTE_WIDTH - 10 - ROW))

				-- Highest skill first, then by name. The line is capped, so the order
				-- decides which four survive it - alphabetical made "+14" hide fourteen
				-- arbitrary people, and by rank it hides the fourteen you would ask last.
				table.sort(recipe.members, function(a, b)
					if (a.rank or 0) ~= (b.rank or 0) then
						return (a.rank or 0) > (b.rank or 0)
					end
					return tostring(a.name or a.key) < tostring(b.name or b.key)
				end)

				-- Capped, and counted past the cap. The line does not wrap, so a recipe
				-- that eight of your characters know ran off the edge mid-name - "Ermete
				-- 300, G..." - which loses the count as well as the names. Four and a
				-- number is a shorter true answer than five and a truncation, and the
				-- rest are a click away rather than gone.
				local everyone = {}
				for _, who in ipairs(UI:NamesOf(recipe.members)) do
					-- The class's colour, asked for from play 2026-09-05 of a
					-- search fifteen recipes long whose every name was one
					-- gold. `Recipes.lua` has carried `classFile` on these
					-- entries since they were written; nothing had read it.
					--
					-- Closed before the rank rather than around it, so the
					-- grey of the number is not what a `|r` returns to.
					local shown = UI:ClassMarkup(who.classFile) .. who.label .. "|r"

					-- Whose character it is, in the same words the possessions
					-- search and the item tooltip use, so the three cannot come
					-- to word it differently. A name here is read as somebody
					-- to log in on, and a linked family's character is somebody
					-- to ask instead.
					if who.familyName then
						shown = string.format(L["%s |cff9d9d9dof %s|r"], shown,
							tostring(who.familyName))
					end

					everyone[#everyone + 1] = who.rank
						and string.format("%s |cff888888%d|r", shown, who.rank)
						or shown
				end

				-- The guild's answer as a second group on the same row, labelled as
				-- theirs (§7.1). One box, one question, two sources - and they are kept
				-- apart because they are two different kinds of thing: your own
				-- characters are somebody to log into and a guildmate is somebody to
				-- whisper.
				--
				-- The character, because everything §7 shares is a character in this
				-- guild - so each of these is on the roster next door, whisperable if
				-- online and visibly not if not.
				local guild = {}
				for _, who in ipairs(recipe.guild or {}) do
					local character = tostring(who.name or who.key or "?")
					guild[#guild + 1] = character:match("^([^%-]+)") or character
				end

				-- **Measured, not counted.** Reported 2026-09-12 off a screenshot: a
				-- borrowed family's crafter carries the family name with them, so
				-- "Spazzacamino of Serena 74" is as wide as two ordinary names and a
				-- fixed four either wastes the row or overruns it. `UI:FitNames` asks
				-- the font string how wide each name actually comes out and takes as
				-- many as the column will hold, marker included.
				local ruler = UI:WidthRuler(r.note)
				local function plus(n) return string.format(L["+%d"], n) end

				-- The guild is fitted first when there is one, and never gets more than a
				-- third of the column: it is a second group on a row that belongs to the
				-- family's own answer, and a guild of twenty must not push that answer off
				-- the line.
				local guildFits = #guild > 0
					and UI:FitNames(guild, NOTE_WIDTH / 3, ruler, nil) or 0
				local memberFits = 0

				-- **One count of who is not shown, and it goes last.** Reported off a
				-- screenshot 2026-09-12: *Deiana 300, Eccebombo 300, Ermete 300, +8   guild
				-- Astala, Malachia* - the members' overflow sat in the middle of the line with
				-- names still to come after it, so it read as though the list had ended and
				-- then carried on. One number at the end, counting both groups, is also what
				-- opening the row gives: the lines under it are ours and the guild's together.
				local function assemble()
					local names = {}
					for index = 1, memberFits do names[index] = everyone[index] end
					local note = table.concat(names, ", ")

					if guildFits > 0 then
						local shown = {}
						for index = 1, guildFits do shown[index] = guild[index] end
						local block = string.format(L["|cff66bbffguild|r |cff888888%s|r"],
							table.concat(shown, ", "))
						note = (note ~= "" and (note .. "   ") or "") .. block
					end

					local hidden = (#everyone - memberFits) + (#guild - guildFits)
					if hidden > 0 then
						note = (note ~= "" and (note .. "   ") or "") .. plus(hidden)
					end
					return note
				end

				local blockWidth = 0
				if guildFits > 0 and ruler then
					local shown = {}
					for index = 1, guildFits do shown[index] = guild[index] end
					blockWidth = ruler(string.format(L["|cff66bbffguild|r |cff888888%s|r"],
						table.concat(shown, ", ")) .. "   ")
				end
				memberFits = UI:FitNames(everyone, NOTE_WIDTH - blockWidth, ruler, nil)

				-- **The count has to fit as well**, and where it goes it is not beside the
				-- names it counts, so `FitNames` cannot make room for it. The whole line is
				-- measured as it will be drawn and names are given up - ours first, keeping
				-- at least one, then the guild's - until it is inside the column.
				local note = assemble()
				while ruler and ruler(note) > NOTE_WIDTH do
					if memberFits > 1 then
						memberFits = memberFits - 1
					elseif guildFits > 0 then
						guildFits = guildFits - 1
					else
						break
					end
					note = assemble()
				end

				local spare = #everyone - memberFits
				local guildSpare = #guild - guildFits

				r.note:SetWidth(NOTE_WIDTH)
				r.note:SetText(note)

				------------------------------------------------------------------------
				-- Everybody, when a row is asked to show everybody
				--
				-- Rows rather than a taller row: the list hands out fixed-height frames
				-- from a pool and scrolls by their count, and one row of a different
				-- height would break both. It is the same unfolding the Guild tab does
				-- with a player's characters, for the same reason.
				------------------------------------------------------------------------

				local key = recipe.spellID or recipe.itemID or recipe.name
				-- Whatever the row could not hold, from either group, is the fold.
				local hidden = spare + guildSpare

				-- **What it is made of is a reason to open a row too**, which is how the
				-- materials reach this list at all: they will not fit on the row - eight
				-- pictures against a recipe, its own picture and four characters with their
				-- ranks - so they go on a line of their own underneath. Asked for 2026-09-12:
				-- *usiamo il metodo drill-down: click sulla ricetta, e appare una riga sotto
				-- con i materiali (a destra).*
				local madeOf = Family.Recipes:Reagents(recipe.spellID
					or (recipe.itemID and Family.Recipes:MadeBy(recipe.itemID)))

				if hidden > 0 or madeOf or UI.__openCrafters == key then
					r.expandKey = key
				end

				if UI.__openCrafters == key then
					local everybody = {}

					-- **From where the row stopped**, which is now a measurement and not
					-- a constant. Asked 2026-09-12: *nelle righe espanse vanno solo i
					-- crafters NON menzionati nella riga principale* - and the row above
					-- fits as many as it fits, so this is the only place that knows.
					for index = memberFits + 1, #recipe.members do
						local who = recipe.members[index]
						everybody[#everybody + 1] = { label = who.label or who.name,
							classFile = who.classFile, familyName = who.familyName,
							rank = who.rank, cooldown = who.cooldown }
					end

					for index = guildFits + 1, #(recipe.guild or {}) do
						local who = recipe.guild[index]
						local character = tostring(who.name or who.key or "?")
						everybody[#everybody + 1] = {
							label = character:match("^([^%-]+)") or character,
							guild = true, at = who.at, cooldown = who.cooldown }
					end

					-- **As many to a line as the line will take, in the column the folded
					-- row uses.**
					--
					-- Asked for 2026-09-12 off a screenshot of six crafters on six lines:
					-- *per coerenza grafica basterebbero delle righe ciascuna con un elenco
					-- di nomi come la principale.* Six names down the left of an otherwise
					-- empty block is a lot of screen for a list the folded row fits four of
					-- on one line - and it does not line up with anything.
					--
					-- **And measured rather than counted**, reported the same day: a fixed
					-- four is a rule about a name length nobody has, and a borrowed family's
					-- crafter carries the family name with them. *Su ogni riga ci vanno
					-- tanti nomi quanti al massimo ce ne possono stare.*
					--
					-- No overflow marker here, because nothing overflows: this is the fold
					-- already opened, and it runs onto as many lines as the names need.
					local decorated = {}
					for _, who in ipairs(everybody) do
						-- Ours by their class, the guild's left as they were: a
						-- guildmate arrives with no class recorded, and colouring
						-- them by a class nobody knows would paint every one of
						-- them white - which reads as a claim rather than as the
						-- absence of one.
						local shown = tostring(who.label or "?")
						if not who.guild then
							shown = UI:ClassMarkup(who.classFile) .. shown .. "|r"
						end

						-- And whose, on the unfolded line as on the folded one. A
						-- character that reads as ours in one and theirs in the
						-- other is worse than one that reads as theirs in neither.
						if who.familyName then
							shown = string.format(L["%s |cff9d9d9dof %s|r"], shown,
								tostring(who.familyName))
						end

						if who.rank then
							shown = shown .. string.format(" |cff888888%d|r", who.rank)
						end

						-- **The guild marker goes on the name now.** It was the note
						-- column's job while a line was one person; several to a line,
						-- the column is the names and there is nowhere else for it to
						-- go. It still has to be said: it decides whether you whisper
						-- somebody or log in as them.
						if who.guild then
							shown = shown .. L[" |cff66bbff(guild)|r"]
						end

						-- A cooldown outranks everything else about a name, as it
						-- does on the tooltip and for the same reason: which
						-- guildmate to ask about a transmute is decided by whose
						-- is up and by nothing else (§4.5). Inline for the same
						-- reason the guild marker is.
						if who.cooldown then
							shown = shown .. " " .. (who.cooldown.ready
								and L["|cff40bf40ready now|r"]
								or string.format(L["|cffff8040ready %s|r"],
									UI:In(who.cooldown.readyAt)))
						end

						decorated[#decorated + 1] = shown
					end

					local at = 1
					while at <= #decorated do
						used = used + 1
						local line = row(used)
						line:SetPoint("TOPLEFT", 0, -y)
						line:SetPoint("TOPRIGHT", 0, -y)
						line:SetHeight(ROW)
						line:Show()
						y = y + ROW

						line.spellID, line.itemID = nil, nil
						line.memberKey, line.profession, line.recipeName = nil, nil, nil
						line.canOpen, line.expandKey = false, nil
						line.fallback = nil
						line.icon:SetTexture(nil)
						line.text:SetText("")
						showMaterials(line, nil)

						line.note:SetWidth(NOTE_WIDTH)

						-- Measured against this line's own font string, so a line of
						-- long names holds fewer than a line of short ones - which is
						-- the whole of what was asked for.
						local rest = {}
						for index = at, #decorated do rest[#rest + 1] = decorated[index] end

						local takes = UI:FitNames(rest, NOTE_WIDTH,
							UI:WidthRuler(line.note), nil)

						local said = {}
						for index = 1, takes do said[index] = rest[index] end
						at = at + takes

						line.note:SetText(table.concat(said, ", "))
					end

					-- **The materials last**, which is Alberto's ordering and not the one
					-- written first: *se l'elenco dei crafters e accorciato, allora dobbiamo
					-- anzitutto finire l'elenco dei crafters, e poi inserire la riga dei
					-- materiali.* Opening a row is finishing a sentence the row started -
					-- four names and a **+9** - so the nine come first and anything else
					-- after them. Put above, the materials interrupted the list they were
					-- not part of.
					if madeOf then
						used = used + 1
						local line = row(used)
						line:SetPoint("TOPLEFT", 0, -y)
						line:SetPoint("TOPRIGHT", 0, -y)
						line:SetHeight(ROW)
						line:Show()
						y = y + ROW

						line.spellID, line.itemID = nil, nil
						line.memberKey, line.profession, line.recipeName = nil, nil, nil
						line.canOpen, line.expandKey = false, nil
						line.fallback = nil
						line.icon:SetTexture(nil)
						line.note:SetText("")

						-- Hard against the right-hand edge: this line carries nothing
						-- else, so there is no column to keep clear of.
						showMaterials(line, recipe)
						line.text:SetWidth(math.max(60,
							UI:ListWidth(scroll) - ROW - 20 - MATERIAL_ROOM))
						line.text:SetText("        " .. L["|cff66bbffMade with|r"])
					end
				end
			end

			for index = used + 1, #rows do rows[index]:Hide() end
			list:SetHeight(math.max(y, 1))

			-- Whether the guild was searched as well, said rather than left to be noticed.
			--
			-- The box is labelled "whole family" and it is now also asking the guild, which
			-- nobody would guess from a row that happens to have a guild group on it - and
			-- somebody who has never switched guild share on has no way at all to learn that
			-- the box could be answering with more than it is.
			local guildOn = Family.Guild and Family.Guild:Enabled()

			status:SetText(#found > 0
				and string.format(guildOn
					and (#found == 1
						and L["|cffffd700%d|r recipe named like \"%s\", and who in your "
							.. "family or your guild can make it"]
						or L["|cffffd700%d|r recipes named like \"%s\", and who in your "
							.. "family or your guild can make each"])
					or (#found == 1
						and L["|cffffd700%d|r recipe named like \"%s\", and who can make it"]
						or L["|cffffd700%d|r recipes named like \"%s\", and who can make "
							.. "each"]),
					#found, needle)
				or string.format(guildOn
					and L["|cff9d9d9dNobody in the family or the guild knows a recipe named "
						.. "like \"%s\".|r"]
					or L["|cff9d9d9dNobody in the family knows a recipe named like \"%s\". "
						.. "|cff888888Guild share, in Options, searches your guild too.|r|r"],
					needle))
			return
		end

		picker:Show()
		sortBar:Show()
		sortNote:Show()
		for _, entry in ipairs(rows) do entry.note:SetWidth(150) end

		if not member then
			status:SetText(L["|cff9d9d9dNo member has any profession recorded yet.|r"])
			setOmitted(nil)
			list:SetHeight(1)
			return
		end

		local skills = member.meta.skills or {}
		local payload = UI:Payload(member.key) or {}
		local stored = payload.professions or {}

		-- Records made before professions were keyed by identity are filed under a word.
		-- Resolved here so their recipes are found: the alternative is telling somebody a
		-- profession was never opened, or was written in another language, while holding
		-- every one of its recipes (L-015).
		--
		-- **Into a table of the panel's own, never into the record.** This added each id beside
		-- its word inside the member's payload, which is the table the database holds: the next
		-- bag scan wrote the whole payload back and the alias went to disk with it. Found on
		-- 2026-09-13 by the harness check that holds every record to its last write (L-096).
		do
			local resolved
			for key, record in pairs(stored) do
				local id = type(key) == "string" and Family:SkillLineFor(key)
				if id and not stored[id] then
					resolved = resolved or {}
					resolved[id] = record
				end
			end
			if resolved then
				local view = {}
				for key, record in pairs(stored) do view[key] = record end
				for id, record in pairs(resolved) do view[id] = record end
				stored = view
			end
		end

		-- **The profession tools and accessories** (Midnight, `docs/MIDNIGHT.md` §136), by the
		-- profession they belong to, read from the gear record where the scanner puts them.
		local equipment = payload.equipment or {}
		local gearOf = {}
		for _, profession in ipairs(equipment.professions or {}) do
			if profession.line and #(profession.slots or {}) > 0 then
				gearOf[profession.line] = profession.slots
			end
		end

		-- Only the professions there is something to look at.
		--
		-- Herbalism, skinning and fishing make nothing, and a button leading to an empty list
		-- costs a click every time somebody tries it to find that out again. That a member has
		-- them, and how far they have taken them, is the summary's business - it says so in
		-- one line per member, which is where that question is actually asked.
		--
		-- "Opened and listed nothing" and "never opened" remain two different facts (§2.2)
		-- and Family can only tell them apart by having seen the window, so the ones left out
		-- are named below with whichever of the two they are.
		--
		-- **Said as what was seen, not as what it means.** This bucket used to read "makes
		-- nothing", which is a claim about the character; what Family actually knows is that
		-- the window was open and the client listed no rows. Those are the same for
		-- herbalism and very much not the same for alchemy behind an addon that filters the
		-- window - and reading the second as the first is what sent somebody looking for a
		-- fault in Family for an evening.
		local ordered, listedNothing, notOpened = {}, {}, {}
		local hasNoWindow = {}

		-- There used to be a third thing that could be true of a profession here: recorded
		-- under another language's word, and so unmatchable. Professions are keyed by
		-- identity now and records filed under a word are resolved above, so the case
		-- cannot arise - and while it still could, the flag was a property of the whole
		-- member rather than of one profession, which had it announcing that fishing had
		-- been "recorded in another language" because something else had been.

		for id, skill in pairs(skills) do
			local record = stored[id]
			local name = Family:ProfessionName(id, skill.name)

			-- A class skill is not one of the three things this loop can say about a
			-- profession. Lockpicking has a rank and makes nothing, so it has no window to
			-- have opened - and the bucket it would otherwise fall into announces that it
			-- was never opened, which is a claim about a window that does not exist. This
			-- panel is about what a member can make; the rank is on the summary, where the
			-- question is *who has it*.
			--
			-- And a weapon skill is not a profession at all. The game's own windows keep
			-- three lists - Professions, Secondary Skills and Weapon Skills - and swords
			-- are in the third; this panel is the first two. Without this line every
			-- character would announce eighteen weapons as professions never opened.
			-- **And riding is not a profession either.** It has a rank and a maximum
			-- and no window anywhere, so it fell into the bucket below and announced
			-- that *Ram Riding* had never been opened - a claim about a window that
			-- does not exist, which is the same fault the class-skill line above
			-- fixes. Reported from play 2026-09-06, from a screenshot of that line.
			if skill.weapon or Family:IsRidingSkill(id) then
				-- nothing here, on purpose
			elseif id == ARCHAEOLOGY and member.meta and member.meta.archaeologySeen then
				-- **Archaeology has lines of its own** (backlog 104, Alberto 2026-09-27: *the
				-- details under the Professions panel*): the races, their fragments and
				-- projects, and the artifacts solved, drawn where recipes would be.
				ordered[#ordered + 1] = { name = name, id = id, skill = skill }
			elseif record and record.recipes and #record.recipes > 0 then
				ordered[#ordered + 1] = { name = name, id = id, skill = skill }
			elseif gearOf[id] then
				-- **A profession with tools and accessories has a page for them**, recipes
				-- or none, as Archaeology has (Alberto 2026-09-28: *the fact that we did
				-- this for archaeology is decisive*). Herbalism's page is its gear.
				ordered[#ordered + 1] = { name = name, id = id, skill = skill }
			elseif skill.rank and not Family:ProfessionMakes(id) then
				-- **The ones with nothing to open.** Herbalism, skinning, fishing
				-- and a rogue's lockpicking have a rank and a maximum and no window
				-- anywhere, so both buckets below are wrong about them: they were
				-- never opened because there is nothing to open, and saying *never
				-- opened* is a claim about the client rather than about the record.
				--
				-- Alberto asked for lockpicking to be said here and then pointed out
				-- that herbalism and skinning are the same case, which they are - so
				-- this is asked of the shipped table rather than of `skill.class`.
				-- **Mining is deliberately not one of them**: its window is
				-- Smelting's, and the table says so because Smelting's recipes are
				-- filed under Mining.
				--
				-- Guarded on the rank, which is what separates these from a death
				-- knight's runeforging - a window full of things to make and no
				-- skill anywhere, which belongs in the list proper.
				hasNoWindow[#hasNoWindow + 1] = name
			elseif record and record.recipes then
				listedNothing[#listedNothing + 1] = name
			else
				notOpened[#notOpened + 1] = name
			end
		end

		-- Primaries first, then the secondaries, each alphabetical - the same order the
		-- summary uses, so the two do not disagree about what comes first.
		table.sort(ordered, function(a, b)
			local aSecond, bSecond = a.skill.secondary or false, b.skill.secondary or false
			if aSecond ~= bSecond then return bSecond end
			return a.name < b.name
		end)
		table.sort(listedNothing)
		table.sort(notOpened)
		table.sort(hasNoWindow)

		local left = {}
		-- First, because it is the only one of the three that is not a gap. The other two
		-- say what Family has failed to read; this one says what there is nothing to read.
		if #hasNoWindow > 0 then
			left[#left + 1] = string.format(L["%s: nothing to make, so nothing to list"],
				table.concat(hasNoWindow, ", "))
		end
		if #listedNothing > 0 then
			left[#left + 1] = string.format(L["%s opened, and listed nothing"],
				table.concat(listedNothing, ", "))
		end
		if #notOpened > 0 then
			left[#left + 1] = string.format(L["%s never opened"],
				table.concat(notOpened, ", "))
		end

		local omitted = #left > 0 and string.format(L["Not listed: %s.  Summary / Professions "
			.. "has every profession and its level."], table.concat(left, "; ")) or nil

		-- Said where somebody can act on it. Gathering professions list nothing because they
		-- make nothing, and that is unremarkable; a crafting profession that lists nothing is
		-- almost always another addon standing in front of the window, and naming the
		-- likeliest cause beside the symptom is the difference between a diagnosis and a
		-- puzzle.
		if omitted and #listedNothing > 0 then
			omitted = omitted .. "  " .. L["A profession that makes things and lists nothing "
				.. "is usually another addon filtering or replacing that window - open it "
				.. "again with those switched off."]
		end

		-- **And a word about why this window is slow the first time**, above whatever else
		-- the line is saying.
		--
		-- Family walks the family once after login, asking the client what every recorded
		-- recipe is called, and until that walk reaches a member their window is the thing
		-- that pays for it - which is the hourglass Alberto reported, on the first login
		-- after a patch and on no other. Said here rather than only in the chat frame
		-- because this is where somebody is waiting and looking.
		--
		-- It cannot be drawn *during* the wait - nothing can, that is what a blocked client
		-- means, and it is why the first version of this notice was refused. It is drawn
		-- for as long as the walk is unfinished, which is the window either side of it.
		local left = UI:RecipeWarmUpLeft()
		if left and left > 0 then
			local warning = string.format(L["|cffffaa00Still reading what %d characters' "
				.. "recipes are called - this window may pause the first time you open "
				.. "it. It will not after that.|r"], left)
			omitted = omitted and (warning .. "  " .. omitted) or warning
		end

		setOmitted(omitted)

		if #ordered == 0 then
			status:SetText(next(skills)
				and L["|cff9d9d9dNothing this member has recorded makes anything.|r"]
				or L["|cff9d9d9dNothing recorded for this member.|r"])
			skillBar:SetHeight(1)
			list:SetHeight(1)
			return
		end

		local listed = {}
		for _, entry in ipairs(ordered) do listed[entry.id] = true end
		if not chosen or not listed[chosen] then chosen = ordered[1].id end

		-- Wrapped rather than run off the edge. Eight professions is normal - two primary,
		-- three secondary, and whatever else the class was given - and the ninth used to
		-- be drawn somewhere nobody could click it.
		local perRow = math.max(math.floor(scroll:GetWidth() / SKILL_STEP), 1)
		local barRows = math.ceil(#ordered / perRow)
		skillBar:SetHeight(barRows * 24)

		local x = 0
		for index, entry in ipairs(ordered) do
			local button = skillButton(index)
			local column = (index - 1) % perRow
			local line = math.floor((index - 1) / perRow)
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", column * SKILL_STEP, -(line * 24))
			local rank = rankText(entry.skill)
			button:SetText(rank and string.format("%s %d", entry.name, entry.skill.rank)
				or entry.name)

			-- A profession the client gave no picture for keeps its label centred, exactly
			-- as all of them did before. Holding the inset open for a picture that is never
			-- coming would push every label sideways for no visible reason, on the clients
			-- that have no such call at all.
			local picture = entry.skill and entry.skill.icon
			button.icon:SetShown(picture and true or false)
			if picture then button.icon:SetTexture(picture) end

			if button.label then
				button.label:ClearAllPoints()
				if picture then
					button.label:SetPoint("LEFT", SKILL_INSET, 0)
					button.label:SetWidth(SKILL_W - SKILL_INSET - 4)
					button.label:SetJustifyH("LEFT")
				else
					button.label:SetPoint("CENTER")
					button.label:SetWidth(SKILL_W - 8)
					button.label:SetJustifyH("CENTER")
				end
				if button.label.SetWordWrap then button.label:SetWordWrap(false) end
			end
			UI:MarkSelected(button, entry.id == chosen)

			-- Clicking it opens that profession, where this is the member being played
			-- and Family has seen the window once and so knows what opens it.
			local record = stored[entry.id]
			-- **Kept rather than dropped**, because arming answers false in silence - out
			-- of combat, on a frame with no `SetAttribute` - and a button that was never
			-- armed looks exactly like one that was armed and did nothing. Backlog 61.
			button.__armed = armButton(button, member.key == Family:CurrentMember()
				and record and record.openWith or nil)

			-- PostClick, never OnClick: see armButton above. This button's OnClick belongs
			-- to the game, and taking it was why clicking a profession opened nothing.
			button:SetScript("PostClick", function(self)
				toldAboutClick(self, record)

				-- **Opened from here, by hand.** Backlog 61, and every reading it took to
				-- get to this line said the button was already right: armed, genuinely
				-- protected, carrying the game's own `SecureActionButton_OnClick`, with
				-- `type` spell and the profession's own word in `spell`, out of combat, no
				-- unit in the way. And clicking it opened nothing.
				--
				-- The same `CastSpellByName` typed into a macro does open it, and measured
				-- from inside this very click on Burning Crusade 2026-09-11 it opens it too:
				-- *cast Leatherworking, callWorked true, windowNow Leatherworking*, on the
				-- exact profession that was reported as broken. So the secure attributes are
				-- kept - a build that honours them goes on honouring them, and this is a
				-- second way of asking rather than a replacement - and the window is asked
				-- for here as well.
				--
				-- Only for the member being played and only where Family knows the word: the
				-- same two conditions arming has, because a cast for somebody else's
				-- character would open this player's own window under another name.
				-- And only where the client lets an addon cast at all: Midnight answers this call
				-- with a dialog telling the player Family was blocked (`addonCasts`).
				--
				-- **Where it does not, the window is asked for by the profession's line.** On
				-- Midnight the secure attributes alone open nothing - Deiana's Cooking, armed
				-- *spell Cooking*, protected, the game's own OnClick - and
				-- `C_TradeSkillUI.OpenTradeSkill(185)` from a `/run`, which is addon code as
				-- much as this is, opened Cooking with no dialog (`docs/MIDNIGHT.md` §132). The
				-- button's id is that line. The same two conditions as the cast.
				local word = member.key == Family:CurrentMember()
					and record and record.openWith or nil
				if word and Family.Capabilities:Has("addonCasts") then
					Family:TryCall(_G.CastSpellByName, word)
				elseif word then
					Family:TryCall((_G.C_TradeSkillUI or {}).OpenTradeSkill, entry.id)
				end

				chosen = entry.id
				-- A recipe name typed for one profession means nothing in the next,
				-- and an empty list reads as missing data rather than as a filter.
				search:SetText("")
				-- And whatever was unfolded, folded - including when this is the
				-- profession already chosen, which is how somebody asks for the page
				-- back. Asked for from play; `Window.lua` carries the rule.
				UI:FoldEverything()
				frame:Refresh()
			end)
			button:Show()
		end

		-- **Archaeology's page**: one line per race with anything in it - fragments against the
		-- project's cost, and the project - and under it the artifacts solved, with when first
		-- and how often. Read from the scan (`Scanners/Archaeology.lua`), not from any window.
		if chosen == ARCHAEOLOGY then
			local races = member.meta.archaeology or {}
			local solvedBy, total = {}, 0
			for _, artifact in ipairs((UI:Payload(member.key) or {}).archaeologySolved or {}) do
				solvedBy[artifact.race] = solvedBy[artifact.race] or {}
				table.insert(solvedBy[artifact.race], artifact)
				total = total + 1
			end
			local archSkill = skills[chosen]
			status:SetText(#races == 0
				and L["|cff9d9d9dThis character has not dug anything up yet.|r"]
				or string.format("|cffffd700%s|r %s   |cff888888|||r   %s",
					Family:ProfessionName(chosen, archSkill.name), rankText(archSkill) or "",
					string.format(L["%d races, %d artifacts solved"], #races, total)))

			local needle = (search:GetText() or ""):lower()
			local function wanted(text)
				return needle == "" or (type(text) == "string"
					and text:lower():find(needle, 1, true) ~= nil)
			end

			local used, y = 0, 0
			list:SetWidth(UI:ListWidth(scroll))
			local function line(text, note, icon)
				used = used + 1
				local r = row(used)
				r:SetPoint("TOPLEFT", 0, -y)
				r:SetPoint("TOPRIGHT", 0, -y)
				r:Show()
				y = y + ROW
				r.text:SetText(text)
				r.note:SetText(note or "")
				showMaterials(r, {})
				r.text:SetWidth(math.max(60, UI:ListWidth(scroll) - ROW - 20
					- MATERIAL_INSET_BARE - NOTE_ROOM - NOTE_GAP))
				r.spellID, r.itemID = nil, nil
				r.memberKey, r.profession, r.recipeName = member.key, chosen, nil
				r.waiting:SetShown(false)
				r.canOpen, r.announce = false, nil
				r.fallback = { { text } }
				r.icon:SetTexture(icon)
				r.toggleRace = nil
				return r
			end

			for _, race in ipairs(races) do
				local artifacts = solvedBy[race.race] or {}
				local keep = wanted(race.name) or wanted(race.project)
				for _, artifact in ipairs(artifacts) do
					if wanted(artifact.name) then keep = true end
				end
				-- Alberto, 2026-09-27: *a list of races, and under each race the ongoing
				-- project and the complete artifacts history* - and, seen in the game the
				-- same day, *races start collapsed, with a + to hint at the drilldown, except
				-- for the single line of the current project*. So the project always shows,
				-- and the history waits for a click on the race; a filter opens them all.
				if keep then
					UI.__openRaces = UI.__openRaces or {}
					local open = needle ~= "" or UI.__openRaces[race.race] == true
					local heading = line(string.format("|cff88bbff%s %s|r",
						(#artifacts > 0) and (open and "-" or "+") or " ", tostring(race.name)),
						race.cap and string.format("|cff888888%d / %d|r", race.fragments,
							race.cap) or tostring(race.fragments), race.icon)
					if #artifacts > 0 then heading.toggleRace = race.race end
					if race.project then
						line("  |cffffd700" .. race.project .. "|r",
							race.need and string.format("%d / %d", race.fragments, race.need),
							race.projectIcon)
					end
					for _, artifact in ipairs(open and artifacts or {}) do
						line("  " .. tostring(artifact.name),
							artifact.count and artifact.count > 1
								and ("|cff888888x" .. artifact.count .. "|r")
								or (artifact.firstAt and ("|cff888888" .. string.format(
									L["first solved %s"], UI:Ago(artifact.firstAt)) .. "|r")),
							artifact.icon)
					end
				end
			end

			for index = used + 1, #rows do rows[index]:Hide() end
			list:SetHeight(math.max(y, 1))
			return
		end

		-- Whatever is chosen has recipes or a profession's gear: that is what got it a button.
		local skill = skills[chosen]
		local record = stored[chosen] or {}
		local recipes = record.recipes or {}

		local needle = (search:GetText() or ""):lower()

		local shown, counts = {}, {}
		for _, recipe in ipairs(recipes) do
			-- Matched against the name on screen and against the one that was recorded.
			-- A family holds lists read on other people's clients, and somebody searching
			-- in their own language should not be shown fewer of them than somebody
			-- searching in the language the list happened to be written in.
			local name = (Family.Names:Recipe(recipe, nil, nil, record.locale)
				or ""):lower()
			local was = (recipe.name or ""):lower()
			if needle == "" or name:find(needle, 1, true) or was:find(needle, 1, true) then
				shown[#shown + 1] = recipe
			end
			local key = recipe.difficulty or "trivial"
			counts[key] = (counts[key] or 0) + 1
		end

		table.sort(shown, order.sort)

		-- By expansion line and category where the record has lines; `before` names the
		-- headings drawn above a recipe, and is empty where the list stays flat.
		local grouped, before, after = groupByLine(shown, record, UI.__openLines, needle ~= "")
		shown, before, after = grouped or shown, before or {}, after or {}

		layOutSort(sortRow, familySortRow)
		markSort(ORDERS, order)

		local breakdown = {}
		for key, entry in pairs(DIFFICULTY) do
			if counts[key] then
				breakdown[#breakdown + 1] = { order = entry.order,
					text = entry.colour .. counts[key] .. " " .. entry.label .. "|r" }
			end
		end
		table.sort(breakdown, function(a, b) return a.order < b.order end)

		local pieces = {}
		for _, entry in ipairs(breakdown) do pieces[#pieces + 1] = entry.text end

		-- The line the rank is, where the profession comes in lines: with every line listed
		-- below with its own rank, *Engineering 55/180* reads as the whole profession's.
		local shownProfession = Family:ProfessionName(chosen, skill.name)
		for _, line in ipairs(record.lines or {}) do
			if type(line) == "table" and line.current then
				shownProfession = Family:ProfessionName(line.id, line.name)
			end
		end

		-- A page that is only gear says why there are no recipes under it, in the sentence the
		-- line under the bar uses for a profession it leaves out.
		if #recipes == 0 then
			status:SetText(string.format("|cff9d9d9d%s|r   |cff888888|||r   %s",
				string.format(not Family:ProfessionMakes(chosen)
					and L["%s: nothing to make, so nothing to list"]
					or record.recipes and L["%s opened, and listed nothing"]
					or L["%s never opened"], shownProfession),
				rankText(skill) or ""))
		else
			status:SetText(string.format(L["|cffffd700%s|r %s   |cff888888|||r   %d recipes  %s"
				.. "   |cff888888|||r   seen %s"],
				shownProfession, rankText(skill) or "", #recipes,
				table.concat(pieces, "  "), UI:Ago(record.recipesSeen)))
		end

		local used, y = 0, 0
		list:SetWidth(UI:ListWidth(scroll))

		-- What was drawn as headings, in order, so a check can read the page.
		local headed = {}
		UI.__professionHeadings = headed

		local function place(entry)
			local h = heading(#headed + 1)
			h:SetPoint("TOPLEFT", 0, -y)
			h:SetPoint("TOPRIGHT", 0, -y)
			h.text:SetText(entry.text)
			h.line = entry.line
			h:Show()
			headed[#headed + 1] = entry.text
			y = y + ROW
		end

		-- **Its tools and accessories first**, in the game's order - the tool, then the
		-- accessories. With something in the box, the strip stays while a piece's name matches.
		local worn = equipment.worn or {}
		local gearSlots = gearOf[chosen] or {}
		local gearShown = #gearSlots > 0
		if gearShown and needle ~= "" then
			gearShown = false
			for _, slot in ipairs(gearSlots) do
				local name = worn[slot] and Family.Names:Item(worn[slot].id)
				if name and name:lower():find(needle, 1, true) then gearShown = true end
			end
		end
		if gearShown then
			gearStrip:ClearAllPoints()
			gearStrip:SetPoint("TOPLEFT", 0, -y)
			gearStrip:SetPoint("TOPRIGHT", 0, -y)
			gearStrip:Show()
			y = y + ROW
			for index, slot in ipairs(gearSlots) do
				local item, box = worn[slot], gearBox(index)
				box:Show()
				local name = item and Family.Names:Item(item.id, "professions", function()
					if frame:IsShown() then frame:Refresh() end
				end)
				box.gearLink = item and item.item
				box.lines = { { name or L["|cff9d9d9dempty|r"] } }
				box.icon:SetTexture(item and Family:ItemIcon(item.id) or nil)
				box.level:SetText(item and item.itemLevel
					and ("|cffffd700" .. item.itemLevel .. "|r") or "")
				local quality = item and select(3, Family:ItemInfo(item.id))
				local colour = quality and _G.ITEM_QUALITY_COLORS
					and _G.ITEM_QUALITY_COLORS[quality]
				if colour then
					box.border:SetColorTexture(colour.r, colour.g, colour.b, 0.7)
				else
					box.border:SetColorTexture(1, 1, 1, 0.08)
				end
			end
		end

		for _, recipe in ipairs(shown) do
			for _, entry in ipairs(before[recipe] or {}) do place(entry) end

			used = used + 1
			local r = row(used)
			r:SetPoint("TOPLEFT", 0, -y)
			r:SetPoint("TOPRIGHT", 0, -y)
			r:Show()
			y = y + ROW

			-- Asked for by id, and the row draws itself again when the client answers -
			-- the same arrangement every other list of items here has.
			local shownName = Family.Names:Recipe(recipe, "professions", function()
				if frame:IsShown() then frame:Refresh() end
			end, record.locale)

			local style = DIFFICULTY[recipe.difficulty] or { colour = "|cffdddddd" }
			-- The rank, where the recipe comes in ranks: the game's own window draws it as stars,
			-- and without it three rows of one name read as a list that repeats (§59).
			local rank = recipe.ranks and string.format(" |cff888888%d/%d|r", recipe.rank or 1,
				recipe.ranks) or ""
			r.text:SetText(style.colour .. (shownName or "?") .. "|r" .. rank)

			-- The name gives up the room the materials take, and takes it back on a recipe
			-- that has none - an enchant applied to something makes no item and lists no
			-- strip, and a name cut short to leave space for nothing is a name cut short.
			-- **The note is worked out before the strip is placed**, because where the strip
			-- goes depends on whether there is one. A cooldown outranks how many can be made:
			-- a transmute you cannot do for another six hours is not one you can make,
			-- whatever the reagents say.
			local note = ""
			if recipe.readyAt and recipe.readyAt > time() then
				note = string.format(L["|cffff8040ready %s|r"], UI:In(recipe.readyAt))
			elseif recipe.readyAt then
				note = L["|cff40bf40ready now|r"]
			else
				-- Worked out from what this character holds, not read off the client's window.
				-- The spell where the record has one and, where it has only the product, the
				-- spell that makes it - the same pair the materials strip beside it uses.
				local spell = recipe.spellID
					or (recipe.itemID and Family.Recipes:MadeBy(recipe.itemID))
				local times = spell and Family.Recipes:CanMake(member.key, spell)
				if times and times > 0 then
					note = string.format(L["|cff40bf40can make %s|r"], times)
				end
			end
			r.note:SetText(note)

			local hasMaterials = showMaterials(r, recipe)

			-- A floor, because the strip grew to the size of the recipe's own picture and a
			-- narrow window can now ask for a negative width - which the client takes as
			-- *as wide as the text needs* and draws straight through everything to its right.
			-- The same room as before, only in a different order: the strip's, then the note's.
			r.text:SetWidth(math.max(60, UI:ListWidth(scroll) - ROW - 20 - MATERIAL_INSET_BARE
				- (hasMaterials and MATERIAL_ROOM or 0)
				- (note ~= "" and (NOTE_ROOM + NOTE_GAP) or 0)))

			-- Whatever the client said this row's icon was, recorded at scan time. Failing
			-- that, the icon of the thing it makes - which is right for anything that
			-- makes an item and wrong for nothing, since an enchant that makes no item
			-- falls through to its own spell.
			r.spellID, r.itemID = recipe.spellID, recipe.itemID
			-- The name this client uses, not the one the list was recorded in: this is
			-- what a click matches against the open trade skill window, and that window
			-- answers in whatever language the client is running.
			r.memberKey, r.profession, r.recipeName = member.key, chosen, shownName

			-- Marked if this is the one waiting for a window, so that it is still findable
			-- after the mouse has gone to the profession button the message names.
			local waiting = UI:WaitingFor(member.key, chosen, shownName)
			r.waiting:SetShown(waiting)

			-- Armed only when there is something to cast and somebody to cast it, so a
			-- row about another member stays a picture of a recipe.
			-- Not armed - nothing in this list can be - but it is still worth knowing
			-- whether there is a window to open, because that decides whether a click
			-- with nothing open has anything to say for itself.
			r.canOpen = (member.key == Family:CurrentMember()) and record.openWith ~= nil
			r.announce = announceOpener

			-- For a recipe the client will describe neither way, which happens when its
			-- window has not been open since the client last loaded the spell.
			r.fallback = {
				{ shownName or "?" },
				{ chosen, style.label and ("|cff888888" .. style.label .. "|r") or "" },
			}

			r.icon:SetTexture(recipeIcon(recipe))

		end

		-- The shut lines after the last recipe drawn, which have none of their own to go above.
		for _, entry in ipairs(after) do place(entry) end

		for index = used + 1, #rows do rows[index]:Hide() end
		list:SetHeight(math.max(y, 1))
	end
end

-- **Open this panel on a particular member's particular profession**, for anything that knows
-- both - the summary, where clicking a profession is the obvious thing to try.
--
-- At the file's own scope, not inside the builder. A tab is built the first time it is looked at,
-- and this is called by a click on a *different* panel - so on a session where nobody had opened
-- Professions yet the function did not exist, and the click raised *attempt to call a nil value*
-- once per row it touched. Reported from play 2026-09-10, twenty-one times over.
--
-- `ShowTab` is what builds it, so the selection happens after that and only if the panel got as
-- far as registering itself.
--
-- **And it will not open on somebody else.** The picker behind this door lists only members with
-- a profession recorded, and `__selectProfession` walks that list, finds nothing, and refreshes
-- the panel anyway - on whoever was selected before, with nothing to say the click missed. No
-- caller could reach that until backlog 97 put an ALT-click on every Summary name, and most of
-- those names are characters who have never opened a profession window. So the member is looked
-- for first, the tab is not switched when they are not there, and the answer is returned so the
-- caller can say why nothing happened.
function UI:ShowProfessionFor(key, profession)
	if key ~= nil then
		local present = false
		for _, entry in ipairs(membersWithSkills()) do
			if entry.key == key then present = true break end
		end
		if not present then return false end
	end

	UI:ShowTab("professions")
	if UI.__selectProfession then UI.__selectProfession(key, profession) end
	return true
end

UI:RegisterTab("professions", L["Professions"], build)
