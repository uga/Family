# Family — changes

What changed in each release, in the words a player needs rather than the words a commit
message uses. `tools/release.sh` cuts the top section into `RELEASE-NOTES.md`, which is the
file CurseForge shows - this whole one is history and is not published.

A player knows nothing about how Family is built and should not have to. No mechanism, no
internal names, no reasoning about how something came to be wrong, no lessons learned: an entry
says what the addon now does, and what it used to do only where that is what the reader
noticed. Everything else belongs in the commit, in `DECISIONS.md` or in `LESSONS.md`, all three
of which exist so that none of it has to be here.

**And it has to be short enough to finish.** A release note is read on a project page by
somebody deciding whether to install this, usually on a phone, usually for about twenty
seconds. So: a sentence at the top saying what the release is for; headings a reader can skim
that name the thing itself — *profession cooldowns*, *reputations*, *mail*, *mounts* — rather
than *Added* and *Fixed*; one sentence a bullet, benefit first; the biggest change first, not
whichever landed first. Related changes are one entry, not eight. Twenty entries a release is
plenty and fifty is a wall nobody reads, which fails the same test a vague page does.

Those headings are also how anybody finds this addon at all: somebody searching for an alt
manager types *profession cooldown*, *bank alt*, *who can make this* — the words the game
uses, in the heading, where a search engine and a skimming reader both look first.

Newest first. Anything under **Unreleased** is written as it lands, so that cutting a release
is a decision rather than an afternoon of archaeology.

---

## Unreleased

## 5.4.0 — 2026-12-20

### Mail

- **Letters still on their way stay listed when another one arrives.** Before, with several
  letters carrying the same things in the post to one character, opening the mailbox after the
  first had arrived could make Family forget the rest.

## 5.3.0 — 2026-12-08

### Mail

- **Mail to your other characters and to a linked family's is addressed with the realm for you.**
  Type a name in the recipient box and Family adds the realm; where several characters share the
  name, it lists them and you choose. Only characters the post can reach are offered: your own
  faction, on your realm or one connected to it. Before, a letter to a character on another realm
  needed the realm typed by hand.

- **A letter you send to one of your characters stays in the post until it arrives**, even if
  that character opens their mailbox before then. Before, opening the mailbox during the hour
  the game takes to deliver a letter with items made Family forget the letter.

### Item links in chat

- **Shift-click an item in Family to put its link in the chat box**, as you would from your bags:
  a bag or bank slot, a search result, worn gear, a recipe or one of its materials. Before,
  Shift-click did nothing there and the item had to be found in the game's own windows.

### Auction prices

- **A whole auction house loaded at the goblin auctioneer now prices things for both factions**,
  as a single page read there already did. Before, those prices counted only for the faction of
  the character who loaded the list.

- **Prices from another addon's full auction house scan are now kept on Classic Era**, read from
  the list once the scan has filled it. Before, a full scan there could leave Family with no
  prices at all.

### Reputations

- **The whole-family reputations page keeps the game's order of headings when one character has
  set a faction inactive.** Before, that heading could move below the others.

## 5.2.0 — 2026-10-31

### Professions

- **The whole-family recipe search shows every transmute**, including the two that make the same
  essence as another, such as *Life to Earth* beside *Fire to Earth*, each under its own name in
  your language even when it was recorded in another. A smelting recipe and a transmute that
  make the same bar are now two rows as well. Before, the search kept only one of
  each pair; an alchemist's own page always showed them all. Open each alchemist's profession
  window once for their transmutes to be listed apart.

## 5.1.0 — 2026-10-13

### Mail

- **A window at login when mail is about to run out**: in the middle of the screen, it says how
  many characters in the family have letters about to be returned or lost, with a button that
  opens Family on the Summary's *Activity* page. It shows once a session, never in combat, and
  can be switched off in *Options*. Before, the only warning was a line in the chat frame, which
  other messages could scroll away.
- **Mail that has already gone is no longer announced.** The login message, the window and the
  minimap tooltip count only letters that can still be collected, and the Summary's *Expires in*
  shows when the next of them goes. Before, a character whose letters had been returned or
  destroyed was named at every login until their mailbox was opened, and marked *gone* even with
  another letter still waiting.

### Possessions

- **A bag is called by its name even when the game had not loaded it yet**, such as a Demon Hide
  Sack in a bank not visited this session. Before, it could stay *Bank bag 1* until the next
  login.

## 5.0.0 — 2026-09-28

**Family now runs on World of Warcraft: Midnight**, beside Classic Era, Burning Crusade Anniversary
and Mists of Pandaria - one download for all four.

### Midnight

- **Your banks by the names you gave their tabs**: the character bank's tabs and the Warband
  bank's are listed under their own names, and the Warband bank is recorded like any other.
- **Profession tools and accessories are recorded.** Each character's gear page shows them a row
  per profession, and the **Professions** panel shows them as a strip at the top of that
  profession's page - which gives Skinning, Herbalism and Fishing a page of their own. They are
  shared with your guild and a linked family under *Equipment*.
- **Items that scale with level are described and priced as the copy you hold**: *of the
  Fireflash* and its real item level, not the base item's, and its sell price and your family's
  worth by that copy's own price.
- **Who can learn a look follows Midnight's rule**: anybody who can wear that armour type or a
  heavier one, once at the item's level. A look you already have from another item counts as
  known.
- **Archaeology, reputations and the guild bank work as on the other clients**, including the
  *Inactive* reputations, which Midnight sets per character.
- **A profession button opens that profession's window**, and a skinner's recipes can be shared
  with the guild, since Skinning makes things on Midnight.
- **Skyriding or steady flight** is shown on the summary and shared with a linked family under
  *Character*.

### Errors

- **Family no longer stops with *script ran too long* when a lot happens at once**, such as a boss
  dying with the whole pack looted. The work Family does after an event now runs a little at a
  time, the longest-waiting first, instead of all in the same moment. On Mists this showed as
  *error in deferred character*.

### Sharing with a linked family

- **Five sharing categories instead of thirteen**: *Possessions* (with auctions, money and
  currencies), *Equipment*, *Professions*, *Mail* and *Character* (with talents, quests,
  reputations, world buffs and raid lockouts). A category you already shared stays ticked only if
  you had ticked everything it now includes, so nothing new is shared without asking. Some boxes
  may need ticking again. Shared characters now also show their profession specialisation and
  what they have in the post.

### Archaeology

- **Family now records Archaeology on Mists of Pandaria**: each race's fragments, the project in
  progress, and every artifact solved, with when it was first solved and how many times. It is
  read when the character logs in and whenever fragments or projects change, without the
  Archaeology window being opened. On the **Professions** panel, Archaeology has a button of its
  own: a line per race with the project in progress under it; click a race to open the artifacts
  it has solved. The summary still shows
  its rank alone. It is shared with a linked family under *Professions*. Before, Family knew only
  the rank.

### Reputations

- **Reputations are listed the way the game lists them**: under the game's own headings, in the
  game's order, with a second level of headings on Mists of Pandaria. Every heading starts closed;
  click one to open it. Typing in the filter opens whatever matches. Before, headings were sorted
  alphabetically and every faction was always shown.
- **An inactive faction is filed where it belongs on the whole-family page.** A character's own
  page keeps the game's *Inactive* heading. On the whole-family page the faction sits under its
  real heading, and the characters who set it inactive have *inactive* written before their
  standing. Before, it could be listed under *Inactive* for everybody.

### Possessions

- **Every guild bank tab is recorded, with its name, including the empty ones.** A tab you have
  not opened yet is shown as *not opened yet*, and one you opened empty says *empty*. A tab read
  on an earlier visit keeps what it held until you open it again. Before, only the tabs holding
  something were recorded, and a visit that did not load a tab forgot what it had held.
- **Who in the family can learn a look, on Mists.** An item whose look your account has not
  collected now says on its tooltip which of your characters could learn it - the right class,
  wearing that armour type as their own, and high enough level - or that none of them can.
  Items that bind on pickup are left out, since nobody else can receive them. Below the names, in
  grey, who could learn it once they reach the item's level, and who has to log in once before
  Family knows what they wear.
- **Looks to learn and looks known, on Mists.** Two switches beside the Possessions search pick out
  the items whose look your account has not collected yet, and those whose look it already has and
  can be sold without losing it. On one character they dim everything else; with *Whole family* they
  list every such item across bags, banks, mail and guild banks, with nothing typed.
- **A guild bank tab is drawn at its full size**, with its free slots counted like a bag's. Before,
  it stopped at the last item in it and looked like a much smaller tab.
- **CTRL-ALT and a click on an item in a Possessions block now opens the family's list of it**, as
  its tooltip says. It did nothing on Family's own blocks; it worked only on the game's bags and
  links.

### Item tooltips

- **On an item that is bound to you, the Auction line says *(unbound)*.** The auction price is
  still shown, but it is what an unbound copy sells for, not what yours is worth: a bound item is
  valued at the vendor price. Works in your bags, your bank and your worn gear.

### The summary

- **Hovering a line on the Cooldowns page describes that line's character.** After looking at
  the Miscellaneous page, a crafting cooldown or lockout line could show another character's
  tooltip, or none.

## 4.4.0 — 2026-09-23

### Herbs and ore in the world

- **Hovering a herb or a mining vein in the world says who in your family already has some.**
  Point at a Silverleaf or an Iron Deposit out in the open and the game's own tooltip gains the
  possessions block, the same one that herb or that ore gets in your bags. It answers **none**
  when nobody has any, which is usually the answer you wanted. A vein's block names the ore, so
  you can see at a glance that twenty under a Copper Vein means twenty Copper Ore.
- **It works whatever language you play in**, because every word it matches is one your own
  client gave it. A vein it cannot place with confidence stays quiet instead of naming the wrong
  metal. Thorium and khorium veins are told apart, which took a second look: their names share
  seven letters and each was silencing the other on Burning Crusade and on Mists.
- **You do not need the profession to get the answer.** A character who cannot mine an Iron
  Deposit, or whose mining is too low for it, still sees who in the family is holding iron ore -
  which is usually the character asking.
- **And the dots on your maps answer too** - the minimap and the world map both, including the
  ones GatherMate and Gatherer draw from where they remember nodes being. A zone's own label is
  left alone. A cursor covering several different nodes answers about each of them, one block per herb or ore, however many pins are
  stacked up. Herbs on a GatherMate pin answer too, which they did not at first - that addon
  writes its names in colour, and Family was reading the colour as part of the name.

### Professions

- **A profession's recipe list can no longer be wiped by opening its window.** Family sometimes read
  the window before the game had finished filling it, and saved the one recipe, or none, that it saw
  at that moment - a cook with seventy-five recipes was recorded with one. Now a list that would
  shrink by more than half is read again a moment later and saved only if the second look agrees.

### Instance lockouts

- **Family now records which instances each character is saved to, and when each lock resets.**
  They are on the summary's **Cooldowns** page, which is the old Crafting page. Crafting cooldowns
  come first, as before, then instance lockouts: each raid or dungeon once, with the characters
  saved to it underneath, their lock number, and how long until it resets. Only locks still
  running are listed, and when nobody is saved anywhere the section says so. Before, Family said
  it did not record lockouts at all.
- **A lockout is read when that character logs in**, and again after a boss dies. A character you
  have not logged in since they were saved is not listed.
- **Lockouts can be shared with a linked family**, in a category of their own. They are not sent
  unless you tick it.

### Quests already handed in

- **Hovering a quest in Family's quest lists now says which of your characters have already handed
  it in**, or that nobody in the family has yet. Useful when a chain, an attunement or a reputation
  grind comes up and you need to know who can still do it. Before, Family only knew what was in each
  quest log.
- Each character's history is read when they log in and after every quest they hand in, so a
  character you have not logged in since this update has not been read yet.

