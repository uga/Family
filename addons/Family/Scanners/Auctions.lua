-- Family - an alt manager for World of Warcraft Classic
-- Copyright (C) 2026 Alberto Pittaluga
--
-- This program is free software: you can redistribute it and/or modify it under the
-- terms of the GNU General Public License as published by the Free Software
-- Foundation, either version 3 of the License, or (at your option) any later version.
-- See the LICENSE file at the root of this repository.

-- What a member has up for sale, and what they have bid on.
--
-- Readable only at an auction house, so this is a photograph of the last visit like the bank
-- is - except that auctions expire on their own, which the bank does not. An auction seen two
-- days ago on a twelve hour listing is not there any more, and Family works that out from the
-- time left it recorded rather than pretending the snapshot is still true.
--
-- The list has to be asked for before it can be read: GetOwnerAuctionItems starts the query
-- and the answer arrives as an event.

local _, Family = ...

local Auctions = {}
Family.Auctions = Auctions

-- The client reports time left as one of four buckets rather than a number. These are the
-- upper bound of each in seconds, which is what an expiry has to be worked out from.
local BUCKET_SECONDS = { 1800, 7200, 43200, 172800 }

local function timeLeftSeconds(bucket)
	return BUCKET_SECONDS[tonumber(bucket) or 0] or 0
end

--------------------------------------------------------------------------------------------

local function readList(which)
	local count = Family:TryCall(GetNumAuctionItems, which)
	if not count or count == 0 then return {} end

	local entries = {}

	for index = 1, count do
		local name, _, quantity, _, _, _, _, minBid, _, buyout, bidAmount,
			highBidder, _, _, _, _, itemID = Family:TryCall(GetAuctionItemInfo, which, index)

		-- **A sold auction is not something on sale.**
		--
		-- Measured on Burning Crusade 2026-09-10, thirteen rows on one character: the three the
		-- window labels *Sold* answer a quantity of nought and a minimum bid of nought, with the
		-- buyout carrying the amount on its way to the mailbox - 14s97c, 25s36c, 16s38c, which is
		-- what the window draws beside them as *Incoming Amount*. All ten live ones answer a real
		-- quantity.
		--
		-- They were already being left out, and for the wrong reason: the client gives a sold
		-- auction no time left either, so it read as expired and `Live` dropped it. The totals
		-- were right by accident. A client that answered with a real bucket there would have
		-- folded money already earned into what is still for sale, and nothing would have said so.
		if name and (tonumber(quantity) or 0) > 0 then
			local bucket = Family:TryCall(GetAuctionItemTimeLeft, which, index)

			entries[#entries + 1] = {
				id = itemID,
				count = quantity or 1,
				-- **What it actually is**, where the id does not say (backlog 67).
				--
				-- The same field name and the same rule as the bags, the bank, the
				-- mailbox and the guild bank: `Family:ItemString` answers for an item
				-- carrying a suffix, an enchant or a gem and answers nothing for the
				-- ordinary case. Without it a member's own *of the Bear* sword, listed
				-- at the auction house, was counted under the plain sword - so hovering
				-- the Bear one said the family had none while one of them was on sale.
				item = Family:ItemString(
					Family:TryCall(GetAuctionItemLink, which, index)),
				minBid = minBid or 0,
				buyout = buyout or 0,
				bid = bidAmount or 0,
				hasBid = (bidAmount or 0) > 0,
				highBidder = highBidder and true or false,
				bucket = tonumber(bucket) or 0,
				-- Recorded as a moment rather than a duration, so it keeps meaning
				-- something after the window is shut.
				expiresBy = time() + timeLeftSeconds(bucket),
			}
		end
	end

	return entries
end

-- **What this character has up for sale, on the newer auction house.**
--
-- The repair for backlog 56: everything above reads calls that exist on Mists and answer nothing,
-- so *what a member has up for sale* has been empty there since Family first ran on that build,
-- and nothing announced it because nought auctions is what somebody with no auctions has.
--
-- Eight rows read on a live client 2026-09-10, with Auctionator and without it, identically - and
-- a stackable good carries the same fields as a single item, which one row could not have shown:
--
--     auctionID 483115863   itemKey { itemID=5527, itemLevel=15, itemSuffix=0 }
--     buyoutAmount 1999     quantity 12    status 0    timeLeftSeconds 85944
--
-- **`buyoutAmount` is the price of one**, confirmed by the person who typed it rather than
-- inferred from the numbers: twelve clams at 19s99c is 19s99c *each*. The record this writes into
-- has always held the whole auction's buyout, because that is what the older call gives - so this
-- multiplies, and getting that backwards would have had the summary out by whatever somebody's
-- stack sizes happened to be, silently. One row of 152 Solid Stone is the difference between
-- 3s98c and 605g.
--
-- **`timeLeftSeconds` is real seconds**, so no bucket has to be translated and the expiry is
-- exact rather than an upper bound.
--
-- **What is not here is bids.** No row carried a bid field, and every one of the eight was a
-- buyout-only listing - so *the field is absent* and *there was nothing to bid on* cannot be told
-- apart from this reading. A bid is read where the client offers one and defaults to nought
-- otherwise, which is what the older reader already does with the same meaning.
local function readModernOwned()
	if not C_AuctionHouse then return {} end

	local count = tonumber((Family:TryCall(C_AuctionHouse.GetNumOwnedAuctions))) or 0
	if count < 1 then return {} end

	local entries = {}

	for index = 1, count do
		local row = Family:TryCall(C_AuctionHouse.GetOwnedAuctionInfo, index)
		local key = type(row) == "table" and row.itemKey
		local itemID = type(key) == "table" and tonumber(key.itemID) or nil

		if itemID then
			local quantity = tonumber(row.quantity) or 1
			local each = tonumber(row.buyoutAmount) or 0
			local left = tonumber(row.timeLeftSeconds)
			local bid = tonumber(row.bidAmount) or 0

			entries[#entries + 1] = {
				id = itemID,
				count = quantity,
				-- As above, and only where the client offers one. The eight rows read on
				-- Mists 2026-09-10 carried `auctionID`, `itemKey`, `buyoutAmount`,
				-- `quantity`, `status` and `timeLeftSeconds` and **no link**, so this is
				-- expected to be nil on that build and is read rather than assumed: an
				-- `itemKey.itemSuffix` is there, in the newer house's own numbering,
				-- and turning that into a heading without comparing it against an item
				-- string first is the mistake L-071 records.
				item = type(row.itemLink) == "string"
					and Family:ItemString(row.itemLink) or nil,
				minBid = tonumber(row.minBid) or 0,
				-- The whole auction, which is what this field has always meant.
				buyout = each * quantity,
				bid = bid,
				hasBid = bid > 0,
				-- Meaningless on one's own listings, and false is what the older reader
				-- writes for them too.
				highBidder = false,
				bucket = 0,
				-- Exact here rather than the upper bound of a bucket.
				expiresBy = left and (time() + left) or time(),
			}
		end
	end

	return entries
end

