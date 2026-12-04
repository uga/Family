-- Family - an alt manager for World of Warcraft Classic
-- Copyright (C) 2026 Alberto Pittaluga
--
-- This program is free software: you can redistribute it and/or modify it under the
-- terms of the GNU General Public License as published by the Free Software
-- Foundation, either version 3 of the License, or (at your option) any later version.
-- See the LICENSE file at the root of this repository.

-- Who in the family can do anything with a recipe item.
--
-- The question is asked of a pattern, plan, formula or schematic sitting in a bag or on the
-- auction house: which of my characters already knows this, which could learn it now, and
-- which will be able to later. It is the question that decides whether a recipe is worth
-- buying, and answering it by logging into six characters is exactly what an alt manager is
-- for.
--
--------------------------------------------------------------------------------------------
-- What is known, and what is worked out
--------------------------------------------------------------------------------------------
--
-- Two of the three things this needs are already recorded, and the third is not:
--
--   professions and ranks    In meta, for every member, always current (Professions.lua).
--   recipes already learnt   In the payload, as of the last time that member opened that
--                            profession's window. §2.2 applies: never having opened it is
--                            not the same as not knowing the recipe, and the two are kept
--                            apart below rather than merged into a confident "no".
--   the skill a recipe needs Nowhere. The client has no call for it. It is written on the
--                            item's own tooltip, which is where the interface reads it
--                            from and hands it in here.
--
-- Which profession an item belongs to comes from the client, as the item's subtype - already
-- in the player's language, and comparable directly against the profession names Family
-- recorded from the same client's skill list. No table of professions in eleven languages.
--
-- Which recipe an item teaches is the one guess in here, and it is made by the tail of the
-- name: "Pattern: Frostweave Bag" ends with "Frostweave Bag" and a German one ends with the
-- German recipe name, because it is the prefix that changes between languages and not the
-- tail. The proper answer is a table generated from the client's own `ItemEffect` rows
-- (DATASOURCES.md §3) - which would also supply the skill requirement above, and would
-- replace both halves of this at once. Until then, this is what can be answered without one.

local _, Family = ...

local Recipes = {}
Family.Recipes = Recipes

-- The item class the game gives recipes. Numeric and the same in every language, unlike the
-- class name beside it.
local RECIPE_CLASS = 9

--------------------------------------------------------------------------------------------

-- Every profession name Family has seen on anybody, in this client's words.
--
-- The item's subtype arrives in the client's own language, so the comparison has to be made
-- in that language. Members are filed by skill line id, which is the same number in all
-- five - so the id is turned back into a word here, and the word the recording client used
-- is kept alongside it for the professions that have no id at all.
local function knownProfessions()
	local names = {}

	for _, entry in pairs(Family.Database:Members()) do
		for id, skill in pairs((entry.meta or {}).skills or {}) do
			names[Family:ProfessionName(id, skill.name)] = true
			if skill.name then names[skill.name] = true end
		end
	end

	return names
end

-- The profession an item belongs to, the level it needs, and whether the client actually
-- said this is a recipe.
--
-- That last one matters: trade goods have subclasses named after professions too - a pile of
-- arcane dust is "Enchanting" - so a subtype matching a profession is not on its own enough.
-- Where the client answers with the class as a number, that settles it. Where it does not,
-- the caller has to have found a skill requirement on the tooltip before believing it, which
-- is something a stack of dust does not carry.
function Recipes:ItemProfession(itemID)
	local name, _, _, _, minLevel, _, subType, _, _, _, _, classID =
		Family:ItemInfo(itemID)

	if type(name) ~= "string" or type(subType) ~= "string" then return nil end
	if not knownProfessions()[subType] then return nil end

	if not classID then
		classID = select(6, Family:ItemInfoInstant(itemID))
	end

	return subType, tonumber(minLevel) or 0, tonumber(classID) == RECIPE_CLASS, name
end