### The summary

- **Hold CTRL and click a character's name on the summary to open their possessions, or ALT to
  open their professions.** Every summary list, your own characters and a linked family's alike.
  A character who has never opened a profession window says so in chat instead of opening the
  professions page on somebody else. Hovering a name says both, in grey, at the foot of its
  tooltip.
- **Hovering a character's name on the summary now says where they logged out**, just under the
  name.
- **The worth lines say what they count**: *712 items priced at auction prices*. They used to say
  *712 at auction prices*, which left the reader to guess. The same on an item's tooltip.
- **Realm headings on the summary show their whole name again.** They had been cut short, as in
  *Pyrewood Village...*.
- **Rested experience keeps growing while a character is away.** The summary's column is now
  *Rest XP est.*: the figure recorded at logout, plus 5% of a level for every 8 hours away where
  the character was resting, or every 32 hours anywhere else, up to a level and a half.
  Pandaren fill twice as fast, up to three levels. The page's note says so. Before, the column
  showed the figure from the day the character was put away. A character not logged in since
  this update shows its old figure until its next login.
- **A currency's heading on the summary shows its whole name when you hover it**, where the
  heading had to be cut to fit, as in *Darkmoon Pri...*.
- **An instance lockout's name and difficulty fit on the Cooldowns page**:
  *Hellfire Citadel: Ramparts  Heroic* used to be cut to *Hellfire Citadel: Rampa...*.
- **The summary's Last seen column gives the age alone**: *15d*, *3h*, *yesterday*, and *shared
  15d* for a linked family's character. It used to add *ago*, and *shared 15d ago* did not fit.
- **The Cooldowns page has one line of headings per section**: *Crafting cooldowns*, *Member*,
  *Ready*, and *Instance lockouts*, *Member*, *Resets in*. The line above them used to repeat
  *Cooldown*, *Member*, *Ready*.

### Achievements

- **Family no longer breaks off with *script ran too long* while you are fighting.** On Mists of
  Pandaria it read all four thousand of your achievements again every couple of seconds during a
  raid, which is far more than the game lets an addon do at once. They are now read a little at a
  time, shortly after you arrive in the world and whenever you earn one. Progress on a
  half-finished achievement now refreshes at each loading screen instead of every few seconds,
  and nothing you can see on the Achievements page has changed.

### Typing to Family

- **`/family widetime` says what changed** for each character it lists as changed since it was
  last sent to a linked family: *Malachia (bags, zone)*, or *not known* where Family did not keep
  what it sent. Before, it gave only the name.
- **`/family scancost` says which part of reading your character costs what**, a part at a time.
  For when Family is slow, or stops with an error while you play.

### Currencies

- **Honor on Burning Crusade is recognised by the game's own number for it, not by its name.**
  A family whose characters are played on clients of different languages now sees one honor
  column that adds up, where before an English client and a French one made two columns that
  each held half the family. Characters read before this change, and not logged in since, are
  counted in the same honor column as everybody else. They used to get a second *Honor Points*
  column of their own.

## 4.3.0 — 2026-09-19

### Typing to Family

- **`/family help` lists the commands.** It used to answer that there was no such command and
  then list them anyway.

### Item cooldowns

- **An item's tooltip says when each owner's one can be used again.** Hover a Salt Shaker or a
  Chronoboon Displacer while playing another character, and the line with the owner's name now
  carries the wait beside where the item is. "Can make it" no longer calls a Chronoboon used an
  hour ago ready.

### Crafting cost

- **Each material in *Made with* is priced at the cheapest of buying it and making it
  yourself.** A Bolt of Runecloth is now costed from its own recipe when one of your characters
  can weave it and weaving comes to less than the auction house or a vendor asks. A material
  nobody in your family can make is priced only at what it sells for.
- **A cheaper way that takes time is shown, not counted.** Where making a material would save
  money but waits on a crafting cooldown such as a transmute or a Salt Shaker, or on farming,
  the total stays at what you can buy today and a second total under it says what the slower
  way would come to. Refined Deeprock Salt now counts as made by any of your characters with a
  Salt Shaker and the skill to use it.
- **Prices on item tooltips stay in one column at every tooltip width.** Gold, silver and copper
  coins used to drift a pixel or three between rows on some tooltips and not on others.

## 4.2.0 — 2026-09-18

### Worth

- **Characters on connected realms are priced from the auction house those realms share.** The
  realms of one connected group trade in one auction house, goblin houses included - read in the
  game on Classic Era, where most listings in Nethergarde Keep's house came from Pyrewood Village and
  Mirage Raceway, and on Mists, where an item posted on Garalon showed up from Mirage Raceway.
  Family priced each realm only from its own scans, so an alt on the second realm fell back to what
  a vendor pays. Now prices scanned on any realm of the group count for all of them, the most
  recent winning, and an item banned on one realm is banned for the whole group. Family learns the
  group from the game, so log in once on any realm of it.

### Professions

- **Hovering a material on a recipe row now describes that material.** The row shows what the
  recipe makes, and the pictures of what it takes sat inside it answering with the same tooltip —
  so the one thing you could not get was what a reagent is, and who already has some. Each picture
  answers for itself now, and clicking one still does what clicking the row does.

### Searching for an item

- **CTRL-ALT on a link in chat now searches for the item in your own language.** A link carries the
  words of whoever sent it, so an English player's link had a French client searching for a name
  nothing on it is called, and the page came back empty. Family asks the game what the item is
  called for you, and falls back on the link's own words only where your client has never loaded it.

### On the game's tooltips

- **What a lot is worth now says how many copies each kind of price covered, in words.** The two
  lines under Worth count items, and they were drawn in the column that carries money — so *at
  vendor prices 574* read as a price nobody had multiplied. The count moved into the sentence, on
  the item tooltip and on a summary row alike. No figure changed: the stack and the worth were
  right all along.

- **The shortcut to the whole family's copies is offered on every item somebody owns.** Holding
  CTRL and ALT and clicking an item opens Family on everyone who has one, and the tooltip used to
  mention it only where the list of owners was too long to draw — so a smaller family never met
  it. It is now said in grey under the owners on any item the family holds, and not on an action
  bar slot, where those keys belong to the bar.

## 4.1.0 — 2026-09-16

### On the game's tooltips

- **No CTRL hint where the key cannot work.** An action bar uses CTRL, shift and alt for a slot's
  other bindings, so pressing CTRL over a bar slot with the tooltip already up does nothing — and
  Family no longer offers it there. Hold CTRL before the pointer arrives and the answer appears as
  it does anywhere else.

### Long lists

- **Turning off *Fold long lists to fit the page* now turns it off on tooltips too.** An item's
  tooltip then names as many of your characters as the screen has room for, instead of stopping at
  ten. It still stops before the tooltip would run off the screen, and leaves room for whatever
  other addons add to it.

### Money that lines up

- **Bid value and Buyout are written in gold and silver**, like Worth beside them. With the coppers
  on them a four-figure bid did not fit its column and was cut off.

- **Gold under gold, silver under silver, copper under copper.** A money column used to put its
  coins wherever the digits ended, so a figure with a narrow `1` in it sat out of line with the rows
  around it. Every figure now has the same three places, whatever is in them, and the columns are no
  wider than they were.

- **The same on tooltips.** The broker tooltip's realms and members, and an item's prices, hold their
  silver and copper in the same places down the column.

## 4.0.0 — 2026-09-15

### Auction prices you can check

- **Extras has an Auction prices page** listing every price Family has collected, from every
  auction house, highest first. Narrow it to one market or search by item name.

- **Prices that look wrong are marked in red**, and a *Suspects only* box shows just those: ten
  times or more the price they replaced, or ten times what the same item costs on your other
  markets. Somebody listing an item at an absurd
  price could make a character look worth a million gold; now you can see which item did it.

- **Pick an auction house category and subcategory** to narrow the list, in the same order as the
  auction house shows them. The list comes from the game itself, so open an auction house once on
  each game version before it appears.

- **Delete a price, or ban an item on one market.** A deleted price is read again on your next
  visit. A ban takes the item's price on that market out of Worth and recipe costs straight away,
  so a total it inflated goes back to normal. Family keeps reading the item's price while it is
  banned: tick *Bans only* after your next scan, and lift the ban once the prices look right.

### Mail

- **A letter you send back to another of your characters now counts as In post for them** on the
  Summary, the way a letter you post to them already did.

### Possessions

- **Guild bank tabs are titled by their own names** on Possessions, instead of by number. A tab is
  named the next time you open the guild bank.

- **An option to draw all your bags as one block, and the bank as another.** Tick *Draw the
  carried bags as one block, and the bank as another* under Options: Possessions then shows one
  run of slots called Bags and one called Bank. The keyring, mail and guild bank tabs are unchanged.

### Long lists

- **An option to stop long lists folding.** Untick *Fold long lists to fit the page* under Options
  to see every name in every group, on Possessions search, reputations, quests and Crafting, and
  scroll instead.

### The broker bar

- **The bar starts on this character: its money, and its bags as free of total**, behind a bag icon.
  Shift-click goes on to the whole family and then to this realm and faction, as before, and those
  two show the number of characters behind a group icon instead. If you had already picked one, it
  stays picked.

### Wide Family

- **The Wide Family page says when a tick will not be sent.** With Wide Family switched off, a line
  above a family's grid says that what you tick is kept, and goes once you switch it on and press
  *Update now*.

### Money in coins

- **A Worth of a million gold or more is written in millions** on the Summary, like *1,23M* with the
  gold coin, so it fits its column. The tooltips still give the whole figure.

- **Money is written with the game's own gold, silver and copper coins**, the way the auction house
  writes it: white figures for one character or one item, gold figures for a total. Everywhere
  Family shows money - the Summary, item tooltips, the minimap button and the mailbox report.

- **The Family window is a little wider**, so that the Summary's money columns hold the coins: a
  purse of thousands of gold, a family total of tens of thousands, and on Mists of Pandaria a
  *Worth* running to seven figures, which was being cut off.

## 3.0.0 — 2026-09-13

**Pets, and a Wide Family that keeps up.** Hunters and warlocks get a Pets page listing every
stabled pet and summoned demon with what each one can do, down to what its abilities cost in
training points. Sharing with another family is faster, no longer freezes the game, and now
picks itself up where it left off.

### No more *script ran too long* on the first search of a session

- **Searching recipes or pointing at a recipe right after logging in no longer stops the game.**
  Family now keeps your characters' data ready to read instead of unpacking all of it the first
  time you ask about the whole family. The first login after updating converts what is saved, a
  little at a time, and nothing is sent again to families you share with.

- **The whole-family recipe search waits for you to stop typing**, and puts its results in order
  without looking every name up again - lighter on every key, most of all on Classic Era.

- **Pointing at a wand, rod or oil no longer looks up every recipe name in the family**, and
  opening one character's professions reads that character alone instead of everybody.

- **Recipe search and *who can make it* answer straight away**, from a list Family keeps ready
  after you log in instead of reading every character again each time.

### Fixed on Mists of Pandaria

- **What a character has up for sale was always empty.** Family was asking that version of the game
  a question it stopped answering, and getting silence back — which looks exactly like having no
  auctions. Your listings, and what they are worth, are read again.

### What it is all worth

- **A Worth column on the summary's Overview**, beside Money — what everything that character is
  holding comes to, in gold. The row's tooltip gives the exact figure and how much of it came from
  auction prices and how much from what a vendor pays.

- **It adds up per realm and per faction**, like the money beside it. A character nothing could be
  priced for is blank rather than nought: that is Family not knowing, not them owning nothing.

- **Clicking a character on the Bags set opens their possessions**, the way clicking a profession
  already opened that profession.