function Auctions:Scan()
	local key = Family:CurrentMember()

	-- Both routes, neither gated, each silent where it does not apply - the same arrangement
	-- the prices use, and for the same reason: all eight of the older symbols are present on
	-- the build where none of them work, so nothing can be asked *which house is this*.
	local selling = readList("owner")
	if #selling == 0 then selling = readModernOwned() end

	-- No bidder list on the newer house has been read, so this stays what the older call
	-- answers - which on Mists is nothing, honestly rather than wrongly.
	local bidding = readList("bidder")

	local payload = Family.Database:Payload(key) or {}
	payload.auctions = {
		selling = selling,
		bidding = bidding,
		seen = time(),
	}
	Family.Database:SetPayload(key, payload, "auctions")

	Family.Database:SetMeta(key, {
		auctionsSelling = #selling,
		auctionsBidding = #bidding,
		auctionsSeen = time(),
	})

	Family:Debug("scanned auctions: %d selling, %d bidding", #selling, #bidding)
end

-- Everything still listed as of now. An auction whose latest possible expiry has passed is
-- gone whatever the snapshot said, and saying otherwise would be worse than saying nothing.
function Auctions:Live(record)
	if not record then return {}, {} end

	local now = time()
	local selling, bidding = {}, {}

	for _, entry in ipairs(record.selling or {}) do
		if (entry.expiresBy or 0) > now then selling[#selling + 1] = entry end
	end
	for _, entry in ipairs(record.bidding or {}) do
		if (entry.expiresBy or 0) > now then bidding[#bidding + 1] = entry end
	end

	return selling, bidding
end

--------------------------------------------------------------------------------------------
-- Winning one, which the server posts to you as mail
--
-- Buying something out sends it by mail, exactly as posting to an alt does - so it belongs in
-- the same "in the post" count, and a character who bought something and logged off without
-- collecting it says so from any other character. Asked for from play.
--
-- **The server decides whether it was a buyout, not us.** The first design compared the bid
-- against the auction's buyout price, which means knowing where `GetAuctionItemInfo` puts that
-- price, and it moves between expansions. It is not needed: the bid is remembered whatever
-- kind it was, and nothing is recorded until the client is told the auction was won. A buyout
-- somebody beat you to, or one there was not gold for, is never told that - so it writes
-- nothing, which is the same guarantee `MAIL_SEND_SUCCESS` gives the outgoing side.
--
-- Measured 2026-08-31 on a French Era client, buying one item out:
--
--     CHAT_MSG_SYSTEM  Vous avez gagn\195\169 les ench\195\168res pour Cristal des arcanes
--     CHAT_MSG_SYSTEM  Offre accept\195\169e.
--     AUCTION_BIDDER_LIST_UPDATE
--
-- Two messages and only the first one means this. `ERR_AUCTION_BID_PLACED` - the second - is
-- said for any bid at all, and a bid is not an item on its way.
--------------------------------------------------------------------------------------------

-- How long a remembered bid stays worth committing. The confirmation arrives in the same
-- breath as the bid; a minute later it belongs to something else the player has done since.
local WON_WINDOW = 30

-- "You won an auction for %s", turned into something to match against, out of the client's
-- own string. Never the English, and never the French either: `ERR_AUCTION_WON_S` is the same
-- global in every language, which is the whole reason to build the pattern rather than write
-- one. The same three steps `ITEM_SPELL_CHARGES` gets in Core.lua, minus the plural markup,
-- which this string does not carry.
local builtFrom, builtPattern

local function wonPattern()
	local format = _G.ERR_AUCTION_WON_S
	if type(format) ~= "string" or format == "" then return nil end
	if builtFrom == format then return builtPattern end

	local escaped = format:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	escaped = escaped:gsub("%%%%s", ".+")

	builtFrom, builtPattern = format, "^" .. escaped .. "$"
	return builtPattern
end

-- What was last bid on, held between the bid and the server's answer.
local pending

-- Read as the bid is made, because the browse list is rebuilt underneath it a moment later.
function Auctions:NoteBid(list, index)
	pending = nil
	if list ~= "list" then return nil end

	local link = Family:TryCall(GetAuctionItemLink, list, index)
	local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
	if not id then return nil end

	-- Captured into a table rather than off a run of placeholders, which survives the
	-- signature changing underneath it (L-032). The stack size is the third return on every
	-- client this addon supports; where it is not a sensible number, one is the honest guess
	-- and the id is the part that matters.
	local row = { Family:TryCall(GetAuctionItemInfo, list, index) }
	local count = tonumber(row[3])
	if not count or count < 1 then count = 1 end

	pending = { id = id, count = count, item = Family:ItemString(link), at = time() }
	return pending
end

-- **Whose auctions are in this house, counted by the seller's realm.**
--
-- Backlog 91, Alberto 2026-09-18: *realms of the same realm group share AH markets. I think this
-- is true but let's verify it is.* DATASOURCES has measured the connected groups on Era and Mists
-- - guilds span them and whispers cross them - and recorded nothing about the auction house, so
-- the claim is not something Family may act on yet.
--
-- The older house names the seller of every listing, and a seller from another realm of the group
-- showing up in this realm's house settles it: the house is shared. So the browse list the player
-- is already looking at is read for sellers and counted by the realm written after their name. A
-- seller on this realm is written without one. Nothing is queried and nothing is kept - this is a
-- reading for a person, and it is read the moment it is asked for.
--
-- **Which return carries the seller was never recorded here**, so the first row comes back whole
-- for the probe to print, and the choice below - the full name at fifteen, the short one at
-- fourteen - is what that printout confirms or corrects.
function Auctions:SellerRealms()
	local rows = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0
	local here = Family:TryCall(GetNormalizedRealmName)
	if type(here) ~= "string" or here == "" then here = Family:TryCall(GetRealmName) end

	local tally, first, named, inFull = {}, nil, 0, 0
	for index = 1, rows do
		local row = { Family:TryCall(GetAuctionItemInfo, "list", index) }
		if index == 1 then first = row end

		local full, short = row[15], row[14]

		-- **How many were named in full, counted apart from how many were named at all.**
		--
		-- Read on Era 2026-09-18, twice: the seller is at fourteen - `Dobster`, `Onuris` - and
		-- fifteen is **nil**. A short name carries no realm and never can, so on a list where
		-- nothing is named in full every seller is filed under this realm whatever house they
		-- are really in, and the probe's *nobody from elsewhere* would be printed just as
		-- readily by a shared house as by a separate one. That is a blind spot reported in the
		-- words of a negative, which is the one thing a probe must not do.
		--
		-- So the two are counted separately and the command says which it had. Where nothing
		-- was named in full there is nothing to conclude, and it says that instead.
		local hasFull = type(full) == "string" and full ~= ""
		if hasFull then inFull = inFull + 1 end

		local seller = hasFull and full
			or ((type(short) == "string" and short ~= "") and short or nil)

		if seller then
			named = named + 1
			-- A character's name cannot hold a hyphen, so whatever follows the first one is a
			-- realm. No hyphen is a seller on this realm, and is counted as this realm.
			local realm = seller:match("^[^%-]+%-(.+)$") or here or "?"
			tally[realm] = (tally[realm] or 0) + 1
		end
	end

	return { rows = rows, named = named, inFull = inFull, tally = tally, first = first,
		here = here }
end

-- The server says it was won. Now it is a fact about this character's mailbox.
function Auctions:NoteWon()
	local won = pending
	pending = nil

	if not won then return false end
	if time() - (won.at or 0) > WON_WINDOW then return false end

	return Family.Mail:CommitWon(won)
end

--------------------------------------------------------------------------------------------
-- What things are going for
--
-- Asked for 2026-09-10: remember the buyout of what is on sale, so that Family can eventually say
-- what everything a family holds is worth. Read from the browse list the player is already
-- looking at - `AUCTION_ITEM_LIST_UPDATE` fires many times while somebody searches, measured on a
-- live Era client 2026-08-31 and written up in `docs/DATASOURCES.md`. Nothing is queried here.
--
-- **Not account-wide.** An auction price belongs to one realm and one faction, unlike everything
-- else Family keeps in `FamilyDB`, so the store is keyed by both before the item. The neutral
-- auction house is a third market and is filed under the reader's own faction, which is what they
-- would pay there and is not the same as what their side's own house is asking - a known
-- imprecision rather than a solved problem.
--------------------------------------------------------------------------------------------

-- Which market this character belongs to. Both parts are the client's own English tokens rather
-- than anything a reader sees, so a record written on a German client lines up with one written
-- here.
--
-- **This is the lookup key** - whose prices value this character's things - and it is their own
-- realm and their own side whatever house they happen to be standing in.
local function market()
	local realm = Family:TryCall(GetRealmName)
	local faction = Family:TryCall(UnitFactionGroup, "player")
	if type(realm) ~= "string" or realm == "" then return nil end
	return realm .. "\30" .. (type(faction) == "string" and faction or "?")
end

-- **The neutral house's own key**, one per realm and shared by both sides of it.
--
-- A star rather than a word: `UnitFactionGroup` can answer **Neutral** for a real player - a
-- pandaren who has not chosen - and a key that collided with that would file one character's
-- prices in the shared store.
local NEUTRAL = "*"

local function neutralMarket(where)
	where = where or market()
	if type(where) ~= "string" then return nil end
	local realm = where:match("^(.-)\30")
	return realm and (realm .. "\30" .. NEUTRAL) or nil
end

Auctions.NEUTRAL = NEUTRAL

-- **Whether this is the neutral house**, asked of the auctioneer rather than of their name.
--
-- Backlog 66, and measured on Burning Crusade 2026-09-12 at both kinds in one session:
--
--     Ironforge   Auctioneer Lympkin  / Alliance / true    deposit rate 5
--     Everlook    Auctioneer Grizzlin / nil      / true    deposit rate 25
--
-- Two discriminators and this uses the first. **A faction of nil is the answer, and only where
-- somebody is actually there**: nothing targeted answers nil as well, and reading that as *the
-- neutral house* would file a whole realm's prices in the shared store from a tooltip. So the
-- name is what says an auctioneer was found, and the faction is what says which kind.
--
-- The rate is not used, though it is the cleaner-looking of the two. Keying on **25** would be
-- recognising a house by a magic number that is a property of one build, which is the shape §2.1
-- refuses; the faction is a thing the client is answering *about that unit*.
--
-- `npc` and `target` both answer on Burning Crusade and Mists, and Classic Era answers under
-- `target` alone - measured 2026-09-11 - so the first that names anybody is the one asked.
--
-- Three answers, not two: true, false, and **nil for nobody has been asked**, which is not the
-- same as *not neutral* and must not be stored as one.
function Auctions:HouseIsNeutral()
	for _, unit in ipairs { "npc", "target" } do
		local name = Family:TryCall(UnitName, unit)
		if type(name) == "string" and name ~= "" then
			local faction = Family:TryCall(UnitFactionGroup, unit)
			return type(faction) ~= "string"
		end
	end

	return nil
end

-- **Where a reading taken right now belongs**, which is not always where this character's things
-- are valued. A price read at the goblin house is true for both sides of that realm, so it is
-- filed under the realm and not under the reader.
local function readingMarket()
	local mine = market()
	if not mine then return nil end
	if Auctions:HouseIsNeutral() == true then return neutralMarket(mine) or mine end
	return mine
end

-- **What counts as one reading, and why it has to be a visit rather than a page.**
--
-- The rule asked for is *the freshest wins, and among the freshest the lowest*. Taken literally
-- as "the last page seen wins" it loses money: search Black Lotus, see 40g, open page two of the
-- same search, see 60g - and the record now says 60 for something you could have had at 40.
--
-- So a reading is an auction house **visit**. The first sighting of an item in a visit replaces
-- whatever was there, however old or new; every later sighting in the same visit keeps the lower.
-- Emptied when the window opens and again when it closes, so nothing survives to make yesterday's
-- browse look like today's.
local seenThisVisit = {}

-- **Whether Family is reading this house at all**, which is a switch a player owns.
--
-- Asked for 2026-09-12. With it off, Family values what a family holds at what a vendor pays -
-- which the game states for nearly everything - and reads nothing here: no page, no loaded list
-- somebody else delivered, no walk, and no tab on the auction window.
--
-- **What is already saved is kept.** Turning it off is a decision about what Family does from
-- now on, not an instruction to throw away a market somebody spent an hour reading; turning it
-- back on finds it where it was. So this gates the reading and the *use*, and never the store.
--
-- Guarded, because `Family.Extras` arrives in its own file and this one is asked at login by a
-- capability probe before much else is up.
function Auctions:PricesWanted()
	local extras = Family.Extras
	if not extras then return true end
	return extras:On("auctionPrices")
end

-- **The prices to value things with**, which is the store when the switch is on and nothing at
-- all when it is off. Its own name because *where the prices are kept* and *what may be priced
-- from them* are two questions, and a caller wanting the first is a writer.
-- **Whether Family will read the house itself**, which is a second switch and a different
-- question from whether it reads prices at all.
--
-- Alberto's call 2026-09-12, after measuring where a read's five minutes go: *lasciamolo com'e.
-- Negli extra pero lo abilitiamo/disabilitiamo.* Listening costs nothing and fills the store
-- from whatever the player does anyway, including another addon's whole-house scan; walking the
-- house a page at a time is minutes of a client that has to stay open, and is worth having only
-- where nothing else is going to deliver that list.
--
-- Reading prices off is reading the house off too: there would be nothing to do with the pages.
function Auctions:WalkWanted()
	if not self:PricesWanted() then return false end

	local extras = Family.Extras
	if not extras then return true end
	return extras:On("houseWalk")
end

function Auctions:MarketPrices(where)
	if not self:PricesWanted() then return nil end
	return self:Prices(where)
end

-- **And the realm's shared house beside it**, for a caller walking a whole index: two tables to
-- look in rather than a function call per item, because that walk is every item every member
-- holds and `Worth` runs it on every draw of the summary.
function Auctions:NeutralPrices(where)
	if not self:PricesWanted() then return nil end
	local shared = neutralMarket(where)
	return shared and self:Prices(shared) or nil
end

function Auctions:Prices(where)
	if type(_G.FamilyDB) ~= "table" then return {} end
	FamilyDB.auctionPrices = FamilyDB.auctionPrices or {}

	where = where or market()
	if not where then return {} end

	FamilyDB.auctionPrices[where] = FamilyDB.auctionPrices[where] or {}
	return FamilyDB.auctionPrices[where]
end

--------------------------------------------------------------------------------------------
-- Auditing what was collected (backlog 81)
--
-- Asked for 2026-09-15, from play on Mists: two members' Worth came to a million gold each, and
-- it was not arithmetic. A couple of items had been read at a price of one somebody - a player
-- or a bot - had listed far above the market, and the visit rule filed it, because nothing
-- cheaper was listed that visit. *There is I guess no way to prevent this*; what can be had is a
-- place to see every price, delete one that is wrong, and keep an item out until the listings
-- misleading everybody are gone.
--
-- **Per market, all of it.** A price is realm and side, and so is a lie about one: a troll on one
-- house says nothing about another.
--
-- **A ban keeps the price out of every figure Family works out, and nothing else.** First built
-- to clear the price and refuse new ones; changed the same day, Alberto: *how do I see if I can
-- lift a ban? By searching the AH of course. So a Ban should not avoid collecting the price from
-- the AH, it should only avoid using it in Worth calculations.* Readings go on being filed, the
-- audit page shows the newest beside the ban, and whoever put it on decides from that when to
-- lift it. `ValueOf` and the index's own lookup are what obey it; `PriceOf` is the reading.
--------------------------------------------------------------------------------------------

local function normalVariant(variant)
	if type(variant) == "string" then variant = tonumber(variant) or variant end
	if type(variant) == "number" or type(variant) == "string" then return variant end
	return nil
end

-- `FamilyDB.auctionBans[market][variant]` is when the ban was put on. Its own table rather than a
-- mark inside the prices, because everything that counts or walks a market's prices would then
-- have to know to step over it.
function Auctions:Bans(where)
	if type(_G.FamilyDB) ~= "table" or type(where) ~= "string" then return nil end
	local bans = FamilyDB.auctionBans
	return type(bans) == "table" and bans[where] or nil
end

function Auctions:IsBanned(where, variant)
	local bans = self:Bans(where)
	variant = normalVariant(variant)
	return bans ~= nil and variant ~= nil and bans[variant] ~= nil
end

-- **Deleting one price.** The next visit that sees the item files a new one, which is the point:
-- this is for a reading that was wrong once, and a ban is for listings that are still up.
function Auctions:Forget(where, variant)
	variant = normalVariant(variant)
	if type(where) ~= "string" or variant == nil then return false end
	if type(_G.FamilyDB) ~= "table" or type(FamilyDB.auctionPrices) ~= "table" then return false end

	local prices = FamilyDB.auctionPrices[where]
	if type(prices) ~= "table" or prices[variant] == nil then return false end
	prices[variant] = nil
	return true
end

function Auctions:Ban(where, variant)
	variant = normalVariant(variant)
	if type(where) ~= "string" or variant == nil then return false end
	if type(_G.FamilyDB) ~= "table" then return false end

	FamilyDB.auctionBans = FamilyDB.auctionBans or {}
	FamilyDB.auctionBans[where] = FamilyDB.auctionBans[where] or {}
	FamilyDB.auctionBans[where][variant] = time()
	return true
end

function Auctions:Unban(where, variant)
	local bans = self:Bans(where)
	variant = normalVariant(variant)
	if not bans or variant == nil or bans[variant] == nil then return false end

	bans[variant] = nil
	if next(bans) == nil then FamilyDB.auctionBans[where] = nil end
	return true
end

-- **Ten times, both ways of asking.** Alberto's starting point, 2026-09-15: *many times (like 10X
-- or more) the price it replaced*, or many times what the other listings go for. The second as he
-- put it has nothing to work on - a visit keeps only its lowest listing, so a troll price is filed
-- exactly when there was no other listing - so the listings it is compared with are **the same
-- item's price in the other markets Family has read**, their median, which needs no new data.
Auctions.SUSPECT_RATIO = 10

local function median(list)
	table.sort(list)
	local n = #list
	if n == 0 then return nil end
	if n % 2 == 1 then return list[(n + 1) / 2] end
	return (list[n / 2] + list[n / 2 + 1]) / 2
end

-- **Every price and every ban, in every market, one row each.** The panel sorts and filters; this
-- only says what is there and which rows look wrong. A banned item has a row of its own with no
-- price, so it can be found and lifted.
--
-- `suspect` is "replaced" or "markets" when a row passes one of the two tests, and `elsewhere` the
-- median it was compared with.
function Auctions:Audit()
	local rows = {}
	if type(_G.FamilyDB) ~= "table" then return rows end

	local store = type(FamilyDB.auctionPrices) == "table" and FamilyDB.auctionPrices or {}
	local byVariant = {}

	for where, prices in pairs(store) do
		if type(prices) == "table" then
			for variant, row in pairs(prices) do
				if type(row) == "table" and tonumber(row.p) then
					local entry = { market = where, variant = variant, p = row.p, at = row.at,
						was = tonumber(row.was) }
					rows[#rows + 1] = entry
					byVariant[variant] = byVariant[variant] or {}
					table.insert(byVariant[variant], entry)
				end
			end
		end
	end

	local ratio = self.SUSPECT_RATIO
	for _, entry in ipairs(rows) do
		if entry.was and entry.was > 0 and entry.p >= ratio * entry.was then
			entry.suspect = "replaced"
		end

		local others = {}
		for _, sibling in ipairs(byVariant[entry.variant]) do
			if sibling ~= entry then others[#others + 1] = sibling.p end
		end
		entry.elsewhere = median(others)
		if not entry.suspect and entry.elsewhere and entry.elsewhere > 0
			and entry.p >= ratio * entry.elsewhere then
			entry.suspect = "markets"
		end
	end

	-- A ban sits on the price's own row, so the newest reading is beside it; one on an item with
	-- no price in that market - deleted, or never read there - has a row of its own.
	local bans = type(FamilyDB.auctionBans) == "table" and FamilyDB.auctionBans or {}
	for where, list in pairs(bans) do
		if type(list) == "table" then
			local prices = type(store[where]) == "table" and store[where] or {}
			for variant, since in pairs(list) do
				local onRow = false
				for _, entry in ipairs(byVariant[variant] or {}) do
					if entry.market == where then entry.banned = since; onRow = true end
				end
				if not onRow and prices[variant] == nil then
					rows[#rows + 1] = { market = where, variant = variant, banned = since }
				end
			end
		end
	end

	return rows
end

--------------------------------------------------------------------------------------------
-- The auction house's own categories (backlog 83)
--
-- Asked for 2026-09-15: a picker on the audit page for categories and subcategories, *listed in
-- the same order as on the AH*. Read on all three clients the same day with `/family ah categories`:
--
--   * `AuctionCategories` is the house's list in its order, each category and subcategory carrying
--     filters of classID / subClassID / inventoryType. Its names and order differ by client (Mists
--     has Glyphs and Battle Pets, Era and TBC Projectile and Quiver), so nothing is shipped.
--   * On Era and TBC it is nil until the auction window's own addon has loaded. So what it said is
--     **written down** per client build and language, and read from there when it is not there -
--     the arrangement the item-name store has. Family does not load that addon itself.
--   * `GetItemInfoInstant` classed every stored item on all three clients in under 62 ms, and
--     `C_Item.GetItemInventoryTypeByID` answers the slot as the number Armor's filters use.
--------------------------------------------------------------------------------------------

local function clientKey()
	local _, _, _, interface = GetBuildInfo()
	return tostring(interface) .. "/" .. tostring(Family.locale or "enUS")
end

local function copyFilters(filters)
	local out = {}
	for _, filter in ipairs(type(filters) == "table" and filters or {}) do
		if type(filter) == "table" and filter.classID ~= nil then
			out[#out + 1] = { c = filter.classID, s = filter.subClassID, i = filter.inventoryType }
		end
	end
	return out
end

-- Copies the live list, when there is one, into `FamilyDB.auctionCategories[client]`. Only the two
-- levels the picker has, names and filters: the client's own table carries functions and a third
-- level nothing here reads.
function Auctions:RememberCategories()
	local live = _G.AuctionCategories
	if type(live) ~= "table" or #live == 0 or type(_G.FamilyDB) ~= "table" then return false end

	local list = {}
	for _, category in ipairs(live) do
		if type(category) == "table" and category.name then
			local entry = { name = tostring(category.name), filters = copyFilters(category.filters),
				subs = {} }
			for _, sub in ipairs(type(category.subCategories) == "table" and category.subCategories or {}) do
				if type(sub) == "table" and sub.name then
					entry.subs[#entry.subs + 1] = { name = tostring(sub.name),
						filters = copyFilters(sub.filters) }
				end
			end
			list[#list + 1] = entry
		end
	end

	FamilyDB.auctionCategories = FamilyDB.auctionCategories or {}
	FamilyDB.auctionCategories[clientKey()] = list
	return true
end

-- The list for this client and language: the live one written down first, so a list the client
-- has changed is taken up the moment it is seen.
function Auctions:Categories()
	self:RememberCategories()
	local held = type(_G.FamilyDB) == "table" and FamilyDB.auctionCategories
	return type(held) == "table" and held[clientKey()] or nil
end

-- What kind of item a variant is, asked once a session each. Neither call waits on the server.
local classCache = {}

function Auctions:ClassOf(variant)
	local id = Family:BaseItem(variant)
	if not id then return nil end
	local held = classCache[id]
	if held then return held[1], held[2], held[3] end

	local instant = (C_Item and type(C_Item.GetItemInfoInstant) == "function"
		and C_Item.GetItemInfoInstant) or (type(_G.GetItemInfoInstant) == "function"
		and _G.GetItemInfoInstant) or nil
	if not instant then return nil end

	local ok, _, _, _, _, _, classID, subClassID = pcall(instant, id)
	if not ok or classID == nil then return nil end

	local slot
	if C_Item and type(C_Item.GetItemInventoryTypeByID) == "function" then
		slot = tonumber((Family:TryCall(C_Item.GetItemInventoryTypeByID, id)))
	end

	classCache[id] = { classID, subClassID, slot }
	return classID, subClassID, slot
end

-- Whether an item is in a category or subcategory: any one of its filters, where a filter with no
-- subclass or no slot takes any.
function Auctions:InCategory(variant, filters)
	if type(filters) ~= "table" or #filters == 0 then return false end
	local classID, subClassID, slot = self:ClassOf(variant)
	if classID == nil then return false end

	for _, filter in ipairs(filters) do
		if filter.c == classID and (filter.s == nil or filter.s == subClassID)
			and (filter.i == nil or filter.i == slot) then
			return true
		end
	end
	return false
end

-- Every market there is a price or a ban for, sorted, for the panel's filter.
function Auctions:AuditMarkets()
	local seen, out = {}, {}
	if type(_G.FamilyDB) ~= "table" then return out end
	for _, store in ipairs { FamilyDB.auctionPrices, FamilyDB.auctionBans } do
		if type(store) == "table" then
			-- A market with nothing in it - its last price deleted, or only ever asked for - is
			-- not a market anybody can narrow the page to.
			for where, held in pairs(store) do
				if not seen[where] and type(held) == "table" and next(held) ~= nil then
					seen[where] = true
					out[#out + 1] = where
				end
			end
		end
	end
	table.sort(out)
	return out
end

-- The price and when it was seen, for the market this character is in. Two returns rather than
-- the row itself, because a caller that is handed the row can hold on to it.
-- How many this market has a price for, which is the only progress figure that means anything
-- during a read: pages are how far it has got, prices are what it has been worth.
function Auctions:PriceCount()
	local held = 0
	for _, row in pairs(self:Prices()) do
		if type(row) == "table" and row.at then held = held + 1 end
	end
	return held
end

-- How many this market has a price for, which is the only progress figure that means anything
-- during a read of the house: pages are how far it has got, prices are what it has been worth.
function Auctions:PriceCount()
	local held = 0
	for _, row in pairs(self:Prices()) do
		if type(row) == "table" and row.at then held = held + 1 end
	end
	return held
end

-- Asked with a variant key, which for an item with no suffix is the id it always was.
--
-- **Your own side's house first, the realm's neutral house second** (backlog 66). Alberto:
-- *se il personaggio di opposta fazione e su questo stesso realm, allora il dato dell'AH neutrale
-- si applica anche a lui.* It is a fallback and never a first choice - your own house is what you
-- would actually pay at, and the neutral one carries a worse cut and a longer walk.
function Auctions:PriceOf(variant)
	if not self:PricesWanted() then return nil end
	if type(variant) == "string" then variant = tonumber(variant) or variant end
	if not (type(variant) == "number" or type(variant) == "string") then return nil end

	local held = Auctions.Pick(self:Lookup(), variant, true)
	if type(held) ~= "table" then return nil end
	return held.p, held.at
end

-- **The price to value something at**: `PriceOf`, less a price banned in its market (backlog 81).
-- A ban on your own side falls back to the neutral house, which is another market with its own
-- bans. What recipe costs are worked out from; the index asks the same of its own tables.
function Auctions:ValueOf(variant)
	if not self:PricesWanted() then return nil end
	variant = normalVariant(variant)
	if variant == nil then return nil end

	local held = Auctions.Pick(self:Lookup(), variant)
	if type(held) ~= "table" then return nil end
	return held.p, held.at
end

-- The bans for the market an index lookup is for, and for that realm's neutral house, beside the
-- two price tables `MarketPrices` and `NeutralPrices` hand it.
function Auctions:MarketBans(where) return self:Bans(where) end
function Auctions:NeutralBans(where)
	local shared = neutralMarket(where)
	return shared and self:Bans(shared) or nil
end


--------------------------------------------------------------------------------------------
-- One house for a connected group (backlog 91)
--
-- Read on Era 2026-09-18 by `/family ahsellers`: forty-five of fifty listings in Nethergarde
-- Keep's house were put up on Pyrewood Village and Mirage Raceway, its connected realms
-- (DATASOURCES, *A connected group's realms share one auction house*); and on Mists an item
-- posted on Garalon was found from Mirage Raceway, read by hand. So a reading taken on one
-- realm of a group is a reading of the house every realm of that group uses, and a member on any
-- of them is valued from it.
--
-- **The store does not move.** A reading is still filed under the realm it was taken on - the
-- audit lists it there, a ban is put on it there - and it is the *lookup* that widens: a market's
-- key names one realm and side, and its group is every stored market of that side on a realm
-- `Guild:RealmGroup` counts in. With no group known, that is the one market it always was.
--------------------------------------------------------------------------------------------

local function sideOf(key)
	return key:match("^(.-)\30(.*)$")
end

-- The markets one lookup reads, its own first and the rest in a fixed order, for its side and for
-- the realm's neutral house.
local function groupMarkets(where)
	local mine, shared = { where }, {}
	local neutral = neutralMarket(where)
	if neutral then shared[1] = neutral end

	local realm, side = sideOf(where)
	local guild = Family.Guild
	local group = realm and guild and guild.RealmGroup and guild:RealmGroup(realm) or nil
	if not group then return mine, shared end

	local seen, extraMine, extraShared = { [where] = true }, {}, {}
	if neutral then seen[neutral] = true end

	for _, store in ipairs { FamilyDB.auctionPrices, FamilyDB.auctionBans } do
		if type(store) == "table" then
			for key in pairs(store) do
				local otherRealm, otherSide
				if type(key) == "string" and not seen[key] then otherRealm, otherSide = sideOf(key) end
				if otherRealm and group[guild:RealmKey(otherRealm)] then
					if otherSide == side then
						seen[key] = true
						extraMine[#extraMine + 1] = key
					elseif otherSide == NEUTRAL then
						seen[key] = true
						extraShared[#extraShared + 1] = key
					end
				end
			end
		end
	end

	table.sort(extraMine)
	table.sort(extraShared)
	for _, key in ipairs(extraMine) do mine[#mine + 1] = key end
	for _, key in ipairs(extraShared) do shared[#shared + 1] = key end
	return mine, shared
end

-- **Everything a lookup for one market reads**, gathered once: `Worth` asks it once per market and
-- then once per item, and the second has to be a walk over a few tables and nothing more.
-- Nothing at all with the switch off, which is what the prices have always been then.
function Auctions:Lookup(where)
	if not self:PricesWanted() then return nil end
	if type(_G.FamilyDB) ~= "table" then return nil end
	where = where or market()
	if type(where) ~= "string" then return nil end

	local mine, shared = groupMarkets(where)
	local function side(keys)
		local out = {}
		for _, key in ipairs(keys) do
			local prices = type(FamilyDB.auctionPrices) == "table" and FamilyDB.auctionPrices[key]
			out[#out + 1] = { market = key,
				prices = type(prices) == "table" and prices or nil, bans = self:Bans(key) }
		end
		return out
	end

	return { mine = side(mine), shared = side(shared) }
end

-- **The freshest reading of one side of the house.** Every realm of the group read the same
-- listings, so the newest is the truth, as it is within one realm (specification §5); on a tie
-- the realm asked about comes first. **A ban anywhere in the group stands for the group**: it was
-- put on a listing in the one house they share, and the reading from next door is the same troll's
-- price seen from a different door.
local function freshest(side, variant, heedBans)
	if heedBans then
		for _, one in ipairs(side) do
			if one.bans and one.bans[variant] ~= nil then return nil end
		end
	end

	local best = nil
	for _, one in ipairs(side) do
		local row = one.prices and one.prices[variant]
		if type(row) == "table"
			and (not best or (tonumber(row.at) or 0) > (tonumber(best.at) or 0)) then
			best = row
		end
	end
	return best
end

-- Your own side's house first and the neutral one second (backlog 66), each read across the group.
-- `ignoreBans` is for the tooltip's line, which shows what was read whatever is done with it.
function Auctions.Pick(lookup, variant, ignoreBans)
	if type(lookup) ~= "table" or variant == nil then return nil end
	return freshest(lookup.mine or {}, variant, not ignoreBans)
		or freshest(lookup.shared or {}, variant, not ignoreBans)
end

function Auctions:ForgetVisit()
	seenThisVisit = {}
end

-- **Counted, because on Mists nothing is being learned and three things could explain it.**
--
-- Reported 2026-09-10: all eight calls present, a query would be accepted, and nought prices after
-- a session of browsing - where the same probe on Burning Crusade said fifty rows on show. Either
-- the event does not fire on that build, or it fires and the list answers nought, or the list is
-- not where that client puts what the player is looking at. A count of the firings and of what was
-- on show at the last one tells the three apart, which reasoning about them cannot.
local fired, lastRows = 0, nil

function Auctions:ReadingsSeen()
	return fired, lastRows
end

-- **And the same count for the newer auction house**, because Mists turned out to have it.
--
-- Read 2026-09-10: on that build all three of the old lists answer nought, the old event never
-- fires once, and `C_AuctionHouse` carries `GetBrowseResults`, `SendBrowseQuery`,
-- `GetNumReplicateItems`, `QueryOwnedAuctions` and `SearchForFavorites`. So the eight old calls
-- are shells - present, and answering nothing - and everything this file reads is dead there,
-- which is not only the prices but the auctions a member has up for sale.
--
-- Which of the newer events actually arrives while a player browses is the next thing that has to
-- be read rather than assumed, so they are counted the same way. `RegisterEvent` refuses an event
-- the client has not got and says so, which makes this free on Era and Burning Crusade.
local MODERN_EVENTS = {
	"AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
	"AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
	"COMMODITY_SEARCH_RESULTS_UPDATED",
	"ITEM_SEARCH_RESULTS_UPDATED",
	"OWNED_AUCTIONS_UPDATED",
	-- Counted rather than assumed, because the visit rule rests on them: a client where these
	-- never fire is one where nothing ever starts a new visit, and prices would only ever fall.
	"AUCTION_HOUSE_SHOW",
	"AUCTION_HOUSE_CLOSED",
}

local modernHeard = {}

function Auctions:ModernEvents()
	return MODERN_EVENTS, modernHeard
end

-- **One browse result, whatever shape it is.**
--
-- Read 2026-09-10: `GetBrowseResults` was holding 500 rows on Mists and
-- `AUCTION_HOUSE_BROWSE_RESULTS_UPDATED` had fired once, so the passive route exists there. What
-- a row *is* has not been read, and guessing at field names is how the vendor question went wrong
-- this morning - so the probe prints one, and the reader is written against what comes back
-- rather than against what a field is usually called.
--
-- Returned rather than printed, because this file may not talk to the player.
function Auctions:ModernSample()
	if not C_AuctionHouse then return nil end

	local results = Family:TryCall(C_AuctionHouse.GetBrowseResults)
	if type(results) ~= "table" then return nil end

	local first = results[1]
	if type(first) ~= "table" then return nil end

	local out = {}
	for key, value in pairs(first) do
		if type(value) == "table" then
			local inner = {}
			for k, v in pairs(value) do
				inner[#inner + 1] = string.format("%s=%s", tostring(k), tostring(v))
			end
			table.sort(inner)
			out[#out + 1] = { tostring(key), "{ " .. table.concat(inner, ", ") .. " }" }
		else
			out[#out + 1] = { tostring(key), tostring(value) }
		end
	end

	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- **And one of this character's own auctions**, for the repair in backlog 56.
--
-- Read 2026-09-10: listing a single item took `GetNumOwnedAuctions` from nought to one and fired
-- `OWNED_AUCTIONS_UPDATED` four times, so the newer house does answer for the owner list - which
-- is the feature that has been silently empty on that build since Family first ran there. What a
-- row of it looks like is the next thing that must be read rather than named from memory.
function Auctions:ModernOwnedSample()
	if not C_AuctionHouse then return nil, nil end

	local tried = {}
	for _, name in ipairs { "GetOwnedAuctionInfo", "GetOwnedAuctions" } do
		if type(C_AuctionHouse[name]) == "function" then tried[#tried + 1] = name end
	end

	-- **All of them, not the first.** A stackable good and a single item are two different
	-- things on the newer house and may not carry the same fields, and one row cannot show
	-- that. Seven rows of chat is a fair price for not guessing.
	local howMany = tonumber((Family:TryCall(C_AuctionHouse.GetNumOwnedAuctions))) or 0
	local all = Family:TryCall(C_AuctionHouse.GetOwnedAuctions)
	if type(all) ~= "table" then all = nil end

	local out = {}
	for index = 1, math.max(howMany, all and #all or 0) do
		local row = Family:TryCall(C_AuctionHouse.GetOwnedAuctionInfo, index)
		if type(row) ~= "table" then row = all and all[index] or nil end

		if type(row) == "table" then
			out[#out + 1] = { "-", tostring(index) }

			local keys = {}
			for key in pairs(row) do keys[#keys + 1] = tostring(key) end
			table.sort(keys)

			for _, key in ipairs(keys) do
				local value = row[key]
				if type(value) == "table" then
					local inner = {}
					for k, v in pairs(value) do
						inner[#inner + 1] =
							string.format("%s=%s", tostring(k), tostring(v))
					end
					table.sort(inner)
					out[#out + 1] =
						{ key, "{ " .. table.concat(inner, ", ") .. " }" }
				else
					out[#out + 1] = { key, tostring(value) }
				end
			end
		end
	end

	return tried, (#out > 0) and out or nil
end

-- **And the same for the older house's own listings**, which is a different question with the
-- same shape.
--
-- Alberto asked whether *per one* or *per stack* might differ between the two, and it is exactly
-- the sort of thing that would: on the newer house a stackable good is priced by the unit, and the
-- older one has no such notion. Everything Family does on Era and Burning Crusade - the owner
-- record, and the browse prices, which **divide** by the quantity - rests on that buyout being the
-- whole stack, and that has never been read here.
--
-- Printed rather than reasoned about, so somebody with a stack listed can hold the number against
-- what they typed.
function Auctions:OldOwnedSample()
	local count = tonumber((Family:TryCall(GetNumAuctionItems, "owner"))) or 0
	if count < 1 then return nil end

	local out = {}
	for index = 1, count do
		local row = { Family:TryCall(GetAuctionItemInfo, "owner", index) }
		local link = Family:TryCall(GetAuctionItemLink, "owner", index)

		out[#out + 1] = { "-", tostring(index) }
		out[#out + 1] = { "item", tostring(type(link) == "string"
			and link:match("item:(%d+)") or row[17]) }
		out[#out + 1] = { "quantity", tostring(row[3]) }
		out[#out + 1] = { "minBid", tostring(row[8]) }
		out[#out + 1] = { "buyout", tostring(row[10]) }
	end

	return out
end

-- What the newer house says it is holding right now, asked without being told to search.
function Auctions:ModernCounts()
	if not C_AuctionHouse then return nil end

	local browse = Family:TryCall(C_AuctionHouse.GetBrowseResults)
	local owned = Family:TryCall(C_AuctionHouse.GetNumOwnedAuctions)

	return (type(browse) == "table") and #browse or nil, tonumber(owned)
end

-- **The same reading on the newer auction house**, which Mists turned out to have.
--
-- Measured 2026-09-10, one row of `C_AuctionHouse.GetBrowseResults()` printed rather than guessed
-- at:
--
--     containsOwnerItem  false
--     itemKey            { battlePetSpeciesID=0, itemID=32902, itemLevel=68, itemSuffix=0 }
--     minPrice           1
--     totalQuantity      442
--
-- **`minPrice` is already the lowest price of one**, across every listing under that key, so this
-- route divides nothing and takes no minimum of its own - the client has done both. That is the
-- one place the newer house is simpler than the old, where fifty rows have to be walked.
--
-- **Known imprecision, and the same one the tooltip has**: a key carries an item level and a
-- suffix, so two rows can share an item id and be different things - a random-enchantment item is
-- one id wearing dozens of suffixes. Family files a price under the id, because the tooltip that
-- will ask for it knows an id and nothing else, so the cheapest variant speaks for the plain one.
--
-- Both routes are registered on every client and neither is gated: the old one reads a list that
-- answers nought on Mists, the newer one reads a call that does not exist on Era, and each is
-- silent where it does not apply. Nothing has to decide which house this is.
--------------------------------------------------------------------------------------------
-- The newer house's whole-list read, asked about rather than used
--
-- Entry 55 slice 3. The old house is walked a page at a time because a page is what it offers.
-- The newer one offers a single call that asks the server for its entire list, and Mists has it:
-- measured 2026-09-11, `ReplicateItems`, `GetNumReplicateItems`, `GetReplicateItemInfo` and
-- `IsThrottledMessageSystemReady` are all present there and all absent on Era.
--
-- **Presence is not behaviour.** What that call answers, how much arrives, in how many pieces,
-- whether the rows are numbered from nought or from one, and what the throttle does are five
-- things nothing here knows. And it is the same family of call as the one that crawled a live
-- client for minutes - so nothing is built on it until it has been run once and the answers
-- written down, which is why everything below reads and nothing acts.
--------------------------------------------------------------------------------------------

local tellNextReplicate
local replicateHeard = 0

function Auctions:TellNextReplicate(fn)
	tellNextReplicate = type(fn) == "function" and fn or nil
end

function Auctions:ReplicateHeard()
	return replicateHeard
end

-- Whether this build offers it at all, which is what decides whether the probe has anything to
-- do - and it is the call being there, never the build number.
function Auctions:CanReplicate()
	return (_G.C_AuctionHouse and type(C_AuctionHouse.ReplicateItems) == "function") or false
end

function Auctions:ThrottleReady()
	if not _G.C_AuctionHouse then return nil end
	if type(C_AuctionHouse.IsThrottledMessageSystemReady) ~= "function" then return nil end
	return (Family:TryCall(C_AuctionHouse.IsThrottledMessageSystemReady))
end

function Auctions:ReplicateCount()
	if not _G.C_AuctionHouse then return nil end
	if type(C_AuctionHouse.GetNumReplicateItems) ~= "function" then return nil end
	return tonumber((Family:TryCall(C_AuctionHouse.GetNumReplicateItems)))
end

-- Every return of a row, by **position**, with a trailing nothing kept as part of the shape.
local function packOf(...)
	return { n = select("#", ...), ... }
end

-- **A row of the replicated list, at the index it was asked for.**
--
-- The indices are asked for rather than iterated, and nought is among them, because whether this
-- list is numbered from nought or from one is one of the things unknown - and a loop written from
-- either guess would answer with the guess. Nothing here names a return either: which position
-- holds what is the reading, and a table of names written now would be the same mistake wearing
-- a different coat (L-071).
function Auctions:ReplicateSample(indices)
	local rows = {}
	if not _G.C_AuctionHouse then return rows end
	if type(C_AuctionHouse.GetReplicateItemInfo) ~= "function" then return rows end

	for _, index in ipairs(indices or { 0, 1 }) do
		local got = packOf(Family:TryCall(C_AuctionHouse.GetReplicateItemInfo, index))

		local said = {}
		for position = 1, got.n do said[position] = tostring(got[position]) end
		rows[#rows + 1] = { index = index, n = got.n, values = said }
	end

	return rows
end

-- **Which position holds what, worked out from the client's other description of the same
-- auction.**
--
-- Read from play on Mists 2026-09-12: one call answered **43,002 rows**, numbered from **nought**,
-- eighteen returns apiece. Two of those eighteen are what a price needs - the item and what it is
-- going for - and reading a table of names off the shape of the numbers is exactly the guess this
-- repository has twice paid for (L-071, L-074).
--
-- It does not have to be guessed. The player's **own** auctions are readable through
-- `GetOwnedAuctionInfo`, which answers **named** fields: `itemKey.itemID`, `quantity`,
-- `buyoutAmount`. Those same auctions are somewhere in the replicated list. So this looks for a
-- row carrying those values and reports **which positions** they turned up in - the client
-- describing one auction twice, and the map falling out of the difference.
--
-- Nothing is sent and nothing is stored. It walks a list the client is already holding.
function Auctions:ReplicateMatchOwned(limit)
	local out = { scanned = 0, owned = 0, matches = {} }
	if not _G.C_AuctionHouse then return out end
	if type(C_AuctionHouse.GetReplicateItemInfo) ~= "function" then return out end

	local mine = readModernOwned()
	out.owned = #mine
	if #mine == 0 then return out end

	-- **How many of them could settle anything.** A listing of one prices the same whichever
	-- way the house counts, so a player whose auctions are all singles can run this all day and
	-- learn nothing - and *no answer* and *no listing that could answer* must not read alike.
	for _, auction in ipairs(mine) do
		if (auction.count or 1) > 1 then out.stacks = (out.stacks or 0) + 1 end
	end
	out.stacks = out.stacks or 0

	-- What to look for: every value one of these auctions is described by, and the name the
	-- **other** route gave it. `buyoutAmount` is per item there and the reader above multiplies
	-- it out, so both forms are looked for rather than one being assumed.
	-- **Both forms of the price, because one auction cannot tell them apart.**
	--
	-- Read from play on Mists 2026-09-12: the auction that matched had a quantity of **one**, so
	-- the price for one and the price for the stack are the same number and the match says
	-- nothing about which of them position ten holds. An auction of a hundred and one says it in
	-- one reading - so both are looked for, and the label that comes back says which it was.
	local wanted = {}
	for _, auction in ipairs(mine) do
		local each = auction.count > 0 and (auction.buyout / auction.count) or auction.buyout

		wanted[#wanted + 1] = {
			told = auction.count,
			{ "itemID", auction.id },
			{ "quantity", auction.count },
			{ auction.count > 1 and "buyoutAmount(each)" or "buyoutAmount(1)", each },
		}

		if auction.count > 1 then
			wanted[#wanted + 1] = {
				told = auction.count,
				{ "itemID", auction.id },
				{ "quantity", auction.count },
				{ "buyoutAmount(stack)", auction.buyout },
			}
		end
	end

	local held = self:ReplicateCount() or 0
	local ceiling = math.min(held, tonumber(limit) or 60000)

	for index = 0, ceiling - 1 do
		out.scanned = out.scanned + 1

		local got = packOf(Family:TryCall(C_AuctionHouse.GetReplicateItemInfo, index))
		if got.n > 0 then
			for _, auction in ipairs(wanted) do
				-- Every field has to be somewhere in the row, or a row that happens to
				-- share one number with an auction of ours would be read as that auction.
				local found, where = 0, {}

				for _, field in ipairs(auction) do
					for position = 1, got.n do
						if got[position] == field[2] then
							found = found + 1
							where[#where + 1] = { field[1], position, field[2] }
							break
						end
					end
				end

				if found == #auction then
					out.matches[#out.matches + 1] = {
						index = index, at = where, quantity = auction.told,
					}
				end
			end
		end

		-- **Stopped only by a match that settles something**, which is a match on a listing of
		-- more than one. A count of matches was the first stopping rule and it was wrong the
		-- way silence is wrong: four listings of one apiece would satisfy it and answer
		-- nothing, and the walk would stop just short of the auction that could have.
		--
		-- Otherwise it reads the list out - forty-three thousand rows on Mists, and it did
		-- that once already without anybody noticing the wait.
		local settled = false
		for _, match in ipairs(out.matches) do
			if (match.quantity or 1) > 1 then settled = true end
		end

		if settled then break end
	end

	return out
end

--------------------------------------------------------------------------------------------
-- Reading the newer house whole
--
-- Entry 55 slice 3. The old house is walked a page at a time because a page is what it offers;
-- this one answers its entire list to a single call, and the whole of Mists arrived in one event:
-- **43,002 rows**, then 43,300, then 42,990 across an evening.
--
-- **Every position below was measured, none was guessed.** The client describes the player's own
-- auctions a second way, through `GetOwnedAuctionInfo`, which answers named fields - so a row
-- carrying all of an auction's values says where each one lives (`ReplicateMatchOwned`, and
-- DATASOURCES has the readings). On Mists 2026-09-12 that came out as quantity at 3, the price
-- at 10, the item at 17 - and the price is **for the whole lot**: an auction the named route
-- calls twenty at 44,993 apiece arrives here as 899,860.
--
-- **Read in pieces.** Forty-three thousand rows in one frame is a client that has stopped
-- answering its keyboard. The list is already in the client's hands by then, so this pacing costs
-- the server nothing - it is not the page walk, where every step is a query.
--------------------------------------------------------------------------------------------

local REPLICATE_QUANTITY, REPLICATE_LOT, REPLICATE_ITEM = 3, 10, 17

-- How often the client is asked whether a query may go out yet, and how long a walk puts up with
-- being told no. Asking is free - it is the client answering about itself - so the interval is
-- short and the patience is in seconds, which is what anybody actually means by it.
local ASK_AGAIN = 0.1
local REFUSAL_PATIENCE = 30

local ROWS_PER_TICK = 500
-- **How long the whole list may take to arrive: three minutes.** It was thirty seconds, after
-- Mists answered at once; the live Midnight client, 12.1.0, answered 349,479 rows **48 seconds**
-- after `ReplicateItems` (2026-09-25, `docs/MIDNIGHT.md` §88), and the read had given up at thirty.
-- Over three times the one reading, because a busier hour is slower and a read given up on is a
-- read that has spent the server's allowance for nothing.
local READ_QUIET = 180

-- **How many rows the older house puts on one page**, which two things now need: the walk, to
-- work out how many pages a house is, and the price reader below, to tell an ordinary browse from
-- a list somebody has loaded the whole house into. Up here with the other row counts rather than
-- beside the walk, because a second constant meaning *a page* is two numbers to keep in step.
local PAGE_ROWS = 50

-- How long a loaded-list read waits for a list that has gone short to come back before giving up
-- on it. A whole-house delivery answers fifty to some of its updates while it arrives, so a short
-- answer is not the end of anything; a short answer that is the *last* one would strand the read
-- for ever if it simply stopped ticking.
local SHORT_PATIENCE = 30

local reading

function Auctions:ReplicateReading()
	return reading
end

-- **A read that stopped waiting, still listening while the house is open.** On live Midnight the
-- list arrived 48 seconds after one call and not within three minutes of the next (`docs/MIDNIGHT.md`
-- §88, §89), and a stop cannot tell a list that is late from one that is not coming. So a read
-- that gives up waiting leaves this behind: if the list lands before the auction house is closed,
-- it is read then and says so, which both keeps the read and answers the question.
local late

function Auctions:StopReplicateRead(why)
	if not reading then return false end
	local stopping, told = reading, reading.told
	reading = nil
	late = (why == "quiet") and stopping or nil
	if told then Family:TryCall(told, "stopped", stopping, why) end
	return true
end

-- One slice of the list, and then the next, until there is none left.
local function readSome()
	if not reading then return end

	local prices = Auctions:Prices(readingMarket())
	if not prices then return Auctions:StopReplicateRead("query") end

	local now = time()
	local last = math.min(reading.done + ROWS_PER_TICK, reading.rows)

	while reading.done < last do
		local got = packOf(Family:TryCall(C_AuctionHouse.GetReplicateItemInfo, reading.done))

		if got.n > 0 then
			-- **The heading, from a link where the client will give one** (backlog 67).
			--
			-- `GetReplicateItemInfo` returns no link at all - it was read field by field on
			-- Mists 2026-09-12 and there is none in it - so the suffix has to come from the
			-- separate call, and whether that call exists on this build is not assumed.
			-- Where it is absent the row files under its base item, which is what every row
			-- did before today and is right for everything without a suffix.
			local link = C_AuctionHouse.GetReplicateItemLink
				and Family:TryCall(C_AuctionHouse.GetReplicateItemLink, reading.done)
			local variant = Family:VariantKey(got[REPLICATE_ITEM], link)

			reading.kept = reading.kept + Auctions:KeepPrice(prices,
				variant, got[REPLICATE_LOT], got[REPLICATE_QUANTITY], now)
		end

		reading.done = reading.done + 1
	end

	if reading.told then Family:TryCall(reading.told, "some", reading) end

	if reading.done >= reading.rows then
		local finished, told = reading, reading.told
		reading = nil
		if told then Family:TryCall(told, "finished", finished) end
		return
	end

	Family:After(0.05, "auctions.replicate.read", readSome)
end

-- **The list arrived**, which is the only thing that starts the reading.
local function replicateAnswered()
	if not reading and late then
		reading, late = late, nil
		reading.late = true
	end
	if not reading or reading.rows then return end

	reading.rows = Auctions:ReplicateCount() or 0

	-- Nought rows is an answer, and it is not the same as no answer: an empty house, or a build
	-- that hands the list over some other way. Either is worth saying rather than looking like
	-- a read that never started.
	if reading.rows < 1 then return Auctions:StopReplicateRead("emptyList") end

	readSome()
end

function Auctions:StartReplicateRead(told)
	if reading then return false, "running" end
	if not self:CanReplicate() then return false, "olderHouse" end
	if not self:PricesWanted() then return false, "switchedOff" end
	if not self:WalkWanted() then return false, "walkSwitchedOff" end

	-- Asked **once**, by somebody who said so: this is the same call the probe sends, and the
	-- one thing in this addon that a server may ration for the rest of an evening.
	reading = { done = 0, kept = 0, told = told, started = time(),
		clock = tonumber((Family:TryCall(GetTime))) }

	local ok, err = self:AskReplicate()
	if not ok then
		reading = nil
		return false, err == "absent" and "olderHouse" or "query"
	end

	-- **A list that never arrives ends it rather than leaving it looking alive.** Measured on
	-- Mists 2026-09-12: two calls answered forty-three thousand rows apiece and a third,
	-- minutes later, answered nothing - so this is not a rare case, it is the third try.
	Family:After(READ_QUIET, "auctions.replicate.quiet", function()
		if reading and not reading.rows then Auctions:StopReplicateRead("quiet") end
	end)

	return true, nil
end

-- **Sent once, and only by somebody asking for it in as many words.**
--
-- `pcall` rather than `TryCall`, because here an error is the measurement and `TryCall` throws
-- the words away - the same reason `ReplayQuery` uses one.
function Auctions:AskReplicate()
	if not self:CanReplicate() then return false, "absent" end

	local ok, err = pcall(C_AuctionHouse.ReplicateItems)
	if not ok then return false, tostring(err) end
	return true, nil
end

function Auctions:ReadModernPrices()
	if not C_AuctionHouse then return 0 end
	if not self:PricesWanted() then return 0 end

	local where = readingMarket()
	if not where then return 0 end

	local results = Family:TryCall(C_AuctionHouse.GetBrowseResults)
	if type(results) ~= "table" then return 0 end

	local prices = self:Prices(where)
	local now = time()
	local kept = 0

	-- **Filed under the base item here, and knowingly** (backlog 67).
	--
	-- This route has no link to read a suffix out of. What it has is `itemKey.itemSuffix`,
	-- which is sitting right there in the reading taken on Mists 2026-09-10 - and which is a
	-- number in *the newer house's* numbering, never once compared against the eighth field of
	-- an item string on that client. Keying a heading on a position nobody has read is L-071 in
	-- another costume, and it went wrong that way once already.
	--
	-- So a suffixed item browsed on Mists has **no** price rather than a sibling's. The whole
	-- house read below this does carry a link and does file by variant; this is the route the
	-- player's own searching goes through, and what it costs is one green until a house is read.
	for _, entry in ipairs(results) do
		local key = type(entry) == "table" and entry.itemKey
		local itemID = type(key) == "table" and tonumber(key.itemID) or nil
		local each = type(entry) == "table" and tonumber(entry.minPrice) or nil

		-- Through the one filing rule, so a ban and the price it replaced are kept here too.
		if itemID and each and each > 0 then
			kept = kept + self:KeepEach(prices, itemID, each, now)
		end
	end

	if kept > 0 then
		Family:Debug("auctions: %d price(s) taken from %d browse result(s)", kept, #results)
	end

	return kept
end

-- One page of whatever the player last searched for.
-- **The visit rule, in one place, because two readers obeying it separately is two readers
-- drifting apart.**
--
-- The freshest wins, and among the freshest the lowest: the first sighting of an item in a visit
-- replaces whatever was there however old, and every later sighting keeps the lower. Written out
-- at length where `seenThisVisit` is declared.
--
-- **The price handed in is for the whole lot** and the price of one is a division Family does -
-- true of the old house (measured on Era 2026-09-10: three of a thing at 2g99s61c, a minimum bid
-- that does not divide by three) and true of the newer one (measured on Mists 2026-09-12: an
-- auction the named route calls twenty at 44,993 apiece arrives here as 899,860).
--
-- Rounded down rather than refused. Seven of something at five gold is 71.43 copper each, and the
-- first writing recorded that as nothing at all. Losing a fraction of a copper is arithmetic;
-- losing the auction is losing the reading. A lot so large that one comes to nought is still
-- refused, because nought is not a price anybody paid.
-- **What one of a thing costs, or nothing.** Its own function because two callers need exactly
-- this arithmetic and exactly these refusals - the filing below, and the tally that counts how
-- much of a house is priced at all. Written twice, they would be two rules a month from now.
function Auctions:PriceEach(lot, quantity)
	lot, quantity = tonumber(lot), tonumber(quantity)
	if not (lot and quantity) then return nil end
	if lot <= 0 or quantity <= 0 then return nil end

	local each = math.floor(lot / quantity)
	if each <= 0 then return nil end

	return each
end

function Auctions:KeepPrice(prices, variant, lot, quantity, now)
	return self:KeepEach(prices, variant, self:PriceEach(lot, quantity), now)
end

-- **The filing half, given a price already worked out.**
--
-- Split off because the loaded-list reader needs the same number twice - once to file and once to
-- count how much of a house has a price at all - and calling `PriceEach` for each of those is a
-- second division, a second `math.floor` and a second function call on every one of a hundred and
-- seventy-five thousand rows. Reported from play on Burning Crusade 2026-09-12: a scan that had
-- taken about a minute to finish its last stretch took more than ten with the counting added.
--
-- Which of the two changes in that build cost it is not established - the reader was also being
-- killed and restarted throughout the same run (L-086) - so this is not offered as the diagnosis.
-- It is offered as work nobody was ever buying anything with.
--
-- **Filed by variant** since backlog 67: a plain item under its id exactly as before, and a
-- random-enchantment one under `"id:suffix"`. Alberto's reason is that these are not one market
-- - *sono oggetti diversi con valori di mercato diversissimi* - and the old arrangement priced
-- every *of the* sibling at whichever of them happened to be cheapest.
--
-- Nothing saved has to be thrown away or migrated. A price recorded before today sits under a
-- bare id and goes on being the right answer for the unsuffixed item; a suffixed one has no
-- price until the next read of a house, which is honest where the shared one was wrong.
function Auctions:KeepEach(prices, variant, each, now)
	-- A numeric string is the same heading as the number, or one item would end up with two.
	if type(variant) == "string" then variant = tonumber(variant) or variant end
	if not (type(variant) == "number" or type(variant) == "string") then return 0 end
	if not each then return 0 end

	local held = prices[variant]

	if not seenThisVisit[variant] or type(held) ~= "table" then
		seenThisVisit[variant] = true
		-- **The price this one replaces, kept beside it**, so a reading ten times the last can
		-- be pointed at (backlog 81). Only the previous one: a history is a different feature.
		prices[variant] = { p = each, at = now,
			was = type(held) == "table" and tonumber(held.p) or nil }
		return 1
	elseif each < held.p then
		held.p, held.at = each, now
		return 1
	end

	return 0
end

-- **A stretch of the browse list, filed.** Its own function because the list is not always a
-- page: see `ReadPrices` below for what a list of a hundred and seventy-eight thousand rows is
-- and how it got there.
local function readRows(where, from, to, tally)
	local prices = Auctions:Prices(where)
	local now = time()
	local kept = 0

	for index = from, to do
		local link = Family:TryCall(GetAuctionItemLink, "list", index)
		local itemID = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil

		-- **The heading this row is filed and counted under** (backlog 67): the id for a
		-- plain item, `"id:suffix"` for a random-enchantment one. Worked out once for both
		-- the filing and the tally, because the last thing added to this loop twice over had
		-- to come out again for costing too much on a hundred and seventy-five thousand rows.
		local variant = itemID and Family:VariantKey(itemID, link) or nil

		-- Captured into a table rather than off a run of placeholders, for the reason the
		-- reader above gives: the signature moves between clients (L-032). The stack size is
		-- the third and the buyout the tenth, which is where the owner reader takes them from.
		local row = { Family:TryCall(GetAuctionItemInfo, "list", index) }
		local quantity = tonumber(row[3])
		local buyout = tonumber(row[10])

		-- Worked out once here rather than inside the filing and again inside the tally.
		local each = Auctions:PriceEach(buyout, quantity)

		-- **A bid-only auction is not a price.** No buyout means the thing has no number
		-- anybody can pay today, and §2.2 says that is silence rather than nought.
		--
		-- **The buyout here is the whole stack**, measured on Era 2026-09-10 and confirmed by
		-- the person who posted it: three of a thing at 2g99s61c, and a minimum bid of 28463,
		-- which does not divide by three at all - and a price of one cannot be a fraction of a
		-- copper, because nobody can type one. So the stack total is what this call gives, and
		-- the price of one is a division Family does.
		--
		-- **Rounded down rather than refused.** The first version kept only stacks that divided
		-- exactly, which on a house where a human types the total for the stack throws most of
		-- them away in silence: seven of something at five gold is 71.43 copper each, and that
		-- was recorded as nothing. Losing less than a copper to a division is arithmetic;
		-- losing the auction is losing the reading. A stack so large that one of them comes to
		-- nought is still refused, because nought is not a price anybody paid.
		kept = kept + Auctions:KeepEach(prices, variant, each, now)

		-- **A count of what the house actually offers**, kept as the rows go by because
		-- walking a hundred and seventy-five thousand of them a second time to find out
		-- would be the very thing this reader was written to stop doing.
		--
		-- Asked because two numbers did not agree, and picking between them by reasoning is
		-- how the last two conclusions here went wrong (L-085). After a full pass over that
		-- house Family held 6,782 prices where the other addon reported 15,880 items, and
		-- the gap is either auctions with no buyout - which are no price at all (§2.2) - or
		-- that addon counting something other than this house. `items` against `priced`
		-- says which, and neither has ever been counted anywhere.
		-- **Every row looked at, and how many of them the client would not describe.**
		--
		-- Reported from play on Burning Crusade 2026-09-12, twice and hours apart: a read
		-- 43,500 rows along had counted 29,110 of them. A third of a loaded list gives back
		-- no link at all, so `GetAuctionItemLink` answers nothing and there is no item to
		-- file. Whether that is a third of the house going unread or a third of it being
		-- rows nothing could have been taken from is not something to be reasoned out.
		if tally then
			tally.rows = tally.rows + 1
			if not itemID then tally.blank = tally.blank + 1 end
		end

		if tally and itemID then

			if not tally.seen[itemID] then
				tally.seen[itemID] = true
				tally.items = tally.items + 1
			end

			-- **And the same count again with the random-enchantment suffix kept apart.**
			--
			-- The two side by side sized backlog 67 before it was built, and they are kept
			-- because they still say two different things: `items` is how many things the
			-- client can name and `variants` is how many headings Family now files under.
			-- Counted on Burning Crusade 2026-09-12: 4,607 against 10,494.
			--
			-- The same key the row was filed under, rather than a second one worked out the
			-- same way. Two of those a month from now are two rules.
			if not tally.variantSeen[variant] then
				tally.variantSeen[variant] = true
				tally.variants = tally.variants + 1
			end

			if each and not tally.pricedSeen[itemID] then
				tally.pricedSeen[itemID] = true
				tally.priced = tally.priced + 1
			end
		end
	end

	if kept > 0 then
		Family:Debug("auctions: %d price(s) taken from row(s) %d to %d", kept, from, to)
	end

	return kept
end

-- **A list too big to read between two frames is read across them.**
--
-- The browse list is fifty rows when somebody searches, and everything here was written for
-- that. It is not always fifty. Measured on Burning Crusade 2026-09-12 with another auction
-- addon's whole-house scan running: **72,704 rows on that list** partway through, on a house of
-- 178,128 - the client's own list, the one this file has always read, filled by a `getAll` Family
-- did not send and would never send.
--
-- Two things follow, and they pull the same way.
--
-- The first is a fault. `ReadPrices` walked `1..count` every time `AUCTION_ITEM_LIST_UPDATE`
-- fired, and that event fired **5,745 times** across that one scan. Fifty rows an event is
-- nothing; a hundred and seventy-eight thousand, thousands of times, is a client that will not
-- accept a keypress - which is what Alberto had for three minutes. How much of that stall was
-- Family's is unmeasured and is not claimed here. That the multiplier was ours, in code that runs
-- whether or not anybody asked Family for anything, is not in doubt.
--
-- The second is a gift. Family took **1,373 prices** out of that scan with nothing written for
-- the purpose, because the passive reader read the browse list and the browse list was the house.
-- Reading it properly is worth more than avoiding it: a full house costs nothing to read, sends
-- nothing, and cannot get anybody disconnected, because somebody else has already paid for it.
--
-- So a list bigger than a page goes to slices, five hundred rows a tick, which is the same
-- machinery and the same figure as the newer house's whole-list read - 43,130 rows in seven
-- seconds on Mists, with the game still answering its keyboard. One read at a time, and a list
-- that keeps growing keeps the same read going rather than starting another.
local bigRead

function Auctions:BigListReading()
	return bigRead
end

function Auctions:StopBigListRead()
	bigRead = nil
	return true
end

local bigReadTick

bigReadTick = function()
	if not bigRead then return end

	-- **Filed where the read was asked for**, which `ReadPrices` settled while the auctioneer
	-- was there to answer. This used `market()`, the reader's own side, so a loaded list read
	-- at the goblin house went under that side while a page read there went under the realm
	-- (backlog 114); and asking the auctioneer again here would let a target changed between
	-- two ticks decide where half a list is filed.
	local where = bigRead.where
	if not where then bigRead = nil return end

	local count = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0

	-- **A count below where the read has got to is not read from and does not move it.**
	--
	-- Measured on Burning Crusade 2026-09-12: while a whole-house list was being delivered the
	-- client also answered **fifty** to some of those updates, with a hundred and eleven
	-- thousand rows on the list a moment later. Whatever that is, a reader that let it drag its
	-- place down to fifty would then carry on from there into the real list and skip the lot.
	-- So the tick reads nothing and keeps its place; the next update that says the list is long
	-- again picks it up where it was.
	if count < bigRead.at then
		-- **Waited out, not stopped.** Setting the ticking down here and trusting a later
		-- update to pick it up again is a read that is alive and doing nothing, with nothing
		-- watching it - which is L-083 exactly, written this morning and put straight back in
		-- a different place. The updates stop when the other addon finishes, so a short answer
		-- arriving last would strand the read wherever it had got to.
		--
		-- An empty list is different: the window has been left or the list thrown away, and
		-- there is nothing to come back to.
		if count <= 0 then bigRead = nil return end

		-- Patience in seconds, because the interval below is a decision and the patience is
		-- not - the same shape the walk's refusals were given (`REFUSAL_PATIENCE`).
		local now = tonumber((Family:TryCall(GetTime)))
		bigRead.shortFrom = bigRead.shortFrom or now

		if now and bigRead.shortFrom and (now - bigRead.shortFrom) > SHORT_PATIENCE then
			bigRead = nil
			return
		end

		return Family:After(0.05, "auctions.biglist", bigReadTick)
	end

	bigRead.shortFrom = nil

	bigRead.count = count

	local to = math.min(bigRead.at + ROWS_PER_TICK, count)
	bigRead.kept = (bigRead.kept or 0) + readRows(where, bigRead.at + 1, to, bigRead.tally)
	bigRead.at = to

	-- **Published every tick rather than at the end**, because a read that never reaches the end
	-- is exactly the one somebody wants the figures from. Written to record only on catching up
	-- first, and a run that was being killed and restarted throughout (L-086) then answered
	-- nothing at all - the one probe line built to settle whether this whole thing is worth
	-- having, silent for the run that most needed explaining.
	local tally = bigRead.tally
	if tally then
		Auctions.lastLoadedList = {
			rows = tally.rows, blank = tally.blank, items = tally.items,
			priced = tally.priced, variants = tally.variants, at = time(),
		}
	end

	if bigRead.at >= count then
		Family:Debug("auctions: %d price(s) taken from %d row(s) of a loaded list",
			bigRead.kept or 0, bigRead.at)

		-- **Caught up, not finished.** The read is kept exactly where it stopped and stops
		-- ticking; a later update saying the list is longer picks it up from that row.
		--
		-- It used to be thrown away here, and the next update built a new one starting at
		-- row one. Reported from play on Burning Crusade 2026-09-12: the list grows while a
		-- whole-house read is being delivered, so the reader caught up with a short list
		-- over and over and re-read the head of it every time - *4 price(s) taken* at row
		-- 11,500, because the first eleven thousand had all been seen already. Correct, and
		-- a great deal of work for nothing.
		-- The counts are already published above, every tick. The two sets of ids behind
		-- them stay where they are until the read itself is dropped: emptying them here read
		-- like tidying - fifteen thousand entries whose work was done - and it is not.
		-- Catching up is not finishing, so the next update saying the list is longer carries
		-- this same read on and indexes them again, and nil inside a timer's `pcall` is one
		-- row read and then silence.
		bigRead.ticking = nil
		return
	end

	Family:After(0.05, "auctions.biglist", bigReadTick)
end

function Auctions:ReadPrices()
	if not self:PricesWanted() then return 0 end

	local where = readingMarket()
	if not where then return 0 end

	local count = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0
	if count < 1 then return 0 end

	if count > PAGE_ROWS then
		-- **One read, carried forward.** Restarting on every update is the multiplier this
		-- replaces one frame further along; restarting every time the reader catches up is
		-- the same thing again, slower, and that is what the row count is remembered for.
		--
		-- A loaded list **shorter than the row already reached** is a different one, and the
		-- row means nothing in it, so that read begins again.
		if not bigRead or count < bigRead.at then
			bigRead = { at = 0, count = count, kept = 0,
				tally = { rows = 0, blank = 0, items = 0, priced = 0, variants = 0,
					seen = {}, pricedSeen = {}, variantSeen = {} } }
		else
			bigRead.count = count
		end
		bigRead.where = where

		if not bigRead.ticking and bigRead.at < bigRead.count then
			bigRead.ticking = true
			Family:After(0, "auctions.biglist", bigReadTick)
		end

		return 0
	end

	-- **An ordinary-sized list is read and nothing else.** It does *not* throw away a loaded
	-- list's place, and a rule here saying it did was written this morning and taken out the
	-- same day.
	--
	-- It was aimed at a real hazard - a read carrying on into a different list at a row that
	-- means nothing there - but at a version of it that cannot happen on this house: past a
	-- page means somebody loaded the lot, and nobody loads it twice inside a quarter of an hour.
	-- What it did instead was break something that happens every time. Measured from play on
	-- Burning Crusade 2026-09-12: while a whole-house list was being delivered, the client also
	-- answered **fifty** to some of those updates, so every one of them killed the read - a
	-- hundred and eleven thousand rows on the list and nothing reading them (L-086).
	--
	-- The hazard it was aimed at is handled where it belongs, above: a loaded list shorter than
	-- the row already reached is a different list and starts again.
	return readRows(where, 1, count)
end

-- **A list that arrives without saying so is read on Family's own clock** (backlog 120).
--
-- Read on Classic Era 2026-12-05, at the goblin house of a realm with nine auctions on it:
-- Auctionator's full scan filled the list and `AUCTION_ITEM_LIST_UPDATE` reached no other frame
-- for the whole of it - a probe's own frame printed nothing then, and six lines for one ordinary
-- Search a minute later. The nine rows were there to read once the scan was over, links and
-- buyouts and all, and Family kept none of them because it reads only when that event comes.
-- Why it did not come is not known and nothing here needs it; on Burning Crusade 2026-09-12
-- another addon's whole-house scan fired it 5,745 times.
--
-- So while the window is open the list is looked at every few seconds, and read when it is not
-- the list that was last read: its length, and its first and last rows' links. A link the client
-- has not filled yet reads as nil and changes when it fills, so a list read too early is read
-- again. A list the event has already read may be read once more: the same prices kept again
-- within one visit, nothing counted twice. It is the same read - `ReadPrices`, a page whole or a
-- loaded list in slices - and it asks the server for nothing.
local POLL_SECONDS = 2
local polling, readMark

local function listMark()
	local count = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0
	if count < 1 then return nil end
	return count .. ";" .. tostring((Family:TryCall(GetAuctionItemLink, "list", 1)))
		.. ";" .. tostring((Family:TryCall(GetAuctionItemLink, "list", count)))
end

local pollTick

pollTick = function()
	if not polling then return end

	local mark = listMark()
	if mark and mark ~= readMark then
		readMark = mark
		Auctions:ReadPrices()
	end

	Family:After(POLL_SECONDS, "auctions.poll", pollTick)
end

function Auctions:StartListPoll()
	polling, readMark = true, nil
	Family:After(POLL_SECONDS, "auctions.poll", pollTick)
end

function Auctions:StopListPoll()
	polling, readMark = false, nil
end

--------------------------------------------------------------------------------------------
-- Asking, which nothing in this addon has ever done
--
-- Slice 3 of the price work is a full read of everything on sale, and it is the one thing here
-- that could get somebody disconnected. `/family ah` has already settled that the query side
-- exists on both older builds and that `CanSendAuctionQuery` answers. What it cannot settle is
-- **the shape of the call**: a C function takes what it takes and Lua has no way to ask it, and
-- the order of `QueryAuctionItems`' arguments is not the same on every one of these clients.
--
-- So it is measured the only way it can be - one query, on request, and the list read back. Two
-- candidate layouts, and **neither of them is confirmed anywhere in this repository**: where
-- `page` sits is the whole difference between them, and `page` is the only argument a walk has
-- to vary.
--
--     long    name, minLevel, maxLevel, invType, class, subclass, PAGE, usable, quality, getAll, exact
--     short   name, minLevel, maxLevel, PAGE, usable, quality, getAll, exact, filterData
--
-- **`getAll` is false in both and is never offered as a choice.** It is the route that freezes a
-- client and disconnects people, and that it is never sent was decided before any of this was
-- written (backlog 55).
--
-- **The answer is not *did rows arrive*.** A wrong layout can be accepted and quietly query the
-- wrong thing - rows would still come back, and a scanner built on that would walk a filtered
-- list believing it had walked the house. What settles it is the **total beside the rows**, held
-- against the number the player's own auction window is showing on screen. That comparison is
-- not something code can make, which is why this prints and decides nothing.
-- **Nothing is guessed any more: the client's own query is the only shape ever sent.**
--
-- Two candidate layouts stood here, both guesses at the argument order, and one of them was
-- dangerous. Measured on Burning Crusade 2026-09-10 by watching the client itself, that build
-- takes **nine** arguments and `getAll` is the **seventh**:
--
--     ""     0    0    0     false    -1       false    false   nil
--     name   min  max  page  usable   quality  getAll   exact   filterData
--
-- The `long` guess put `page` seventh, and the page was `0`. **In Lua `0` is true** - only nil and
-- false are false - so that call said `getAll = true`, which is the one thing this feature was
-- written never to do. It fits what was seen: ten seconds of silence, because a whole-house read
-- takes far longer than that, and a client crawling a minute later because it was arriving.
--
-- So the guessing is gone. `sawQuery` below records what the auction house asked for, and the only
-- query Family ever sends is **that same call with the page changed** - every argument one the
-- client itself chose, on a build the client itself described.

-- **Whether the client's last query asked for everything, read off the query itself.**
--
-- This used to be a claim somebody made: whoever pressed Reset said so, on the grounds that
-- Family could not look at a query and tell a blank one from a narrow one. That stopped being
-- true the day `sawQuery` began recording every argument, and a disabled Reset then made it
-- wrong in play - twice running on 2026-09-12, a read announced that the form could not be
-- emptied while walking three and a half thousand pages, which is a house and not a search.
--
-- A blank search on Burning Crusade is measured, and it is not all nils: `"" 0 0 0 false -1
-- false false nil`, where quality is **-1** for *any*. So a value narrows the query only if it
-- is a string with something in it, a number above nought, or `true`; nil, false, nought, the
-- empty string and -1 are all the client saying it asked for nothing in particular.
--
-- The page is skipped, because the page is the one argument a walk changes on purpose.
local function narrows(value)
	if type(value) == "string" then return value:match("%S") ~= nil end
	if type(value) == "number" then return value > 0 end
	return value == true
end

-- **And whether it is a query Family may replay at all.** A different question from the one
-- above: that is *did the player narrow the search*, this is *did somebody ask for the lot in
-- one go*. A `true` anywhere Family does not touch is the second, on every build, whatever
-- position it sits in.
function Auctions:QueryCarriesTrue(last)
	last = last or self:LastQuery()
	if not last then return false end

	local at = self:PagePosition()

	for index = 1, last.n do
		if index ~= at and last[index] == true then return true end
	end

	return false
end

function Auctions:QueryAsksForEverything()
	local last = self:LastQuery()
	if not last then return nil end

	local at = self:PagePosition()

	for index = 1, last.n do
		if index ~= at and narrows(last[index]) then return false end
	end

	return true
end

-- Both returns of it, and the second is the one a page walk needs: how many there are in all.
-- Everything written here so far has used the first and nothing had ever read the second.
function Auctions:ListTotals()
	local onPage, inAll = Family:TryCall(GetNumAuctionItems, "list")
	return tonumber(onPage), tonumber(inAll)
end

-- **Watching the client ask, instead of asking.**
--
-- The better half of the signature question, and it should have been the first: the auction house
-- the player is looking at calls `QueryAuctionItems` itself every time Search is pressed, with the
-- arguments that are right for **this** build. Hooked rather than sent, it costs no traffic, needs
-- no guess, and cannot get anybody disconnected - and it answers exactly what two candidate
-- layouts were written to guess at.
--
-- Measured on Burning Crusade 2026-09-10: one query of ours, accepted by `CanSendAuctionQuery`,
-- with no error and no list update in ten seconds. Twice. Whatever that is, watching the client
-- does not depend on the answer.
--
-- Told once, like the list reader beside it, and armed only on request - a hook that prints on
-- every search is a hook somebody turns the addon off over.
local tellNextQuery
local lastQueries = {}

function Auctions:TellNextQuery(fn)
	tellNextQuery = type(fn) == "function" and fn or nil
end

-- **Where the page sits, worked out rather than assumed.**
--
-- Two of the client's own queries identical but for one place, and that place holding a number in
-- both, can only differ in the page: everything else on that window is a control the player did
-- not touch between one Search and the next. Anything less clear than that answers nothing rather
-- than guessing, because a wrong answer here means walking the wrong argument.
local function pagePositionFrom(now, before)
	if not (now and before) or now.n ~= before.n then return nil end

	local differing
	for index = 1, now.n do
		if now[index] ~= before[index] then
			if differing then return nil end
			differing = index
		end
	end

	if not differing then return nil end
	if type(now[differing]) ~= "number" or type(before[differing]) ~= "number" then
		return nil
	end

	return differing
end

function Auctions:PagePosition()
	return type(_G.FamilyDB) == "table" and FamilyDB.auctionPageAt or nil
end

function Auctions:LastQuery()
	return lastQueries[1]
end

-- Every argument as the client passed it, positions and all - `select("#")` rather than the length
-- of a table, because a nil in the middle **or at the end** is part of the shape and a table's
-- length loses the last one.
local function sawQuery(...)
	local count = select("#", ...)
	local raw = { n = count, ... }

	table.insert(lastQueries, 1, raw)
	lastQueries[3] = nil

	local at = pagePositionFrom(lastQueries[1], lastQueries[2])
	if at and type(_G.FamilyDB) == "table" then FamilyDB.auctionPageAt = at end

	if not tellNextQuery then return end

	local told = tellNextQuery
	tellNextQuery = nil

	local said = {}
	for index = 1, count do
		said[index] = tostring(raw[index])
	end

	Family:TryCall(told, said, count)
end

-- Reading the whole house, one page at a time
--
-- Slice 3, and it is buildable only because of what sits above it: Family does not compose a
-- query, it replays the client's own with the page changed, so a walk varies one number and
-- nothing else. Measured on Burning Crusade 2026-09-11 - the house held **180,205** auctions,
-- which at fifty a page is **3,605 pages**. That is the arithmetic the backlog said would decide
-- whether this is minutes or an evening, and the answer is an evening.
--
-- **Clocked by the server, never by a timer.** The next page is asked for when the previous one
-- has arrived, so the walk runs exactly as fast as the client is being answered and cannot get
-- ahead of it. A timer would keep sending into a server that had stopped replying, which is how
-- addon traffic becomes a disconnection.
--
-- **`CanSendAuctionQuery` before every page**, not just the first. It answers about now, and a
-- walk spends an hour in a lot of nows.
--
-- **And it stops on everything that is not progress**: the house closing, a refusal, a page that
-- does not arrive within half a minute, or the player saying so. Never `getAll` - that is not a
-- setting here, it is an argument of the client's own that Family never touches.
local walk

local QUIET_SECONDS = 30

-- How long the answers to one query are given to stop arriving before the next goes out.
--
-- `AUCTION_ITEM_LIST_UPDATE` fires several times for a single query, which is why this exists
-- rather than asking the moment the first one lands, and a server that has just sent six
-- messages is not asking to be written to again immediately.
--
-- **It is also the walk's only pacing, which makes it the only part of the speed anybody here
-- decides.** Measured on Burning Crusade 2026-09-11: sixty-eight pages in forty-nine seconds,
-- about three quarters of a second each, of which this was three tenths - so the server took
-- roughly four tenths and Family spent the rest waiting on purpose. Over a house of 3,605 pages
-- that is eighteen minutes of a forty-three minute read.
--
-- Alberto's comparison is what sized it: another addon reads the same house in about fifteen
-- minutes, which is a quarter of a second a page in total - less than this delay alone was. Cut
-- to a tenth on his instruction, which gives back about twelve of those eighteen minutes and is
-- still a real pause between one page and the next. It does not close the gap: even at nothing
-- at all the server's own four tenths a page is twenty-five minutes, and what the rest of that
-- difference is has not been measured by anybody here.
local SETTLE_SECONDS = 0.1

function Auctions:Walking()
	return walk ~= nil and walk or nil
end

-- **How long a walk has been going.** Asked for from play 2026-09-11 - *and how long will it
-- take?* - which nothing could answer, because the walk timed itself and told nobody.
--
-- A reading rather than an estimate: the file's own comment said *the best part of an hour* for
-- three and a half thousand pages, and that was arithmetic somebody did in their head.
function Auctions:WalkSeconds(state)
	state = state or walk
	if not state or not state.clock then return nil end

	local now = tonumber((Family:TryCall(GetTime)))
	if not now then return nil end

	return now - state.clock
end

-- **How much of that was the server.** The rest is the settling Family does between pages, which
-- is the only half anybody here can decide about.
function Auctions:WalkWaiting(state)
	state = state or walk
	return state and state.waited or nil
end

-- **And how long the client spent refusing to send.** A third thing, not a share of the other
-- two: `CanSendAuctionQuery` answering no is the server's throttle reaching us through the
-- client, and it is neither the answer taking time nor a delay anybody here chose.
function Auctions:WalkHeld(state)
	state = state or walk
	return state and state.held or nil
end

function Auctions:StopWalk(why)
	if not walk then return false end
	local stopping, told = walk, walk.told
	walk = nil
	if told then Family:TryCall(told, "stopped", stopping, why) end
	return true
end

-- One page, or a reason there is not one.
local function askPage(page)
	if not walk then return end

	if not Family:TryCall(CanSendAuctionQuery) then
		-- Waited for rather than pushed through: this is the client saying not yet, and
		-- the only wrong answer is to ask again immediately.
		--
		-- **Given up on by the clock, not by a count of tries.** It used to stop after sixty
		-- refusals, which was thirty seconds only because they were half a second apart -
		-- so the patience was a property of the retry interval, and changing that interval
		-- below would have quietly changed how long the walk puts up with a busy server.

		-- **And how long it goes on saying it**, which turned out to be most of a read.
		-- Measured on Burning Crusade 2026-09-12, twenty-seven pages: three seconds waiting
		-- for the server, three of Family's own settle, and **fifty-eight here**. The house
		-- is not slow to answer; the client will not let the question out.
		--
		-- **And measured again on the same client and the same twenty-seven pages once the
		-- interval below came down: fifty.** So eight of those fifty-eight seconds were this
		-- timer rather than the throttle, about three tenths of a second a page, and the
		-- one-point-eight seconds a page that are left belong to the server. That is the
		-- reading that says there is nothing more to win here.
		local now = tonumber((Family:TryCall(GetTime)))
		walk.heldFrom = walk.heldFrom or now

		-- Being refused is the walk doing something, so the watchdog below is content.
		-- What it is there for is a walk that is doing nothing at all.
		walk.stirredAt = now or walk.stirredAt

		if now and walk.heldFrom and (now - walk.heldFrom) > REFUSAL_PATIENCE then
			return Auctions:StopWalk("refusing")
		end

		-- **Asked again sooner than it used to be, because asking costs nothing.**
		-- `CanSendAuctionQuery` is the client answering about itself - no traffic, no
		-- server. At half a second, a permission granted just after a refusal was still
		-- waited out for the rest of the half second, so up to that much of every page's
		-- *would not send* was this timer rather than the throttle. It is a tenth now, and
		-- what is left in that column is the server's.
		return Family:After(ASK_AGAIN, "auctions.walk", function() askPage(page) end)
	end

	if walk.heldFrom then
		local now = tonumber((Family:TryCall(GetTime)))
		if now then walk.held = (walk.held or 0) + (now - walk.heldFrom) end
		walk.heldFrom = nil
	end

	walk.page = page

	-- **When this one went out**, so that what the server took can be told apart from what
	-- Family's own pacing took. Asked from play: could a read be made faster? Only the second
	-- half is ours to decide, and until now nothing said how big it was.
	walk.sentClock = tonumber((Family:TryCall(GetTime)))
	walk.stirredAt = walk.sentClock or walk.stirredAt

	local ok, why = Auctions:ReplayQuery(page)
	if not ok then return Auctions:StopWalk(why == "wholeHouse" and "wholeHouse" or "query") end
end

-- What arrived, and then the next one. Called from the scanner's own list handler, after the
-- prices on the page have been read - so the walk never reads anything itself.
-- **What the pages gave up, counted as they arrive.**
--
-- Reported from play on Classic Era 2026-09-11: ninety-nine pages read and the count of prices
-- known went from 3923 to 3925. That figure is *how many items this market has a price for*, so
-- it only moves for an item nobody has ever browsed - which after a season of ordinary searching
-- is almost none of them, and a walk that is working looks exactly like a walk that is re-reading
-- page nought.
--
-- `ReadPrices` answers how many it took off the page, and within one visit the first sighting of
-- an item always counts - so a page of fifty gives up about fifty the first time it is seen and
-- almost nothing the second. Summed here, it is the one number that tells the two apart.
local function walkHeard(kept)
	if not walk then return end

	walk.kept = (walk.kept or 0) + (tonumber(kept) or 0)

	-- **One page in, one page out.** `AUCTION_ITEM_LIST_UPDATE` fires several times for a
	-- single query - this file has said so since the passive reader was written - so without
	-- this the walk advanced on every one of them: it asked for the next page once per event
	-- rather than once per page, and said so in the chat frame six times running.
	--
	-- Seen in play on Classic Era 2026-09-11: *page 25 of 537* printed six times, *page 75*
	-- six more. The duplicated lines were the harmless half; the duplicated queries were not.
	--
	-- The walk has just done something, which is what the watchdog reads.
	walk.stirredAt = tonumber((Family:TryCall(GetTime))) or walk.stirredAt

	-- And the round trip goes on the pile, once per page rather than once per answer: the
	-- clock is cleared with the flag above it, so the five answers that follow add nothing.
	if walk.sentClock then
		local now = tonumber((Family:TryCall(GetTime)))
		if now then walk.waited = (walk.waited or 0) + (now - walk.sentClock) end
		walk.sentClock = nil
	end

	-- **The burst is let settle, and settling is what collapses it.** `Family:After` replaces a
	-- pending timer of the same key, so six answers to one query schedule the same callback six
	-- times and it runs once. A flag saying *already answered* was written here first and did
	-- nothing the key was not already doing - no check could tell the two apart, which is what
	-- says it should not be here.
	--
	-- It is also the gentler thing to do to a server that has just sent six messages.
	Family:After(SETTLE_SECONDS, "auctions.walk.settle", function()
		if not walk then return end

		-- **A page is settled once, and the key alone does not promise that.**
		--
		-- Replacing a pending timer collapses the answers that arrive *before* it fires. It
		-- says nothing about one that arrives after - and there is a window where that
		-- matters, because `walk.done` is worked out from `walk.page`, and `askPage` writes
		-- `walk.page` only once the client has accepted the query. A client saying *not yet*
		-- leaves the number where it was, so a late answer settles the same page again:
		-- announces it again, and asks for it again.
		--
		-- Seen in play on Burning Crusade 2026-09-12, on a connection that was failing -
		-- which is exactly when `CanSendAuctionQuery` refuses: *page 25 of 3704* printed
		-- twice, identically. This is a second cause of the symptom the settle was added
		-- for, and the settle cannot reach it. Cutting the settle to a tenth of a second
		-- widened the window rather than making it.
		if walk.settledFor == walk.page then return end
		walk.settledFor = walk.page

		local _, inAll = Auctions:ListTotals()
		if inAll and inAll > 0 then
			walk.inAll = inAll
			walk.pages = math.ceil(inAll / PAGE_ROWS)
		end

		walk.done = (walk.page or 0) + 1

		if walk.told then Family:TryCall(walk.told, "page", walk) end

		if walk.pages and walk.done >= walk.pages then
			local finished, told = walk, walk.told
			walk = nil
			if told then Family:TryCall(told, "finished", finished) end
			return
		end

		askPage(walk.done)
	end)
end

-- **A walk that has stopped moving is stopped, whatever stopped it.**
--
-- There was a guard here before and it watched one thing: a page asked for and never answered.
-- It had two faults, and each on its own was enough.
--
-- It read the wrong clock. The timer that carried it counts frames, and the comparison inside it
-- was `time()`, which is whole seconds of wall clock - so a check written against it would have
-- been a check about two clocks agreeing. **No check was written against it at all**: `time()` is
-- not stubbed in the harness, so it is a constant for the length of a run, and the condition was
-- `0 >= 30` in every check this repository has ever run. Thirty seconds of that guard had never
-- once been executed by the gate (L-083).
--
-- And it watched too little. It was armed only when a query went out, so a walk that was not
-- waiting for anything - the retry chain lost, a settle that returned without asking for the next
-- page - was a walk nothing was looking at. Reported from play on Burning Crusade 2026-09-12: one
-- page read, the auction window frozen on it, and thirty-five seconds that ended only because
-- Alberto pressed Stop. Neither of the two things that should have ended it did, and the whole of
-- that time landed in the read's *own pacing* column, which is the remainder and not a
-- measurement (L-077).
--
-- So this one is armed for the life of the walk rather than for the life of a query, it asks
-- again every second instead of being a single shot that can miss, and it subtracts `GetTime` -
-- the clock the walk's own elapsed figure is built from, and the one that moves under a harness.
-- Anything the walk does stirs it: a page sent, a refusal heard, a page arriving.
local function watchForSilence()
	if not walk then return end

	local now = tonumber((Family:TryCall(GetTime)))
	local since = now and walk.stirredAt and (now - walk.stirredAt)

	-- One reason, because only one state is reachable: every path out of `askPage` either
	-- sends, schedules another try, or stops the walk, and the settle's every call is under
	-- `TryCall`. A second reason for *stopped moving with nothing outstanding* was written here
	-- and taken out again - no check could construct that state, and a branch no check can hold
	-- is a branch that will be wrong when it finally runs.
	if since and since >= QUIET_SECONDS then
		return Auctions:StopWalk("quiet")
	end

	Family:After(1, "auctions.walk.quiet", watchForSilence)
end

-- **Started only by somebody asking for it**, and it says what it is about to do before it does
-- it. The size is not known until the first page comes back, which is why the first page is the
-- whole of what starting it commits to.
--
-- **Whether it is the house or a search is read off the client's own query**, not claimed by
-- whoever started the read. It was a claim once, and the comment here said Family could not tell
-- a blank query from a narrow one - which stopped being true the day `sawQuery` began recording
-- every argument, and was wrong in play twice on 2026-09-12: a disabled Reset was reported as a
-- form that could not be emptied, on a search that turned out to be three and a half thousand
-- pages. Reported the other way round on 2026-09-11 too - a walk of sixty-eight pages announced
-- as the whole house. See `QueryAsksForEverything`.
function Auctions:StartWalk(told)
	-- **A code, never a sentence.** These are said to the player, and a sentence written here
	-- would be an English one wherever it was read (§2.1). The words live in `Slash.lua`, where
	-- everything else the player is told lives and where the translation gate can see them.
	if walk then return false, "running" end

	-- Refused before anything is pressed or sent, so a switch that is off is off everywhere
	-- rather than in the places somebody remembered.
	if not self:PricesWanted() then return false, "switchedOff" end
	if not self:WalkWanted() then return false, "walkSwitchedOff" end

	-- **The newer house is not walked this way, and saying *no query seen yet* there would be
	-- true and misleading.** On Mists the old calls are shells - all three selectors answer
	-- nought and `AUCTION_ITEM_LIST_UPDATE` never fires - and the client never calls
	-- `QueryAuctionItems` at all, so the thing this waits for cannot happen. Measured
	-- 2026-09-11: `/family ah watch` armed and nothing was ever printed. That house answers one
	-- row per item with a count beside it and has no pages to walk.
	if _G.C_AuctionHouse and type(C_AuctionHouse.SendBrowseQuery) == "function" then
		return false, "newerHouse"
	end

	if not self:LastQuery() then return false, "seenNothing" end
	if not self:PagePosition() then return false, "pageUnknown" end

	-- Refused before it starts as well as before every page, because the player deserves to be
	-- told rather than to watch a read stop on its first one.
	if self:QueryCarriesTrue() then return false, "wholeHouse" end

	-- Two clocks, because they answer different questions. `time()` says *when this started*
	-- and counts whole seconds of wall clock; `GetTime` is the one to subtract for *how long it
	-- has been going*, and it is the one that moves under a harness.
	walk = { page = 0, done = 0, started = time(), told = told,
		everything = self:QueryAsksForEverything() and true or false,
		clock = tonumber((Family:TryCall(GetTime))) }
	walk.stirredAt = walk.clock
	watchForSilence()
	askPage(0)
	return true, nil
end

Auctions.__walkHeard = walkHeard

-- **And the newer house's own query, watched the same way.**
--
-- Mists does not call `QueryAuctionItems` at all - measured 2026-09-11, the watcher was armed and
-- stayed silent - and its house has no pages: one row per item with a count beside it, five
-- hundred rows to a browse. Its full read is the same shape as the old one all the same, which is
-- *replay what the client asked for*: `SendBrowseQuery` with whatever the auction house itself
-- passes, and then more results asked for until it says there are no more.
--
-- **What is in that query is not written down here and is not going to be guessed.** It is a
-- table rather than a row of arguments, so the argument-order trap of L-071 cannot happen - but
-- the field names are exactly as much hearsay, and one wrong one is a query that searches for
-- something nobody asked about.
local tellNextBrowse
local lastBrowse

function Auctions:TellNextBrowse(fn)
	tellNextBrowse = type(fn) == "function" and fn or nil
end

function Auctions:LastBrowse()
	return lastBrowse
end

-- The table the client passed, described a field at a time. One level deep and no further: the
-- sorts and the filters are lists of tables, and saying how many are in each is what a reader
-- needs to know that they are there at all.
local function describe(query)
	local rows = {}
	if type(query) ~= "table" then
		rows[#rows + 1] = { "-", type(query) }
		return rows
	end

	-- **The keys themselves, not their names.** Looking a value up again by `tostring(key)`
	-- loses every numeric key, and fetching it through `a ~= nil and a or b` loses every value
	-- that is `false` - which on this query is `exactMatch`, a field that is false far more
	-- often than it is true. The check for it went red on the first writing.
	local keys = {}
	for key in pairs(query) do keys[#keys + 1] = key end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)

	for _, key in ipairs(keys) do
		local value = query[key]
		if type(value) == "table" then
			local count = 0
			for _ in pairs(value) do count = count + 1 end
			rows[#rows + 1] = { tostring(key), "{" .. count .. "}" }
		else
			rows[#rows + 1] = { tostring(key), tostring(value) }
		end
	end

	return rows
end

Auctions.__describeBrowse = describe

local function sawBrowse(query)
	lastBrowse = query

	if not tellNextBrowse then return end

	local told = tellNextBrowse
	tellNextBrowse = nil
	Family:TryCall(told, describe(query))
end

Auctions.__sawBrowse = sawBrowse

-- **The client's own call, with the page changed and nothing else.**
--
-- This is the whole of what a page walk is allowed to send. Every argument is one the auction
-- house itself chose on this build, so there is no order to guess at and no boolean slot to put a
-- number into; the page goes where two of the client's own queries showed it to be.
function Auctions:ReplayQuery(page)
	local last = lastQueries[1]
	if not last then
		return false, "no query of the client's own has been seen this session"
	end

	local at = self:PagePosition()
	if not at then
		return false, "which argument is the page has not been worked out yet"
	end

	if type(_G.QueryAuctionItems) ~= "function" then
		return false, "QueryAuctionItems is not a function on this client"
	end

	if not Family:TryCall(CanSendAuctionQuery) then
		return false, "the client says a query would not be accepted right now"
	end

	-- **Never replay a query that carries a `true`, whoever made it.**
	--
	-- Family replays the client's last `QueryAuctionItems`, and *the client* is whatever called
	-- it - the auction window, or any addon on that machine. Measured on Burning Crusade
	-- 2026-09-12 with `/family ah watch` armed while Auctionator started a full scan: nine
	-- arguments, the seventh **true**. That is `getAll`, the whole-house read this feature was
	-- written never to send, and it had just become the query a walk would replay three and a
	-- half thousand times with the page changed.
	--
	-- The check that was meant to stop this only ever existed in the harness, and it was written
	-- against the two guessed layouts that were deleted when the client described its own
	-- (L-071). Replaying removed the guessing and quietly removed the guard with it: *every
	-- argument is one the client chose* is only safe while the client is the auction window.
	--
	-- By value and not by position, because the position is a different number on every build
	-- and the one thing true everywhere is that a walk has no business sending a `true` it did
	-- not put there.
	if self:QueryCarriesTrue(last) then return false, "wholeHouse" end

	local args = {}
	for index = 1, last.n do args[index] = last[index] end
	args[at] = tonumber(page) or 0

	-- `pcall` rather than `TryCall`, because here an error is the measurement and TryCall throws
	-- the words away. `unpack` with an explicit end, so a trailing nil is still sent.
	local ok, err = pcall(_G.QueryAuctionItems, unpack(args, 1, last.n))
	if not ok then return false, tostring(err) end
	return true, nil
end

Auctions.__sawQuery = sawQuery

-- **The next list update, told once.**
--
-- Registered through the scanner's own handler rather than as a second one of its own: an event
-- key registered twice replaces what was there, which is how a probe once came to report an
-- event arriving because the probe was the thing that had replaced it (L-068).
local tellNextList

function Auctions:TellNextList(fn)
	tellNextList = type(fn) == "function" and fn or nil
end

-- What is actually on the list, printed rather than summarised, so a layout that was accepted
-- and queried the wrong thing can be seen to have done so.
function Auctions:OldListSample(howMany)
	local onPage = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0
	local rows = {}

	for index = 1, math.min(onPage, tonumber(howMany) or 3) do
		local link = Family:TryCall(GetAuctionItemLink, "list", index)
		local row = { Family:TryCall(GetAuctionItemInfo, "list", index) }

		-- **The whole item string, not the id out of it.**
		--
		-- Everything this repository has ever taken from an auction link is `item:(%d+)`, so
		-- what else is in one on these builds is unread - and backlog 67 turns on the eighth
		-- field of it. A key built on a position nobody has looked at is L-071 in another
		-- costume, so the position is printed and read rather than trusted.
		rows[#rows + 1] = {
			index,
			type(link) == "string" and (link:match("|H(item[%-%d:]+)|h") or link) or "?",
			tostring(row[3]),
			tostring(row[10]),
		}
	end

	return rows
end

--------------------------------------------------------------------------------------------

Family:OnDatabaseReady("auctions", function()
	Family:RegisterEvent("AUCTION_HOUSE_SHOW", "auctions", function()
		Auctions:ForgetVisit()
		-- And the list watched on Family's own clock while the window is open (backlog 120).
		Auctions:StartListPoll()

		-- The window's own addon loads as it opens; its categories are written down a moment
		-- later, once they are there (backlog 83).
		Family:After(1, "auctions.categories", function() Auctions:RememberCategories() end)

		-- Asking is what makes the answer arrive; reading without asking gets whatever
		-- the last visit left behind. The newer house wants the same asking under another
		-- name, and it is the same act rather than a bolder one: one's own listings, at a
		-- window one has just opened.
		Family:After(1, "auctions.ask", function()
			Family:TryCall(GetOwnerAuctionItems)
			if C_AuctionHouse then
				Family:TryCall(C_AuctionHouse.QueryOwnedAuctions, {})
			end
		end)
	end)

	Family:RegisterEvent("AUCTION_HOUSE_CLOSED", "auctions", function()
		Auctions:ForgetVisit()
		-- Walking away from the auctioneer ends the read. Everything already taken is kept:
		-- a half-read house is a lot of prices, not a failure. Both houses, because a client
		-- has one of them and the call for the other is a shell that answers nought.
		Auctions:StopReplicateRead("closed")
		late = nil
		Auctions:StopWalk("closed")

		-- And the slices, which are indices into a list that is about to be gone. Reading
		-- on would be rows of nothing, or worse, rows of whatever is there next time.
		Auctions:StopBigListRead()
		Auctions:StopListPoll()
	end)

	-- A key of their own. Under "auctions" these counters replaced the handlers registered
	-- above them for the two events they share, so opening the auction house stopped asking
	-- for this character's own listings and nothing was ever scanned.
	for _, event in ipairs(MODERN_EVENTS) do
		Family:RegisterEvent(event, "auctions.heard", function()
			modernHeard[event] = (modernHeard[event] or 0) + 1
		end)
	end

	-- **And the whole-list read answering, where this build has one.** Its own key, and
	-- registered on every client - `Family:RegisterEvent` answers false for an event a client
	-- does not have and leaves nothing behind, so this costs Era nothing.
	Family:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE", "auctions.replicate", function()
		replicateHeard = replicateHeard + 1

		-- A read waiting on it starts here, before the probe is told: the reading is the
		-- feature and the probe is what measured it.
		replicateAnswered()

		if not tellNextReplicate then return end
		local told = tellNextReplicate
		tellNextReplicate = nil
		Family:TryCall(told)
	end)

	-- The newer house's own way of saying the same thing. `..._ADDED` is here because it is
	-- how further results arrive where they arrive in pieces, and it costs nothing on a
	-- client that never sends it.
	for _, event in ipairs { "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
		"AUCTION_HOUSE_BROWSE_RESULTS_ADDED" } do
		Family:RegisterEvent(event, "auctions.prices", function()
			Auctions:ReadModernPrices()
		end)
	end

	-- The browse list, which is whatever the player last searched for. Read rather than
	-- asked for: nothing here sends a query.
	Family:RegisterEvent("AUCTION_ITEM_LIST_UPDATE", "auctions", function()
		fired = fired + 1
		lastRows = tonumber((Family:TryCall(GetNumAuctionItems, "list"))) or 0
		local kept = Auctions:ReadPrices()

		-- And if a read of the whole house is running, this is its clock: the next page is
		-- asked for because this one arrived, never because a timer went off. What the page
		-- gave up goes with it, because that is the only figure that says the walk is really
		-- moving - see `walkHeard`.
		walkHeard(kept)

		-- And whoever asked to be told about the next one, told once. Inside this handler
		-- rather than beside it: a second registration under this event's key would have
		-- replaced the three lines above, which is L-068 exactly.
		if tellNextList then
			local told = tellNextList
			tellNextList = nil
			Family:TryCall(told)
		end
	end)

	for _, event in ipairs { "AUCTION_OWNED_LIST_UPDATE", "AUCTION_BIDDER_LIST_UPDATE",
		"OWNED_AUCTIONS_UPDATED" } do
		Family:RegisterEvent(event, "auctions", function()
			Family:After(0.5, "auctions", function() Auctions:Scan() end)
		end)
	end

	-- Watching the bid go, the same way the outgoing letter is watched: hooked rather than
	-- reimplemented, because the bid is Blizzard's and the browse list is still standing when
	-- the hook runs. Without the hook Family simply learns about the item later, when the
	-- mailbox is opened - which is what it did before this existed.
	-- The client's own query, watched. `hooksecurefunc` runs after the real call and takes
	-- nothing away from it, which is the same arrangement the bid below uses.
	if type(_G.hooksecurefunc) == "function" and type(_G.QueryAuctionItems) == "function" then
		Family:TryCall(_G.hooksecurefunc, "QueryAuctionItems", sawQuery)
	else
		Family:Debug("no way to watch auction queries on this client")
	end

	-- The same, for the house that has no pages. A table method rather than a global, which
	-- `hooksecurefunc` takes as its first two arguments.
	if type(_G.hooksecurefunc) == "function" and _G.C_AuctionHouse
		and type(C_AuctionHouse.SendBrowseQuery) == "function" then
		Family:TryCall(_G.hooksecurefunc, C_AuctionHouse, "SendBrowseQuery", sawBrowse)
	end

	if type(_G.hooksecurefunc) == "function" and type(_G.PlaceAuctionBid) == "function" then
		Family:TryCall(_G.hooksecurefunc, "PlaceAuctionBid", function(list, index)
			Auctions:NoteBid(list, index)
		end)
	else
		Family:Debug("no way to watch auction bids on this client")
	end

	-- **A new auction is asked for, not waited for.** On Midnight, 2026-09-24, with `/family
	-- debug` on: the house opened and was read, *1 selling*; an auction was posted, the client
	-- said *Auction created.*, and nothing was read - no `OWNED_AUCTIONS_UPDATED` came; the
	-- Auctions tab was opened and only then *2 selling* (`docs/MIDNIGHT.md` §49). The owned list
	-- comes back when it is asked for, so a post asks for it the way opening the house does.
	-- The newer house only: the older one sends its own owner-list event after a post.
	local function askAfterPost()
		Family:After(1, "auctions.ask", function()
			if C_AuctionHouse then
				Family:TryCall(C_AuctionHouse.QueryOwnedAuctions, {})
			end
		end)
	end

	-- Two signals, each silent where it does not apply. The event is not measured on any client
	-- and answers false where it is unknown; the message is the one Midnight printed, matched by
	-- the client's own string for it, never by the English.
	Family:RegisterEvent("AUCTION_HOUSE_AUCTION_CREATED", "auctions.posted", askAfterPost)

	Family:RegisterEvent("CHAT_MSG_SYSTEM", "auctions", function(_, message)
		local pattern = wonPattern()
		if pattern and type(message) == "string" and message:match(pattern) then
			Auctions:NoteWon()
		end

		local started = _G.ERR_AUCTION_STARTED
		if type(started) == "string" and started ~= "" and message == started then
			askAfterPost()
		end
	end)
end)