-- Case folded far enough for the five languages Family speaks, which `string.lower` is not.
--
-- `string.lower` is ASCII. The game is not: a Russian client calls the book `Рецепт: похлебка
-- Западного Края` and the thing it makes `Похлебка Западного Края`, and the only difference
-- between them is a letter `string.lower` will not touch. Measured against the client's own
-- `ItemSparse` at the pinned Era build, over every item whose name reads like a recipe:
--
--     client   the two names agree in case   they differ
--     enUS                            1015             4
--     deDE                            1007             0
--     frFR                             856           105
--     esES                               6           920
--     ruRU                              24          1006
--
-- So on a Spanish or a Russian client this comparison answered *no* for very nearly every
-- recipe in the game, and English and German are why nobody saw it.
--
-- Three ranges and no more, because those are the alphabets the five locales use: ASCII,
-- the Latin-1 supplement that carries the accented letters, and Cyrillic. Every one of them
-- folds without changing the number of bytes, which the arithmetic below depends on.
local function fold(text)
	local out, index, last = {}, 1, #text

	while index <= last do
		local byte = text:byte(index)

		if byte < 0x80 then
			out[#out + 1] = string.char(byte >= 65 and byte <= 90 and byte + 32 or byte)
			index = index + 1

		-- À-Þ, minus × at 0x97, which is a multiplication sign and not a letter.
		elseif byte == 0xC3 and index < last then
			local second = text:byte(index + 1)
			if second >= 0x80 and second <= 0x9E and second ~= 0x97 then
				second = second + 0x20
			end
			out[#out + 1] = string.char(0xC3, second)
			index = index + 2

		-- А-Я, which straddles a lead byte: the first sixteen fold within 0xD0 and the rest
		-- carry into 0xD1. Ё is filed on its own, away from the run, and folds to ё.
		elseif byte == 0xD0 and index < last then
			local second = text:byte(index + 1)
			if second >= 0x90 and second <= 0x9F then
				out[#out + 1] = string.char(0xD0, second + 0x20)
			elseif second >= 0xA0 and second <= 0xAF then
				out[#out + 1] = string.char(0xD1, second - 0x20)
			elseif second == 0x81 then
				out[#out + 1] = string.char(0xD1, 0x91)
			else
				out[#out + 1] = string.char(byte, second)
			end
			index = index + 2

		else
			out[#out + 1] = string.char(byte)
			index = index + 1
		end
	end

	return table.concat(out)
end

-- Lent to anything else comparing text the game supplies without regard to capitals: a typed
-- recipient against the family's names, in the mail window (`Family_UI/MailAddress.lua`).
Family.Fold = fold

-- Which spell a recipe item teaches, from the client's own tables.
--
-- The name test below is the fallback and was the only test. It compares the item's name
-- against the names in a member's recipe list, and for enchanting those never agree: the trade
-- skill window abbreviates. A French client lists `Ench. de bottes (Agilite superieure)` and
-- names the formula `Formule : Enchantement de bottes (Agilite superieure)`, so the suffix
-- test failed and an enchanter who had known it for a year was offered it as one to learn.
-- Reported from play.
--
-- The ids were on both sides the whole time. `RecipeTeaches.lua` is the join, generated from
-- ItemEffect and SpellEffect, and matching on it is exact: no abbreviation, no language, no
-- suffix rule. Per expansion, because the builds disagree about a few items.
function Recipes:TaughtBy(itemID)
	if not itemID then return nil end

	local expansion = Family.Capabilities and Family.Capabilities.expansion
	local here = expansion and (Family.RecipeTeaches or {})[expansion]

	return here and here[itemID] or nil
end

-- And which item it makes, which is the other lane of the same join.
--
-- One table would not do, because the clients disagree about which id a recipe record
-- carries. Measured (DATASOURCES §2): a Classic Era trade skill record holds the item a
-- recipe makes and no spell at all, while the Craft frame beside it holds the enchant's spell
-- and no item. So the spell above answers for enchanting and this answers for everything else
-- on that client, and between them the name test is left with the few items neither table has
-- heard of.
function Recipes:Makes(itemID)
	if not itemID then return nil end

	local expansion = Family.Capabilities and Family.Capabilities.expansion
	local here = expansion and (Family.RecipeMakes or {})[expansion]

	return here and here[itemID] or nil
end

-- Which spell makes this item, which is the join above read backwards.
--
-- `RecipeMakes` is keyed by the **recipe item** - the pattern in somebody's bags - and a Classic
-- Era trade skill record carries the **product** and no spell at all (DATASOURCES §2, measured:
-- 150 leatherworking, 67 cooking and 12 first aid recipes, an item id on every one and a spell id
-- on none). So a professions row on that client knows what a recipe makes and not what makes it,
-- and the two readings CTRL is meant to swap between are one reading. Reported from play
-- 2026-09-05 as *CTRL on Professions is broken*: it was not, there was nothing to swap to.
--
-- Composed rather than shipped as a third table. Pattern to product is already here and so is
-- pattern to spell, so inverting the first and following the second costs one walk of a table
-- Family already loads, the first time anybody asks. Per expansion, because a client only has
-- one.
--
-- **The shipped table answers first, where there is one.** Inverting `RecipeMakes` reaches a
-- recipe somebody was taught by an item and not one a trainer taught, which has no pattern and so
-- no row in either lane - and that showed itself immediately from play: on Era CTRL swapped on
-- leatherworking and did nothing on cooking or first aid. Worse, the two lanes are built from the
-- **primary** skill lines alone, and Cooking and First Aid are category 9 rather than 11, so they
-- could never have been in them at all.
--
-- `RecipeMadeBy` is generated from `SpellEffect` straight to the point - the item a recipe makes,
-- and the spell that makes it - across every profession, primary and secondary. Classic Era only,
-- because it is the only client that needs it: 1,406 products, 26 KB, against an addon of 2,120
-- KB. The composition below stays for the other two builds, where a record usually carries the
-- spell anyway and this is the last resort rather than the first.
--
-- Where two patterns make the same thing the lower id wins, so two draws of one page agree.
-- **Where the shipped table has no book, the client is asked.** Midnight has none - the table
-- is generated for expansions 1, 2 and 5 - and on Midnight `GetRecipeSchematic` describes any
-- recipe at any time: probe version 19, 2026-09-24, read Smelt Copper and an engineering recipe
-- Ahia has not learned, with no window open, and got the same answer with the window open
-- (`docs/MIDNIGHT.md` §53). Its answer is a list of slots, each with a count and a list of the
-- items that fill it, alternatives of one material in different qualities; the first is taken,
-- and a slot marked not required - an optional reagent - is left out, since a recipe does not
-- cost what it may be given.
--
-- Kept for the session, since a recipe does not change under it, and `false` for a recipe the
-- client would not describe so that it is not asked again. `Recipes:Product` reads the same
-- answer for what the recipe makes.
local described = {}

local function fromClient(spellID)
	if described[spellID] ~= nil then return described[spellID] or nil end

	local schematic = Family:TryCall((_G.C_TradeSkillUI or {}).GetRecipeSchematic, spellID, false)
	local slots = type(schematic) == "table" and schematic.reagentSlotSchematics
	local flat = {}
	for _, slot in ipairs(type(slots) == "table" and slots or {}) do
		local reagents = type(slot) == "table" and slot.required ~= false and slot.reagents
		local first = type(reagents) == "table" and reagents[1]
		local item = type(first) == "table" and tonumber(first.itemID)
		local count = tonumber(slot.quantityRequired)
		if item and count and count > 0 then
			flat[#flat + 1] = item
			flat[#flat + 1] = count
		end
	end

	-- And what it makes, which the same answer carries: `outputItemID`, 2840 for Smelt Copper.
	local output = type(schematic) == "table" and tonumber(schematic.outputItemID) or nil
	if output and output <= 0 then output = nil end

	described[spellID] = (#flat > 0 or output)
		and { reagents = #flat > 0 and flat or nil, output = output } or false
	return described[spellID] or nil
end

local madeBy = {}
local productOf = {}

-- **Where no book is shipped, the recipes the family has been seen to know.** Midnight's recipes
-- are recorded with both ids - `readModernRecipes` keeps the recipe's and the product's
-- (`docs/MIDNIGHT.md` §38) - so an item is matched to the lowest recipe any member knows for it.
-- That covers what somebody here can make, and nothing else: a Midnight item nobody has learnt to
-- make has no recipe Family can name, where the shipped tables would have had one. Built once and
-- again whenever the database says something changed, since it walks every member's record.
local recorded, watching = nil, false

local function recordedMaker(itemID)
	if not recorded then
		recorded = {}
		if not watching then
			watching = true
			Family.Database:OnChanged("recipes.recorded", function() recorded = nil end)
		end
		for key in pairs(Family.Database:Members()) do
			local payload = Family.Database:Payload(key)
			for _, book in pairs(type(payload) == "table" and payload.professions or {}) do
				for _, recipe in ipairs(type(book) == "table" and book.recipes or {}) do
					local item = type(recipe) == "table" and tonumber(recipe.itemID)
					local spell = type(recipe) == "table" and tonumber(recipe.spellID)
					if item and spell and (recorded[item] == nil or spell < recorded[item]) then
						recorded[item] = spell
					end
				end
			end
		end
	end
	return recorded[itemID]
end

function Recipes:MadeBy(itemID)
	if not itemID then return nil end

	local expansion = Family.Capabilities and Family.Capabilities.expansion
	if not expansion then return nil end

	-- No book at all is told by `RecipeProducts`, which has one for every client it was generated
	-- for; `RecipeMadeBy` has Era's alone, and Burning Crusade and Mists answer below without it.
	if not (Family.RecipeProducts or {})[expansion] then
		return recordedMaker(tonumber(itemID))
	end

	local shipped = (Family.RecipeMadeBy or {})[expansion]
	local direct = shipped and shipped[itemID]
	if direct then return direct end

	-- **Then `RecipeProducts` read backwards, on every build.** Measured 2026-09-12 against the
	-- generated tables: the composition below reached no spell at all for **760** craftable
	-- products on Burning Crusade and **2,483** on Mists - every recipe a trainer teaches, Lesser
	-- Magic Wand and Runed Copper Rod among them - so *Made with* and its prices could never
	-- appear on them. Found through a report of the wand's recipe row, which was the smaller half.
	-- The lowest spell id where two make one thing, as the shipped table does, so two draws agree.
	local fromSpells = productOf[expansion]
	if not fromSpells then
		fromSpells = {}
		productOf[expansion] = fromSpells
		for spell, product in pairs((Family.RecipeProducts or {})[expansion] or {}) do
			if fromSpells[product] == nil or spell < fromSpells[product] then
				fromSpells[product] = spell
			end
		end
	end
	if fromSpells[itemID] then return fromSpells[itemID] end

	local known = madeBy[expansion]
	if not known then
		known = {}
		madeBy[expansion] = known

		local makes = (Family.RecipeMakes or {})[expansion] or {}
		local teaches = (Family.RecipeTeaches or {})[expansion] or {}
		local from = {}

		for pattern, product in pairs(makes) do
			local spell = teaches[pattern]
			if spell and (from[product] == nil or pattern < from[product]) then
				from[product] = pattern
				known[product] = spell
			end
		end
	end

	return known[itemID]
end

-- **Every spell this client's book says makes the item**, lowest first - all of them, where
-- `MadeBy` answers one. Counted over Era's `RecipeProducts` on 2026-10-24: six products have more
-- than one, and three of those are two recipes of one profession - two transmutes to Essence of
-- Earth, two to Essence of Water, two Goblin Mortars. An Era record holds the product and no spell,
-- so for those six the item alone cannot say which recipe a row is (backlog 111). Nil where the
-- client has no book.
local makersOf = {}

function Recipes:SpellsMaking(itemID)
	if not itemID then return nil end

	local expansion = Family.Capabilities and Family.Capabilities.expansion
	local products = expansion and (Family.RecipeProducts or {})[expansion]
	if not products then return nil end

	local makers = makersOf[expansion]
	if not makers then
		makers = {}
		makersOf[expansion] = makers
		for spell, product in pairs(products) do
			makers[product] = makers[product] or {}
			table.insert(makers[product], spell)
		end
		for _, spells in pairs(makers) do table.sort(spells) end
	end

	return makers[itemID]
end

-- **How many times a character can make a recipe out of what they have.**
--
-- The number on a recipe row used to be the client's own - the third value of
-- `GetTradeSkillInfo`, read while that character's profession window was open - which made it a
-- photograph of the moment the window was last opened, and which containers the client counts was
-- never measured here. Alberto's call 2026-09-12: *calcoliamo noi da Possessions - e' un numero
-- aggiornato all'ultima volta che abbiamo aggiornato il personaggio, ci sta.*
--
-- **Bags and bank**, and nothing else. The post has to be collected before anything in it can be
-- used, an auction is somebody else's until it ends, and what a character is wearing is not a
-- material. The smallest of `held / needed` across the materials, rounded down.
--
-- Nil where the recipe's materials are not known, which is an answer rather than a nought: a
-- recipe Family cannot see into is not one the character is short of anything for.
function Recipes:CanMake(memberKey, spellID)
	if not (memberKey and spellID and Family.Index) then return nil end

	local parts = self:Reagents(spellID)
	if not parts or #parts == 0 then return nil end

	local times = nil
	for _, part in ipairs(parts) do
		local record = Family.Index:HeldBy(memberKey, part.item)
		local have = record and (record.bags + record.bank) or 0
		local enough = math.floor(have / math.max(part.count or 1, 1))
		if times == nil or enough < times then times = enough end
	end

	return times
end

-- **The one item a recipe spell makes**, where it makes one.
--
-- Read from play 2026-09-12 on Burning Crusade: an enchanting recipe that makes a thing - Lesser
-- Magic Wand - was recorded from the Craft frame with its spell and no item, so its row described
-- the spell, and nothing Family says about a thing was on it: who holds one, what it takes, what
-- it is worth. `RecipeProducts` is SpellEffect's CREATE_ITEM read from the spell's end, for every
-- build, and a spell that creates more than one thing is not in it.
--
-- Nil for a spell that makes no item, which is every enchant applied to something - and that is
-- an answer, not a failure: the spell is then the only thing there is to describe.
function Recipes:Product(spellID)
	if not spellID then return nil end

	local expansion = Family.Capabilities and Family.Capabilities.expansion
	if not expansion then return nil end
	local here = (Family.RecipeProducts or {})[expansion]
	if here then return here[spellID] end

	-- No book for this client: what the client says the recipe makes (§57).
	local answer = fromClient(tonumber(spellID))
	return answer and answer.output or nil
end

-- Whether this item is the one that teaches that recipe.
--
-- The character before the match has to be something other than a letter or a digit, so that
-- the tail cannot land in the middle of a word: "Pattern: Frostweave Bag" does not teach a
-- recipe called "weave Bag". It does *not* stop a one-word recipe matching the last word of a
-- longer name - "Bag" is preceded by a space and a space is not a letter - and the comment
-- here claimed for a long time that it did, using that exact example. Checked both ways now.
--
-- Compared folded, because a client does not capitalise the name inside the book the same way
-- it capitalises the thing itself, and which of the two is capitalised differs by language.
-- The lengths are taken from the unfolded strings on purpose: folding preserves every byte
-- count above, and the boundary test reads a byte of the original either way.
local function teaches(itemName, recipeName)
	if type(itemName) ~= "string" or type(recipeName) ~= "string" then return false end
	if recipeName == "" or #recipeName > #itemName then return false end

	local item, recipe = fold(itemName), fold(recipeName)
	if item:sub(-#recipe) ~= recipe then return false end
	if #recipe == #item then return true end

	return item:sub(-#recipe - 1, -#recipe - 1):match("[%w]") == nil
end

-- **Whether this member still has the profession a stored recipe list is filed under.**
--
-- The recipe index reads the payload, and the payload is never pruned: `Scanners/Professions`
-- begins each scan from what is already stored and only ever assigns into it, which is right for
-- its own purpose - a window opened once should not be forgotten because it was not open today -
-- and wrong here. Meta is the half that forgets: `skills` is replaced wholesale at every scan,
-- so an unlearned profession leaves it and its recipe list stays. Without this, Family goes on
-- answering *who can make this* with somebody who cannot, on the two screens whose whole job is
-- that question. Asked by Alberto 2026-09-06.
--
-- **Word or id, either side.** A record written before professions had identities is filed under
-- a word, and so are that member's skills, and the two need not agree - one may have been
-- re-scanned and the other not. Both are resolved through `SkillLineFor` before comparing, which
-- is what `Guild.lua` does with the same problem.
--
-- **Yes wherever the question cannot be put** (§2.2). A member with no skills recorded at all is
-- one nobody has read, not one who has unlearnt everything; and a key no shipped table knows is
-- one this cannot judge either way. Refusing on either would take a working answer away from
-- somebody because Family was not told something, which is the opposite of the fault being
-- fixed.
local function stillHeld(meta, profession)
	local skills = (meta or {}).skills
	if not skills then return true end
	if skills[profession] ~= nil then return true end

	local wanted = type(profession) == "number" and profession
		or Family:SkillLineFor(profession)
	if not wanted then return true end

	for id in pairs(skills) do
		local held = type(id) == "number" and id or Family:SkillLineFor(id)
		if held == wanted then return true end
	end

	return false
end

-- Whether an item is the thing a recipe of this name produces, or the book that teaches it.
--
-- Exposed because guild crafters needs the same test: what crosses from a guild is an id, the
-- name is worked out from it *here*, and the item under the cursor is named here too - so both
-- sides of the comparison are in the reader's language and §2.1 is kept rather than broken.
function Recipes:Teaches(itemName, recipeName)
	return teaches(itemName, recipeName)
end

-- The same question asked of the guild (§7.1), as a second source on the same rows rather
-- than a second search on a second screen. One box, one question, two answers.
--
-- **Guild lists hold identifiers and not one word**, so a name has to be found for each id
-- before it can be matched against what somebody typed. That is the point rather than the
-- price: the name comes from *this* client, so a list recorded on a French client is found by
-- somebody typing German, and neither end has ever held a word the other could read. Nothing
-- else in Family shows what §2.1 buys quite as plainly.
--
-- Bounded, because this runs on every keystroke and a guild of Family users can hold some
-- thousands of ids. The ceiling is far above a real guild and exists so that a client sending
-- something absurd cannot make the search box stutter.
local GUILD_CEILING = 20000

local function guildCrafters(byName, order, needle, limit)
	local Guild = Family.Guild
	if not (Guild and Guild:Enabled()) then return end

	local guildKey = Guild:Current()
	if not guildKey then return end

	local known, looked = Guild:Known(guildKey), 0

	for memberKey, perLine in pairs(Guild:AllRecipes(guildKey)) do
		local entry = known[memberKey]
		local meta = (entry or {}).meta or {}

		for line, list in pairs(perLine) do
			for index, spellID in ipairs(list.spells or {}) do
				looked = looked + 1
				if looked > GUILD_CEILING then return end

				local itemID = (list.items or {})[index]

				-- What this client calls it. The item is preferred where there is one,
				-- because the thing a player types is usually the thing being made
				-- rather than the spell that makes it - and on Classic Era it is the
				-- only id most recipes have at all (DATASOURCES §2).
				local name, icon
				if itemID and itemID ~= 0 then
					name = Family.Names:CachedItem(itemID)
					icon = Family:ItemIcon(itemID)
				end

				if spellID ~= 0 then
					-- The client's own picture for the spell, which is the only one a
					-- guild row can have: an icon is not an identifier and does not
					-- cross the wire, so a recipe nobody at home knows had nothing to
					-- draw and came up as a question mark. The same call that names it
					-- hands back its picture.
					local spellName, spellIcon = Family.Names:Spell(spellID)
					name = name or spellName
					icon = icon or spellIcon
				end

				if name and name:lower():find(needle, 1, true) then
					-- Keyed exactly as the family's rows are, so a recipe somebody at
					-- home and somebody in the guild both know is one row carrying
					-- both answers rather than two rows saying half each. Either id
					-- may be the one a row has, and which it is differs by client.
					--
					-- An item with no spell meets the family's row for that item in that
					-- profession and no other. Where the item has two makers in the
					-- profession the family's rows are keyed by their spells, and this
					-- row cannot say which of the two its guildmate knows - so it stays a
					-- row of its own, named after the item, rather than claim one.
					local id = (spellID ~= 0) and ("spell:" .. spellID)
						or ("item:" .. tostring(itemID) .. "\0" .. tostring(line))

					if not byName[id] and #order < limit then
						byName[id] = {
							name = name,
							id = spellID,
							profession = line,
							icon = icon,
							spellID = (spellID ~= 0) and spellID or nil,
							itemID = (itemID and itemID ~= 0) and itemID or nil,
							members = {},
							guild = {},
						}
						order[#order + 1] = byName[id]
					end

					local row = byName[id]
					if row then
						-- A row the family put there has its own picture; one that has
						-- none takes this.
						row.icon = row.icon or icon
						row.guild = row.guild or {}

						-- One entry per character, because a character is what can
						-- make the thing and every one of them is in this guild -
						-- which means every one of them is on the roster the reader
						-- can see, and either whisperable or visibly offline. Two of
						-- one player's alts knowing it are two characters worth
						-- naming, not one guildmate mentioned twice.
						local seen = false
						for _, who in ipairs(row.guild) do
							if who.key == memberKey then seen = true end
						end

						if not seen then
							local age = list.at
							if list.seen and list.seen < age then age = list.seen end

							row.guild[#row.guild + 1] = {
								player = list.from
									or (entry and entry.from) or "?",
								key = memberKey,
								name = meta.name or memberKey,
								classFile = meta.classFile,
								at = age,
								-- Asked by their ids for this row rather than by
								-- the row's, for the same reason the tooltip's
								-- half asks that way: which of the two ids a
								-- client hands over differs by expansion.
								cooldown = Guild:CooldownOn(entry, line,
									spellID, itemID),
							}
						end
					end
				end
			end
		end
	end

	-- Whoever cannot do it yet last, soonest of them first, and by name for everybody else -
	-- the same rule the tooltip's guild block sorts by, because it is the same list read on
	-- a different surface and the two disagreeing about who to ask would be worse than
	-- either order (§4.5).
	for _, row in ipairs(order) do
		if row.guild then
			table.sort(row.guild, function(a, b)
				local aWaiting = (a.cooldown and not a.cooldown.ready) and 1 or 0
				local bWaiting = (b.cooldown and not b.cooldown.ready) and 1 or 0
				if aWaiting ~= bWaiting then return aWaiting < bWaiting end

				if aWaiting == 1
					and (a.cooldown.readyAt or 0) ~= (b.cooldown.readyAt or 0) then
					return (a.cooldown.readyAt or 0) < (b.cooldown.readyAt or 0)
				end

				return tostring(a.name) < tostring(b.name)
			end)
		end
	end
end

--------------------------------------------------------------------------------------------
-- What a recipe is made of, and what that comes to
--
-- Asked for 2026-09-12: *considerato che conosciamo le ricette di tutti gli oggetti craftabili,
-- e leggiamo la AH, potremmo aggiungere ad ogni oggetto craftabile il costo di produzione e
-- mostrarlo nel tooltip.*
--
-- The materials are generated (`RecipeReagents.lua`) because the client will only answer for a
-- window that is open on the character who knows the recipe, and this addon exists to answer
-- about the other forty. The prices come from what Family already keeps: what a vendor was seen
-- charging, and what the auction house was last asking.
--------------------------------------------------------------------------------------------

-- Which expansion's tables this client reads. Its own function because three things below ask,
-- and a nil expansion has to mean *nothing to say* rather than an index into nil.
local function expansionHere()
	return Family.Capabilities and Family.Capabilities.expansion or nil
end

-- **What a recipe is made of**, as a list of `{ item =, count = }`.
--
-- The shipped table is flat pairs - `{ itemID, count, itemID, count }` - because it is three
-- hundred kilobytes and a table constructor per reagent would be a good deal more. Unpacked
-- here so that nothing above ever has to know that.
function Recipes:Reagents(spellID)
	spellID = tonumber(spellID)
	local expansion = expansionHere()
	if not (spellID and expansion) then return nil end

	local shipped = (Family.RecipeReagents or {})[expansion]
	local flat
	if shipped then
		flat = shipped[spellID]
	else
		local answer = fromClient(spellID)
		flat = answer and answer.reagents
	end
	if not flat then return nil end

	local out = {}
	for index = 1, #flat - 1, 2 do
		out[#out + 1] = { item = flat[index], count = flat[index + 1] }
	end

	return #out > 0 and out or nil
end

-- **Whether no money can buy this material.**
--
-- Alberto, 2026-09-12: *componenti che sono bop drop (es Skin of Shadow, e altri non tradabili,
-- cioè tali che lo debba farmare esclusivamente il crafter) sommano zero al totale non perché
-- "valgano" zero, ma perché comunque non richiedono soldi per acquisirli.* Bind on pickup, read
-- off `ItemSparse.Bonding` at generation time - Skin of Shadow is 12753 and reads 1.
--
-- **Asked of the client where no table is shipped**, which is Midnight: the item's binding is the
-- fourteenth answer of its item info, the same field the table is generated from. On Midnight it
-- reads 1 for *Ironwood Lumber*, which binds to the Warband, and 0 for Copper Ore and Aqirite
-- (`docs/MIDNIGHT.md` §112) - so a Warband material is one no money buys, as it should be. An item
-- the client has not loaded yet answers nothing and is taken as buyable until it has.
function Recipes:BoundReagent(itemID)
	itemID = tonumber(itemID)
	local expansion = expansionHere()
	if not (itemID and expansion) then return false end

	local here = (Family.BoundReagents or {})[expansion]
	if here then return here[itemID] == true end
	return select(14, Family:ItemInfo(itemID)) == 1
end

-- **The cheapest way to come by one of a thing**, and where that price came from.
--
-- Alberto's first caveat: *se un componente può essere comprato da più fonti, la più economica
-- vince.* Two sources are known here - a vendor Family has actually seen selling it, and the
-- auction house - and neither is assumed. What a vendor *pays* is not a source: that is the
-- price of selling one, not of buying one, and using it here would price a whole recipe at a
-- quarter of what it costs.
local function cheapest(itemID)
	local vendor = Family.Merchant and Family.Merchant:PriceOf(itemID) or nil
	-- `ValueOf`, not `PriceOf`: a price banned in its market prices no recipe (backlog 81).
	local auction = Family.Auctions and Family.Auctions:ValueOf(itemID) or nil

	if vendor and auction then
		if auction < vendor then return auction, "auction" end
		return vendor, "vendor"
	end

	if vendor then return vendor, "vendor" end
	if auction then return auction, "auction" end
	return nil, nil
end

-- **What it costs to make one of this item**, or nothing where this item is not made.
--
--     { spell =, parts = { { item =, count =, each =, total =, from =, bound =, unknown = } },
--       total =, missing =, bound =, timed =, saving =, why = { cooldown =, farming = } }
--
-- `total` is **nil where anything is unpriced**, which is the second caveat and the rule §2.2
-- states for the whole addon: *nought is different from not read.* A recipe with one unknown
-- material has an unknown cost, and a number under it that quietly left that material out is
-- the confident wrong answer this repository keeps being caught by.
--
-- **A bind-on-pickup material adds nought and says so.** It is not worth nothing - it is worth
-- whatever farming it costs somebody - but no money changes hands for it, so it does not belong
-- in a sum of money. `bound` counts them so the reader can be told the total is short of them.
--
-- **Priced before bound.** A material that binds on pickup and is nonetheless sold by a vendor
-- costs exactly what that vendor charges, and the order here is what makes that come out right.
--
-- **A material nobody sells may still be one this profession makes.**
--
-- Asked 2026-09-12, after the bind-on-pickup set turned out to hold three kinds of thing:
-- *Lionheart Blade, Drakefist Hammer: giusto, sono semilavorati, e quindi a loro volta hanno
-- una bill of materials da valorizzare (ci riusciamo?)*. Yes: a Lionheart Champion costs a
-- Lionheart Blade's materials plus its own, and that is one more turn of this same function.
--
-- **A tool is not this**, and the distinction Alberto was worried about does not have to be drawn
-- here because the game has already drawn it. A tool is required to be *present* and is never
-- consumed, and the client keeps those somewhere else entirely - `SpellTotems`, which Family does
-- not read. Measured 2026-09-12 across the whole of `SpellReagents`: Arclight Spanner, Blacksmith
-- Hammer, Mining Pick, Skinning Knife and Gyromatic Micro-Adjustor are consumed by **nought**
-- recipes. So no enchant ever lists its rod, and the only place a rod is a cost is a recipe where
-- it really is a material.
--
-- **Which is not the same on every client, and the first writing of this comment said it was.**
-- Corrected by Alberto 2026-09-12 and then read out of the tables, which agree with him:
--
--     Era  7795 Runed Silver Rod  <- Silver Rod, 6 Strange Dust, 3 Greater Magic Essence,
--                                    1 Shadowgem
--     TBC  7795 Runed Silver Rod  <- Silver Rod, 6 Strange Dust, 3 Greater Magic Essence,
--                                    1 Runed Copper Rod
--
-- The same spell id, and a different bill. On Era each Runed rod takes a plain rod a blacksmith
-- made and no previous Runed rod anywhere; from Burning Crusade the chain exists, which goes with
-- the other thing that changed - there a better rod stands in for a lesser one, and on Era it does
-- not. This is the clearest case there is for the tables being shipped per expansion: one merged
-- table would have been wrong about all eight rods.
--
-- **Making one is a third source, and the cheapest of the three wins.** Alberto, 2026-09-19, off
-- a Runecloth Bag whose five Bolts of Runecloth were priced at the auction house: *for each line
-- item in its bill of material we will take the lowest of 3 possible options when they exist -
-- vendor purchase price, AH buyout price, (recursively, up to 10 levels down as today) in-house
-- crafting cost.* This reverses *bought before made*, under which a material anybody was selling
-- was never costed from its recipe at all.
--
-- **In-house means one of our own characters knows the recipe** (`RecipeIndex:OursMake`), which
-- Alberto chose the same day. The materials come from the shipped tables and cover every recipe
-- in the game, so a recipe cost is always *available*; whether it is a cost anybody here could
-- actually pay is the question. A material nobody in the family can make is bought or unknown,
-- which also narrows the 2026-09-12 rule that costed a bound intermediate from its recipe
-- whoever could make it. The top of the tooltip is not asked: *Made with* is drawn for anything
-- craftable, as it was.
--
-- A recipe cost with a material nobody has priced is no option at all, so it simply does not
-- compete - and where nothing else is left either, the line is unknown as it always was. **A
-- recipe cost short of a bound material competes only where nothing is sold**: it leaves out
-- whatever farming that material costs, so beside a real price it would always look cheaper for
-- a reason that has nothing to do with money. Where there is no price to set it against, it is
-- used as before and the total says it is short. A tie goes to buying, which is the simpler
-- thing to go and do.
--
-- **Bounded twice, and the depth is counted rather than picked.** Ten is the deepest chain there
-- is on Burning Crusade - a Runed Eternium Rod, through Adamantite, Fel Iron, Arcanite,
-- Truesilver, Golden, Silver and Copper - and the first writing of this said four, which would
-- have stopped halfway up it and reported the rest as *not for sale*. The second bound is on
-- **work**, not depth: every material with a recipe is now costed from it, whatever it sells
-- for. And the branch's own items are remembered, because a cycle would hang the client drawing
-- a tooltip - which is the one place in this addon that must never be slow.
--
-- **A slow way of making it is noted rather than counted** (Alberto, 2026-09-19, choosing it over
-- counting the lowest number and over leaving it unsaid). The cheapest route can be one nobody can
-- take today: a Primal Fire transmuted from a cheaper Primal Earth waits on the alchemist's daily
-- cooldown, and gears made from a bar and five piles somebody has to farm cost the bar and a
-- trip. *We are not counting the cost of time.* So a route that needs a crafting cooldown
-- (`Cooldowns:Known`, from the shipped tables) or leaves out a bound material never beats a price
-- that can be paid now; it is still used where nothing is for sale, and then `timed` says so.
-- What it would have saved goes in `saving`, with `why` saying which of the two it takes, and the
-- tooltip writes the total it would come to under the one counted - *Total with a crafting
-- cooldown*.
--
-- **Each material is costed once a tooltip, and that is what keeps sixty enough.** Counted
-- 2026-09-19 over every product in the shipped tables, following every material that has a
-- recipe: at most 23 recipes on Era, 49 on Mists and **72** on Burning Crusade, where one item
-- went past the bound - and once sixty were spent, a material with no price at all would have
-- been left unknown so that a cheaper one could be compared. Remembering each material's answer
-- the first time it is worked out brings the worst of the three to 34. What is remembered was
-- worked out on whichever branch reached it first, so where a cycle was cut there, it stays cut.
local MAX_DEPTH = 10
local MAX_RECIPES = 60

function Recipes:CostToMake(itemID, depth, branch, budget)
	itemID = tonumber(itemID)
	if not itemID then return nil end

	local spell = self:MadeBy(itemID)
	if not spell then return nil end

	return self:CostOfSpell(spell, depth, branch, budget, itemID)
end

-- **What a recipe costs, asked of the recipe itself.**
--
-- `CostToMake` above starts from a thing and finds the recipe that makes it. An enchant makes
-- nothing, so there is no thing to start from - and it still has a bill of materials worth adding
-- up. Asked for from play 2026-09-12 off the tooltip of *Enchant Bracer - Minor Health*, which
-- said who can make it and nothing about Strange Dust: *nel tooltip di un enchant ci va Can make it
-- come c'e adesso ma anche Made With, con il conteggio.*
--
-- `itemID`, where there is one, is only what the recursion marks on its branch to stop a cycle; a
-- recipe that makes nothing cannot be its own material, so it has nothing to mark.
function Recipes:CostOfSpell(spell, depth, branch, budget, itemID)
	spell = tonumber(spell)
	if not spell then return nil end

	local parts = self:Reagents(spell)
	if not parts then return nil end

	return self:CostOfParts(parts, spell, depth, branch, budget, itemID)
end

-- **Made by using an item one of ours owns**, and what that comes to, or nothing.
--
-- Reported from play 2026-09-19: no recipe with Refined Deeprock Salt in it ever carried the note
-- about a cooldown, because the salt is on nobody's recipe list - it comes out of a Salt Shaker,
-- and *Made with* only ever looked for a recipe. The generated table has carried the maker since
-- 2026-08-31 and now carries what using it eats (`uses`), so the shaker is priced the way a recipe
-- is: one Deeprock Salt a use.
--
-- **In-house the way a recipe is**: one of our own characters holds the maker and has the skill
-- it asks for - the Salt Shaker's 250 leatherworking - which is the test the item tooltip's *Can
-- make it* already puts. A linked family's shaker is somebody else's to ask for.
--
-- **Always slow.** The table holds only makers that make you wait (DATASOURCES, *Things made by
-- using an item*), so a route through one is a route through a cooldown, and it is noted rather
-- than counted wherever the thing can be bought.
function Recipes:CostOfMaker(itemID, depth, branch, budget)
	for _, maker in ipairs((Family.MadeByItem or {})[itemID] or {}) do
		if maker.uses and #maker.uses >= 2 then
			local members = Family.Database:Members()
			local able = false
			for _, owner in ipairs(Family.Index and Family.Index:Owners(maker.item) or {}) do
				if not owner.familyName and members[owner.key] then
					local skill = maker.skill
						and ((Family.Database:Meta(owner.key) or {}).skills or {})[maker.skill]
					if not maker.skill or (skill and (skill.rank or 0) >= (maker.rank or 0)) then
						able = true
						break
					end
				end
			end

			if able then
				local parts = {}
				for index = 1, #maker.uses - 1, 2 do
					parts[#parts + 1] = { item = maker.uses[index], count = maker.uses[index + 1] }
				end
				local out = self:CostOfParts(parts, nil, depth, branch, budget, itemID)
				if out then
					out.maker = maker.item
					return out
				end
			end
		end
	end
	return nil
end

-- The arithmetic both of those share, over a list of { item, count }.
function Recipes:CostOfParts(parts, spell, depth, branch, budget, itemID)
	depth = depth or 1
	branch = branch or {}
	budget = budget or { left = MAX_RECIPES }

	local out = { spell = spell, parts = {}, total = 0, missing = 0, bound = 0, made = 0 }

	if itemID then branch[itemID] = true end

	budget.known = budget.known or {}
	budget.ours = budget.ours
		or (Family.RecipeIndex and Family.RecipeIndex:OursMake()) or { spells = {}, items = {} }

	for _, part in ipairs(parts) do
		local each, from = cheapest(part.item)
		local row = { item = part.item, count = part.count }

		-- What making one comes to, where one of ours can make it. Once a tooltip (above).
		local spell = self:MadeBy(part.item)
		local inHouse = spell and (budget.ours.items[part.item] or budget.ours.spells[spell])
		local made = budget.known[part.item]
		if made == nil and depth < MAX_DEPTH and budget.left > 0 and not branch[part.item] then
			if inHouse then
				budget.left = budget.left - 1
				made = self:CostToMake(part.item, depth + 1, branch, budget) or false
				budget.known[part.item] = made
			elseif not spell and (Family.MadeByItem or {})[part.item] then
				-- No recipe makes it, and an item might (`CostOfMaker`).
				budget.left = budget.left - 1
				made = self:CostOfMaker(part.item, depth + 1, branch, budget) or false
				budget.known[part.item] = made
			end
		end
		local madeEach = made and made.total or nil

		-- **Slow**: making it waits on a crafting cooldown somewhere down the route, or leaves
		-- out a material somebody has to farm. Neither beats a price that can be paid today;
		-- what either would save is kept for the note under the total (above). A maker is a
		-- cooldown by construction.
		local timed = made and (made.timed or made.maker ~= nil
			or (spell and Family.Cooldowns:Known(spell) ~= nil)) or false
		local farmed = made and made.bound > 0 or false
		local slow = timed or farmed

		if madeEach and (not each or (not slow and madeEach < each)) then
			row.each, row.from = madeEach, "crafted"
			row.total = madeEach * part.count
			out.total = out.total + row.total
			out.made = out.made + 1
			-- A sub-recipe short of a material of its own is short here too.
			out.bound = out.bound + made.bound
			-- And one that waits on a cooldown, where nothing was for sale to wait less.
			out.timed = out.timed or timed
		elseif each then
			row.each, row.from = each, from
			row.total = each * part.count
			out.total = out.total + row.total
		elseif self:BoundReagent(part.item) then
			row.bound = true
			row.total = 0
			out.bound = out.bound + 1
		else
			row.unknown = true
			out.missing = out.missing + 1
		end

		-- How much less the slowest way of coming by it would be than what was counted, and
		-- why. The lowest a unit can come to is making it with every slow route inside it taken
		-- too; where the made route was counted, only the slow routes inside it are left over.
		if madeEach and row.each then
			local lowest = madeEach - (made.saving or 0)
			if lowest < row.each then
				out.saving = (out.saving or 0) + (row.each - lowest) * part.count
				out.why = out.why or {}
				if row.from ~= "crafted" then
					out.why.cooldown = out.why.cooldown or timed
					out.why.farming = out.why.farming or farmed
				end
				for reason in pairs(made.why or {}) do
					if made.why[reason] then out.why[reason] = true end
				end
			end
		end

		out.parts[#out.parts + 1] = row
	end

	if itemID then branch[itemID] = nil end

	-- Said as *nothing* rather than as a number that left something out.
	if out.missing > 0 then out.total = nil end

	return out
end

--------------------------------------------------------------------------------------------
-- The three readers, from the recipe index
--
-- Each reader below was a walk over every stored record, naming every recipe again on every
-- question, until the data-path review's step 5 (2026-09-13). They were rebuilt on the index with
-- two things taken out - the record read and the recipe named - and nothing else changed, down to
-- the order members, lists and recipes are visited in (Alberto: *le risposte devono essere le
-- stesse di oggi, riga per riga*). The walks were kept beside them and the harness held the two to
-- the same answer row for row until 4.2.0 had been played; they were taken out after (backlog 75).
--------------------------------------------------------------------------------------------

-- The index builds with this, so which lists count is decided once per member rather than on
-- every question.
function Recipes:StillHeld(meta, profession)
	return stillHeld(meta, profession)
end

-- Whether a recipe is on a timer, and whether it has come back.
--
-- A recipe carries hasCooldown only once Family has watched it run (Scanners/Professions.lua), so
-- its presence is what makes "ready" sayable at all - and its absence is not a claim that there is
-- no cooldown, only that none has been seen. A moment that has passed is the craft being ready
-- rather than a gap: a craft reading ready is evidence, because using one needs the window Family
-- scans.
local function cooldownOf(entry)
	if not entry.hasCooldown then return nil end
	local ready = not entry.readyAt or entry.readyAt <= time()
	return { ready = ready, readyAt = (not ready) and entry.readyAt or nil }
end

-- Who in the family knows one particular recipe, found by its identifier and by nothing else.
--
-- `Crafters` below answers a different and larger question - who has the profession, and how
-- each of them stands with a recipe named like this - and it needs the item's name and its
-- skill requirement read off a tooltip to do it. This needs neither: given the spell, it is a
-- lookup, and the answer is a plain fact rather than a judgement.
--
-- Which is what a recipe's own tooltip wants. An enchant has no item to be named after, no
-- subtype to be recognised by and no skill line written on it, so the route that answers for
-- a crafted object cannot answer for it at all - and the panel two inches away was listing
-- the very people the tooltip left out.
function Recipes:KnowersOf(spellID, itemID, itemName)
	-- Where the caller has only the item, the client's tables often know which spell it
	-- teaches - and an id settles it where a name cannot.
	spellID = spellID or self:TaughtBy(itemID)

	if not ((spellID and spellID ~= 0) or (itemID and itemID ~= 0) or itemName) then
		return {}
	end

	-- **The name is the last resort, and only where no table named the spell.** Matching by name
	-- asks the client to name every recipe of every list in another language, one spell at a
	-- time; with the spell in hand the ids answer, and a recipe recorded with neither id is the
	-- one thing given up - records old enough to carry neither.
	local byName = itemName and not (spellID and spellID ~= 0)

	-- One line per member, not one per profession that can make it.
	--
	-- Some things are made two ways: a Truesilver Bar is smelted by a miner and transmuted by
	-- an alchemist, and a character with both trades matched twice - the `break` below leaves
	-- the recipe loop and the profession loop went on. The count at the top of the block
	-- counted them twice, and since the block shows five names and then says how many more
	-- there are, a duplicate took a visible place from somebody real. Reported from play, on a
	-- Truesilver Bar, as alchemists missing from a list that had room for them.
	--
	-- Where both trades match, the entry that says more is kept: one carrying a cooldown over
	-- one that does not, and the higher rank between two of a kind. A transmute on a timer is
	-- the answer somebody wants; "smelts it, rank 300" is true and says less.
	local found, best = {}, {}

	local function better(new_, old_)
		if not old_ then return true end
		local newTimer = new_.cooldown and 1 or 0
		local oldTimer = old_.cooldown and 1 or 0
		if newTimer ~= oldTimer then return newTimer > oldTimer end
		return (new_.rank or 0) > (old_.rank or 0)
	end

	for _, who in ipairs(Family.RecipeIndex:Everybody()) do
		local key, meta = who.key, who.meta

		for _, list in ipairs(who.part.lists) do
			local profession = list.profession
			-- Skipped where they have unlearnt it: the list stays on the record and the
			-- skill does not, and saying they can still make it is the one thing this
			-- block must not do.
			for _, recipe in ipairs(list.held and list.recipes or {}) do
				-- Either identifier, and the name only where neither is present -
				-- which on Classic Era is most of enchanting. The name is this
				-- client's word for the recipe against this client's word for the
				-- item, so both sides are in one language (§2.1).
				local matched = (spellID and spellID ~= 0 and recipe.spellID == spellID)
					or (itemID and itemID ~= 0 and recipe.itemID == itemID)

				if not matched and byName and not recipe.itemID then
					matched = teaches(itemName, recipe.name)
				end

				if matched then
					local candidate = {
						key = key,
						name = meta.name or key,
						classFile = meta.classFile,
						realm = meta.realm,
						faction = meta.faction,
						rank = (meta.skills or {})[profession]
							and meta.skills[profession].rank or nil,
						cooldown = cooldownOf(recipe),
						-- Whose character it is, where it is not one of ours. The
						-- reason is the one the item tooltip gives: a name against a
						-- count reads as *I can go and get that*, and for somebody
						-- else's character that is not true.
						familyName = who.familyName,
					}

					if better(candidate, best[key]) then best[key] = candidate end
					break
				end
			end
		end
	end

	for _, who in pairs(best) do found[#found + 1] = who end

	-- Whoever cannot do it yet goes last, soonest of them first, and everybody else keeps
	-- the old order: highest skill, then by name - the same order the whole-family search
	-- puts them in, so the two do not disagree about who to ask first. For a transmute the
	-- rank is not the question and the timer is (§4.5), and the guild's half of this block
	-- sorts by exactly the same rule.
	table.sort(found, function(a, b)
		local aWaiting = (a.cooldown and not a.cooldown.ready) and 1 or 0
		local bWaiting = (b.cooldown and not b.cooldown.ready) and 1 or 0
		if aWaiting ~= bWaiting then return aWaiting < bWaiting end

		if aWaiting == 1 and (a.cooldown.readyAt or 0) ~= (b.cooldown.readyAt or 0) then
			return (a.cooldown.readyAt or 0) < (b.cooldown.readyAt or 0)
		end

		if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) > (b.rank or 0) end
		return tostring(a.name) < tostring(b.name)
	end)

	return found
end

-- Every recipe anybody in the family knows whose name matches, and who knows it.
--
-- **Siblings too**, since 2026-09-05. This walked `Database:Members` alone, which has never
-- heard of a borrowed key, so a linked family's characters could not appear in the search
-- however much they had shared and however loudly the panel said *whole family*. Reported from
-- play, and it is L-052's class for the fourth time - a reader that knows only our own records,
-- answering a question about everybody, with nothing saying it had answered half.
--
-- Siblings and not everyone a link shares, which is the same population every other whole-family
-- list uses: a sibling is the decision that somebody belongs in my lists beside my own (§6), and
-- this is a list. `RecipeIndex:Everybody` gathers them for all three readers here.
function Recipes:Search(needle, limit)
	if type(needle) ~= "string" or needle == "" then return {} end

	needle = needle:lower()
	limit = limit or 200

	local byName, order = {}, {}

	for _, who in ipairs(Family.RecipeIndex:Everybody()) do
		local key, meta = who.key, who.meta

		for _, list in ipairs(who.part.lists) do
			local profession = list.profession
			-- The same skip as `KnowersOf`, and for the same reason: a search that finds a
			-- recipe under somebody who has unlearnt the profession is answering the
			-- question wrongly rather than generously.
			for _, recipe in ipairs(list.held and list.recipes or {}) do
				-- The name this client uses, falling back to the one recorded. Both are
				-- searched: a family holds lists read on other people's clients, and
				-- somebody typing their own language should not find fewer of them.
				local name, was = recipe.name, recipe.was
				if name and (name:lower():find(needle, 1, true)
					or (was and was:lower():find(needle, 1, true))) then
					-- Keyed by the recipe's spell where it has one, so the same
					-- enchant recorded on a French client and an English one is one
					-- line rather than two - the id is the same in every language and
					-- the name is not (§2.1, and the reason it matters).
					--
					-- Where there is no id, by recipe and profession together: two
					-- professions can make things of the same name, and "who can make
					-- this" is a different answer for each of them.
					--
					-- Or by the item it makes where the client gave no spell, which on
					-- Classic Era is most recipes (DATASOURCES §2). Without that rung
					-- an Era row keyed by its word could never meet a guild row keyed
					-- by an id, and the same recipe appeared twice on one screen.
					--
					-- **The item with its profession, and a twin by its spell** (backlog
					-- 111). The item alone made one row of a miner's and an alchemist's
					-- Truesilver, and of the two transmutes that make Essence of Earth:
					-- the first met took the row and the second's members joined it. A
					-- recipe whose product has two makers in one profession carries the
					-- spell the scanner matched on the window's own word, which is the
					-- same id in every language where the word is not.
					local spell = recipe.spellID or recipe.matchedSpellID
					local id = spell and ("spell:" .. spell)
						or recipe.itemID and ("item:" .. recipe.itemID .. "\0"
							.. tostring(profession))
						or (profession .. "\0" .. name)

					-- Where the same recipe is held under two professions - a real one
					-- and something that is not in the client's table, like a rogue's
					-- poisons or a death knight's runeforging - the identified one is the
					-- better label. "Copper Chain Belt, Runeforging" is not wrong only in
					-- a harness.
					if byName[id] and type(byName[id].profession) ~= "number"
						and type(profession) == "number" then
						byName[id].profession = profession
					end

					if not byName[id] then
						byName[id] = {
							name = name,
							id = recipe.spellID,
							profession = profession,
							icon = recipe.icon,
							spellID = recipe.spellID,
							itemID = recipe.itemID,
							members = {},
							-- Who is already on this row. One member is one answer to
							-- "who can make this", however many times their record
							-- happens to say so.
							listed = {},
						}
						order[#order + 1] = byName[id]
					end

					-- **Once each.** This was a plain insert, and a member whose record
					-- holds the same recipe twice - which a stored list can, because the
					-- scanner writes back every row the client's window listed - was
					-- drawn twice on one line. Reported from play as "Smith, Smith" on a
					-- transmute, with the realm on both because two identical names in
					-- one list is exactly what makes `NamesOf` add it.
					--
					-- Fixed where two becomes visible rather than where two comes from:
					-- what the client's window listed twice is a question this cannot
					-- answer, and the scanner now says so in the debug log instead of
					-- being made to guess.
					local cooldown = cooldownOf(recipe)
					local row = byName[id]
					local already = row.listed[key]

					if already then
						-- The timer is the one thing worth taking from a second copy,
						-- and "has a cooldown" is not the test. A record with
						-- `hasCooldown` and no `readyAt` answers *ready*, so the first
						-- copy already carries one and the second's real timer would be
						-- thrown away - the row saying a transmute is ready that is
						-- three hours off. Taken when we had none, or when what we have
						-- claims ready and this one knows better. Never the other way:
						-- ready must not be able to overwrite a running timer.
						if cooldown and (not already.cooldown
							or (already.cooldown.ready and not cooldown.ready)) then
							already.cooldown = cooldown
						end
					else
						local member = {
							key = key,
							name = meta.name or key,
							classFile = meta.classFile,
							realm = meta.realm,
							faction = meta.faction,
							-- Whose character it is, where it is not one of ours.
							-- The same reason the possessions search carries it: a
							-- name on a list of who can make something is read as
							-- *somebody I can log in on*, and for a linked family's
							-- character that is not true - they are somebody to ask.
							familyName = who.familyName,
							rank = (meta.skills or {})[profession]
								and meta.skills[profession].rank or nil,
							cooldown = cooldown,
						}
						row.listed[key] = member
						table.insert(row.members, member)
					end
				end
			end
		end
	end

	-- The guild's answer onto the same rows, and rows of its own for anything only a
	-- guildmate knows - which is the case the whole feature exists for.
	guildCrafters(byName, order, needle, limit)

	-- Whoever cannot do it yet last, soonest of them first: the same rule the guild half
	-- above sorts by and the same rule both tooltip blocks sort by, so the four surfaces
	-- that answer "who can make this" never disagree about who to ask.
	for _, found in ipairs(order) do
		table.sort(found.members, function(a, b)
			local aWaiting = (a.cooldown and not a.cooldown.ready) and 1 or 0
			local bWaiting = (b.cooldown and not b.cooldown.ready) and 1 or 0
			if aWaiting ~= bWaiting then return aWaiting < bWaiting end

			if aWaiting == 1
				and (a.cooldown.readyAt or 0) ~= (b.cooldown.readyAt or 0) then
				return (a.cooldown.readyAt or 0) < (b.cooldown.readyAt or 0)
			end

			return a.name < b.name
		end)
	end

	table.sort(order, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		-- Two professions can hold the same word, and a guild row's profession is a skill
		-- line while an unidentified family row's is the word the client used. Compared as
		-- strings so that a number never meets a word in a comparison the sort cannot make.
		return tostring(a.profession) < tostring(b.profession)
	end)

	while #order > limit do table.remove(order) end
	return order
end

-- Everybody who has the profession, and what they can do about this recipe. Only them: a
-- member without the profession has nothing to say about a pattern and is left off entirely.
--
-- `required` is the skill the recipe needs, read off the item's own tooltip, and may be nil -
-- in which case nobody is told they cannot learn it yet, because nothing is known about what
-- it would take. Guessing there would be worse than the gap.
function Recipes:Crafters(profession, itemName, required, minLevel, itemID)
	local found = {}

	-- Which branch this recipe belongs to, if any. Nil for the great majority of recipes,
	-- which anybody with the profession can learn.
	local needs = itemID and (Family.RecipeNeeds or {})[itemID] or nil

	-- And which spell it teaches, and which item that spell makes, where the client's tables
	-- know. An id beats every name test below it: the spell is what makes this right for
	-- enchanting, and the product is what makes it right for a Classic Era trade skill, whose
	-- record carries no spell to compare against at all.
	local taught = self:TaughtBy(itemID)
	local made = self:Makes(itemID)

	-- The item's subtype is a word in this client's language; members are filed by identity.
	-- Resolving it here is what lets a French client's Couture find a member whose window
	-- was opened in English - which it could not do while both sides were words.
	local wanted = Family:SkillLineFor(profession) or profession

	for _, member in ipairs(Family.RecipeIndex:Everybody()) do
		local key, meta = member.key, member.meta
		local skill = (meta.skills or {})[wanted]

		if skill then
			local list = member.part.byProfession[wanted]
			local recipes = list and list.recipes

			local knows = false
			if recipes then
				for _, recipe in ipairs(recipes) do
					if taught and recipe.spellID == taught then
						knows = true
						break
					end

					if made and recipe.itemID == made then
						knows = true
						break
					end

					-- Both sides of this in the same language. itemName comes from the
					-- client and is therefore in the reader's, and the recipe name the
					-- index holds was resolved on this client too - where the recorded
					-- name, in whoever scanned it, compared a French item against an
					-- English recipe and matched nothing.
					if teaches(itemName, recipe.name) then
						knows = true
						break
					end
				end
			end

			-- Whether this member is on the branch the recipe belongs to. Only asked of
			-- recipes that have one.
			local onBranch = true
			if needs then
				if not meta.specsSeen then
					-- Never asked. Not the same as "took a different branch", and saying
					-- so would be inventing an answer for every member recorded before
					-- Family knew to ask (§2.2). Fills in at their next login.
					onBranch = nil
				else
					onBranch = false
					for _, spell in ipairs(meta.specs or {}) do
						if spell == needs then onBranch = true break end
					end
				end
			end

			-- The order these are decided in is the order they are true in. A member who
			-- knows it is not also short of skill; one whose recipes have never been read
			-- is not reported as able to learn something they may have learnt years ago.
			--
			-- The branch sits above skill and level because it is the one that never
			-- changes: another twenty points of blacksmithing will come, and an armoursmith
			-- will still never make a sword.
			local state
			if knows then
				state = "knows"
			elseif not recipes then
				state = "unknown"
			elseif onBranch == nil then
				state = "unknown"
			elseif onBranch == false then
				state = "branch"
			elseif required and (skill.rank or 0) < required then
				state = "later"
			elseif minLevel and minLevel > 0 and (meta.level or 0) < minLevel then
				state = "level"
			else
				state = "can"
			end

			found[#found + 1] = {
				key = key,
				name = meta.name or key,
				classFile = meta.classFile,
				realm = meta.realm,
				faction = meta.faction,
				rank = skill.rank,
				maxRank = skill.maxRank,
				level = meta.level,
				state = state,
				-- What they would have had to take. Carried as the spell's id; the word for
				-- it is the client's to supply, in the language of whoever is reading.
				needs = needs,
				-- Whose character it is, where it is not one of ours. Same field and
				-- same reason as `KnowersOf` above and the item tooltip beside it.
				familyName = member.familyName,
			}
		end
	end

	-- Knows it, then can, then the ones that are only a matter of time, then the ones
	-- nothing can be said about, and last the ones for whom it is never going to happen.
	-- Highest skill first inside each, which is the order somebody deciding who to send is
	-- reading them in.
	--
	-- A state missing from here sorts as nil and throws inside table.sort, which is how the
	-- branch state announced itself the moment it was first returned. Anything added above
	-- has to be added here.
	local ORDER = { knows = 1, can = 2, later = 3, level = 4, unknown = 5, branch = 6 }

	table.sort(found, function(a, b)
		if a.state ~= b.state then return (ORDER[a.state] or 99) < (ORDER[b.state] or 99) end
		if (a.rank or 0) ~= (b.rank or 0) then return (a.rank or 0) > (b.rank or 0) end
		return a.name < b.name
	end)

	return found
end