- **The Mount column moved to Miscellaneous** to make room, and **Class moved into the row's
  tooltip** to make room for it there. A character's class is still on every row, in the colour of
  their name. Race now leads the Miscellaneous columns, and on Bags each *seen* column sits beside
  the numbers it dates instead of both of them queueing at the end.

- **A character's Possessions page says what everything they hold comes to**, under the line about
  how recently each part of it was seen. Bags, bank, mail and auctions — not the guild bank, which
  is the guild's, and not the keyring.

- **Priced at the auction house where Family has seen one, and at what a vendor pays where it has
  not.** The game knows what a vendor pays for nearly everything, which is what makes the figure
  cover a whole bank alt rather than the few dozen things you happened to search for.

- **It never gives a total on its own** — how much came from auction prices, how much from vendor
  prices, and how many things it had no price for at all.

- **An item's tooltip says which of your *other* characters' copies are soulbound**, in the game's
  own word — something no other addon can tell you, because their copy is not on this machine. For
  the character you are playing the game already says it, and Family does not repeat it.

- **Your own gear and bags are described by the slot they are in**, so a shield you wore once
  reads *Soulbound* on Family's page exactly as it does in your bag, instead of *binds when
  equipped*.

- **Soulbound things are valued at what a vendor pays, never at the auction house.** What is on
  sale there is the unbound version of an item: a sword you have worn cannot be listed at any
  price. Two of the same sword on one character — one worn, one not — are now worth what they are
  really worth, which is not the same figure twice.

### Extras

- **"Can make" counts what the character has in their bags and bank**, as of the last time they
  logged in, instead of what their profession window said the last time it was opened.

- **Hover a letter under a character to read it in full**: the whole subject, who sent it, when it
  expires and the money in it.

- **Wands, rods and oils an enchanter makes are shown as the thing itself** on the Professions
  panel, with who holds one and what it takes to make - and with their own picture on the row
  rather than enchanting's.

- **An enchant's tooltip says what it is made of**, with how many of each and what that costs,
  under who in the family can do it.

- **What a thing is made of now appears on far more items on Burning Crusade and Mists** — every
  recipe a trainer teaches was missing it.

- **Prices on item tooltips are written in full**, gold, silver and copper, so a column of them
  lines up.

- **CTRL on a recipe now does what it does everywhere else**: it adds up what the family holds of
  what the recipe makes and what that is worth. It used to swap to the recipe, which the pictures
  of its materials on each row have made unnecessary.

- **Every recipe row says what it is made of.** The materials, with how many of each, on the right
  of the recipe's own line — for every character, not only the one whose profession window is
  open. On the whole-family search, where the row already carries a recipe and everybody who can
  make it, click the recipe and the materials appear on a line underneath.

- **Opening a recipe on the whole-family search lists several crafters to a line**, in the same
  column the folded row uses, instead of one name per line. A dozen people who can make something
  was a dozen rows, which scrolled the recipe's own name off the top. Each line now holds as many
  names as will actually fit, so a borrowed family's character carrying their family name with
  them no longer costs a whole row.

- **The money that came out of the mailbox, in chat.** A line for each sum as it arrives, and,
  as soon as there is nothing left to take - or when you close the mailbox, if that comes first -
  what the visit came to - a moment after the last letter, so it
  lands below the game's own line for what was in it. The game
  already tells you about items; it says nothing about the gold in a mailbox full of auction
  sales. Works with the game's own Open All and with mail addons. Off until you switch it on.

- **Reading prices and reading the whole house are two separate switches.** Using an auction house
  fills Family in, and so does the full scan of an addon like Auctionator — Family listens and
  takes the prices for nothing. Family's own page-by-page read is the second switch, and it is for
  people who have no such addon: the game only lets one search out at a time, so it takes minutes.

- **What a craftable thing is made with, on its tooltip.** Every material and how many of it,
  under who can make it and above what it sells for — for anything a profession makes, whether or
  not any of your characters can make one. Where Family has prices it totals them, cheapest source
  first: a material it has no price for makes the recipe say *some prices are missing* rather than
  quietly totalling without it, and one that no money can buy adds nothing, with the total saying
  so. Off until you switch it on.

- **A material that is itself made follows its own recipe.** A Lionheart Champion needs a Lionheart
  Blade, which nobody sells and every crafter makes — so its cost is what the Blade's own materials
  come to, plus the rest. It follows a chain as deep as the game has: a Runed Eternium Rod is eight
  rods, and all eight are counted. Where somebody is selling a part, what they are asking wins over
  what making one would cost.

- **A new Extras panel, above Options**, for the jobs Family will do for you that are not what
  Family is for. Each one is off or on by itself, and a new one always arrives off.

- **Reading prices at the auction house is now one of them**, and it is on, because Family has
  always done it. Switch it off and Family values what your characters hold at what a vendor pays
  — which the game states for nearly everything — reads nothing at an auction house, and puts no
  tab on that window. Prices already recorded are kept, so switching it back on finds them.

- **Prices on a tooltip line up in a column again.** The age of an auction reading now leads the
  line in brackets — *(1h ago) 3s 92c* — instead of trailing it, so the sell price, the auction
  price and what your family's lot is worth all end at the same edge.

### Wide Family

- **Logging in no longer sends your whole family to everybody you share with.** A character goes
  again when something about them changed, not because you logged in; how long ago they were seen
  still updates on the other side. The first exchange after updating sends everyone once more.

- **Exchanges only send the characters that changed.** They were meant to from the start and were
  sending everybody every time. On a link of thirty characters that is most of every exchange.

- **Update now sends what changed, not your whole family again.** It asks for theirs and sends what
  is new, even with automatic exchange off, and when nothing has changed it says *nothing to send*
  and how many are unchanged. Sending everybody again is still there, as **`/family wide resend
  <family>`**, which tells you first how much it will send and how long it will take - about six
  minutes for two hundred characters.

- **`/family decodecost`** says what every character's record weighs, how many are still saved the
  old way, and which recipe lists are in another language, naming each character's lists that are.
  A measurement; it changes nothing.

- **`/family status` says how long your saved Family data took to read when you logged in**, and
  how many characters are still saved the old way. A measurement; it changes nothing.

- **`/family paycost`** says how many times this session wrote a character's record and which
  parts, and what marking each part of the current character's record takes on your client. A
  measurement for a change still being designed; it changes nothing.

- **`/family widetime` says which characters are waiting to go, and why.** Changed since they were
  sent - which is what playing one does - is counted apart from never confirmed as sent, and
  each group is named.

- **A shared character shows when it was last seen**, not when it was last sent. Every one of them
  used to look freshly updated after each exchange, whatever its real age.

- **The line under a linked family no longer loses its last words.** *Sending to them, 4 pieces
  left* was being cut to *send...* on narrower panels. Where the line will not fit, the hint about
  clicking the name gives way and the facts stay.

- **A linked family on a realm you cannot whisper is no longer reported as offline.** Whispers only
  reach your own realm and the realms connected to it; Family now says that none of their characters
  is on a realm this character can reach.

- **The Wide Family page no longer makes the game stutter while a large family is being sent.**
  With two hundred characters going out and the page open, it redrew every character and tick box
  once a second to move one count; now it moves the count and leaves the rest alone.

- **Their Update now no longer slows down what you are already sending them.** Pressed while a
  transfer to them was under way, it queued the rest of that transfer a second time. The request
  is now answered once, as soon as what was in flight has gone.

- **Ticking Exchange automatically back on does something at once.** It used to wait for the next
  login on either side; now it tells your linked families you are there, as a login does.

### Stack prices wherever a pile is in front of you

- **Hold CTRL over an auction and Family says what that stack is worth**, the same line it has
  always drawn over a stack in your bags. It follows the row you are pointing at, scrolled or
  not.

- **The same at a vendor and over a loot window**, so what a purchase hands you and what is
  lying on the floor are priced the way what is in your bags already was.

### A Family tab on the auction house

- **The auction window has a Family tab**, with the *Read it all* button on it and a line saying
  how far along a read is — pages done, prices taken, and roughly how long is left. Reading the
  chat frame while an auction house scrolls past was never going to work.

- **It also says when somebody else's scan is filling your prices.** Family reads whatever the
  auction window is showing, so another addon's whole-house scan fills the same store — 28,758
  rows in one go on a Classic Era house — and the tab now says so while it happens.

- **Family's own read is slower than that, and it is the server's throttle rather than anything
  Family decides.** A whole Classic Era house is 584 pages in five minutes: one minute waiting for
  answers, three minutes with the game refusing to let the next question out, and 27 seconds of
  Family's own pacing.

- **A price read at a goblin auction house counts for both sides of that realm.** It is one market
  shared by everybody there, so a character of the opposite faction on the same realm is valued
  from it too — and one on a different realm is not. Your own side's house still wins wherever it
  has a price, because that is where you would actually buy.

### Of the Bear and of the Whale are two different swords

- **Random-enchantment items are counted and priced one suffix at a time.** A Superior Sword *of
  the Bear* and one *of the Whale* share an item number and nothing else — different stats,
  wildly different prices — and Family used to add them up as one thing and put the cheaper one's
  price on both. Hovering the Bear one now says how many of *those* the family has, and what a
  Bear one is going for.

- **It is not a rare case.** A whole Burning Crusade auction house read end to end held 4,607
  items and 10,494 things once the suffix told them apart. More than half of what is on sale was
  being priced off a sibling.

- **Who can make one is still asked about the item.** The suffix is rolled at the forge, so one
  blacksmith's plans make every version — the crafters block on a tooltip is unchanged.

- **Enchants and gems are not variants.** Two of the same sword with different enchants are still
  two of one thing to count, and each still shows its own enchant when you point at it.

- **A search for a green now lists each version on its own line**, named and drawn as itself,
  instead of one line reading *<Random enchantment>* for all of them.

- **Prices already saved are unaffected.** Anything without a suffix keeps the price Family had
  for it. A suffixed thing has no price until the next time you have the auction house open, which
  is honest where the shared one was wrong.

### A family bigger than a tooltip

- **The minimap and broker tooltip no longer runs off the screen when many characters have a
  crafting cooldown ready.** It named every one of them on one line - 44 in a family of two hundred
  - and now says how many; the Cooldowns page lists who.

- **An item nearly all your characters carry no longer fills the screen.** With two hundred
  characters holding a Runecloth Bag, its tooltip listed every one of them. It now names the ten
  holding the most and counts the rest, with how many they hold between them so the total at the
  top still adds up. Guild banks the same.

- **A character's tooltip no longer says *May ride: Riding*.** From Burning Crusade on there is
  one riding skill for everything, so naming it said nothing the speed above it had not already
  said. On Classic Era, where each animal has its own skill, it still lists them.

- **Nothing the game will not pay a copper for is announced as being worth something.** An item
  with no sell price used to offer the CTRL line and then answer *Worth 0c*.

- **The CTRL hint on a stack says both things it will show.** Hovering a stack, it offered *what
  the stack is worth* and then also drew what the family's whole lot comes to — so on anything you
  had two of, the second answer was never announced.

- **Hold CTRL and ALT and click an item** — in your bags, in chat, anywhere the game lets a
  modified click through — and Family opens on every character who has one. The tooltip says so
  when it has had to shorten the list.

### Shorter lists stay whole

- **A list of ten or fewer is no longer contracted.** The crafting, reputations and possessions
  blocks used to show three and then *and 1 more*, which hides a name to save a line it then
  spends saying so. Reported by a French player.

- **Searching recipes across the whole family, or hovering a recipe, could stop with *script ran
  too long*** at the first such question after logging in. Every character's record was unpacked
  at that moment - half a second for thirty characters. They are now unpacked a few at a time in the
  seconds after you log in. Looking up each item name also asked the game for its version again; it
  now asks once.

- **And a list is only contracted when the page cannot hold it.** Where every block on the page fits,
  nothing folds, however long a block is. Where they do not, every block folds by the same amount -
  as little as brings the page back to one screen, and never below three.

