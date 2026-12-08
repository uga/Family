-- Family - an alt manager for World of Warcraft Classic
-- Copyright (C) 2026 Alberto Pittaluga
--
-- This program is free software: you can redistribute it and/or modify it under the
-- terms of the GNU General Public License as published by the Free Software
-- Foundation, either version 3 of the License, or (at your option) any later version.
-- See the LICENSE file at the root of this repository.

-- What a member possesses, drawn the way they carry it.
--
-- This was a list of names and it is now a set of bags, because a bag is not a list. Where a
-- thing sits in a bag is information - the potions are together, the third bag is the one
-- that is full, that stack of cloth has been there since Tuesday - and a sorted list of names
-- throws all of it away and gives back only alphabetical order, which nobody arranged.
--
-- So: every container in the order the game numbers them, each with its own icon, name and
-- capacity, and its slots in the order they really are, with quantities and nothing else.
-- What each thing is comes from the tooltip, exactly as it does in the game's own bags.
--
-- Mail and the auction house are drawn as containers too. They are not bags and they do not
-- pretend to be one - neither has slots in any real sense - but "where is that thing" is one
-- question, and answering it in two different shapes on the same panel would be answering it
-- twice.

local _, UI = ...

local Family = _G.Family
local L = Family.L

local SLOT = 32           -- twice the size of a list row's icon, which is what a bag looks like
local GAP = 4
local BLOCK_GAP = 10

local BACKPACK = 0
local BANK = _G.BANK_CONTAINER or -1
local KEYRING = _G.KEYRING_CONTAINER or -2

-- The first container id the bank's own bags use. The bank window itself is BANK, and the
-- bags bought to go in it start above the carried ones - so the first bank bag is container
-- five and is the player's "bank bag 1". Numbering them by their container id told somebody
-- their first bank bag was their fifth.
local FIRST_BANK_BAG = (_G.NUM_BAG_SLOTS or 4) + 1

--------------------------------------------------------------------------------------------

local function membersWithContents()
	return UI:EveryMember()
end

local function guildOf(meta)
	if not meta.guild or not meta.realm then return nil end
	local guilds = FamilyDB and FamilyDB.guilds
	if not guilds then return nil end
	return guilds[meta.guild .. "-" .. meta.realm]
end

-- The name of a container, in the client's own words wherever it has any. A bought bag is an
-- item and answers for itself; the backpack and the bank are the game's own globals.
-- The picture for a container that is not an item.
--
-- A bought bag answers for itself and needs nothing here. Everything else was drawn as a
-- backpack, which is a picture of the wrong thing for four of them - a mailbox is not a
-- rucksack, and a player looking for their keys is looking for keys.
--
-- The game's own files, so each is right in every language and on every client that has the
-- container at all: no client draws a guild bank tab and lacks a tabard to draw it with.
local CONTAINER_ICON = {
	keyring  = "Interface\\ContainerFrame\\KeyRing-Bag-Icon",
	mail     = "Interface\\Icons\\INV_Letter_15",
	auctions = "Interface\\Icons\\INV_Misc_Coin_02",
	guild    = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
	-- The bank's own window, which had no icon of its own and so fell through to the
	-- backpack button below - a vault drawn as a bag, on a panel whose whole idea is that
	-- where a thing sits is information. This is the game's own symbol for a bank: what the
	-- minimap draws when you track one. Confirmed rendering on all three clients before it
	-- was written here, because a texture path is the one thing in Family that cannot be
	-- probed (tools/FamilyIconSheet).
	bank     = "Interface\\MINIMAP\\TRACKING\\Banker",
	-- The Warband bank is a bank as well, drawn with the one bank picture already confirmed
	-- rather than a path nobody has seen render.
	warband  = "Interface\\MINIMAP\\TRACKING\\Banker",
	fallback = "Interface\\Buttons\\Button-Backpack-Up",
}

local function containerIcon(entry)
	if entry.where == "bags" and entry.bag == KEYRING then
		return CONTAINER_ICON.keyring
	end

	-- The bank's own window rather than a bag bought to go in it. Said before the item icon
	-- below, not after: the bags in the bank are drawn as the bags they are, and this one is
	-- not a bag at all.
	if entry.where == "bank" and entry.bag == BANK then
		return CONTAINER_ICON.bank
	end

	if entry.itemID then
		local icon = Family:ItemIcon(entry.itemID)
		if icon then return icon end
	end

	return CONTAINER_ICON[entry.where] or CONTAINER_ICON.fallback
end

local function containerName(entry, bag, where, onNamed)
	if where == "bags" and bag == BACKPACK then
		return _G.BACKPACK_TOOLTIP or L["Backpack"]
	end
	if where == "bags" and bag == KEYRING then
		return _G.KEYRING or L["Keyring"]
	end
	if where == "bank" and bag == BANK then
		return _G.BANK or L["Bank"]
	end

	-- A bank tab's own name, where the bank is tabs (Midnight): the item in its slot is the
	-- client's placeholder there, so the name comes first.
	if entry.name then return entry.name end

	-- **Asked for, not only looked up.** This read the name cache alone, which never asks the
	-- client: a bag whose item the client had not loaded this session - a bank bag on Era,
	-- whose bank had not been opened - was *Bank bag 1* for the whole session, while the
	-- picture beside it was the right one (Alberto, a Demon Hide Sack, 2026-10-04). Asked by
	-- id now, with the panel drawn again when the client answers, as the item cells are.
	if entry.itemID then
		local name, known = Family.Names:Item(entry.itemID, "contents.bag", onNamed)
		if known then return name end
	end

	if where == "bank" then
		return string.format(L["Bank bag %d"], bag - FIRST_BANK_BAG + 1)
	end
	return string.format(L["Bag %d"], bag)
end

--------------------------------------------------------------------------------------------
-- The containers of one member, in the order they are carried
--
-- Each is { where, bag, size, free, slots, itemID, special }, and mail and auctions arrive
-- in the same shape with a size that is however many things are in them - so one drawing
-- routine covers all four.
--------------------------------------------------------------------------------------------