### What a character is wearing counts as theirs

- **Gear is part of possessions now.** Hover a sword one character keeps in the bank and another
  wears, and Family says you have two of them — one in the bank, one equipped. It was always
  recorded and never counted.

- **It is drawn on the Possessions page**, first, as its own block, and it counts towards what
  that character's things are worth.

- **That block wears the character's own face** — their race and gender, from the game's own
  artwork, on the clients that have it.

### Reading the auction house

- **On Mists of Pandaria the whole auction house is read in one go.** That version answers its
  entire list to a single request — tens of thousands of listings at once — so there is nothing to
  page through and nothing to wait for. The same button starts it.

- **`/family ah scan go` walks every page of what the auction house last searched for** and
  remembers what everything is going for. It is off unless you ask for it, it tells you how far it
  has got, and `/family ah scan stop` ends it. On a busy realm this is thousands of pages and takes a while —
  it goes exactly as fast as the server answers, and everything it has already read is kept if you
  stop it or walk away.

- **A button on the auction house window reads the whole house**, so you never have to type
  anything. It clears the search first — otherwise it would read only what you last searched for —
  then searches and walks every page there is. The same button stops it. It sits beside Reset on
  the Browse panel. On Mists of Pandaria there is no such window and no button —
  that version has no pages to walk.

- **It says how long it has been going and roughly how long is left**, worked out from the pages
  it has already read rather than from a guess, so you can decide whether to wait for it. When it
  finishes it says how much of that was waiting for the server.

- **If another addon loads the whole auction house, Family reads it too — for nothing.** Some
  auction addons fetch every listing in one request. Whatever that puts on screen, Family now goes
  through it a slice at a time and keeps the prices, without sending a single request of its own.
  On a house of 178,000 listings that is thousands of prices you did not wait for.

- **And it no longer makes that scan worse.** Family used to re-read the whole list every time the
  game said the list had changed, which on an ordinary search is fifty rows and during one of those
  scans is very much more. That is what the slices replace.

- **It works out for itself whether it read the house or a search**, from the search the auction
  house actually sent rather than from whether the Reset button would take a click. It used to say
  the form could not be emptied when the form was simply already empty.

- **It will not touch a query another auction addon just made.** Some of them ask the game for the
  entire auction house in a single request; Family never does that, and it now refuses to reuse
  such a request rather than repeating it thousands of times. Search the auction house yourself
  and start the read again.

- **A read that stops getting answers now ends itself** instead of sitting there looking busy.
  Whatever it has already taken is kept, and it says why it stopped and where the time went.

- **If it will not start, it now says which button to press.** Search the auction house once and
  turn one page, and the read has everything it needs: it replays the search you made rather than
  inventing one of its own.

### Vendor prices on item tooltips

- **What a vendor pays you**, on any item's tooltip, anywhere in the game. Off until you turn it
  on, in Options.

- **And what a vendor charges** — for the things Family has seen on a merchant's shelf. Open a
  vendor and Family reads what is on sale and remembers it, so the price is with you afterwards
  wherever you meet the item. An item you have never seen for sale gets no such line: Family would
  be guessing that anybody sells it.

- **Hold CTRL over a stack** in your bags and the tooltip says what the whole stack sells for.

- **Hold CTRL anywhere else** — at the auction house, at a vendor, over a link in chat — and the
  tooltip says what everything your characters are holding of that item is worth, with how much of
  it was reached at auction prices and how much at what a vendor pays. It is the question no other
  addon can answer, because no other addon knows what your alts have. Each character is valued at
  their own realm's market, and the guild bank stays out of it.
  The key can be pressed with the pointer already there. Only over a stack — a single item never
  offers the key.

- **What the auction house was last asking**, with how long ago beside it. Family reads it off
  the list while you search — it never asks the auction house for anything itself — and keeps it
  per realm and per side, because those are not the same market. The cheapest on show in one visit
  wins; your next visit replaces it, because a fortnight-old price is a photograph.

- **The higher price wins** when two of your characters see different ones, because a reputation
  discount only ever makes a vendor cheaper.

### Pets, for hunters and warlocks

- **A Pets page**, on Abilities & Talents: every pet in the stable and every demon you have
  summoned, with what that creature can do. The game only talks about a creature while it is
  out, so the page fills in one summon at a time and keeps what it has seen.

- **Training points, added up.** Each ability carries what it cost, and the creature says how
  much of what it has spent that accounts for — *273 of 273 Training Points accounted for*.

- **What a pet has left to spend**, in green on its row: the number you would go to a trainer
  about. A freshly tamed pet, which owes points until it is loyal, says so in red.

- **A Beast Training list you can read.** Every line says its rank, what it costs and what level
  the pet has to be, with the game's own tooltip on it — it used to be five rows all called
  *Arcane Resistance* with nothing to tell them apart. Open the window once on each hunter to
  fill it in.

- **The trainer's window is remembered between pets.** It only prices what the creature you have
  out can learn, so each visit now fills in what the last one could not see instead of wiping it.

### Sharing with another family

- **An interrupted share picks up where it stopped.** Logging out part way through — or closing
  the game, or the other person going offline — no longer leaves characters Family believes it
  has sent. Each side tells the other what it already holds.

- **The other side confirms what it received**, so *sent* becomes *confirmed* on the Wide Family
  panel. Anything never confirmed is simply sent again next time.

- **Starting a share no longer freezes the game.** A family of two hundred characters used to
  stop the client for several seconds while it packed, in the middle of play. It goes out a dozen
  characters at a time now.

- **Logging in with Wide Family on no longer pauses either of you** — a fifth of a second saved
  per exchange on fifteen shared characters, more than a second on the families that reported it.

- **A family who is offline costs almost nothing.** Family asks each of their characters with a
  single message instead of preparing a full update for somebody who is not there, and two
  characters of the same name no longer flood your chat while it works out which is which.

- **Answering their update is as light as asking for one**, and every message now carries as much
  as the game allows — about a seventh less waiting.

- **Update now says what is already on its way**, for that family, with a count that moves while
  you watch it, instead of quietly queueing a second copy behind the first.

### Fixed

- **Clicking a profession opens its window again.** The yellow note said it would and nothing
  happened: the button was built correctly and the game was simply not acting on it. Family now
  asks for the window itself as well.

- **Clicking a profession on the summary did nothing** until you had opened the Professions panel
  once in that session — after which it worked for the rest of it.

- **A low-level character's abilities page listed things they have not learned.** On Mists of
  Pandaria the spellbook draws every ability the class will ever get, greyed out, and Family was
  recording them all — so a level three hunter appeared to know Stampede and Trueshot Aura, with a
  nameless *Spell #9* among them — and the three specialisation tabs beside them, each listing
  that specialisation's whole repertoire, so one ability was drawn under several headings. Family
  now records what a character has, once. **Call Pet** and anything else the game hides behind one
  button is read out of it rather than left off. Each character corrects itself the next time you
  play them, and a linked family sees the correction after that.

- **A pet ability the trainer prices but Family would not.** Passive abilities are listed at a
  rank in the trainer's window and call themselves *passive* everywhere else, and Family threw
  the price away rather than match the two — which is why one Ravager's points came to 248 where
  the game said 273.

- **An ability that costs nothing now says so** instead of *no price known*, which is the other
  reason a pet's points did not add up.

- **A character played in two languages had two ability lists**, one in each. There is one now.

- **A stray colon in the middle of several sentences**, as *77 Training Points:*.

- **A key in your keyring now has a tooltip.** Hovering one on your own Possessions page showed
  nothing at all, while the same key on another character's page described itself normally.

### If you are reporting a problem

- **`/family ah`** says what your version of the game offers at the auction house and how many
  prices Family is holding for the realm and side you are on. **`/family spellbook`** walks the
  client's own spellbook and says, tab by tab, what Family reads
  from it and what it leaves alone — the answer to *why is this ability missing, or why is that one
  there*. **`/family pettp`** shows where a pet's training points went, and **`/family widetime`**
  says how many characters each link shares and how long an exchange spends on them. None of them
  scans anything, and none of them sends anything anywhere.

## 2.0.0 — 2026-09-06

**Your whole family on one screen.** Quests, reputations and profession cooldowns each get a
whole-family view, the summary sorts and filters on any column, and Family tells you at login
whose mail is about to expire. For Classic Era, Burning Crusade Classic and Mists of Pandaria
Classic.

### See every alt at once

- **Everybody's quests.** One line per quest with whoever has it underneath, furthest along
  first — so *who else is on this* is one look instead of forty logins.

- **Everybody's reputations.** Every character who has a standing with a faction is listed under
  it, furthest first, with their own standing and score. *Who can buy that pattern* is now a list
  of names rather than a single best score.

- **Profession cooldowns as a list, with no limit.** Each cooldown gets a line with everybody who
  has it underneath, readiest first, and how many can do it right now. The old grid could show
  four kinds of cooldown however many your family had and quietly dropped the rest.

- **The bag search reads like a list.** An item is written once with its holders under it, most
  first, and how many they have in front of where it is: **209 (62 bags, 147 bank)**. Sort by
  character instead and everything one alt is carrying is together.

### Find things faster

- **Sort the summary by any column** — money, rested experience, last seen, free bags, mail and
  when it expires, auctions, world buffs, currencies, who can craft something soonest, guild,
  hearthstone, race, class. Click again to turn it round, a third time for the panel's own order.
  Each set of columns remembers its own between sessions.

- **Filter by name, class and level range**, on their own row above the columns, on the summary
  and on the profession and bag searches. The panel says how many members a filter is hiding, so
  a short list is never mistaken for a lost one.

- **Narrow the summary to one profession or one cooldown.** *Which of my level 60s are
  blacksmiths* is one row of controls; *who is waiting on Mooncloth* is one choice.

- **A key binding for Family**, in the game's own Key Bindings window, with nothing bound to
  start with. TAB moves between filter boxes.

### Professions, weapon skills and riding

- **The Professions overview is drawn as pictures** — each trade's own icon and its rank — so a
  character's whole set of skills fits where two used to. Hover a row to read the names.

- **Specialisations are named at last.** Weaponsmith, Dragonscale Leatherworking, Goblin
  Engineer, Alchemy's masteries — listed under the profession they belong to, and a specialised
  character shows their branch's own picture instead of everybody's anvil.

- **Weapon skills have a page.** Switch the professions panel to Weapon Skills and the filter
  offers weapons — pick Swords and see who has them and who is furthest behind.

- **Riding counts as a skill**, and a rogue's lockpicking sits with cooking and first aid where
  the rest of what a character has already is.

- **CTRL swaps a recipe's tooltip on Classic Era too**, so you can see what a recipe costs to
  make rather than what it makes, on every profession.

### How fast each character gets about

- **A Mount column on the Overview**, worked out from the mount a character actually owns rather
  than from their riding skill — so class mounts and bought mounts both count.

- **It says whether they can fly**: *100%/60%* with a gryphon, *100%/-* without. Flying at 60%
  beats running at 100% often enough that one number was the wrong answer. A druid's flight form
  counts. Classic Era shows ground speed alone, because nothing flies there, and Mists reads
  speed off your riding rank the way that game gives it.

### Mail that is about to expire

- **Family says at login whose mail is running out** — one character to a line, most urgent
  first, with how long is left and whose character it is. The character you are playing is named
  too: the game puts an envelope on your minimap and never says when what is in it disappears.
  Three days' warning by default, anything from one to thirty, and switchable off.

### Sharing with a friend or a guild

- **Three more things can be shared:** time played, rested experience, guild and hearthstone;
  currencies; and Chronoboons with what is banked in them. Each is its own tick, so you can share
  where your alts are bound without saying how long you have played. Nothing you already share
  widens on its own.

- **Crafting cooldowns travel with professions**, because a recipe list that cannot say *not for
  three days* answers half the question it was shared to answer.

- **Give a linked family a name of your own** instead of *Smith-PyrewoodVillage*. It stays on
  your screens and is never sent to them.

- **Only what has changed is sent.** An exchange used to carry every shared character's whole
  record every time either of you logged in. *Update now* still sends everything, because that is
  the button you press when something looks wrong.

- **A linked family's characters turn up where they were missing** — in *Can make it* on a
  recipe tooltip, in the profession search, in the bag search with the family they belong to
  beside them, and in the summary's crafting and currency columns.

### Reads in your language

- **Quest names, quest headings and zones read in your own words**, whoever recorded them and
  whatever language they play in — including on records written before this update.

- **Where a character logged out** now says the zone and subzone in your language, on
  Miscellaneous and shared with a linked family.

- **The filter buttons say *all* in your language**, which they did not on any non-English
  client.

### Faster

- **Logging in is quick again however many characters you have.** Two or three hundred characters
  used to cost several minutes at every login; Family now recognises a record that has not
  changed and moves straight past it.

- **Item and recipe names are remembered between sessions**, in each language separately, instead
  of being learnt from scratch every time you log in. A new game build throws the list away and
  learns it once more, so a name Blizzard changes is not remembered wrong.

- **Family says when it is still learning what your recipes are called**, on the first login
  after installing or after a patch, instead of leaving you with an hourglass and no explanation.

### Fixed

- **Two characters of the same name on different realms are two characters again.** Both can be
  logged in at once from two accounts, and an update no longer reports a whole family offline
  because of it.

- **Some of a letter's attachments were not recorded.** A letter with gaps in it had part of its
  contents silently left out; every slot is read now.

- **A shared character's mail expiry and auction age never arrived**, so a link that granted Mail
  sent the letters but never when they expire.

- **A quest's tooltip shows that character's progress**, with the objectives they have finished
  in green, rather than describing the quest as it stands for whoever you are playing.

- **The login notice about cooldowns puts one character on each line** and names what each is
  waiting on, instead of running every name together in a paragraph. It counts cooldowns rather
  than recipes — three transmutes are one timer — and it tells you about the character you are
  playing, which is the one you can do something about.

- **A cooldown is named after its profession**, so an alchemist's timer reads **Alchemy** rather
  than *Transmute: Fire to Earth*, which is one recipe on a timer that covers all of them.

- **A profession somebody unlearns is dropped**, and stops being an answer to *who can make
  this* for you, your guild and any linked family.

- **A linked family's quests, letters and crafters are readable** — three panels were answering
  *nothing recorded* however much had been shared.

- **Realm names, guild names and long zone names stop being cut off or running over** their
  columns, on the Wide Family panel and on Miscellaneous.

- **Typing in a filter box no longer keeps the keyboard**, so the arrow keys turn your character
  again after you click away.

- **A linked family being offline no longer fills your chat** with the game's *no player named X*
  lines.

- **Names are coloured by class** wherever the whole family is listed, and carry their realm when
  it is not the one you are standing on.

## 1.4.3 — 2026-09-03

**Two crafting cooldowns that were telling you the wrong thing.**

### Crafting cooldowns

- **A salt shaker that said it was ready in 49 days.** Its cooldown is three. Family no longer
  believes an answer that says a cooldown has longer left than it lasts, and the next scan
  records the real one.

- **A mining cooldown that does not exist.** A Gold Bar is smelted by a miner and transmuted by
  an alchemist, and only the alchemist waits — so any miner who could smelt gold grew a Mining
  column stuck on *ready* for ever. The wrong mark clears itself the next time that profession's
  window is opened.

## 1.4.2 — 2026-09-02

### Fixed

- **A linked family could only be reached on the characters it had already written from.**
  Anybody they created after linking showed up on the Wide Family panel and could be ticked
  and read, but an update would never whisper them — so with only that character online,
  Family said none of the family was, and sent nothing. Any of their characters now answers
  for all of them, which is what a link to a family was always meant to mean.

## 1.4.1 — 2026-09-01

### Fixed

- **Wide Family and Guild share could not send anything, on every version so far.** Both said
  *this client has no serialisation libraries* and stopped there. The two libraries they need
  were in the download all along, in a folder one level deeper than Family looks — so a
  CurseForge install had them on disk and never loaded them. Anybody who has been unable to
  link two families, or to share a profession with a guild, was hitting this and not doing
  anything wrong.

## 1.4.0 — 2026-08-31

### Fixed

- **An enchanter who already knew a formula was offered it as one to learn.** Family matched
  recipes by name, and the trade skill window abbreviates where the item does not — so nothing
  in enchanting ever matched. It now matches on the spell the formula teaches, which is a
  number and the same in every language.

- **And the same fault everywhere else it could bite.** Whether a pattern is one you already
  know is now settled by two numbers rather than by a word: the recipe it teaches, and the
  thing that recipe makes. Whichever of the two your client wrote down is the one Family asks
  by, so a recipe list read on one language's client is recognised on another's — on your own
  characters and on your guildmates' shared lists alike. Names are still read for the few
  recipes neither number is known for.

### Added

- **Crafting column headings are in your language.** A recipe recorded on a French client was
  headed with its French name on an English one, beside columns that were in English. They are
  now named from the ids Family stores, so a family played across clients reads as one.

- **Only real crafting cooldowns are on the Crafting panel.** Things that have a cooldown and
  make something — a Chronoboon Displacer, a Super Snapper FX, a SnowMaster 9000 — were being
  listed there. A cooldown belongs on that panel when a profession makes the item and another
  recipe uses what it produces, and the wait is at least six hours — which means the Salt
  Shaker on Classic Era and Burning Crusade, and nothing at all on Mists. It has a cooldown and
  makes something, but no profession makes it, so it has no business on that panel.

- **A transmute shows up before you have ever been caught doing one.** Family used to learn
  that a recipe had a cooldown only by watching one run, so an alchemist who had never
  transmuted while Family was watching was simply absent from the Crafting panel. It now knows
  from the game's own data which recipes have a cooldown, and how long, on the client you are
  playing.

- **Crafting only lists characters who actually have a cooldown.** It used to give every
  member a row, so a family of thirty with three alchemists was twenty-seven empty lines.

- **A character who can make something two ways was listed twice.** A Truesilver Bar is
  smelted by a miner and transmuted by an alchemist, so anyone with both trades appeared twice
  on the item's tooltip — which inflated the count and pushed somebody else off the end of the
  list. Gold and several Burning Crusade reagents are made two ways as well.

- **A character's salt shaker shows on Crafting without having been caught mid-cooldown.**
  Family used to need to have seen one counting down before it would mention it at all, so a
  character could be named on the item's own tooltip as able to make one while the panel said
  nothing about them.

- **The Crafting panel shows what is ready, not only what is waiting.** A salt shaker or
  anything else with a cooldown of its own vanished from the panel the moment it became
  usable, which is precisely when you want to see it. Family still says nothing about it at
  login, because an item can be used without Family ever seeing it happen.

- **Something you buy out at the auction house counts as being in the post.** It arrives by
  mail just as a parcel from an alt does, so it now shows the same way — the buyer's mail count
  goes up straight away, and the item is listed as on its way until they open their mailbox. If
  the buyout does not go through, nothing is recorded. Winning a bid at its natural end cannot
  be shown this way, because it happens hours later while you are logged out.

## 1.3.0 — 2026-08-31

### Added

- **The hover tooltip fits the screen, however many characters you have.** With a large family
  it used to run off the top and the bottom, taking the totals and the warnings with it. The
  realm totals, the grand total and the warnings are now always shown; the character list takes
  whatever room is left on your screen, richest first, and says how many it left out. A family
  that already fitted looks exactly as it did.

- **Family knows about profession specialisations.** An armoursmith cannot make a sword and a
  goblin engineer cannot make a gnomish one, and Family used to tell you they could. Recipes
  that need a branch now say which branch, and characters on a different one are no longer
  offered as able to learn them. Blacksmithing, Leatherworking and Engineering on Classic Era,
  those plus Tailoring on Burning Crusade, and Engineering on Mists. A character you have not
  played since this version says it does not know rather than guessing.

### Fixed

- **The hover tooltip's grand total disagreed with the realms above it.** If you had changed
  what the money counts, the tooltip still listed every character on every realm but totalled
  only what the bar was counting. The total is now the sum of what it just listed; the line
  near the bottom still says what the bar itself is counting.

- **Things made by using an item now say who can make them.** Refined Deeprock Salt comes out
  of a Salt Shaker rather than off a recipe list, so its tooltip used to say who already had
  some and nothing about who could make more. It now names whoever owns the shaker *and* has
  the profession to use it, and says whether theirs is ready or when it comes back.

- **The transmute column on Crafting was headed `?`.** Any column standing for more than one
  recipe on a shared timer had no heading at all — it now carries the profession's name, in
  your language.

- **Family said your characters could learn recipes they already knew.** It matched a recipe to
  the thing it makes by name, and a recipe book does not capitalise that name the way the item
  itself does — so a Potion de Purification you learnt years ago was offered as one to learn.
  This was worst in Spanish and Russian, where it affected very nearly every recipe in the
  game, and rare in English and absent in German, which is why it lasted so long.

## 1.2.0 — 2026-08-31

### Added

- **The Guild column tells "no guild" apart from "not known".** A character who is in no guild
  now has that column left blank, and the dash is kept for characters nobody has logged into
  since Family started recording. Both looked the same before. Each character's fills in the
  next time you play them.

- **The Chrono column now says how many world buffs are trapped, and opens.** Click the figure
  and a line unfolds under the character showing which ones their Chronoboon is holding — each
  as its own icon, with the time left written on it, and the game's own description when you
  hover. Click again to close it. It used to count the boons themselves, which was always one.

- **Shift-click the minimap button or the broker bar to change what the money counts.** It
  cycles between your whole family, everyone on this side of this realm, and the character you
  are playing. The member count beside it narrows too, and hovering says which you are looking
  at. A middle click does the same. Warnings about mail expiring still cover everybody,
  wherever they are.
- **Charges are read in the guild bank too**, for the tabs you have actually opened.
- **Summary / Miscellaneous says who has a world buff banked.** A Chronoboon Displacer holding
  buffs is a different item from an empty one, so Family can tell — the column shows how many
  each character has waiting, and says it does not know for anyone whose bags it has never
  read.
- **Family shows how many charges are left on an oil.** Wizard Oil, Mana Oil, a Bag of Marbles
  — anything used a fixed number of times now carries its remaining count from your bags and
  your bank, and Possessions draws it in the corner of the icon where the game itself puts it.
  The guild bank is not read yet.
- **Characters on a connected realm are shared with your guild.** If your guild spans connected
  realms — most do — Family only ever offered the characters on the realm you were standing on.
  The rest were in the guild, listed by the game, and invisible in Family. What you had already
  ticked for them is kept and takes effect now.
- **`/family guild test` says when your announcements are not leaving.** A character on a realm
  other than the guild's own can hear the guild and cannot speak to it — the game's doing, not
  Family's. It used to look like a broken channel. It now says so, and says that what you share
  still reaches anybody who says hello first.
- **Guild records from somebody nobody has heard from in two weeks are dropped.** If a
  guildmate turns a profession off and then stops playing, the message that says so has nobody
  to reach — so what they last shared would otherwise stay answerable on your client for ever.
  It now expires, and rebuilds itself the moment they come back. Your own sharing grid is
  untouched.
- **`/family guild` says whether anything is reaching your client at all.** When two people in
  a guild cannot see each other, the report used to end the same way whether the messages were
  never arriving or were arriving and being dropped — and those need looking at in opposite
  places. It now counts the addon messages your client hands over, every addon's and Family's
  own, and says which of the two is happening.