local function containersOf(payload, meta)
	local blocks = {}

	local function addRange(source, where, first, last)
		if not source then return end

		local order = {}
		for bag in pairs(source) do
			if bag >= first and bag <= last then order[#order + 1] = bag end
		end
		table.sort(order)

		for _, bag in ipairs(order) do
			local entry = source[bag]
			blocks[#blocks + 1] = {
				where = where,
				bag = bag,
				size = entry.size,
				free = entry.free,
				special = entry.special,
				itemID = entry.itemID,
				name = entry.name,
				slots = entry.slots or {},
			}
		end
	end

	-- **What they are wearing, first**, because it is on the character rather than in anything
	-- and it is the block a reader looking at somebody's page glances at before the bags.
	--
	-- Packed into a dense row rather than drawn at slot numbers: this panel draws pictures of
	-- things, not a paper doll, and nineteen positions with six holes in them reads as a fault.
	-- Two rings of one id are two slots, which is what a count of what the family holds needs.
	--
	-- **Its picture is a real worn item's**, taken from the client with `GetItemIcon` rather
	-- than from a texture path written here: a path is the one thing in Family that cannot be
	-- probed, and the fallback below would draw a suit of armour as a backpack, which is the
	-- mistake the bank's own comment records. The chest where there is one, because it is the
	-- piece that reads as a person, and otherwise whatever is worn first.
	if payload and payload.equipment then
		local worn = payload.equipment.worn or {}
		local order, slots = {}, {}
		-- **Not the profession tools and accessories** (Midnight, `docs/MIDNIGHT.md` §136): Alberto,
		-- on the pack drawn at the end of this row, *it shouldn't*. They have their strip on the
		-- Professions panel; the family's search still finds them, which reads the index.
		for slot, item in pairs(worn) do
			if not item.profession then order[#order + 1] = slot end
		end
		table.sort(order)

		for index, slot in ipairs(order) do
			-- **The slot it is really in travels with it.** The row is packed dense so the
			-- block reads as a row of things rather than as a paper doll with holes in it -
			-- and without the real number there is nothing to point a tooltip at, which is
			-- what left a worn helm described by a link while the shield beside it in the
			-- bag was described by its slot.
			slots[index] = { id = worn[slot].id, count = 1, item = worn[slot].item,
				invSlot = slot }
		end

		if #order > 0 then
			local CHEST = _G.INVSLOT_CHEST or 5
			local face = worn[CHEST] and worn[CHEST].id or worn[order[1]].id

			blocks[#blocks + 1] = { where = "equipped", size = #order, slots = slots,
				free = 0, itemID = face, atlas = Family:RaceAtlas(meta) }
		end
	end

	-- **One block for every bag carried, and one for the bank and its bags** (backlog 85), where
	-- the Options switch asks for it. Alberto, 2026-09-15: the backpack and every carried bag as
	-- one continuous run of slots with the backpack's picture, titled *Bags*; the bank the same
	-- with the bank's picture, titled *Bank*; no boundary between the bags inside the run; the
	-- keyring kept as its own block. Every slot keeps the bag and the slot it is really in, so a
	-- tooltip still asks the client about that slot and a click still opens that bag.
	local function merge(from, where)
		if #blocks < from then return end
		local merged = { where = where, bag = where == "bank" and BANK or BACKPACK, merged = true,
			size = 0, free = 0, slots = {}, real = {} }
		for index = from, #blocks do
			local entry = blocks[index]
			for slot = 1, entry.size or 0 do
				merged.size = merged.size + 1
				merged.slots[merged.size] = entry.slots[slot]
				merged.real[merged.size] = { bag = entry.bag, slot = slot }
			end
			merged.free = merged.free + (entry.free or 0)
			blocks[index] = nil
		end
		blocks[from] = merged
	end
	local together = FamilyDB and FamilyDB.consolidateBags

	-- The carried bags first, then the keyring after them. The game numbers it below the
	-- backpack, but nobody thinks of their keys as the first thing they carry: it is a
	-- drawer at the end of the row, and it is drawn where it is thought of.
	local from = #blocks + 1
	addRange(payload and payload.bags, "bags", BACKPACK, 11)
	if together then merge(from, "bags") end
	addRange(payload and payload.bags, "bags", KEYRING, KEYRING)
	from = #blocks + 1
	addRange(payload and payload.bank and payload.bank.containers, "bank", BANK, 11)
	if together then merge(from, "bank") end

	-- Mail: one block, its attachments in the order the letters are in. Nothing is dropped
	-- for being an odd shape - a letter with three things on it is three slots.
	if payload and payload.mail then
		local slots, count, inPost = {}, 0, 0
		local live = Family.Mail:Live(payload.mail)

		for _, letter in ipairs(live) do
			if letter.inPost then inPost = inPost + 1 end
			for _, item in ipairs(letter.attachments or {}) do
				count = count + 1
				slots[count] = { id = item.id, count = item.count or 1,
					from = letter.sender, inPost = letter.inPost }
			end
		end

		if count > 0 then
			blocks[#blocks + 1] = { where = "mail", size = count, slots = slots,
				free = 0, count = #live, inPost = inPost }
		end
	end

	-- The auction house: what is still listed. What expired since the snapshot is gone and
	-- is not drawn as an empty slot, because it is not a slot at all (§2.2).
	if payload and payload.auctions then
		local selling = Family.Auctions:Live(payload.auctions)
		local slots = {}
		for index, entry in ipairs(selling) do
			slots[index] = { id = entry.id, count = entry.count or 1 }
		end

		if #selling > 0 then
			blocks[#blocks + 1] = { where = "auctions", size = #selling, slots = slots,
				free = 0 }
		end
	end

	local guild = guildOf(meta)
	if guild then
		local tabs = {}
		for tab in pairs(guild.tabs or {}) do tabs[#tabs + 1] = tab end
		table.sort(tabs)

		for _, tab in ipairs(tabs) do
			local contents = guild.tabs[tab]
			local held = 0
			for _ in pairs(contents.slots or {}) do held = held + 1 end

			-- A tab with anything in it is drawn at the whole of the tab, as a bag is: sized by
			-- its highest filled slot it stopped at the last thing in it, and looked like a
			-- tab of five (seen on Midnight 2026-09-27).
			local size = held > 0 and (_G.MAX_GUILDBANK_SLOTS_PER_TAB or 98) or 0

			-- A tab never read is kept, with its name, so the guild's bank is drawn whole;
			-- one read and empty is kept too, and they say which on the heading.
			blocks[#blocks + 1] = { where = "guild", bag = tab, size = size,
				free = size - held, slots = contents.slots or {}, name = contents.name,
				unseen = not contents.seen or nil, empty = contents.seen and held == 0 or nil }
		end
	end

	-- **The Warband bank, on every page of ours** (`docs/MIDNIGHT.md` §128): every character of
	-- the account reaches the same tabs, as a guild's members reach its bank - Alberto chose this
	-- over the whole-family view alone, 2026-09-27. Not on a linked family's member, whose account
	-- is not this one.
	local warband = FamilyDB and FamilyDB.warband
	local borrowed = meta and meta.key and Family.Wide and Family.Wide:Borrowed(meta.key)
	if warband and not borrowed then
		local tabs = {}
		for tab in pairs(warband.tabs or {}) do tabs[#tabs + 1] = tab end
		table.sort(tabs)
		for _, tab in ipairs(tabs) do
			local contents = warband.tabs[tab]
			blocks[#blocks + 1] = { where = "warband", bag = tab, size = contents.size or 0,
				free = contents.free or 0, slots = contents.slots or {}, name = contents.name }
		end
	end

	return blocks
end

--------------------------------------------------------------------------------------------
-- Opening the real thing
--
-- Only for the member being played, and only where there is something to open. A bag of
-- somebody else's is a picture, and clicking a picture of a bag cannot open it.
--------------------------------------------------------------------------------------------

-- Toggled rather than opened, and the decision made here rather than left to the client.
--
-- Opening a bag that is already open does nothing, which is indistinguishable from a click
-- that did not work. Handing the whole question to ToggleBag was no better: it answered
-- differently depending on which of several frames the game had put that bag in, so a click
-- opened, or closed, or did nothing, and there was no way to tell which from the outside.
--
-- IsBagOpen is the client's own answer to the only question that matters, so it is asked and
-- acted on. Where a client does not have it, a click opens and never closes, which is the
-- safe half of the behaviour rather than an unpredictable whole.
-- Which calls this client actually has is checked, not assumed.
--
-- OpenBag and CloseBag are written in the game's own Lua rather than built into the engine,
-- and that file is rewritten between expansions - so a client can perfectly well have
-- OpenBackpack and not OpenBag. That is exactly what "the backpack opens and nothing else
-- does" looked like, and TryCall could not tell anybody: a call that is missing and a call
-- that did nothing are both silence.
--
-- So each one is looked for before it is used, the routes are tried in order of how well
-- they aim, and where the client will say whether a bag is open that answer is read back
-- afterwards rather than the call being taken at its word.
local function have(name)
	return type(_G[name]) == "function"
end

local function showContainer(bag)
	-- The keyring has a window of its own where a client has one at all, and ToggleBag
	-- turns round and calls this - so calling both, as this once did, opened it and shut
	-- it again in the same click.
	if bag == KEYRING then
		if have("ToggleKeyRing") then
			Family:TryCall(ToggleKeyRing)
		else
			Family:TryCall(ToggleBag, bag)
		end
		return
	end

	-- nil, not false, on a client that will not say. The three are different: open, shut,
	-- and no way to find out - and the last one means every attempt below has to be the
	-- only attempt, because trying the next route blind would toggle twice and land back
	-- where it started.
	local known = have("IsBagOpen")
	local open = known and (Family:TryCall(IsBagOpen, bag) and true or false) or nil

	local function verified(expected)
		if not known then return true end
		return (Family:TryCall(IsBagOpen, bag) and true or false) == expected
	end

	if bag == BACKPACK and have("OpenBackpack") and have("CloseBackpack") then
		if open then
			Family:TryCall(CloseBackpack)
		else
			Family:TryCall(OpenBackpack)
		end
		return
	end

	if open and have("CloseBag") then
		Family:TryCall(CloseBag, bag)
		if verified(false) then return end
	elseif not open and have("OpenBag") then
		Family:TryCall(OpenBag, bag)
		if verified(true) then return end
	end

	-- Decides for itself which container frame that bag belongs in, which is why it is not
	-- the first choice, but it is on clients that have nothing better.
	if have("ToggleBag") then
		Family:TryCall(ToggleBag, bag)
		if verified(not open) then return end
	end

	-- Nothing bag-by-bag works here. Opening all of them is blunt and the wrong shape for a
	-- click that named one, but the item the player pointed at is on the screen afterwards,
	-- which is the thing they were actually asking for.
	if not open and have("OpenAllBags") then
		Family:TryCall(OpenAllBags)
	end
end

local function openContainer(block, memberKey)
	if memberKey ~= Family:CurrentMember() then return end

	if block.where == "bags" then
		showContainer(block.bag)
		return
	end

	-- The bank's own window has to be open for any of it to be reachable: its bags live
	-- inside it, and it can only be looked at while standing at one. The bank container
	-- itself is the window, so there is nothing to open for it.
	if block.where == "bank" and block.bag ~= BANK and Family.Bank:IsOpen() then
		showContainer(block.bag)
	end
end

--------------------------------------------------------------------------------------------

-- How much room the caption beside the sort buttons needs to be worth reading.
local NOTE_ROOM = 210

-- How tall the sort bar is when its caption fits on one line. It grows past this when the
-- caption wraps, which is a thing that depends on the language and not on us.
local SORT_ROW = 22

--------------------------------------------------------------------------------------------
-- The order the whole-family search comes back in
--
-- **Only that search.** Against one member this panel draws bags, and a bag already has an
-- order: the one the player put it in. Re-sorting somebody's backpack throws away the one
-- thing a bag says that a list does not, which is the whole reason this panel stopped being a
-- list of names.
--
-- Every line sorts on `sortWho`, which is a plain name, and never on what it shows: a label
-- carries colour codes and a realm, so sorting on it sorts on a pipe character first.
--
-- Each order is total, so that two runs of the same search draw the same page. An order that
-- stops at its first key leaves everything under it to `table.sort`'s own arrangement, which
-- is not one.
--------------------------------------------------------------------------------------------

-- The item id after its name, so that two different items sharing a word stay in two blocks
-- rather than interleaving. Grouping below cuts the sorted list into runs that share a key,
-- and a run can only be cut where the sort has already put the group together.
local function byItem(a, b)
	if a.itemName ~= b.itemName then return a.itemName < b.itemName end
	if a.itemKey ~= b.itemKey then return a.itemKey < b.itemKey end
	if a.count ~= b.count then return a.count > b.count end
	return a.sortWho < b.sortWho
end

-- **What each order writes once instead of on every line**, which is the shape asked for from
-- play 2026-09-06 and is the shape the notes under these buttons had been promising since they
-- were written: *by item, and under each of them whoever has the most* describes a block with a
-- heading, and the list under it was drawn flat, repeating the item on every line.
--
-- The columns keep their meanings whichever order is chosen - item, then who, then how many and
-- where - and grouping only stops a column repeating a value it has already said. Swapping what
-- the columns hold per order would be a second reading of a panel that has no headings to
-- explain itself with.
--
-- **Grouped on the key and never on the word.** Two characters of one name on two realms are
-- two characters (§2.1), and two items can share a name; grouping on what is drawn would put
-- either pair in one block.
local ORDERS = {
	{
		id = "item",
		label = L["Item"],
		note = L["By item, and under each of them whoever has the most."],
		sort = byItem,
		-- **The key and the column, said separately**, because they are two different
		-- facts and writing them as one literal made them a coupling nothing checked: the
		-- key is what a run is cut on and the column is what stops repeating itself, and a
		-- mutation that changed one silently turned the other off.
		group = { key = "itemKey", column = "item" },
	},
	{
		id = "who",
		label = L["Character"],
		note = L["By character, and under each of them what they are carrying."],
		sort = function(a, b)
			if a.sortWho ~= b.sortWho then return a.sortWho < b.sortWho end
			if a.whoKey ~= b.whoKey then return a.whoKey < b.whoKey end
			return byItem(a, b)
		end,
		group = { key = "whoKey", column = "who" },
	},
	{
		id = "many",
		label = L["How many"],
		note = L["Most first, wherever in the family they happen to be."],
		sort = function(a, b)
			if a.count ~= b.count then return a.count > b.count end
			if a.itemName ~= b.itemName then return a.itemName < b.itemName end
			return a.sortWho < b.sortWho
		end,
		-- Nothing. This order is deliberately not about item or character - "most first,
		-- wherever in the family they happen to be" - so there is no block to head, and
		-- every line says all three things.
	},
}

-- How many lines of a block are drawn before the rest fold away.
--
-- **The same number as the reputations list** - `UI.FACTION_PEOPLE` in `Character.lua` - because
-- that list is the model this shape was asked for by, and a reader who has learnt the fold on one
-- page should meet the same fold on the other. Written as five first, on the reasoning that the
-- item tooltip names five holders and a panel should not hide what a tooltip already says;
-- reported the same day with a screenshot of four holders and five holders both refusing to fold,
-- which is Alberto's call and the better one - the precedent that matters is the panel he pointed
-- at, not the tooltip. It was three until 2026-09-11 and is ten now.
-- See UI.CRAFTING_PEOPLE in Summary.lua for why this is ten rather than three.
-- Kept if something already set it, so a second load of this file does not put a layout
-- number back where it was: the harness drives the folds at three and the panels reload.
UI.BLOCK_LINES = UI.BLOCK_LINES or 10

-- The block whose lines are all showing, if any. On the panel rather than on a row, because
-- rows are pooled and a row would carry it into whatever is drawn next.
UI:OnFold("contents", function()
	UI.__openContents = nil
end)

local function build(frame)
	local blocks = {}          -- one drawn container each, reused between redraws
	local search

	local picker = UI:CreateMemberPicker(frame, 200, membersWithContents, function()
		if search then search:SetText("") end
		frame:Refresh()
	end)
	picker:SetPoint("TOPLEFT", 0, -2)

	-- Named, because a search box is the one control worth being able to reach from
	-- somewhere else - a macro, a test, or another addon.
	-- The label goes in front of the box rather than after it.
	--
	-- A caption to the right of the field it captions is read after the thing it was meant to
	-- explain, which is the wrong order for the one control here whose purpose is not obvious
	-- from looking at it. It also left the caption floating between this box and whatever came
	-- next, belonging to neither.
	-- The search box is anchored to this caption's right edge, so the caption's width is
	-- what places the box. Natural width, capped: long enough for the sentence in any of
	-- the five languages, and never long enough to push the box off the panel.
	local HINT_MAX = 200

	local hint = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("LEFT", picker, "RIGHT", 16, 0)
	hint:SetJustifyH("LEFT")
	hint:SetText(L["dim everything but"])
	hint:SetWidth(math.min(math.ceil(hint:GetStringWidth() or 0) + 2, HINT_MAX))

	search = CreateFrame("EditBox", "FamilyContentsSearch", frame, "InputBoxTemplate")
	search:SetPoint("LEFT", hint, "RIGHT", 10, 0)
	search:SetSize(200, 20)
	search:SetAutoFocus(false)
	UI:ReleaseFocusOnClick(search)
	search:SetScript("OnTextChanged", function() frame:Refresh() end)
	search:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)

	-- **Looks to learn and looks already known** (backlog 108), on a client with a collection:
	-- one switch each, beside the box and working with it - one member's slots dimmed, or the
	-- family's items listed. Each look was read by its holder, whose account the collection is.
	-- The box gives up fifty pixels to make the room. Built on every client and shown on those
	-- with a collection, at each redraw, so a check can drive both.
	local lookFilter = nil
	local lookButtons = {}
	do
		local previous = search
		for _, entry in ipairs({
			{ id = "need", label = L["Looks to learn"],
				tip = L["Items whose look this account has not collected yet"] },
			{ id = "have", label = L["Looks known"],
				tip = L["Items whose look this account already has: safe to sell for the look"] },
		}) do
			local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
			button:SetSize(90, 20)
			button:SetText(entry.label)
			UI:FitButton(button, 110)
			button.lookID = entry.id
			button:SetScript("OnClick", function()
				lookFilter = (lookFilter ~= entry.id) and entry.id or nil
				for _, other in ipairs(lookButtons) do
					UI:MarkSelected(other, other.lookID == lookFilter)
				end
				frame:Refresh()
			end)
			UI:AttachTooltip(button, function()
				return nil, nil, { { entry.label }, { "|cffffffff" .. entry.tip .. "|r" } }
			end)
			lookButtons[#lookButtons + 1] = button
			previous = button
		end
	end
	UI.__contentsLooks = lookButtons


	-- "Who has one of these" is a different question from "what is this member carrying",
	-- and it wants a different answer: a list, with a name against every line. Bags are the
	-- wrong shape for it - forty bags of five members drawn one after another is not a
	-- search result - so the panel changes shape rather than pretending one fits.
	-- The same control the Character panel uses for the same idea, in the same place: a
	-- button at the top right that holds itself highlighted while it is on. It was a tick
	-- box and a caption, which is a second visual language for a thing that already had one
	-- three panels away - and "the whole family" beside a small square reads as a setting
	-- rather than as the switch between two ways of looking that it actually is.
	local wholeFamily = false

	-- The member filters, which only mean anything while the panel is about everybody.
	local memberFilters = UI:CreateMemberFilters(frame, function() frame:Refresh() end)
	memberFilters:SetShown(false)

	-- Reachable, so that the harness can ask whether the row has an area and whether
	-- anything below it made room, and so that a `/run` can ask the same in the game.
	UI.__contentsFilters = memberFilters

	-- The order, and the buttons that choose it. Built like the professions panel's, because
	-- it is the same control answering the same question one panel over, and two ideas of a
	-- sort bar is one more than this addon needs.
	local order = ORDERS[1]

	local sortBar = CreateFrame("Frame", nil, frame)
	sortBar:SetHeight(SORT_ROW)

	local sortLabel = sortBar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	sortLabel:SetPoint("LEFT", 2, 0)
	sortLabel:SetText(L["|cffffd700Sort by|r"])

	local sortButtons, sortRow = {}, {}
	for _, entry in ipairs(ORDERS) do
		local button = CreateFrame("Button", nil, sortBar, "UIPanelButtonTemplate")
		button:SetHeight(20)
		button:SetText(entry.label)
		button:SetScript("OnClick", function()
			order = entry
			frame:Refresh()
		end)
		sortButtons[entry.id] = button
		sortRow[#sortRow + 1] = button
	end

	-- Placed after the caption and each button as wide as its own label, bounded by what the
	-- note beside them needs to stay readable. A row free to grow as far as its labels like
	-- is a row that pushes the note off the right-hand edge.
	local sortFrom = math.ceil(sortLabel:GetStringWidth() or 56) + 10
	local sortX = UI:LayOutRow(sortRow, 90, 4, sortFrom, nil,
		(UI.CONTENT_W or 740) - sortFrom - NOTE_ROOM)

	-- Parented to the panel rather than to the bar, because it is anchored across the bar's
	-- right-hand end - and therefore shown and hidden by hand beside it. The professions panel
	-- was caught leaving exactly this caption on screen after its buttons had gone.
	-- Given a width outright rather than anchored to both edges: the height it needs has to
	-- be asked for, and a font string cannot say how tall it will be until it knows how wide
	-- it may get.
	local sortNote = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	sortNote:SetPoint("LEFT", sortBar, "LEFT", sortX + 8, 0)
	sortNote:SetWidth(math.max(60, (UI.CONTENT_W or 740) - sortX - 16))
	sortNote:SetJustifyH("LEFT")

	-- TAB from the search box down into the level range, in the order they sit on the panel.
	UI:TabRing({ search, memberFilters.minBox, memberFilters.maxBox })

	-- The bar, its caption and its buttons, reachable together. A check drives the buttons
	-- rather than the variable behind them, because a button is what a player has.
	UI.__contentsSort = { bar = sortBar, note = sortNote, buttons = sortButtons }

	-- Reachable for the same reason the sort bar is: a check drives what a player drives, and
	-- the door a modified click comes through (`UI:SearchPossessions`) has to be seen to put
	-- the term where a player would have typed it.
	UI.__contentsSearch = search

	local everyone = CreateFrame("Button", "FamilyContentsEveryone", frame, "UIPanelButtonTemplate")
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

		-- Straight into the box on the way in. Across the family this panel has nothing
		-- to draw until something is typed, so the switch empties the screen and leaves
		-- the one thing left to do sitting in an unfocused box at the top - which reads
		-- as the panel having broken rather than as it waiting.
		if wholeFamily then search:SetFocus() else search:ClearFocus() end

		frame:Refresh()
	end)

	local status = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	status:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 2, -6)
	status:SetPoint("RIGHT", -8, 0)
	status:SetJustifyH("LEFT")
	-- Two lines - when things were seen, then what they are worth - and at the font's own
	-- spacing the descenders of the first touched the figures of the second (*ago* on the *0*
	-- below it, Alberto's screenshot on Mists, 2026-09-27). Two pixels part them.
	status:SetSpacing(2)
	UI.__contentsStatus = status

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", status, "BOTTOMLEFT", -2, -6)
	scroll:SetPoint("BOTTOMRIGHT", -26, 4)

	local list = CreateFrame("Frame", nil, scroll)
	list:SetSize(1, 1)
	scroll:SetScrollChild(list)
	UI:MakeScrollable(scroll)

	----------------------------------------------------------------------------------------
	-- One container, and the slots in it
	----------------------------------------------------------------------------------------

	local function slotButton(block, index)
		local existing = block.slots[index]
		if existing then return existing end

		local button = CreateFrame("Button", nil, block.frame)
		button:SetSize(SLOT, SLOT)

		button.border = button:CreateTexture(nil, "BACKGROUND")
		button.border:SetAllPoints()
		button.border:SetColorTexture(1, 1, 1, 0.06)

		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetPoint("TOPLEFT", 1, -1)
		button.icon:SetPoint("BOTTOMRIGHT", -1, 1)

		button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
		button.count:SetPoint("BOTTOMRIGHT", -2, 2)
		button.count:SetJustifyH("RIGHT")

		button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")

		-- The real item tooltip, which carries Family's own blocks with it, so hovering a
		-- slot here says who else has one and who could make it (Tooltip.lua).
		--
		-- By the item string where the record has one, and by id for everything else. The
		-- id describes the item somebody bought; what is in the bag is that item plus its
		-- random-enchantment suffix, and the suffix is where a "of the Eagle" keeps its
		-- entire stat line. Asked by id alone, the client answers about the generic item and
		-- writes "<Random enchantment>" where the stats should be - a description of
		-- something nobody owns (Core.lua).
		UI:AttachTooltip(button, function(self)
			-- **The slot itself, where this client is holding it.** A link describes the
			-- item and says *binds when equipped* about a shield that bound months ago;
			-- the slot describes the thing in the bag. Only for the character being
			-- played, and only for a container the client can actually be asked about -
			-- the bank's own bags are addressable while its window is open and not after
			-- (`openContainer` below draws the same line).
			local block = self.block
			local mine = self.memberKey == Family:CurrentMember()

			local bag, slot = self.realBag or block and block.bag, self.realSlot or self.slotIndex
			if block and mine and slot and bag
				and (block.where == "bags"
					or (block.where == "bank" and Family.Bank:IsOpen())) then
				-- With the item alongside, because a container the client will not
				-- describe leaves the row silent otherwise (Tooltip.lua).
				return "bagslot", { bag = bag, slot = slot,
					link = self.itemLink, id = self.itemID }
			end

			-- **And what is on this character's own back**, which is reached by the body
			-- rather than by a container. A worn bind-on-equip piece is bound and its link
			-- still says *binds when equipped*, which is the game describing the item.
			if block and mine and block.where == "equipped" and self.invSlot then
				return "wornslot", { slot = self.invSlot,
					link = self.itemLink, id = self.itemID }
			end

			if self.itemLink then return "itemlink", self.itemLink end
			return "item", self.itemID
		end)

		button:RegisterForClicks("LeftButtonUp")
		button:SetScript("OnClick", function(self)
			if UI:LinkToChat(self) then return end

			-- **CTRL-ALT first: the family's list, which the slot's tooltip offers.** Family's
			-- own buttons never call `HandleModifiedItemClick`, so the hook that answers the
			-- gesture everywhere else never heard these (`ItemClick.lua`). Asked of Family's
			-- own search rather than of the game's handler, which would also open the
			-- Dressing Room on CTRL.
			local link = self.itemLink
				or (self.itemID and ("|Hitem:" .. self.itemID .. "|h[]|h")) or nil
			if link and UI.FamilyListFromClick and UI:FamilyListFromClick(link) then return end

			-- A merged block's slot opens the bag that slot is really in.
			local block = self.block
			if block and self.realBag then block = { where = block.where, bag = self.realBag } end
			if block then openContainer(block, self.memberKey) end
		end)

		block.slots[index] = button
		return button
	end

	-- One line of a family-wide search: what it is, who has it, and where.
	local resultRows = {}

	local function resultRow(index)
		local existing = resultRows[index]
		if existing then return existing end

		local r = CreateFrame("Button", nil, list)
		r:SetHeight(20)

		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(18, 18)
		r.icon:SetPoint("LEFT", 4, 0)

		-- Three columns sharing one row, and the numbers are a share rather than three
		-- independent decisions: the item, who has it, and where it is. Forty pixels moved
		-- from the item to the owner on 2026-09-05, because the owner column now has to
		-- hold a linked family's name after the character's, and because a guild's name was
		-- being cut in it. The item names that pay for it are the long ones - a recipe's
		-- full title - and they lose their tail rather than a name losing whose it is.
		r.text = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.text:SetPoint("LEFT", 26, 0)
		r.text:SetWidth(220)
		r.text:SetJustifyH("LEFT")

		r.who = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.who:SetPoint("LEFT", 254, 0)
		r.who:SetWidth(200)
		r.who:SetJustifyH("LEFT")

		r.where = r:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
		r.where:SetPoint("RIGHT", -8, 0)
		r.where:SetWidth(220)
		r.where:SetJustifyH("RIGHT")

		UI:NoWrap(r.text, r.who, r.where)

		-- Lit on hover, and only on the rows a click will actually do something to - which
		-- here is the last line of a block that has more lines than fit. In the HIGHLIGHT
		-- layer rather than on an OnEnter script, because AttachTooltip below owns OnEnter
		-- and a second one would simply replace it. The same arrangement the reputations
		-- list uses for the same fold.
		r.highlight = r:CreateTexture(nil, "HIGHLIGHT")
		r.highlight:SetAllPoints()
		r.highlight:SetColorTexture(1, 1, 1, 0.10)
		r.highlight:Hide()

		r:RegisterForClicks("LeftButtonUp")
		r:SetScript("OnClick", function(self)
			if UI:LinkToChat(self) then return end
			if not self.expandBlock then return end
			UI.__openContents = (UI.__openContents ~= self.expandBlock)
				and self.expandBlock or nil
			frame:Refresh()
		end)

		UI:AttachTooltip(r, function(self)
			if self.itemLink then return "itemlink", self.itemLink end
			return "item", self.itemID
		end)

		resultRows[index] = r
		return r
	end

	local function blockFrame(index)
		local existing = blocks[index]
		if existing then return existing end

		local block = { slots = {} }
		block.frame = CreateFrame("Frame", nil, list)

		-- The bag itself, at the head of its own row of slots rather than on a line above
		-- them. Six containers used to cost six headings and six lines of counts, and the
		-- bags fell off the bottom of a screen that had room for all of them - which is the
		-- one thing a panel about somebody's bags has to get right.
		--
		-- A button rather than a picture, because everything the heading used to say is on
		-- it now: what the bag is called, how full it is, and what it will hold.
		block.icon = CreateFrame("Button", nil, block.frame)
		block.icon:SetSize(SLOT, SLOT)
		block.icon:SetPoint("TOPLEFT", 0, 0)

		block.icon.texture = block.icon:CreateTexture(nil, "ARTWORK")
		block.icon.texture:SetAllPoints()

		-- Family's own lines rather than the bag item's tooltip. What is wanted here is how
		-- full this container is, which is a fact about the container and not about the bag
		-- that was bought to make it - and the bag's name is the first line of it anyway.
		UI:AttachTooltip(block.icon, function(self)
			return nil, nil, self.lines
		end)

		blocks[index] = block
		return block
	end

	----------------------------------------------------------------------------------------

	-- Whole family is switched off, because it was a member who was clicked. Selected by hand
	-- as far as the picker is concerned, because it was.
	--
	-- Registered rather than declared here, for the reason written beside the professions
	-- one: the door has to exist before this panel has ever been opened.
	-- **The whole family, filtered to one thing**, which is the door a modified click on an
	-- item comes through (ItemClick.lua). The switch does what its own button does - clears the
	-- filters, because a filter means a different thing either side of it - and then the term
	-- goes in instead of the focus, since the caller has already said what to look for.
	UI.__searchContents = function(term)
		wholeFamily = true
		if memberFilters and memberFilters.Reset then memberFilters:Reset() end
		if search then
			search:SetText(tostring(term or ""))
			search:ClearFocus()
		end
		frame:Refresh()
	end

	UI.__selectContents = function(key)
		for _, entry in ipairs(membersWithContents()) do
			if entry.key == key then
				picker:Select(entry)
				break
			end
		end

		wholeFamily = false
		if search then search:SetText("") end
		frame:Refresh()
	end

	function frame:Refresh()
		UI:MarkSelected(everyone, wholeFamily)

		-- A line of its own, with everything below it moved down to make the room.
		--
		-- It was anchored under the search box, and the search box sits *beside* the member
		-- picker rather than under it - so "under the search box" is the same line the
		-- status text starts on, and the status text runs the full width of the panel.
		-- Nothing below reserved any space for the row either, so two things were laid
		-- through each other on one line and the panel showed neither of them. Reported
		-- from play: the filters were switched on, the code was switching them on, and the
		-- screen had nothing where they belong.
		memberFilters.frame:ClearAllPoints()
		memberFilters.frame:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 2, -6)
		memberFilters:SetShown(wholeFamily)

		-- The sort bar under the filters, and both only while the panel is about everybody.
		sortBar:ClearAllPoints()
		sortBar:SetPoint("TOPLEFT", memberFilters.frame, "BOTTOMLEFT", 0, -6)
		sortBar:SetPoint("RIGHT", -8, 0)
		sortBar:SetShown(wholeFamily)
		sortNote:SetShown(wholeFamily)

		for id, button in pairs(sortButtons) do
			UI:MarkSelected(button, id == order.id)
		end
		sortNote:SetText("|cff888888" .. order.note .. "|r")

		-- And the bar grown to hold it. The caption is a child of the panel rather than of
		-- the bar, so a second line is drawn below the bar - in the band `status` is
		-- anchored in. Same rule as the professions panel, and for the same reason: a layout
		-- that only works in the language it was written in is not a layout.
		sortBar:SetHeight(math.max(SORT_ROW,
			math.ceil(sortNote:GetStringHeight() or SORT_ROW) + 2))

		-- What comes next hangs off the bottom of that stack while it is there. `scroll`
		-- hangs off `status`, so moving this one moves the list with it.
		status:ClearAllPoints()
		status:SetPoint("RIGHT", -8, 0)
		if wholeFamily then
			status:SetPoint("TOPLEFT", sortBar, "BOTTOMLEFT", 0, -6)
		else
			status:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 2, -6)
		end

		-- The box does two different jobs and the caption has to say which. Against one
		-- member it dims what does not match, and everything stays on screen; across the
		-- family it is the search itself, and nothing is on screen until it has something
		-- in it. A caption still reading "dim everything but" over an empty panel says the
		-- panel lost the items rather than that it is waiting to be asked.
		hint:SetText(wholeFamily and L["find across the family"] or L["dim everything but"])
		hint:SetWidth(math.min(math.ceil(hint:GetStringWidth() or 0) + 2, HINT_MAX))

		-- The look switches, where there is a collection to ask (backlog 108).
		--
		-- **Placed from the right**, against *Whole family*, and the box takes what is left
		-- between the caption and them. Placed from the box's right they ran under *Whole
		-- family* on Mists (Alberto's screenshot, 2026-09-27): the row's width is the
		-- panel's, and only the box can give.
		local looks = Family.Capabilities:Has("transmogrify")
		for _, button in ipairs(lookButtons) do button:SetShown(looks) end
		if not looks then lookFilter = nil end
		search:ClearAllPoints()
		search:SetPoint("LEFT", hint, "RIGHT", 10, 0)
		if looks and lookButtons[2] then
			lookButtons[2]:ClearAllPoints()
			lookButtons[2]:SetPoint("RIGHT", everyone, "LEFT", -6, 0)
			lookButtons[1]:ClearAllPoints()
			lookButtons[1]:SetPoint("RIGHT", lookButtons[2], "LEFT", -4, 0)
			search:SetPoint("RIGHT", lookButtons[1], "LEFT", -10, 0)
		else
			search:SetWidth(200)
		end

		local member = picker:Reconcile()

		local width = UI:ListWidth(scroll)
		list:SetWidth(width)

		local perRow = math.max(math.floor((width - 8) / (SLOT + GAP)), 1)
		local needle = (search:GetText() or ""):lower()

		local used, y = 0, 0


		local usedResults = 0

		local function finish(message)
			if message then status:SetText(message) end
			for index = used + 1, #blocks do blocks[index].frame:Hide() end
			for index = usedResults + 1, #resultRows do resultRows[index]:Hide() end
			list:SetHeight(math.max(y, 1))
		end

		----------------------------------------------------------------------------------
		-- Searching everybody
		----------------------------------------------------------------------------------

		if wholeFamily then
			picker:Hide()

			if #needle < 2 and not lookFilter then
				return finish(L["|cff9d9d9dSearching the whole family. Type at least two "
					.. "letters in the box above to see who has what.|r"])
			end

			-- With a look switched on the box may be empty: every item with that look.
			local matches = Family.Index:Search(#needle >= 2 and needle or "", nil, lookFilter)

			-- Gathered first and drawn afterwards.
			--
			-- The order is the player's to choose, and it cannot be chosen inside two nested
			-- loops that impose one - which is what this was: items in the search's order,
			-- and under each of them its owners in the index's. Everything a line needs is
			-- worked out here, including the plain string it sorts on, which is never the one
			-- it shows.
			local lines = {}

			for _, item in ipairs(matches) do
				local owners, guilds = Family.Index:Owners(item.id)

				-- Narrowed before the names are worked out, and not after: `NamesOf` adds a
				-- realm to a name it sees twice, so filtering afterwards would leave a
				-- realm on the survivor of a pair that is no longer a pair.
				do
					local kept = {}
					for _, owner in ipairs(owners) do
						-- And with a look switched on, only the holders who read it so:
						-- the same item can be to learn on one account and known on
						-- another, and a linked family's looks are their account's.
						if memberFilters:Passes(UI:Meta(owner.key) or owner)
							and (not lookFilter
								or (owner.look == lookFilter and not owner.familyName)) then
							kept[#kept + 1] = owner
						end
					end
					owners = kept
					if lookFilter then
						local held = {}
						for _, guild in ipairs(guilds) do
							if guild.look == lookFilter then held[#held + 1] = guild end
						end
						guilds = held
					end
				end

				UI:NamesOf(owners)

				for _, owner in ipairs(owners) do
					-- Whose character it is, where it is not one of ours.
					--
					-- `Family/Index.lua` has put the family on every owner it returns
					-- since linking was built, and the item tooltip has drawn it for as
					-- long - this panel had the field and ignored it, so a linked
					-- family's character was drawn exactly like one of your own. The
					-- tooltip's reason is this one: a count against a name is read as *I
					-- can go and get that*, and for somebody else's character that is not
					-- true. Same string as the tooltip, so the two cannot come to word it
					-- differently.
					local who = owner.label or owner.name
					if owner.familyName then
						who = string.format(L["%s |cff9d9d9dof %s|r"], who,
							tostring(owner.familyName))
					end

					local red, green, blue = UI:ClassColour(owner.classFile)

					lines[#lines + 1] = {
						item = item,
						itemName = tostring(item.name or ""),
						itemKey = tostring(item.id),
						count = owner.total,
						who = who,
						sortWho = tostring(owner.name or owner.key or ""),
						whoKey = tostring(owner.key or owner.name or ""),
						red = red, green = green, blue = blue,
						-- **How many, then where.** The count used to sit against the
						-- item's name - *Bronze Bar 209* - where it reads as part of
						-- what the thing is called; reported from play 2026-09-06 in
						-- those words. It is the same sentence the item tooltip has
						-- always written, from the same call, so the two cannot come to
						-- disagree.
						where = UI:HeldWhere(owner),
					}
				end

				for _, guild in ipairs(guilds) do
					-- A guild's key is its name and its realm joined with a hyphen, and
					-- the realm comes off where it is the one being played. Sorted on the
					-- same label without its colour, so a guild lands among the names
					-- rather than among the pipe characters. The Warband bank sits among
					-- them by the game's own name for it.
					local label = guild.warband and UI:WarbandWord() or UI:GuildLabel(guild.key)

					lines[#lines + 1] = {
						item = item,
						itemName = tostring(item.name or ""),
						itemKey = tostring(item.id),
						count = guild.count,
						who = "|cff40c040" .. label .. "|r",
						sortWho = tostring(label),
						whoKey = tostring(guild.key or label),
						red = 1, green = 1, blue = 1,
						-- A guild bank has no breakdown to give - it is one place -
						-- so the count leads and the place follows it, rather than
						-- the place going in brackets after a total it repeats.
						where = guild.warband and string.format("|cffffd700%d|r", guild.count)
							or string.format("|cffffd700%d|r %s", guild.count,
								L["|cff888888guild bank|r"]),
					}
				end
			end

			table.sort(lines, (order or ORDERS[1]).sort)

			-- What was drawn, in the order it was drawn in. The rows themselves are pooled
			-- and reused, so reading them back tells you what a row says and not what the
			-- page said - and the order is the whole of what this is for.
			UI.__contentsLines = lines

			local shown = #lines

			-- **Drawn in blocks**, so that a column never repeats what it has already said.
			--
			-- The sorted list is cut into runs sharing the order's group key - the same item,
			-- or the same character - and the value that made the run is written on the run's
			-- first line only. The other columns say something new on every line, so they are
			-- written on every line.
			--
			-- The icon belongs to the item's name and goes wherever that goes: on the first
			-- line of an item's block, and on every line of a character's, where each line is
			-- a different thing.
			local grouping = (order or ORDERS[1]).group
			local groupOn = grouping and grouping.key or nil
			local groupColumn = grouping and grouping.column or nil
			local at = 1

			-- **How deep this page folds**, decided for the whole page before a block is
			-- drawn (backlog 64). The blocks are the same runs the loop below cuts; a line
			-- of its own is a block of one and never folds.
			local sizes = {}
			do
				local from = 1
				while from <= #lines do
					local key = groupOn and lines[from][groupOn] or nil
					local to = from
					if key then
						while to < #lines and lines[to + 1][groupOn] == key do to = to + 1 end
					end
					sizes[#sizes + 1] = to - from + 1
					from = to + 1
				end
			end
			local cap = UI:FoldDepth(sizes, 0, UI:RowsThatFit(scroll, 20), UI.BLOCK_LINES)

			while at <= #lines do
				-- Where there is no grouping, every line is its own block of one and says
				-- all three things - which is what the "How many" order wants.
				local key = groupOn and lines[at][groupOn] or nil
				local last = at
				if key then
					while last < #lines and lines[last + 1][groupOn] == key do
						last = last + 1
					end
				end

				local held = last - at + 1
				-- The block's identity carries the order it was grouped by, so that an
				-- item left open and then re-sorted by character does not reopen some
				-- character whose key happens to read the same.
				local block = key and (tostring(groupColumn) .. "\1" .. key) or nil
				local open = block ~= nil and UI.__openContents == block
				local foldable = block ~= nil and cap ~= nil and UI:ShowAtMost(held, cap) < held
				local limit = (foldable and not open) and cap or held

				for offset = 0, limit - 1 do
					local line = lines[at + offset]
					usedResults = usedResults + 1
					local r = resultRow(usedResults)
					r:SetPoint("TOPLEFT", 0, -y)
					r:SetPoint("TOPRIGHT", 0, -y)
					r:Show()
					y = y + 20

					-- **One line is one variant now** (backlog 67), so there *is* a
					-- string that describes it - an *of the Bear* sword and an *of the
					-- Whale* one are two rows, and each hovers as itself instead of
					-- both reading "<Random enchantment>".
					--
					-- The id beside it is the base item, because that is the only thing
					-- `SetItemByID` and `GetItemIcon` will answer about, and it is what
					-- this falls back to for an item with no suffix. Both are written
					-- on every row, nil included: a pooled row reused from a previous
					-- search would otherwise keep the last string it was given.
					r.itemID = Family:BaseItem(line.item.id)
					r.itemLink = line.item.item
					r.expandBlock = nil
					r.highlight:Hide()

					local heading = groupColumn ~= "item" or offset == 0
					r.icon:SetTexture(heading
						and (Family:ItemIcon(r.itemID)
							or "Interface\\Icons\\INV_Misc_QuestionMark")
						or nil)
					r.text:SetText(heading and line.item.name or "")

					r.who:SetText((groupColumn ~= "who" or offset == 0) and line.who or "")
					r.who:SetTextColor(line.red, line.green, line.blue)
					r.where:SetText(line.where)

					-- **The block's own first line opens and closes it too**, which is
					-- where a click about the whole block belongs and is what the
					-- reputations list does with a faction's first person. Asked for
					-- from play 2026-09-06 on exactly that comparison: closing an open
					-- block by reaching back up to the line that heads it is shorter
					-- than hunting for *fewer* at the bottom of it.
					--
					-- Only where there is something to fold. Lighting a line that
					-- clicks nowhere promises something.
					if foldable and offset == 0 then
						r.expandBlock = block
						r.highlight:Show()
					end
				end

				if foldable then
					usedResults = usedResults + 1
					local r = resultRow(usedResults)
					r:SetPoint("TOPLEFT", 0, -y)
					r:SetPoint("TOPRIGHT", 0, -y)
					r:Show()
					y = y + 20

					-- Nothing about an item, so nothing to put a tooltip on: this line
					-- is about the block, and a pooled row would otherwise still be
					-- answering for whatever it last held.
					r.itemID, r.itemLink = nil, nil
					r.icon:SetTexture(nil)
					r.text:SetText("")
					r.where:SetText("")
					r.who:SetText(open and L["|cff888888fewer|r"]
						or string.format(L["|cff888888and %d more|r"], held - limit))
					r.who:SetTextColor(1, 1, 1)
					r.expandBlock = block
					r.highlight:Show()
				end

				at = last + 1
			end

			-- The rows as they were actually drawn, and how many of them. `__contentsLines`
			-- above is the model; this is the page, and the difference between the two is
			-- the whole of what blocking and folding do.
			UI.__contentsRows, UI.__contentsShown = resultRows, usedResults

			-- Only what the client has named. An item nobody has looked at since the
			-- last patch has no name to match against yet, and saying so is better than
			-- letting a search quietly answer for less than it searched.
			status:SetText(string.format(
				shown == 1
					and L["|cffffd700%d|r line for \"%s\" across the family   |cff888888|||r   "
						.. "|cff888888only items the client has named can be matched|r"]
					or L["|cffffd700%d|r lines for \"%s\" across the family   |cff888888|||r   "
						.. "|cff888888only items the client has named can be matched|r"],
				shown, needle))

			if shown == 0 then
				status:SetText(string.format(
					L["|cff9d9d9dNothing named like \"%s\" is held by anybody.|r"], needle))
			end

			-- By look alone, with nothing typed: the switch's name says what was asked.
			if lookFilter and #needle < 2 then
				local asked = lookFilter == "need" and L["Looks to learn"] or L["Looks known"]
				status:SetText(shown == 0
					and string.format(L["|cff9d9d9dNothing held under \"%s\".|r"], asked)
					or string.format(L["|cffffd700%d|r lines under \"%s\"   |cff888888|||r   "
						.. "|cff888888as each holder's account read it|r"], shown, asked))
			end

			return finish()
		end

		picker:Show()

		if not member then
			return finish(L["|cff9d9d9dNothing recorded yet.|r"])
		end

		-- Left where a check can read it. *Is this panel showing the member somebody asked
		-- for* cannot be answered by looking for their name on screen: the picker draws a
		-- name whether or not it was chosen, so a check that searches for one passes for a
		-- panel that ignored the request entirely.
		UI.__contentsShowing = member.key

		local payload = UI:Payload(member.key)
		local meta = member.meta
		local drawn = containersOf(payload, setmetatable({ key = member.key }, { __index = meta }))

		-- How current each part of this is, said before it rather than after: the bank is
		-- a photograph and the bags are not, and a panel that draws them identically has
		-- to say so somewhere (§2.2).
		local parts = {}
		parts[#parts + 1] = payload and payload.bags
			and string.format(L["bags %s"], UI:Ago(meta.bagsSeen))
			or L["|cff9d9d9dbags not seen|r"]
		parts[#parts + 1] = meta.bankSeen
			and string.format(L["bank %s"], UI:Ago(meta.bankSeen))
			or L["|cff9d9d9dbank not seen|r"]
		parts[#parts + 1] = meta.mailSeen
			and string.format(L["mail %s"], UI:Ago(meta.mailSeen))
			or L["|cff9d9d9dmail not seen|r"]
		parts[#parts + 1] = meta.auctionsSeen
			and string.format(L["auctions %s"], UI:Ago(meta.auctionsSeen))
			or L["|cff9d9d9dauctions not seen|r"]
		-- **What all of it is worth**, said under how current each part of it is, because the
		-- two answer the same question from opposite ends: one is how much to trust the list,
		-- the other is what the list comes to.
		--
		-- Asked for 2026-09-10, after a section of its own turned out to sit oddly beside
		-- everything else. The number belongs where the things it counts are drawn.
		--
		-- **Never a total on its own.** It says how much of the sum came from the auction house
		-- and how much from what a vendor pays, because a bank alt valued at vendor prices and
		-- one valued at the auction house are two very different numbers, and how much it could
		-- not price at all - which is the only honest way to publish a figure this large.
		local held = Family.Index:WorthOf(member.key)
		if held and (held.atMarket > 0 or held.atVendor > 0) then
			local line = string.format(
				L["worth %s   |cff888888(%d at auction prices, %d at vendor prices, "
					.. "%d not priced)|r"],
				UI:Money(held.worth), held.atMarket, held.atVendor, held.unpriced)

			if held.oldest then
				line = line .. "   |cff888888" ..
					string.format(L["oldest price %s"], UI:Ago(held.oldest)) .. "|r"
			end

			parts[#parts + 1] = "\n" .. line
		end

		status:SetText(table.concat(parts, "   |cff888888|||r   "))

		if #drawn == 0 then
			return finish(status:GetText() ..
				L["   |cff9d9d9d- nothing to show yet|r"])
		end

		local LABEL = {
			bags = "", bank = L["|cff88bbff(bank)|r"], mail = L["|cffff8040Mail|r"],
			auctions = L["|cffffd700Auctions|r"], guild = L["|cff40c040Guild bank|r"],
			equipped = L["|cffe6cc80Equipped|r"],
		}

		-- What was drawn and in what order, for the checks - the headings on this panel live
		-- in each block's mouseover tooltip rather than on the screen, so there is nothing
		-- visible to read them back from. `__contentsShowing` and `__cellStock` are the same
		-- arrangement.
		UI.__contentsBlocks = {}
		for _, container in ipairs(drawn) do
			UI.__contentsBlocks[#UI.__contentsBlocks + 1] = container.where
		end

		for index, container in ipairs(drawn) do
			used = index
			local block = blockFrame(index)

			-- The bag takes the first place in its own row, so a container of sixteen in a
			-- row that holds eighteen is one line rather than three.
			local acrossRow = math.max(perRow - 1, 1)
			local rows = math.ceil(math.max(container.size, 1) / acrossRow)
			local height = rows * (SLOT + GAP)

			block.frame:SetSize(width, height)
			block.frame:ClearAllPoints()
			block.frame:SetPoint("TOPLEFT", 0, -y)
			block.frame:Show()
			y = y + height + BLOCK_GAP

			-- **An atlas where the client knows one**, which for the equipment block is the
			-- character's own race and gender. A path and an atlas are set by different
			-- calls, so the picture is cleared before the other is asked for - a texture
			-- that was handed an atlas keeps drawing it when handed a nil path.
			if container.atlas and block.icon.texture.SetAtlas then
				block.icon.texture:SetTexture(nil)
				Family:TryCall(block.icon.texture.SetAtlas, block.icon.texture,
					container.atlas)
			else
				if block.icon.texture.SetAtlas then
					Family:TryCall(block.icon.texture.SetAtlas, block.icon.texture, nil)
				end
				block.icon.texture:SetTexture(containerIcon(container))
			end

			local title
			if container.where == "mail" then
				title = string.format(
					(container.count or 0) == 1 and L["%s |cff888888%d letter|r"]
						or L["%s |cff888888%d letters|r"],
					LABEL.mail, container.count or 0)

				-- Said on the heading rather than only on the slots, because the
				-- difference between "this member has it" and "this member has been
				-- sent it" is the whole of what the block is worth (§5).
				if (container.inPost or 0) > 0 then
					title = title .. string.format(L["  |cffffd700%d in the post|r"],
						container.inPost)
				end
			elseif container.where == "auctions" then
				title = LABEL.auctions
			elseif container.where == "equipped" then
				title = LABEL.equipped
			elseif container.where == "warband" then
				-- By the tab's own name where the bank gave one, as a guild tab is.
				title = container.name
					and (UI:WarbandWord() .. " |cff888888" .. container.name .. "|r")
					or string.format(L["%s |cff888888tab %d|r"], UI:WarbandWord(),
						container.bag or 0)
			elseif container.where == "guild" then
				-- By the tab's own name where the guild bank gave one (backlog 86), and by its
				-- number where it did not.
				if container.name then
					title = LABEL.guild .. " |cff888888" .. container.name .. "|r"
				else
					title = string.format(L["%s |cff888888tab %d|r"], LABEL.guild,
						container.bag or 0)
				end
				if container.unseen then
					title = title .. "  " .. L["|cff888888not opened yet|r"]
				elseif container.empty then
					title = title .. "  " .. L["|cff888888empty|r"]
				end
			elseif container.merged then
				title = container.where == "bank" and (_G.BANK or L["Bank"]) or L["Bags"]
			else
				title = containerName(container, container.bag, container.where, function()
					if frame:IsShown() then frame:Refresh() end
				end)
				if container.where == "bank" then
					title = title .. "  " .. LABEL.bank
				end
			end

			-- What the heading and the counts used to say, on the bag itself.
			--
			-- Six containers cost six headings and six lines of counts, and that pushed the
			-- last bags off a screen with room for all of them. None of it is worth a line
			-- of its own: which bag this is, is answered by its picture nine times out of
			-- ten, and how full it is, is answered by the gaps in the row beside it. What
			-- is left is worth asking for and not worth being shown.
			local lines = { { title } }

			if container.where == "bags" or container.where == "bank" then
				lines[#lines + 1] = { string.format(L["|cff888888%d of %d free|r"],
					container.free or 0, container.size or 0) }
				if container.special and not container.merged then
					-- §3: a quiver's free slots are not room for anything else, and this
					-- is the one place that fact has anywhere left to be said.
					lines[#lines + 1] = { L["|cffffaa00only its own kind of thing fits "
						.. "here|r"] }
				end
			elseif not (container.unseen or container.empty) then
				-- Not under a guild tab that says *not opened yet* or *empty*: a count there
				-- is a bare 0 under the word that already said it (seen on Midnight
				-- 2026-09-27, Alberto: leave it out). A tab with things in it counts as a bag.
				lines[#lines + 1] = { string.format(L["|cff888888%d of %d free|r"],
					container.free or 0, container.size or 0) }
			end

			block.icon.lines = lines

			for slot = 1, container.size do
				local button = slotButton(block, slot)
				local item = container.slots[slot]

				button:ClearAllPoints()
				-- One place further along than the slot number says, on the first row,
				-- because the bag itself is sitting in the place before it.
				local column = (slot - 1) % acrossRow + 1
				local row = math.floor((slot - 1) / acrossRow)
				button:SetPoint("TOPLEFT", block.frame, "TOPLEFT",
					column * (SLOT + GAP), -(row * (SLOT + GAP)))
				button:Show()

				button.block = container
				button.slotIndex = slot
				-- Where a merged block's slot really is; nil on a block that is one bag.
				local real = container.real and container.real[slot]
				button.realBag = real and real.bag or nil
				button.realSlot = real and real.slot or nil
				button.invSlot = item and item.invSlot or nil
				button.memberKey = member.key
				button.itemID = item and item.id or nil
				button.itemLink = item and item.item or nil

				if item then
					-- Asked for by id, and the row draws itself again when the client
					-- answers - the same arrangement the list had (§2.1).
					Family.Names:Item(item.id, "contents", function()
						if frame:IsShown() then frame:Refresh() end
					end)

					button.icon:SetTexture(Family:ItemIcon(item.id)
						or "Interface\\Icons\\INV_Misc_QuestionMark")
					-- Charges in the corner where a stack count would be, which is where
					-- the game itself puts them: an oil with five uses is one item, its
					-- stackCount says 1, so that corner is empty and the number somebody is
					-- looking for is the charges. A player reading it has seen it there
					-- every time they opened a bag.
					--
					-- Preferred over the count rather than added beside it, and the two
					-- cannot both be interesting: **no charged item stacks**. Measured,
					-- not assumed - of the 187 ids in the generated table that Era's
					-- ItemSparse knows, not one has Stackable above 1 (DATASOURCES §3).
					-- So the order here is unreachable rather than a preference, and a
					-- mutation that swaps it changes nothing, which is the honest reason
					-- no check holds it.
					button.count:SetText(item.charges or (item.count > 1 and item.count) or "")

					-- Filtering dims rather than hides. A bag with the matches taken
					-- out of it is not that bag any more, and where a thing sits is
					-- half of what this panel is for.
					local name = Family.Names:CachedItem(item.id)
					local matches = (needle == "" or not name
						or name:lower():find(needle, 1, true) ~= nil)
						and (not lookFilter or item.look == lookFilter)
					button.icon:SetAlpha(matches and 1 or 0.15)
					button.count:SetAlpha(matches and 1 or 0.15)
				else
					button.icon:SetTexture(nil)
					button.count:SetText("")
				end
			end

			-- Slots this container no longer has - it was a bigger bag last time.
			for slot = container.size + 1, #block.slots do
				block.slots[slot]:Hide()
			end
		end

		return finish()
	end
end

-- **Open this panel on a particular member**, for anything that knows one - the summary's Bags
-- set, where clicking a character's row is the obvious thing to try and did nothing until
-- 2026-09-10. A count of free slots is a reason to go and look at what is in them, and a reader
-- should not have to find the panel and then find the character again.
--
-- At the file's own scope, not inside the builder, and the professions door beside it says why:
-- a tab is built the first time it is looked at, so a function declared inside the builder does
-- not exist for a caller on another panel.
function UI:ShowContentsFor(key)
	UI:ShowTab("contents")
	if UI.__selectContents then UI.__selectContents(key) end
end

-- The same door, opened on a search across everybody rather than on one member. At file scope
-- for the reason above: the panel is built the first time it is looked at, so a caller from
-- outside cannot reach anything declared inside the builder.
function UI:SearchPossessions(term)
	-- **The window first**, which `ShowTab` does not do and had no reason to: every other
	-- caller is already inside it - a profession clicked on the summary, a member clicked on a
	-- panel - so selecting a tab was the whole job. This one is called from a bag slot with
	-- Family shut, and reported from play on Mists 2026-09-12: CTRL and ALT and a click did
	-- nothing at all. It was doing everything except being visible.
	UI:Show()
	UI:ShowTab("contents")
	if UI.__searchContents then UI.__searchContents(term) end
end

UI:RegisterTab("contents", L["Possessions"], build)