- **`/family guild` also says what your client did with what Family sent it.** The count of
  messages sent was a count of messages Family had *written*, which is not the same as messages
  that went: one your client refused, and one still waiting in the queue, both looked exactly
  like one that had gone.
- **Joining a guild tells the guild you are there.** The announcement was made five seconds
  after you joined and abandoned if your client had not yet named the guild — which just after
  joining is most of the time. So a character who had joined, and was standing in the guild,
  stayed unknown to everybody in it until their next login. It now waits until the client can
  answer.
- **A character in a brand-new guild is recorded as being in it.** If your client was slow to
  name the guild — which it often is just after one is created — Family gave up asking and did
  not try again until your next login. The character stayed recorded as being in no guild, so it
  was missing from everything guild share does while the panel beside it listed you from the
  game's own roster.
- **Switching guild share on now tells your guild you are there.** It used to write the setting
  and say nothing, so you stayed listed as *not running Family* on everybody's Guild panel until
  your next login — even with both of you switched on and both online. Switching it off still
  says nothing, which is the point of switching it off.
- **The guild grid only offers professions that make something.** Fishing, Herbalism, Skinning,
  First Aid and Archaeology no longer get a tick box: guild crafters answers *who can make
  this*, and a profession that makes nothing has no answer to give. Mining keeps its box, for
  the smelting.
- **The Options panel scrolls.** It had grown past the bottom of the window: the last caption
  was drawn over the version line and anything below that was not on the screen at all. The
  switches now scroll — with the mouse wheel, not only the bar — and the version line stays
  pinned where it was.
- **Spanish and Russian now call things what the game calls them.** Family's own text names a
  few things from the game — mooncloth, salt shakers, mageweave — and those names had been
  translated by hand rather than taken from the game. Spanish called mooncloth *paño lunar* and
  mageweave *tela mágica*; Russian called mooncloth *лунная ткань*. None of those is what you
  see on your own screen. They are now read from the client's own tables, in every language.
- **A switch for Wide Family's chat reports.** Options, under the Wide Family switch. A link
  to a family whose one character is rarely online says *nobody was there, nothing was sent*
  every time it tries, which is the answer the first time and noise by the tenth. Turn it off
  and the line stops; turn on *Narrate what the scanners are doing* and it is still there if
  you want it.

  It governs that report and nothing else. Somebody asking to link, a link made or ended, and
  anything that has gone wrong are always said.
- **Guild crafters now say whose cooldown is up.** Hover a transmute, a bolt of mooncloth or
  anything else on a daily timer and the people who can make it are listed with the state of
  their timer beside them — *ready now*, or *ready in 4h* — and whoever can do it now is
  listed first. Your own characters and your guildmates alike, on the item's tooltip and in
  the whole-family recipe search.

  A guildmate's line still says how long ago you heard from them, because that is how old the
  answer is.

  Two things Family will not claim. It says nothing about a cooldown it has never watched
  running, because until then there is no way to tell a transmute from a bandage. And where a
  cooldown lives on an item in somebody's bags rather than on a recipe, it is shown only while
  it is still counting down — once it comes back Family has no way of knowing whether it has
  been used again, so it stops saying anything.
- **Click the mail figure on Activity to see what is waiting.** The number said how much and
  never what. It now unfolds under that character, a line per letter: who it is from and what
  it is called on the left, **what is attached to it as icons on the right** — hover one to
  see what it is — with the gold beside them, cash on delivery in red, and how long that
  letter has left. Click it again to fold it away.
- **Family can be locked to one panel.** A new switch in Options puts a star beside every
  panel in the strip. Click one and Family opens there every time, now and after you log out.
  The star is solid on the panel it is locked to and faint everywhere else, and clicking the
  solid one unlocks it again.

  On the summary the lock takes the set of columns you are looking at with it, so it can mean
  *Activity* rather than the whole panel. To move it, go to another set and click the star
  again — it goes faint the moment the columns change, which is what says it can be moved.

  Off unless you ask for it, and walking to another panel never moves the lock: only clicking
  a star does.


- **You can now show your guild what your characters can craft, one profession at a time.**
  The Guild tab has a grid of your characters who are in the guild and the professions each of
  them has, and nothing is shared until you tick a box. A guildmate running Family then sees
  that profession and its skill level beside that character of yours. Untick a box and it
  stops being sent; what they already hold is replaced the next time they hear from you,
  without either of you pressing anything.

  This is the first part of it, and it carries skill levels rather than recipe lists. A skill
  level says somebody might know a pattern. It never says they do.

  Guild share itself is still off until you switch it on in Options, and the grid is greyed
  and says so until you do.

  The grid starts **folded**, because the Guild tab is about the guild's people and a player
  with eight characters in it has thirty rows of grid above the roster. Its heading says how
  much you are offering while it is folded, and one click opens it.

- **The panel counts people rather than characters.** "9 running Family" in a guild where
  eight of those nine were your own alts is not an answer to the question that number is
  there to ask. Your characters count as one — you.

### Fixed

- **Opened mail no longer follows you to another panel.** Clicking the mail count on Activity
  unfolded the letters, and they stayed on screen after switching to Currencies or any other
  panel, under members that had nothing to do with them.
- **And the game itself says it far less.** Reaching somebody who is not there produced one
  red *"No player named …"* from the game for every message that had already been sent — four
  per character, twenty for a family of five, and none of them Family's to take back. Family
  now sends one message to somebody it has not just heard from and waits a moment before
  sending anything else, so a character who is not there costs one line instead of four.
- **Trying to reach a linked family who is offline is quiet now.** It used to walk that
  family's characters four times over — twenty attempts for a family of five, four copies of
  every line Family printed, and twenty refusals from the game. It answers the first refusal
  and ignores the rest, which is the same news arriving again; and the lines naming each
  character as it tries them have gone from the chat frame, because the working is not the
  answer. What is left is the one sentence saying nobody was there. Switch on *Narrate what
  the scanners are doing* in Options to see the working.


- **"Which guildie can craft this?" now has an answer.** A profession you share with the guild
  carries what it can make, and a guildmate running Family sees it in two places: on the
  item's own tooltip, under the crafters from your own family, and in the recipe search on the
  Professions panel, as a second group beside your own. One box, one question, two sources.

  The answer names the **character** that can make it. Everything shared this way is a
  character in your guild, so it is on the roster you already have: whisper it if it is
  online, and see that it is not if it is not.

  Nothing but identifiers crosses, so a recipe list read on a French client is found by
  somebody typing German, and neither of you has ever held a word the other could read. A
  recipe your client gives no identifier for is not shared, and the panel says how many were
  left out rather than implying the list is complete.

  It is carried once. Each shared profession sends how many recipes it has and a fingerprint
  of them, and the list itself is asked for only when that differs from what the other end
  already holds — so a settled guild costs nothing after the day everybody met. Untick a
  profession and the list goes with it, on their side as well as yours, without either of you
  pressing anything.

- **A pattern now says which of your guildmates already knows it.** A guildmate's shared list
  *is* the list of recipes they know, so a formula one of them is holding is one you may not
  need to buy — you can ask instead. It sits on the same block that says which of your own
  characters know it or could learn it.
- **Hovering something craftable now says who can make another one — yours as well as your
  guild's, in one block.** A pattern still gets the other answer instead: who knows that
  recipe and who could learn it. They are two questions about two different items — the plans,
  and the thing the plans make — and neither is now answered on the other's tooltip. It only ever said who *owned* one. The block that names crafters
  answers about a *pattern* — who knows it, who could learn it — and finds people by the
  subtype and skill written on a pattern's tooltip, which the thing it makes does not carry.
  So the robe told you who had one and nothing about who could make another; and once guild
  crafters arrived it named a guildmate who could while staying silent about the character in
  your own list.
- **Enchanting answers on tooltips too.** An enchanting recipe carries the spell it is and,
  on Classic Era, nothing else — the game gives no id for the thing it makes, even for the
  ones that make something. So no id on the oil under your cursor, or on the formula that
  teaches it, could ever match, and enchanting was the one profession that answered nothing.
  Family now also recognises them by what **your own** client calls them, which is how the
  crafters from your own family have always been found.
- **A recipe only somebody in the guild knows now has its picture**, instead of a question
  mark. A picture is not an identifier and does not cross, so there was nothing to draw until
  Family started asking its own client for one.
- **The list of who can make a recipe no longer runs off the right of the panel, and nobody is
  hidden by it.** It shows the four highest-skilled and counts the rest, and **clicking the row
  unfolds every one of them** — your characters with their skill, and your guildmates with how
  old the record is. Clicking again folds it away.

  The four it shows are the four you would actually ask: sorted by skill rather than by name,
  so what the count hides is the people you would ask last.
- **Shared recipes now work on Classic Era.** A recipe was carried as the spell it is, and on
  Era the game does not give a spell for trade skill recipes at all — it gives the item each
  one makes. So a guild on Era shared nothing but enchanting, which is the one thing there
  with a spell and no item. A recipe now travels with whichever identifier your client gives
  it, and with both where it gives both.
- **A profession with nothing to share no longer advertises an empty list.** One whose window
  came back with no recipes still announced a count and a fingerprint of nothing, which the
  other end asked about and received nothing for — showing up as *4 lists, 0 recipes in all*.
- **`/family guild test` says how many of the recipes you hold carry the id of what they make.**
  A recipe with only its spell can answer on the pattern and never on the food, so a guild
  whose lists are all spell and no item looks exactly like a guild whose lists never arrived.
- **A guildmate who was offline when you shared something now gets it as soon as they log in.**
  Two clients that had spoken to each other in the last six hours exchanged nothing further,
  which is what keeps a settled guild quiet — but it also meant that anything you shared while
  somebody was logged off waited out those six hours. Each announcement now carries a single
  number saying what you are offering, so a client that has less than that asks for it at once
  and one that already has it stays quiet.
- **The recipe search says whether it looked at your guild**, and says that it could when guild
  share is off. It is labelled *whole family*, and nothing about it revealed that it had grown.
- **The guild list's right-hand column no longer cuts off how old a record is** — `8 characters
  || 1h...` was losing the one thing that says how much to trust the other two.
- **Opening a shared profession's window now tells the guild there is something new to send.**
  Ticking a profession you had never opened shared a skill level and nothing else, and opening
  it afterwards changed nothing anybody could see: no box had moved, so nothing was announced,
  and both ends went on holding recent gear and talents in silence. The recipe list never
  crossed.
- **Update now means it.** It used to send an ordinary announcement, which the other end is
  entitled to answer with "nothing has changed" — so the one button you press because you
  think what you are looking at is stale could do nothing at all, and look no different from
  one that is broken.
- **Professions recorded before Family kept track of them by identity can now be shared.**
  A character last played a while ago had its professions filed under their names, and the grid
  would not offer any of them — it said the character had no professions at all, while the line
  beneath it listed them by name. They are offered now, and that line is left only for the ones
  the client really gave no identifier for.
- **A character could end up with no guild recorded at all**, and then behave as though they
  had never been in one: missing from the grid of what you share, and shown as *not running
  Family* on your own guild roster, while looking perfectly ordinary everywhere else in
  Family. The game does not answer which guild you are in for the first few seconds of a
  session, and Family took no answer for an answer. It now waits for the client and asks
  again. **Log in once on any character this happened to and it fills itself in.**
- **A character who leaves a guild is no longer recorded as still being in it.**
- **`/family guild test` now lists any of your characters with no guild recorded**, so the
  cause is something you can read rather than something you have to guess at.
- **A profession whose window opened and showed nothing no longer reads as never opened.**
  Those are two different things and the panel now says which it saw — and, when a profession
  that makes things lists nothing, names the likeliest reason: another addon filtering or
  replacing that window. That distinction is the difference between a diagnosis and an
  evening.
- **A profession window with its categories folded up is now read in full.** The window lists
  only the rows it is showing, so a collapsed heading hid every recipe under it and the scan
  came away with nothing — the same trap Family has avoided in the skill list since it was
  written, in the one window the recipes are actually in. It is unfolded, read, and folded
  back exactly as it was found.
- **A link request to a second character of a family you are already linked with no longer
  waits for ever.** Ask two characters of the same family, link through the first, and the
  request to the second used to sit on the Wide Family panel saying *waiting for them to
  answer* — about a link you already had. Their copy of Family recognised the situation and
  said nothing back; it now answers, and the request clears itself. Hearing from that family
  at all clears it too, so an older copy on the other end costs you nothing.
- **Leaving a guild now clears what that guild had shared with you**, and what you had offered
  it. It used to stay out of sight on disk and come back out of date if you ever rejoined.

## 1.1.0 — 2026-08-29

### Fixed

- **Where a hearthstone is bound now reads in your own words.** A character last played on a
  Classic Era client showed "Ironforge" to a French player whose own client calls it
  "Forgefer" — the two expansions disagree even in the same language. Family now records which
  place it is rather than what that client called it, and each member is named by the client
  you are reading on. A member keeps its old spelling until you next log into them.

- **The lists you pick from are no longer see-through.** The panel underneath showed through
  them, so a character's name and a recipe's name were drawn on top of each other and neither
  could be read. This was the member list, and the realm and class lists on the character
  panel.
- **Members shared by a linked family are now listed under the realm they are on**, not in one
  undivided run of names. A family with thirty characters across three realms was impossible to
  read, and two characters with the same name on different realms could not be told apart.
- **Each heading in that list has room above it**, so a section begins instead of continuing.
- **The Wide Family panel lists members under their realm and faction**, on both sides — the
  characters you are sharing and the ones a linked family shares with you. A family of thirty
  arrived as one undivided column of names with nothing saying which realm a row was on, and
  two characters with the same name could not be told apart at all.
- **The list of what a linked family shares with you is now in a stable order.** It had none,
  so it could rearrange itself between refreshes.
- **Panels no longer draw themselves squashed the first time they are opened.** On the Guild
  panel a guildmate's name, rank and item level were written over one another in the same
  place, and closing the window and opening it again appeared to fix it. The same fault was
  waiting on every other panel that draws a list. All of them are drawn at their proper width
  the first time now.
- **The summary no longer complains in the chat frame every time it is drawn.** Its row of
  column-set buttons was four pixels wider than the room it had, in English, and said so on
  every draw. The buttons now sit a pixel closer together.

## 1.0.0 — 2026-08-29

Family records what each of your characters owns and knows, and shows it to you while you are
logged in on a different one. It starts empty and fills as you play: a character appears the
first time you log in on them, and a family of ten takes ten logins to be complete.

Everything it holds, it holds because it watched it happen. There is no import from another
addon, nothing is fetched from a server, and every screen says how old what it is showing is —
because a number with no date on it is a guess wearing a fact's clothes.

### What it shows you

- **A summary of the whole family**, a row each, with the columns you choose: level and item
  level, money, rested experience, time played, bags and bank space, mail and what is about to
  expire, auctions and what is riding on them, professions and their ranks, currencies,
  crafting cooldowns, guild, hearthstone, race and class.
- **Possessions** — one character's bags, bank, mailbox, auctions and guild bank, drawn as the
  containers themselves rather than as a list, because where a thing sits is information.
- **Professions**, with every recipe each character knows, sorted by difficulty, by the item
  level of what it makes, or by the skill it needs. Search the whole family for a recipe and
  it tells you who can make it.
- **Abilities and talents** — both specialisations, drawn as the tree they actually are, with
  glyphs and the spellbook.
- **Character** — gear with item levels, reputations, played time, experience.
- **On every item tooltip in the game**: who in the family has one and where it is, and on a
  recipe, who can make it, who could learn it today, and who is not high enough yet.

### Sharing, if you want it

Both of these ship switched off, and both have a panel you can read before deciding.

- **Guild share** shows your guild the gear and talents of your characters in it, and shows
  you theirs. Nothing else — and nothing that Inspect does not already give away.
- **Wide Family** links two families that are not one account. Each of you says what the other
  may see, one character and one category at a time, on a grid that starts with nothing
  ticked. Nothing is exchanged until both of you agree, and either of you can end it.

### In your language

English, German, French, Spanish and Russian, following whatever your client is set to. Where
the game already has a word for something — a gear slot, a class, a profession, a race, a
talent — Family uses the game's own word, so it says what the rest of your interface says. A
character recorded on somebody else's client, in a language you do not read, still reads in
yours.

### Fixed since the last beta

- **The bank is drawn as a bank** on Possessions, rather than as another bag.

- **A bank record can no longer be replaced by an empty one.** Family could scan a bank that
  was not in front of it — the game answers about the bank whether or not you are standing at
  one — and the result was a tidy record of an empty bank written over a real one. If a
  character's bank has gone blank, open a bank on them once and it comes back; nothing was ever
  lost from the game itself.
- **The free space in a bank is counted rather than asked for.** The game reports four more
  free slots than a bank has, so a full bank could read *4 free* and an empty one could total
  more free slots than it has room for. Visit a bank once on each character and the figure
  corrects itself.

### Upgrading from a beta

Open each profession window once per character. Nothing else needs doing, and nothing is lost
if you do not.

## 1.0.0-beta.3 — 2026-08-28

### Added

- **Family speaks German, French, Spanish and Russian.** Every screen, every slash command,
  every message it prints, and the manual on the About tab. Where the game already has a word
  for something — a gear slot, a class, a reputation standing, a profession, a race — Family
  uses the game's own word, so it says what the rest of your interface says.
- **Mail on its way has a column of its own** in the Activity set, beside the mailbox count,
  and it no longer waits for a mailbox to have been looked at before it will tell you.
- **Nothing is cut off in a longer language.** Columns and buttons are measured against the
  words actually in them and widened where they need it.

### Fixed

- **Professions, races and recipes are shown in your language, whoever recorded them.** A
  character last played on a French client used to stay French on a Spanish one, and a member
  shared with you was named in whatever their owner was running. Races and recipes need
  nothing from you. **Professions want one rescan** — open each profession window once per
  character, which also puts their recipe lists right.
- **A recipe list no longer arrives half translated.** The rest of it fills in as your client
  loads the items, rather than staying in the language it was written down in.
- **The undead are undead.** Where Family had no word for a race it showed an internal one —
  *Scourge*, *NightElf* — that the game shows nobody.
- **A guildmate who is running Family is no longer listed as not running it.** Family knows
  somebody runs it by hearing from them, and a client that already had your characters used to
  answer your announcement with silence. It says hello back now. This showed up most for
  anyone who had cleared their saved data or reinstalled, whose guild then looked empty.
- **The professions panel names the profession above the recipe list**, rather than a number.
- **A recipe you click with no profession window open stays marked** until you open one, and
  the message names the button that opens it. It used to tell you which button to press and
  then lose the recipe you had picked.
- **A profession with no recipes is no longer reported as recorded in another language.**
  Fishing, herbalism, mining and skinning have no window to open.
- **The line saying which professions are missing from the list now wraps** instead of running
  off the right edge.
- **The minimap total agrees with the tooltip under it.** The figure on the bar was worked out
  once at login, so it drifted by however much you had spent since.
- **Dates take less room.** *19 days ago* is now *19d ago*, matching the *in 19d* the columns
  beside it already used.

### Changed

- **The minimap tooltip groups characters by realm and then by side.** An Alliance character
  and a Horde one on the same realm share no bank, no mailbox and no auction house, and a
  single list of them read as one pool of characters that could pass things between them. Each
  side now carries its own count and its own money, the way the summary has always shown it.
- **Anything Family counts is phrased for the language it is in**, rather than by adding an
  "s" to a word.
- **Wide Family is described as what it is: off by default.** It shipped with a warning that
  none of its checks had run against a real server; that pass has since run on all three
  clients. It is still off until you ask for it — sharing is the one thing a later version
  cannot take back — but that is a choice about consent now rather than a caveat about
  testing.

## 1.0.0-beta.2 — 2026-08-27

### Fixed

- **The Wide Family grid's column headings no longer overlap.** "Sibling  Member", above a
  linked family's shared characters, was drawn through the first category column beside it.
- **A sibling's *Last seen* says when they were last shared.** It was a dash: when somebody
  else's character last played is not something that crosses the wire, so the column had
  nothing of its own to say. It now answers the question it can — how old what you hold about
  them is — written as *shared 2 h ago*, so a date with no word beside it is still your own
  family's sighting and one that says *shared* came from theirs.

- **A realm with characters on both sides reads as two groups again.** The second side's
  heading sat one line under the first side's subtotal, and the realm's own total sat one
  line under the last side's — so a screen of numbers ran together with no telling which
  figures belonged to whom. Both now have a line's space above them, on every column set.
- **Possessions no longer looks broken when you switch to the whole family.** That mode has
  nothing to draw until you type something, but the caption over the box still read "dim
  everything but" — over a panel with nothing left on it to dim. It now says what the box is
  for, and the cursor goes into it. Professions says the same thing in the same way.
- **Everyone's gear is split by side, the way the summary is.** A row on that screen is a
  class picture and nineteen slots, and the only place it said which side its character was on
  was the tooltip of the picture — so a family with one Horde character in it looked like a
  family that had lost them. Alliance and Horde now get a heading each, with a count, whenever
  there are both to tell apart.

## 1.0.0-beta.1 — 2026-08-26

### Added

- **The whole family on one screen.** Every character you have played, grouped by realm and
  by side, with money, bags, professions, currencies and the rest — and totals per realm.
- **Possessions**, drawn as the bags themselves rather than as a list. Clicking an item opens
  the bag it is in, when it is the character you are playing.
- **Professions**, with three sort orders, and clicking a recipe finds it in the open window.
- **Abilities and talents**, both specialisations, glyphs and the spellbook.
- **Character**: equipped gear laid out as the character sheet lays it out, with the enchants
  and gems on it, plus currencies, reputations, the quest log and achievements.
- **Family on the game's own item tooltips**: who has one and where it is, and on a recipe,
  who can make it, who can learn it today and who is not high enough yet.
- **Everyone's gear on one screen.** Character, Equipped gear, *Whole family*: one row per
  member — their class, then every slot in the order the character sheet puts them, with the
  item level over each icon and the item's own tooltip on hover. Filters on realm and class,
  each a list of what your family actually has.
  A character sheet answers *what is this character wearing*; this answers *who is behind*.
- **Mail is written down as you post it.** Send anything to one of your own characters and it
  appears against *them* straight away — the money, the attachments and all — marked as being
  in the post until that character opens their own mailbox, at which point what is really
  there replaces it.
- **Guild share.** On, and one switch turns it off. Everyone in your guild running Family
  shows their characters' gear and talents to everyone else running it, and you see theirs —
  including the ones who are offline, once you have seen them once. Talents come across as the
  shape of the build — which trees, how many points in each — rather than talent by talent,
  because whole trees for everybody's alts would take a channel Family shares with every other
  addon in the guild. Nothing else is shared: bags, mail, money and the rest need a Wide
  Family link. It is on by default because all of
  it is what the game already shows anyone who inspects you; a consent dialogue in front of
  that would teach people to click through consent dialogues.
- **Pictures on the tabs**, on the Character panel's sections, and on the summary's two side
  filters — which were the letters "A" and "H", initials that mean nothing in four of the five
  languages Family supports. Every one of them was looked at on all three clients before it
  went in, because a texture path that does not exist draws nothing and says nothing. The
  window and the tab strip are a little wider than they were, so that no label and no panel
  lost any room to the pictures in front of them.
- **Every section of the Character panel carries a picture too**, and the summary's two side
  filters are the game's own faction banners.
- **Realms split by side, where there is a split to make.** A realm with characters on both
  gets a section and a subtotal for each, because two characters on opposite sides of one
  realm share nothing this table is about — different auction house, different mail,
  different everything. A realm with one side on it is left alone.
- **Professions carry their own picture** on the buttons at the top of the Professions panel,
  wherever the client hands one over with the rank. Where it does not — the older skill list
  has no equivalent — the button reads as it always did rather than showing an invented one.
- **Each filter box now has its caption in front of it** rather than after it, and on the
  whole-family gear grid it sits beside the two filters instead of underneath them.
- **The realm and class filters are lists**, not buttons that step through the values one
  click at a time. Stepping was tolerable at three realms and unusable at eleven classes, and
  a long realm name wrote itself straight through the side of the button it was on.
- **One control for looking at everybody**, everywhere it is offered. Possessions and
  Professions had a tick box and a caption for it and Character had a button; they all have
  the button now. Switching between two ways of looking is not a setting, and it should not
  be dressed as one on two panels and not on the third.
- **Search across the whole family**, on Possessions and on Professions, saying who has what.
- **Crafting and item cooldowns**, recorded as the moment they come ready, so they stay right
  however long the client has been shut, and announced when you log in.
- **A minimap button and a data broker feed**, with the family's money on it.
- **Wide Family**, *switched off in this version*: two players link their families and each
  says what the other may see, one member and one category at a time, on a grid that starts
  with nothing ticked. Nothing is exchanged before the other side accepts, unticking a box
  asks them to forget it at once, and borrowed members are kept apart from your own.
  Exchanges happen when a linked family comes online, when you change what is shared, and on
  demand. It is complete and its checks pass, but none of those checks has run against a real
  server, and sharing is the one thing a later version cannot undo — so it waits until it has
  been proven live. `/family wide on` to help test it.
- **Siblings**, part of Wide Family and switched off with it. Among the members a linked
  family has shared with you, tick the ones worth seeing every day: they then appear in your
  summary, under their own family's name, on the realm they are on. It sends nothing and asks
  nobody — they decided you may see them before the name could appear in the list.
- **Automatic exchange can be switched off**, on the Wide Family panel. Off means nothing
  happens without a person asking for it; *Update now* stays, and always will. Withdrawing
  what somebody may see is still sent at once, because that one is a promise rather than a
  convenience.

### Fixed

- **Family had never received a single addon message.** Not one, on any client, in either
  direction, for the whole of the project's life. The handler for the game's addon-message
  event took the event's first *value* where the game passes the event's *name*, so the test
  that checks the message is Family's compared `"CHAT_MSG_ADDON"` against `"Family"` and
  dropped everything on the first line. Wide Family link requests that were never answered
  and a guild panel reading "0 running Family" were both this, and neither was a fault in
  those features. Five hundred checks missed it because every one of them handed the message
  straight to the receiver, covering the transport in detail and the one line joining it to
  the game not at all.

- **A linked family is one entry.** Its line opens to show both halves in one place: what they
  may see of your characters, and what they share of theirs with a *Sibling* tick against each.
  The separate *Shared with you* list at the foot of the panel is gone — a link is one family,
  and drawing it as two things is what left both halves fighting for the width of a row.
- **The Wide Family panel says what "automatically" means.** Under the switch is a line saying
  that coming online is the only time an exchange happens by itself, that what you each see of
  the other is as it was at the last one, and that *Update now* on a family's line brings it up
  to date. Nothing about it changed — it was already a snapshot by design (§6) — but the panel
  was letting the word "automatically" promise a freshness it never has.

- **Update reaches a family through whichever of their characters is online.** It used to
  whisper the one you heard from last and give up on being told they were not there — which is
  usually the wrong one, since a person plays one character at a time and the link may have
  been made a week ago. Family now tries the next of theirs, and the next, and only says the
  family is offline once every one of them has been eliminated. Pressing Update again then
  sends nothing rather than starting over.

- **Pressing Update on somebody who is offline really no longer floods your chat.** The first
  attempt matched the name the client complained about against the name Family whispers, and
  those are not the same string — *Grella* against *Grella-Thunderstrike* — so it dropped
  nothing and the flood carried on unchanged.
- **Pressing Update on somebody who is offline no longer floods your chat.** An exchange is
  hundreds of whispers and the client answers every one of them with *No player named X is
  currently playing*. Family now notices the first one, drops everything else queued for them,
  and says so once. Pressing it again says they are offline instead of doing it all over.

- **The Wide Family panel says what they share with you.** *Shared with you* now carries the
  same nine columns as the consent grid, greyed — so both halves of a link can be read against
  each other. The marks are what the other side said it granted rather than what happened to
  arrive, because an empty mailbox and a mailbox nobody shared send the same nothing.
- **The panel says that a linked family's line opens its grid**, which nothing did — the line
  looks like a heading rather than a button.
- **Column headings no longer touch, and a family's name no longer runs under its own summary.**

- **A sibling's things show on item tooltips.** "Who has one of these" is the question a
  shared family is most often asked, and the answer left siblings out — the item index was
  built from your own members alone. Their line says whose character it is, because a count on
  a tooltip reads as *I can go and get that*, which is not true of somebody else's bank.

- **A linked family's characters are not drawn in with your own** on Character / Equipped gear
  / *Whole family*. They were, briefly, and with no heading over them — which on that screen is
  nineteen item pictures in a row with nothing else to say whose they are.

- **Lists close when you click away from them.** The member button's list, and the realm and
  class lists, could only be closed by choosing something from them — which turns a list you
  opened to look at into a question you have to answer. Clicking anywhere else puts them away
  now, and so does Escape.

- **You can look at what a family shares without adopting them.** Abilities & Talents,
  Possessions, Professions and Character now offer everyone a linked family shares with you,
  listed under that family's name rather than filed under a realm. Making somebody a *sibling*
  goes back to meaning the one thing it was meant to mean — who belongs in your summary,
  beside your own — instead of also being the only way to see any of their records at all.

- **Money can be shared.** It always could — the switch was drawn off the end of the consent
  grid, where nobody could reach it. The grid asked for 816 pixels of a row that is about 712,
  so its last column fell off the edge and the one before it was cut in half. It shares out
  the room it has now, and says so if it ever cannot.
- **A category nobody shared reads as unknown, not as nought.** A linked family's members were
  listed on the summary as having no money, never having played, and being at maximum level —
  three facts, none of them told to us, all of them deduced from an absence. Nothing shared is
  now drawn as nothing known (§2.2).
- **Tick a whole column at once.** Clicking a category's name in the consent grid grants it for
  every member, and clicking again clears it — one decision instead of one per member, and one
  message to the other family instead of one per member.
- **The summary lines its siblings up.** A linked family's name now sits under the realm's, and
  their members under yours, rather than each a step further right; and the block is held apart
  from your own members, and the grand totals from the last realm's, by a blank line.
- **The note about sharing sits with the sharing.** It was at the foot of the panel, below the
  list of what other families share with *you*, where it read as a note about that.

- **The Wide Family panel stops drawing over itself.** The consent grid's column headings
  stayed on screen after the grid was closed and lay across the sentence below it, a borrowed
  member was cut short to "Grella of Grella-Thunder..." because the row had last been used by
  the grid and kept its narrow name column, and each link's summary ran underneath its own
  Update now and Unlink buttons. Rows are reused as the list changes shape, and they now come
  back to the panel in the state they were built in rather than wearing whatever the last
  section left on them.

- **Accept, Decline, Ask again, Forget and Unlink can be clicked.** Every button on the Wide
  Family panel drew perfectly and did nothing. They sit on top of a row that spans the whole
  width of the list, and nothing said which of the two was in front — so the game broke the
  tie by which was built first, and the first time the panel needed a row it had not built
  before, that row went in front of the buttons and started taking their clicks. The buttons
  and tick boxes are now put in front outright, and rows with nothing to click no longer take
  the mouse at all, which also stops headings from lighting up under the cursor as though
  they led somewhere.

- **"Of the Eagle" items are described as they really are.** A random-enchantment item is one
  item id wearing one of dozens of suffixes, and the suffix is where its whole stat line
  lives — so bags, bank, guild bank and mail tooltips were showing the generic item and
  "<Random enchantment>" where the stats should be. Family now keeps the extra detail for the
  items that have any, and only for those: a bag of cloth costs exactly what it always did.
  Records already on disk pick it up the next time that bag or bank is seen.
- **Your own characters count as running Family** in the guild list. Your announcement comes
  back to you off the guild channel and is correctly ignored as an echo, which had the effect
  of your own row reading *not running Family* — on the one client in the guild you can be
  certain about.
- **Guild share works across connected realms.** Messages were matched on the guild's name
  *and the sender's realm*, and two people in one guild on connected realms do not agree about
  what realm they are on — so every message was dropped and the panel read "0 running Family"
  in a guild where several people had it. Matched on the guild's name now.
- **Family gets out of the way when it sends you somewhere.** Clicking a quest, or a worn item
  on your own paper doll, opens the game's own window — which drew *behind* Family and could
  not be brought in front of it by clicking, because a higher layer always wins. Family closes
  instead; `/family` brings it back on the tab you left it on. Clicking a recipe is not one of
  these: it selects the recipe in a profession window you already had open, so Family stays
  where it is and you can click the next one.
- **Summary / Crafting**: every crafting cooldown the family has, one column per kind, green
  when it is available and grey with the time when it is not. Thirty alchemy transmutes share
  one timer and appear as one column called *Alchemy* — Family works that out by watching them
  come back together rather than from a list somebody has to keep. A salt shaker is in there
  under leatherworking, because Family knows which recipe makes it. A column appears once
  Family has seen that cooldown running at least once: the client will not say a recipe *has*
  a cooldown while it is ready, so that has to be learned.
- **Your hearthstone is no longer announced as ready.** Two faults met in one message. The
  floor for "a cooldown worth knowing about" was one minute, which let in hearthstones,
  trinkets and mana stones — it is six hours now, comfortably below anything on a daily and
  comfortably above everything that is just a cooldown. And an item's cooldown was reported as
  ready for ever once its moment passed: using an item needs no window open, so Family sees
  nothing and cannot know it has not been used ten times since. Those are dropped when they
  elapse; while they are still counting down they are kept, because that much is known. A
  crafting cooldown is different and still counts — using one needs the profession window,
  which Family scans.
- **"Crafting ready" for a profession you gave up.** Family keeps the recipe list of a
  profession you drop, which is right — take it up again and nothing is lost. It was also
  keeping that profession's cooldowns, and those never expire on their own: the entry is only
  rewritten when that profession's window is opened, and it never will be again. Cooldowns now
  come only from professions the character still has.
- **`/family ready` names what is ready** instead of counting it. "3 ready" answers a question
  nobody asked; which three is how you find one that should not be in the list.
- **Sorting recipes by difficulty orders within each colour too.** A colour is a band of four
  and nine grey recipes are not equally trivial — ordered by name inside the band, Heavy Linen
  Bandage sat above Runecloth Bandage, which is alphabetical order wearing a difficulty label.
  Inside a band it now goes by the skill each one needed, then by the item level of what it
  makes, then by name.
- **Rows that do something light up on hover**, and rows that do not, do not. A quest
  belonging to a character you are not playing cannot be opened, so it no longer offers to.
- A list opened from inside the Family window is closed with it. Both the member picker and
  the new filter lists float above the game rather than inside the panel, so hiding the panel
  never took them with it.

### Notes

- Family starts empty and fills up as you play. It imports nothing from anywhere.
- Bank, mailbox and each profession window need opening once per character — the game only
  shows their contents while they are open.
- Nothing is ever reported as empty when it was simply never seen, and every screen says how
  old what it is showing is.
