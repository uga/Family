# Backlog

What has been asked for and not built. Reported by players, or by Alberto from play.

**This file is not a plan and not a promise.** It is a place for a request to wait without
being reconstructed later from a screenshot. A decision to build one of these is a row in
[`DECISIONS.md`](DECISIONS.md), taken in the turn it is taken; until then an entry here is
only a thing somebody asked for.

Each entry says what exists today, **measured rather than remembered** — because half of what
looks like a new feature turns out to be an existing one that reaches only one panel, and the
other half turns out to need a measurement before a line of code is worth writing.

Received 2026-09-04, from users.

## The order, as it stands 2026-09-06

**2.0.0 was cut on 2026-09-06 with 9, 10 and 5 deferred**, which is Alberto's decision and a
reversal of the paragraph this replaces. That one said *1.5.0 is cut when the rest of this list is
done and not before, however full `Unreleased` looks*. What changed is what went into the list
after it was written: two days of entries 14 to 38, most of them functions Family did not have,
several of them reported from play and fixed the same hour. Holding all of that behind hunter
pets, warlock demons and honor would be holding a release for the sake of a sentence.

So: **9** (hunter pets), **10** (warlock demons) and **5** (honor, still in a build of its own,
still the only entry needing research before a model before code) are the next batch, and they
are what 2.1.0 is for.

**The number is 2.0.0 and not 1.5.0**, by `RELEASING.md`'s own table: major goes up for *a revamp,
or a function Family did not have before*, and minor is for fixes. The Unreleased section this cut
is almost entirely the former.

*This heading is a pointer to the entries and never a second copy of their state.* The version
before it listed what was done and what was left, went stale the turn an entry was finished, and
cost a session's opening on entry 13 - which was already built. L-058. Read the headings below;
they carry their own DONE dates.

---

## 1. Wide Family: quest sharing, verified end to end — DONE 2026-09-05

**Asked:** check that quest sharing works across a Wide Family link.

**Today:** `quests` is a real category — `Family/Wide.lua` `CATEGORIES` carries the `quests`
payload and the `questCount` meta, so the data crosses. What is unverified is the other half:
whether a linked family's quests are *shown* anywhere, and whether a sibling's quest count
reaches the panels that display quests.

**Shape:** a check, not a feature. If the data crosses and nothing draws it, that is the gap.

**And that is exactly what it was.** The data crossed and nothing drew it: `UI:QuestLines` asked
`Family.Database:Payload`, which has never heard of a borrowed key, so a shared character's
Quests section said *Nothing recorded for this member* with the log in memory. Asking whether it
was a class found two more - the summary's letter unfold and the tooltip's maker block - and all
three failed into a sentence Family says on purpose, which is why none had been reported. L-052.

Two of the three are now drawn end to end in the harness. The third is below.

---

## 2. A recipe item's tooltip, both ways — DONE 2026-09-05

**Asked:** a profession item's tooltip shows the crafted item — except enchanting, which shows
the crafting spell. Both should be reachable: hovering gives the item, hovering with **CTRL**
held gives the recipe.

**Today:** the label comes from `Family.Names:Recipe`, which prefers the spell where a client
gave one and the product where it did not — which is why enchanting reads differently from
everything else. The two-lane matching added on 2026-08-31 means both identifiers are now
usually known for the same row, so the second reading is available rather than needing to be
found.

**Unknown:** whether the tooltip hook can redraw on a modifier press, or whether the player has
to move the mouse off and back. That decides whether this feels like a feature or a trick.

**Probed 2026-09-05, and it is a step rather than the answer.** Run with a tooltip up, on Era
and on TBC:

    /run print(GameTooltip:IsShown(), GameTooltip:GetOwner()
        and GameTooltip:GetOwner():GetName())

    true  BagnonContainerItem24

So while a tooltip is up the client will say **that it is up and what it is anchored to**, and
the owner is reachable and has a name - here another addon's bag button, which is worth
noticing on its own: whatever redraws this has to re-anchor to a frame Family did not create
and does not control.

**What is still unknown is the redraw.** Knowing the owner is what makes a redraw *possible*;
whether calling `SetOwner` and `SetHibItem` again while the mouse has not moved actually
repaints, rather than flickering or closing, is the thing that decides feature from trick. The
next probe is to do it and look:

    /run local o = GameTooltip:GetOwner() GameTooltip:SetOwner(o, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("|Hitem:2589|h") GameTooltip:Show()

With the mouse held still over a bag item. If the tooltip changes to Linen Cloth without the
pointer moving, the modifier can do the same thing.

**That probe was wrong and errored, 2026-09-05.** Two faults, both mine, and the second is the
interesting one.

`GetOwner()` came back nil - *Usage: GameTooltip:SetOwner(region)* - because typing `/run` puts
the cursor in the chat box and the mouse is no longer over anything, so there is no owner left
to re-use. And `|Hitem:2589|h` does not survive the chat box: the error's own `msg` shows the
bar doubled to `||`, because a typed pipe is escaped. `SetHyperlink("item:2589")` needs no bars
at all.

Underneath both: **this cannot be measured from a command line**, because the gesture being
measured is *hold the mouse still and press a key*, and reaching a command line means moving
it. So it has to be armed first and triggered after:

    /run local f=CreateFrame("Frame") f:RegisterEvent("MODIFIER_STATE_CHANGED")
        f:SetScript("OnEvent",function(_,_,k,d) local o=GameTooltip:GetOwner()
        if d==1 and o then GameTooltip:SetOwner(o,"ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:2589") GameTooltip:Show()
        print("redrawn onto",o:GetName()) end end)
        print("armed: hover an item, then press ctrl")

Then hover a bag item and press CTRL without moving.

**Answered 2026-09-05: it repaints, and then the owner paints over it.** Linen Cloth appeared
for a moment and the original came straight back. So the client is willing - a tooltip *can* be
redrawn with the pointer held still, which was the whole unknown - and what undoes it is the
frame that owns the tooltip setting it again on its own account.

Which settles the shape of the feature rather than blocking it: **Family must not set the
tooltip itself, it must make the owner set it** and let its existing `OnTooltipSetItem` hook add
the second reading during that repaint. Fighting the owner is a fight Family loses every time,
and on somebody else's bag addon it is not even Family's frame to fight over.

Next, and the last thing this entry needs before it can be built:

    /run local g,f=GameTooltip,CreateFrame("Frame")
        f:RegisterEvent("MODIFIER_STATE_CHANGED") f:SetScript("OnEvent",function()
        local o=g:GetOwner() local s=o and o:GetScript("OnEnter") if s then s(o) end end)

That one did nothing: this owner does not go through `OnEnter`.

**Answered 2026-09-05, and the entry is unblocked.** Three things were measured, in this order:

1. A forced `SetHyperlink` to a *different* item repaints with the pointer held still, and is
   then put back.
2. Hooking `OnTooltipSetItem` and holding still over **a bag item**, the hook fires over and
   over: that owner repaints on its own, every frame or close to it.

   The first reading of this said the opposite, and it was wrong because the pointer was not
   over a bag item at all. Corrected the same hour, and the correction changes the explanation
   rather than the answer: what put our forced change back was not the owner *reacting* to
   anything, it was simply its next repaint arriving. Which also means how often a tooltip
   repaints is a fact about whoever owns it, not about the client - so a design that leans on
   it would work over Bagnon's bags and not over a frame that paints once.
3. Re-setting **the same** item on `MODIFIER_STATE_CHANGED` repaints and *stays*:

        /run local g,f=GameTooltip,CreateFrame("Frame")
            f:RegisterEvent("MODIFIER_STATE_CHANGED") f:SetScript("OnEvent",function()
            local _,l=g:GetItem() if l then g:SetHyperlink(l) end end)

**So the shape is: never replace what the tooltip is showing - ask it to show the same thing
again, and let Family's existing `OnTooltipSetItem` hook decide which reading to add.** The
owner has nothing to correct because nothing it cares about changed, and Family does not have to
own a frame it did not create.

And it is the right shape whichever kind of owner is underneath. Where the owner repaints on its
own the hook would run anyway and the re-set merely coincides with one of its repaints; where it
paints once, the re-set is the only thing that makes the reading change at all. Leaning on the
owner's repainting would have worked on the bags it was measured over and nowhere else.

---

## 3. Filters and sorting on every panel that lists characters — DONE 2026-09-05

**Asked:** filter by level range, class and character name everywhere; and per panel —
overview by level, rested XP, money, last seen, free bags, free bank, bags/bank seen; activity
by mail, expiry, mail seen; professions filtered by profession and sorted by that profession's
skill; crafting by cooldown and profession; misc by guild and hearthstone.

**Today:** filters exist in exactly one place. `Family_UI/Character.lua` has a realm picker, a
class picker and a search box, built on `UI:CreateChoicePicker`. **The Summary panels have
none.** So this is extending a pattern that already works, not inventing one — and the widget
to extend is named above.

**Shape:** the largest entry here by far, and the one most worth slicing: one panel end to end
beats a filter bar that half-works on six.

**Slice one, done 2026-09-04:** the three filters that are asked for everywhere - name, class
and level range - on the Summary panel, composed with each column set's own narrowing, with a
count of what is being hidden. `docs/DECISIONS.md` carries why they are not remembered between
sessions and why an unrecorded level does not hide a member.

**Still open, and it is three more slices rather than one.** Measured 2026-09-05.

**Slice two — sorting the summary by any of its columns.** That is most of what the original
ask calls per-panel: rested XP, money, last seen, free bags, free bank, bags and bank seen,
mail, expiry, mail seen, guild, hearthstone. One mechanism covers every set because the sets
are data-driven. **Done 2026-09-05.**

**Slice three — the filter bar on the panels that already show the whole family. Done
2026-09-05**, on Professions and Possessions; the summary and the character panel keep their own
for now and moving them onto the widget is a refactor with its own run. Asked for 2026-09-05: Professions and Possessions each have a real *Whole family* switch and a search box
of their own, and neither has the realm, class or level filters. The Character panel has realm
and class in that mode and no level range.

**Done 2026-09-05.** The character panel asks the widget for its bar, and the widget grew an
optional `population` so it can offer the realms and classes of the siblings this panel draws
beside our own. Which leaves the summary as the last panel with a filter bar of its own.

**The Character panel's level range, asked for again from play 2026-09-05** with a screenshot of
*Equipped gear* across twenty members: it has *Realm* and *Class* and a filter box, and no level
boxes at all. It is the one panel that still builds its own bar instead of asking
`UI:CreateMemberFilters` for one, and the widget has had the two boxes since slice one - so this
is the migration above, not a fourth thing to build. Doing it any other way is the fifth copy
this section exists to avoid.

**And what a fifth copy would cost.** Two filter bars exist already - the summary's and the
character panel's - and they were written separately. Three more would be five ideas of what a
filter bar is. The shape this wants is the one `UI:CreateChoicePicker` already set: one widget,
built once, used by every panel that lists characters. That extraction is the work; the filters
themselves are a line each afterwards.

**Slice four — a whole-family mode for Quests. Done 2026-09-05.** A quest and the people on it,
three at a time, built the way the reputations view is. It had none today. The parallel is the
professions panel's family mode, which searches recipes across everybody: here it is *which
members have this quest*, and the filters follow from that.

**Abilities & Talents is out**, said 2026-09-05 when it had been in the same sentence the day
it was asked: it needs no whole-family reading and therefore no filters. Which is the right
answer - a talent tree is one character's arrangement of points and means nothing averaged over
forty, and the spellbook half is already reachable per member.

**Professions sorted by that profession's skill: done 2026-09-05**, and it needed nothing new -
only the two halves joined. `Summary.lua` had been carrying the reason it could not be built:
sorting a rank with no profession named would sort the rank of whichever came first
alphabetically, *which answers nobody*, and the control to name one with was slice three's. Slice
three brought the narrowing picker. So with a profession chosen the column orders by that
profession's rank and is **headed with its name**; with none chosen it is headed *Professions*
and orders by the word, which is the direction that stops the rule being written as *always sort
by rank*.

**The refactor is done, 2026-09-05, and entry 3 is closed with it.** The summary asks
`UI:CreateMemberFilters` for its class picker and level boxes; its search box stays its own,
which is the widget's own rule - every panel has one and no two of them search the same thing.

It needed one thing added to the widget, and that was measured rather than preferred: **a bar
without the realm picker.** The summary's row already carries a search box, the set's own
narrowing picker and the count of what is hidden, and a picker 130 wide takes it past the 740
the row has - the mutation that puts it back reports the row 36 pixels over. It costs the
summary nothing it had: rows there are grouped under realm headings, so which realm a member is
on is already on the screen.

The picker is **not created** rather than created and hidden. A hidden control still answers to
a click, and the harness proved it at once - a check that opens the character panel's realm list
by the words on it found the summary's invisible one first.

The level boxes keep the global names they had, pointed at the widget's own. That is what lets
every check written before this drive the new bar untouched, which is the best evidence a
refactor can produce.

**Crafting filtered by cooldown and profession: done 2026-09-05**, and the two turned out to be
one list rather than two controls. A timer several recipes share is headed by its profession -
alchemy's always is, the client putting every transmute on one - and a profession with exactly
one timed recipe is headed by the recipe, so *Alchemy* and *Mooncloth* are offered side by side
and each is the widest true thing about the timer under it. Which also settles the room: the
filter row holds one narrowing picker and there is no width for a second, measured rather than
guessed.

The choice cuts the **columns** as well as the rows, and that is the half worth having. This is
the only set that admits to hiding columns for want of room - the note under the table says how
many - so a filter that narrowed the members and left every heading up would have answered the
easy half of the question.

**Professions filtered by profession: done 2026-09-05**, asked again from play as *who are the
blacksmiths?* A set may now declare a `narrow` of its own - a caption, the choices the family
holds, and a predicate - and one shared picker takes on whatever the open set is asking. The
mechanism is there for the crafting pair above to use rather than to invent.

---

## 4. A minimap button other addons can collect — DONE 2026-09-04

**Asked:** use LibDBIcon or similar so the icon behaves inside the popup panels other addons
build out of minimap buttons.

**Was:** confirmed, with the complaint quoted at us. `Family_UI/Broker.lua` built
`CreateFrame("Button", "FamilyMinimapButton", Minimap)` by hand, and the screenshot showed
another addon naming `FamilyMinimapButton` and asking its author to use LibDBIcon instead.
Altoholic and GBankClassic were collected; Family was not.

**Built as: used, never shipped.** The reserved question was *adopt a library?*, and reading the
licences turned it into a different question. LibDBIcon's terms forbid redistributing a
stand-alone version without written permission from the Ace3 lead, and the LibDataBroker it
hard-requires states no licence in its source, its README or its project page, where the field
reads **All Rights Reserved**. Neither can travel inside a zip promising GPL-3.0-or-later to
whoever receives it, whatever the rest of the ecosystem does — so nothing was adopted. Family
registers with LibDBIcon where the player's game already has it, and keeps its own button
everywhere else.

**Two addons are involved and the entry should not blur them.** LibDBIcon is *embedded* by most
large addons for their own icon — DBM and WeakAuras both fetch it and LibDataBroker as externals,
measured 2026-09-04 from their `.pkgmeta` — which is why it is usually loaded in a game that
never asked for it. None of them collects anything. The collector is a third addon, the kind
that sweeps LibDBIcon buttons into one bag, and it is the one in the screenshot. The embedders
are why the library is *there*; the collector is who this is *for*.
`.pkgmeta` fetches nothing new, neither `.toc` loads anything new, and the harness checks both.

Two options were rejected rather than ruled out, and stay available if this is not enough:
shipping the libraries anyway, or asking their authors in writing.

Verified in play against two collectors on 2026-09-04: **HidingBar**, which is the one from the
report and which keeps a button once it has grabbed it, and **Leatrix Plus**, which does not.
Both collect Family now, and unticking the option removes it from either.

`docs/DECISIONS.md` 2026-09-04 carries the reasoning; `Family_UI/Broker.lua`
`GiveButtonToCollector`, `registerWithCollector` and `BuildMinimapButton` carry the code.

---

## 5. Honor: rank, this week's progress, and what is left of the cap — DEFERRED 2026-09-12

**Asked:** track honor, including ranks and weekly progress, and how much is missing for the
weekly cap.

**Deferred 2026-09-12**, with entry 70, on Alberto's own grouping: *e un progetto ampio, che viene
dopo (come anche honor/pvp)*. Not dropped and nothing about it has changed - it is a size, and it
queues behind the things that are not.

**Today:** nothing. Family records no honor at all.

**Measure first, and the rules are now written down.** See *Honor: what it is on each build* in
[`DATASOURCES.md`](DATASOURCES.md). The short of it: one word, three systems. Era has fourteen
ranks and a **500,000 honor weekly cap**, and the decay every guide describes was removed in
patch 1.14.4 — so the vanilla description is wrong for the client we ship against. Burning
Crusade has no ranks at all and its weekly thing is arena points from team rating, so *missing
for the weekly cap* has no meaning there as asked. Mists has two currencies and a conquest cap
that **differs per character**, which Family can only read, never compute.

What is still missing is every probe: which call answers what, on each build. That section
lists them, and none has been run.

**Asked again 2026-09-20, with a brief that disagrees with the section above.** It describes Era as
having moved to the later system - honor as a spendable currency, ranks gone - where the research
of 2026-09-04 reads patch 1.14.4 as keeping the fourteen ranks and removing only the ranking points
and the decay, with a weekly cap of 500,000. One of the two is wrong and neither is a measurement,
which is exactly what the probe list was written for. Alberto, on being shown the disagreement:
*le nuove probe ci diranno se avevamo ragione allora oppure oggi*.

The brief adds two things the section does not carry: `GetPersonalRatedInfo(bracket)` for arena and
rated battleground ratings on Mists, and the observation that a conquest cap there rises each week
as a catch-up. Both go in the probe list rather than into the table, for the reason the table gives.

**The probes now exist to be run.** `tools/FamilyProbe` gained a PvP set on 2026-09-20: ranks,
this week's and last week's figures, the honor and conquest currencies by id through whichever
currency call this client has, arena teams, and the rated brackets. Nothing is stored by Family
until they have been run on all three builds.

**Era answered the same day, and the 2026-09-04 research was right.** Ranks are there
(`UnitPVPRank` 8, named through `GetPVPRankInfo`), and the honor currency is not: both currency
ids answer nothing. So the disagreement above is settled for this build in favour of the table,
and the brief was describing another one. The readings, and the two traps in them - the rank
asked with is not the rank answered, and two rated-play calls are present on a build with no
rated play - are in `DATASOURCES.md` under *What Era answered*.

**Burning Crusade and Mists answered too**: ranks gone on both, as the table said. What is still
unknown is the one thing the request turns on - **which id honor is on those two builds**. The
probe asked 392 and 390, which are Cataclysm's, and Family has never read a currency by id at
all: its scanner walks the list the player sees. The probe now walks it the same way, and the
next run names the ids.

**A second brief the same day** adds the events a scanner would wake on, the Midnight ids to try
when there is a Midnight to try them on, and `GetArenaCurrency` as Burning Crusade's arena points
- which that client says it does not have. All three are in `DATASOURCES.md` under *What the
second brief adds*; the events are now probed, and the one contradiction is written down rather
than resolved by choosing a side.

---

## 6. A keybind that opens Family — DONE 2026-09-04

**Asked:** open the window from the keyboard.

**Today:** nothing. No `Bindings.xml`, no `BINDING_` globals anywhere in the addon.

**Shape:** small and self-contained — a bindings file and two localised strings. The only care
needed is that the binding name is a global the client localises, not a word we ship.

**Built 2026-09-04**, and that care was the whole of it. The words are `BINDING_HEADER_FAMILY`
and `BINDING_NAME_FAMILY_TOGGLE`, set in `Slash.lua` from the locale table. The harness reads
the XML, checks both names against those globals, and then **compiles and runs the binding's
body** - which nothing else in the addon would ever do, so a typo in it would have been a
syntax error a player met in the middle of a fight.

---

## 7. Lockpicking, for rogues — DONE 2026-09-04

**Asked:** record lockpicking skill.

**Today:** not recorded. `Family/SkillLines.lua` carries 15 skill lines and lockpicking is not
among them, so a rogue's lockpicking has no identity to be stored under and would fall back to
a name — which §2.1 exists to prevent.

**Shape:** extend `tools/skill-lines.py` to take it, then the professions scanner. Worth
asking what it belongs beside: it is a skill with a rank and no recipes, which is a shape
Family does not otherwise hold.

**Built 2026-09-04**, and the question of what it belongs beside had an answer: nothing it
already held. The record grew a third state - `class`, alongside primary and secondary - and it
is drawn on **Abilities & Talents**, under Spellbook, because it is technically an ability.
Skill line 633, category 7, on Era and Burning Crusade; absent from Mists, where the skill left
the game.

**One property is guarded and not pinned**: that it does not appear among the professions. Three
checks were written for it and all three passed for the wrong reason - `visibleText` sweeps every
font string in the client and cannot tell two panels apart, which is L-041's shape for the third
time. Telling them apart is its own piece of work and is worth doing.

---

## 8. A whole-family view of reputations — DONE 2026-09-04

**Asked:** a filterable family-wide reputation view.

**Today:** half of it exists. Reputations are scanned (`Family/Scanners/Character.lua`), they
cross a Wide Family link (`reputations` payload, `reputationCount` meta), and they are shown
**per character** on the Character panel. What is missing is the view across everybody.

**Shape:** the data is already stored and already shared; this is a panel. It shares its
filtering problem with entry 3, and doing 3 first would make this most of the way done.

**Built 2026-09-04**, and doing 3 first did make it most of the way done - the realm, class and
name filters were already there and needed only to stop being gated on the gear section. The
panel's *Whole family* switch was gated the same way in six places; one name replaces all six,
so the next section that wants a family reading has one line to add rather than six to find.
Rows are factions, not members: `docs/DECISIONS.md` carries why.

---

## 9. Hunters: the pet abilities known, and the pets themselves — DONE 2026-09-07

**Asked:** read which per-pet abilities a hunter has learned, and the specialisations of the
pets they own — listing the pets as well, not only the abilities.

**Today:** not measured. `Family/Scanners/Talents.lua` and `Specialisations.lua` read the
character's own trees; nothing reads a stable. Whether the client will say what is in a stable
while the pet is not summoned is the first question, and it is a probe, not a guess.

**Received:** 2026-09-04, from Alberto.

**Probed 2026-09-05, and the answer is half an answer.** Run on Era and on TBC:

    /run print(GetNumStablePets and GetNumStablePets() or "no stable api")
        for i=0,4 do local n=GetStablePetInfo and select(1,GetStablePetInfo(i))
        print(i,tostring(n)) end

- `GetNumStablePets` **does not exist** on either client - both answered *no stable api*. So
  how many pets are in a stable is not a question this call can be asked, and the count has to
  come from walking the slots until they run out.
- `GetStablePetInfo` **does** exist and **does** answer with the stable shut, which was the
  question. Era answered for slots 0, 1, 2 and 3 and nothing for 4; TBC answered for 0, 1 and
  3 and nothing for 2 or 4 - so a nil slot is a gap rather than the end of the list, and
  walking has to run the whole range rather than stop at the first empty one.

**What it does not yet say is whether the pets are named.** The probe read `select(1, ...)`,
and the first return of `GetStablePetInfo` is the **icon**: 132189, 132192, 132203 on Era and
132194, 132192 on TBC are texture ids, not names. The name is the second return. So this is
still owed, and it is one line:

    /run for i=0,4 do local icon,name,level,family,loyalty = GetStablePetInfo(i)
        print(i, tostring(name), tostring(level), tostring(family)) end

Reading the wrong return and reporting it as a name would have been the whole entry built on a
number.

**Answered 2026-09-05, and the entry is unblocked.** The names, levels and families all come back
with the stable shut - see *A hunter's stable, and a warlock's demon* in
[`DATASOURCES.md`](DATASOURCES.md) for the readings on both clients. Two things in the answer
shape whatever is built:

- **Index 0 and index 1 are the same pet.** A walk from 0 to 4 lists one pet twice, on both
  clients. The list has to be de-duplicated.
- **There is no id in the answer at all** - icon, name, level, family. A pet is the one thing
  Family would store under a name, and the name is the player's own word rather than the game's,
  so §2.1 has nothing to be applied to here rather than being set aside.

**The abilities half was probed 2026-09-07, and it is nearly answered.** A hunter's book is the
**pet's** rather than the hunter's - the trainable ranks sit beside abilities that belong to the
family alone, Thunderstomp on a gorilla, Claw and Screech on an owl, Bite and Gore on a ravager -
so the abilities are recorded per pet. `UnitCreatureFamily` answers with the family name *and* a
number, the same number on both clients for the same family, which is the id this entry was told
it did not have; it answers only for the creature that is out, so a stabled pet reaches its family
id the first time it is summoned. What is still owed is one line telling apart a missing
`GetSpellBookItemLink` from one that answers nothing, because that decides whether an ability is
stored by id or by name-plus-language. The readings, the numbers and the owed probe are in
*The pet book is the creature's, and the creature has an id* in
[`DATASOURCES.md`](DATASOURCES.md); the number the pet book prints beside each ability is **not**
a spell id and nothing may be filed under it.

**Asked again the same day: the pet book has no link door.** `GetSpellBookItemLink` does not
exist on either client, and `GetSpellBookItemInfo(i, "pet")` names its own second return -
`PETACTION`, a bar action rather than a spell, and one that moved again with the rank. What is
left is whether a pet ability's **name** can be turned into an id from outside the book:
Burning Crusade makes a link from it and Era does not, which is one line short of deciding
whether the record is kept by id or by name-plus-language. That line is in
[`DATASOURCES.md`](DATASOURCES.md) with the readings.

**Answered 2026-09-07, and both entries are unblocked.** `GetSpellInfo(<ability name>)` hands
Burning Crusade a spell id — 27350 for Arcane Resistance — and hands Era nothing for the same
ability out of the same kind of book. The client that says less decides the shape: an ability is
stored as **the name and the rank word the book printed, with the locale it was read in**, the
same shape a recipe list already has, and TBC's id is read and not used because an identity that
exists on one build and not the other cannot cross a Wide Family link. The **creature** keeps its
ids — the family id from `UnitCreatureFamily`, and for a demon the creature id in its GUID.

**And then the id turned up, later the same day.** A scanning tooltip aimed at a pet book slot
answers `GetSpell()` with a spell id on **Era** as well - 24497 for the ability the book calls
Arcane Resistance Rank 2 - so the shape above is superseded before anything was written under it:
an ability is stored **by id**, on every build, with the book's word kept beside it as the
fallback a build that does not know another build's ids falls back to. No generated table, and no
login walk: a spell needs neither.

**BUILT 2026-09-07.** `Family/Scanners/Pets.lua` reads the stable and, while a creature is out,
its book — by id, through the scanning tooltip, with the word the book printed kept beside each
id. The record accumulates one summon at a time and is drawn as a third section on Abilities &
Talents beside the talents and the spellbook. A pet the stable names and nobody has summoned is
listed under *In the stable* with nothing claimed about it.

One thing is deliberately left: **nothing about pets crosses a Wide Family link.** `Wide.lua`
shares only payload keys named in a category, and adding `pets` to Talents would widen a consent
already granted without asking. A category of its own is a §6 decision and Alberto's to take.

**Asked and answered 2026-09-08: they stay out for now.** So a sibling's hunter shows no
creatures at all, which is *not seen* rather than *none*, and the day this is wanted it is one
category in `Wide.lua` plus its label - nobody has granted it, so it changes nothing until it is
ticked.

---

## 39. A way out of a transfer that never finishes

**Asked:** 2026-09-08, out of the same audit that put a progress count on the Wide Family and
Guild panels. The count answers *is anything happening*; it does not answer *ten minutes have
passed and nothing is arriving*.

**Today:** there is no way out and no need for one yet. What exists already: `Comm:Sweep` runs
on a fifteen-second ticker and drops a half-arrived transfer that has not been added to for
sixty seconds, so a sender who logged out mid-transfer is cleaned up on the receiving side
without anybody pressing anything. `Comm:Abandon` empties the outgoing queue and is called by
nothing but the harness; `Comm:AbandonTo(target)` empties one target's share of it and is
already used inside `Comm` when the client says somebody is not there.

So the pieces for *cancel and start again* exist and nothing calls them from a panel.

**Held deliberately.** The counter shipped first because it may be the whole answer: a queue
that is visibly draining is not a hang, and a queue that is visibly **not** draining is a
different fault - the client refusing to carry messages - which a cancel button would hide
rather than fix. Worth revisiting only if somebody reports a count that sits still.

**Cheaper to build since 2026-09-08, and less needed.** A cancelled transfer used to have a cost
that had nothing to do with the button: the marks were written when a batch was queued, so
emptying the queue would have left this side believing it had sent what it had thrown away. Marks
are now written on delivery and a job that is abandoned takes back what it wrote, so `Comm:Abandon`
plus `Wide:AbandonBatches` is already the whole of the mechanism - and the members that did not go
are simply offered again at the next exchange. The reason to still hold it is unchanged.

Two things to decide if it is built: whether cancelling drops what has already been delivered
on the far side (it does not - they keep what arrived, which is §6's own rule), and whether the
button is the same one, changed, or a second one beside it.

---

## 40. A rate that finds out what the client will take — DROPPED 2026-09-13

**Dropped by Alberto, 2026-09-13**: *40. - eliminare*. The entry asked whether Wide Family could
send faster than ten messages a second by raising the rate while the client accepted every
hand-off. Its text is removed; the heading stays because backlog 49 and a 2026-09-08 decision
still point here. The rate stays `PER_TICK = 2` every `TICK = 0.2` in `Family/Comm.lua`.

---

## 10. Warlocks: the per-demon abilities known — DONE 2026-09-07, with entry 9

**Asked:** read which demon-specific abilities a warlock has learned.

**Today:** not measured. Same shape as entry 9 and probably the same scanner, which is why the
two are written next to each other: both are "what does this class know that is filed under a
creature rather than under the character".

**Received:** 2026-09-04, from Alberto.

**Probed 2026-09-05, and it answers the question by not containing one.** Run on a warlock, on
Era and on TBC:

    /run for i=1,GetNumSpellTabs() do local n,_,o,c=GetSpellTabInfo(i) print(i,n,o,c) end

    Era   1 General 0 14   2 Affliction 14 59   3 Demonology 73 46   4 Destruction 121 27
    TBC   1 General 0 11   2 Affliction 11 47   3 Demonology 58 41   4 Destruction 99 24

Four tabs, and every one of them is the character's own: General and the three talent trees.
**There is no demon tab in the spell tabs at all**, summoned or not - *Demonology* is the
warlock's own tree and not the demon's book, and reading it would answer a different question
from the one this entry asks.

So the spell tabs are the wrong door. What is left to probe is the pet book, which on these
clients is reached with `HasPetSpells()` and the pet book type rather than through
`GetSpellTabInfo` - and whether **that** answers with no demon out is the question entry 9's
probe answered for the stable. Owed, and it is:

    /run local n, texture = HasPetSpells() print(tostring(n), tostring(texture))

Run it once with a demon summoned and once without, because the difference between the two
answers is the whole entry.

**Answered 2026-09-05, and the difference is the whole entry.** Identical on Era and Burning
Crusade: `4  DEMON` with a demon summoned, and `nil  nil` with none.

So the demon's book cannot be read on demand. Family can only record a demon's abilities at the
moment that demon is out, and a record of all of them is something it accumulates over time
rather than reads in one go - the same shape as a profession's recipe list, which is only
readable while its window is open, and which Family already handles that way.

That is a constraint rather than an obstacle, and it decides the design: the scanner watches for
a pet being summoned rather than being asked. It also settles what the panel may say about a
warlock whose imp has never been out - **nothing**, and §2.2 says nothing rather than none.

**Probed again 2026-09-07: each demon's book is genuinely its own.** Succubus and Imp share not
one line on Era, Voidwalker and Imp share not one line on Burning Crusade, and a demon's creature
id sits in `UnitGUID("pet")` - the Imp is 416 on both clients - so a demon is filed under an
identifier rather than a word. What its **abilities** are filed under is the one thing still owed,
and it is the same open question as entry 9's: see *The pet book is the creature's, and the
creature has an id* in [`DATASOURCES.md`](DATASOURCES.md).

**BUILT 2026-09-07, by entry 9.** `Family/Scanners/Pets.lua` reads a creature's book while that
creature is out and files a demon under its family id - `d:23` for the Imp - which is what this
entry was asking for; the abilities are stored by spell id through a scanning tooltip, the answer
that arrived the same day. Both halves are drawn in the same Pets section on Abilities & Talents,
so there was never a warlock panel to build separately.

**Two headers were left unmarked** when that landed, this one and entry 9's, and `DECISIONS.md`
carried the fact alone until 2026-09-09. Worth noticing rather than quietly fixing: the backlog is
where somebody looks to ask *has this been done*, and an entry that reads as open is a day spent
rebuilding something.

---

## 11. Say at login whose mail is about to expire — DONE 2026-09-04

**Asked:** at login, name in chat the characters whose mailbox holds mail that has expired or
is about to. Switchable off from the options panel, on by default. And the warning period -
how many days or hours before expiry counts as *about to* - chosen by the player in the same
panel.

**Today:** the data is recorded and the pattern exists. `Scanners/Mail.lua` writes
`mailExpiresBy` and offers `Mail:TimeToExpiry(meta)`; `Family_UI/Slash.lua` already says which
crafting cooldowns are ready eight seconds after `PLAYER_ENTERING_WORLD`, gated on
`FamilyDB.cooldownNotice`, and that is the shape to follow.

**What is missing is the third part.** `Family_UI/Options.lua` has tick boxes and nothing else -
`SWITCHES` is a list of booleans - so a number the player chooses needs a control that does not
exist yet. That is the work in this entry; the notice itself is an evening.

**Found while measuring it:** `Wide.lua` shared a mail field by the wrong name, so no sibling
has ever carried an expiry. Fixed separately - see `docs/LESSONS.md` - because a notice built on
top of it would have been quietly wrong for half the family.

**Received:** 2026-09-04, from Alberto.

**Verified in play 2026-09-04**, with the warning set to 29 days so that a thirty-day mailbox
would answer: five characters named, soonest first, each with the time it has left.

**Built 2026-09-04.** `Mail:Expiring(within)` in the data layer, the notice beside the crafting
one in `Family_UI/Slash.lua`, and the options panel's first numeric control - the switch schema
grew a `number` field rather than that row growing a special case, so the next setting that is
a number has somewhere to go. Three days by default, one to thirty. `docs/DECISIONS.md` carries
why the character being played is named and why *already gone* is not *expiring now*.


---

## 12. The whole-family reputations view, as it was actually asked for — DONE 2026-09-05

**Supersedes the shape built for entry 8.** What shipped lists one row per faction showing how
far the family has got and who got there. What was asked for is a faction and *its people*.

**Asked, 2026-09-05:**

- It behaves like the professions panel: turning **Whole family** on empties the panel of the
  one-member reading, rather than sitting beside it.
- The filter box at the top acts on **faction names**.
- The page lists factions, and under each the alts who have a standing with it, each with the
  standing and the score:

      Ironforge                    Alt1    Friendly (1300/6000)
                                   Alt3    Exalted (…)
                                   Alt15   Honored (…)

- **Two levels, because the list can be long.** Three alts are shown under a faction; where
  there are more, the third is followed by **"n more"**, and clicking that drills down to the
  rest.
- The realm, class and name filters at the top act on **the list of alts**, in this view too.
- An alt on a realm other than the logged-in character's carries its realm, as everywhere else.

**What exists to build on:** the gathering is already written - `Family_UI/Character.lua` walks
every member and every sibling and groups their reputations by faction id. What changes is the
drawing: rows become faction-plus-people rather than faction-plus-best, and the panel grows a
drill-down of the kind the professions search already has (`UI.__openCrafters`).

**The realm rule was settled 2026-09-05 and is no longer a question here.** A name carries its
realm whenever the character is not on the realm being played, because names are unique per
realm and not per realm group - one account with alts on two realms of a group already has two
characters who can mail each other and are not the same person. Panels that segment by realm,
like the overview, are the exception and say it in their headings instead. Built the same day;
`docs/DECISIONS.md` carries it.

**Received:** 2026-09-05, from Alberto.

**Built the same day.** One thing in the ask was read rather than asked about, and it is worth
saying which: the bullets say both that the filter box acts on faction names and that *the
realm, class and name filters* act on the list of alts. This panel has one box, and the first
bullet says outright what it is for - so the box narrows factions, realm and class narrow alts,
and the member-name filter is the one this panel does not have yet. It arrives with the
migration onto `UI:CreateMemberFilters` in entry 3, which is where a fourth copy of a filter bar
stops being built.

---

## 13. The possessions search across the family: whose, how long, and in what order — DONE 2026-09-05

**Received:** 2026-09-05, from Alberto, with a screenshot of *Possessions / Whole family*
searching `cloth` - twenty lines, the filter row working, and three things wrong with the list
under it.

**Whose it is.** A character belonging to a linked family is drawn with its bare name, exactly
like one of ours. The data is already there and already labelled: `Family/Index.lua:227` puts
`familyName = Wide:Called(link)` on every owner it returns, and the item tooltip already draws
it - `Family_UI/Tooltip.lua:105` reads *Rolando |cff9d9d9dof Faraway|r* through the string
`L["%s |cff9d9d9dof %s|r"]`. The panel is the one place that has the field and ignores it. It is
the same reason the tooltip gives: a count against a name is read as *I can go and get that*,
and for somebody else's character that is not true.

**How long a name may be.** The guild bank row shows it: `Loch Modan Yachting Club-...` is cut,
because `Family_UI/Contents.lua:684` writes the raw guild key - which is `Name-Realm` - into a
font string 160 pixels wide with `NoWrap` on it. Adding *of Faraway* to the character rows makes
the same column worse.

Two things are worth separating here. The realm on a guild key is the settled realm rule not
being applied: a guild on the realm being played should not be carrying its realm at all, and
dropping it wins back most of the width for nothing. What is left after that is a genuine
sharing problem between three columns - item name, who, where - and the room they get is three
constants, `260`, `160` and `220`, in `Contents.lua`.

**In what order.** There is none to choose. `Index:Owners` sorts owners by how many they hold
and then by name, inside an item order that comes from the search - so the list is by item, and
a family wanting *what does Gulliver have* has to read down the page for the name. Asked for:
by item and by character. The nearest precedent is the professions panel's sort bar
(`Family_UI/Professions.lua` `ORDERS`), which is a row of buttons and a note saying what the
order means - not the summary's column headings, because this list has no headings.

**And the professions search wants the same ordering**, asked 2026-09-05 in the same breath.
That panel has a sort bar already - `ORDERS`, with a caption saying what each order means - and
the whole-family search deliberately puts it away, leaving `Family/Recipes.lua`'s own order,
which is by name.

**Done 2026-09-05.** A second `FAMILY_ORDERS` on the same bar - by name, by profession, by how
many of the family can make it - with both rows of buttons built once and shown by mode.

**Why re-enabling the old bar was not the answer, measured 2026-09-05.** All three of its orders read
fields the whole-family rows do not have: `Family/Recipes.lua` builds each row of that search as
`name, id, profession, icon, spellID, itemID, members, listed` - no `difficulty`, no `minSkill`,
no item level. Those are properties of a recipe *as one member sees it*, and across forty
members a recipe has forty of them. So the work is a second set of orders that mean something
about the family's answer rather than about one character's: by recipe name, by profession, and
by how many of them can make it. Which is new strings and a second `ORDERS`, not a `Show()`.

*The caption that was left behind when those buttons were hidden is fixed and is not part of
this - 2026-09-05, `bc69b0b`.*

**How many crafters a row can name is already settled and needs nothing.** Asked 2026-09-05:
what happens when ten alts can make one recipe. Four are named with their skill, the rest
become `+6`, and the row unfolds into one line each when clicked - `Family_UI/Professions.lua`
around the `spare` count and `UI.__openCrafters`. Guild crafters get three by the same rule. The
comment there says why: the line does not wrap, and eight names ran off the edge mid-name, which
lost the count as well as the names.

**Whose it is, and how long a name may be: done 2026-09-05.** `UI:GuildLabel` and the family
after the character's name, with forty pixels moved from the item column to pay for both and a
gate that adds the three columns up out of the panel's source.

**The ordering on possessions: done 2026-09-05.** By item, by character, or by how many, on a
sort bar built like the professions panel's. Left: the same on professions, which needs its own
set of orders for the reason above.

The possessions three were one slice: they are all the same list, and doing the
ordering without the naming would mean laying that column out twice.

---

## Owed to ourselves, not asked for

This page is for requests, and these are not — they are debts this session took on knowingly.
They are here so that there is one place to look rather than two.

### The harness cannot tell two panels' text apart — PAID 2026-09-05

`visibleText` in `tests/Harness.lua` sweeps every font string in the client. Several panels are
built, none is hidden in a way a check can see, and so "this word is not on screen" is answered
by the word being on a screen nobody is looking at.

It bit three times on 2026-09-04: a check written for the character panel's class filter that
had silently moved to the summary's (L-041), the reputation filter box that was typed into on
the wrong build of the panel, and lockpicking - where three checks were written, all three
passed for the wrong reason, and the honest end was to delete them and write down that the
property is guarded and not pinned.

Entries 9, 10 and 12 are all panels. This is worth closing before them.

**Closed.** `onScreen` walks the whole chain and is now the one rule; `visibleText` uses it, and
`drawnText` is new for checks about a panel rather than about the screen. Sharpening it found a
check that had been wrong for longer than a day - the summary writes a letter's sender as
*Auction House* and the check asked for *Auctioneer*, passing on the development icon sheet -
and three that were reading a window the harness never showed. L-046.

### Two characters of one name on two realms are one character to `Comm` — PAID 2026-09-05

`nameKey` strips the realm, so `Rolando-Thunderstrike` and `Rolando-Fire Maw` are the same key
everywhere in `Family/Comm.lua`: `SameName`, the absent list, the queue's abandonment, and now
the filter that swallows the client's *no player named* complaint.

A linked family spanning two realms can hold two characters of one name, and so can a link
plus our own family. Then one refusal marks both absent, and messages queued for the one who
**is** online are abandoned with the one who is not.

Asked by Alberto 2026-09-05, while checking whether the client's complaint carries a realm.

**The filter is not the part that suffers, and saying it was got this backwards.** Hiding needs
no attribution: two Rolandos produce two complaints, both of them caused by Family's own
whispering, and hiding both is right whichever is which. What needs attribution is the listener
that has been there since long before the filter - `CHAT_MSG_SYSTEM` in `Comm.lua` marks the
name **absent** and abandons everything queued for it. A refusal about one Rolando drops the
queue for the other, who may be online. That is the bug.

**And they really can both be online.** A family - ours or a linked one - is a person's
characters, not an account's, so nothing stops the two Rolandos being played from two accounts
at the same moment. The first reading of this assumed the collapse only ever confused an
offline character with an offline character; it does not. Three things follow from one refusal:

- `Wide.lua:435` - `reachableName` skips any candidate `Comm:Absent` answers for, so for
  `ABSENT_FOR` (60s, `Comm.lua:399`) the Rolando who is logged in is unreachable, and the
  family is told nobody is online while somebody is sitting in front of that character.
- `Wide.lua:641` - the absent listener attributes the refusal through `SameName`, so it lands
  on **every** link holding any Rolando, and each of them moves on to its next name.
- `Comm.lua:431` - `Present` collapses the same way in the other direction. Hearing from one
  Rolando lets the queue skip its canary (`Comm.lua:207`) when writing to the other, who was
  never heard from.

**The probe no longer gates the design.** `whispered` already holds what Family addressed and
when; keyed on the full target it also holds *which* Rolando, and the window is 15 seconds. So:
one Rolando addressed inside the window means the refusal is attributable exactly, whatever
form the client echoes back; two means it is genuinely undecidable and §2.2 says mark neither.
Both branches fall out of the same structure, and the probe only widens the first one.

Which makes the shape of the fix clear: **the collapse belongs to the filter and to nothing
else.** Its comment at `Comm.lua:120` says it is keyed "the way every other name in this file
is keyed" - that sameness is the fault. The filter should drop the realm on purpose, because
it is matching a bare name the client chose; `absent`, `AbandonTo`, `reachableName` and
`Present` should all carry the realm, because they are answering about a character.

Narrowing `nameKey` touches the queue, the absent list and `SameName`, which is why this is
written down rather than done in passing.

**Paid 2026-09-05, and the shape held.** `nameKey` became two: `baseKey`, which the filter uses
because it is matching a name the client chose, and `fullKey`, which `absent`, `AbandonTo`,
`Absent`, `Present` and the queue's canary use because they are answering about a character.
`whispered` keeps the bare name as its key and the full target underneath, which is what lets a
bare complaint be resolved by what Family addressed rather than by the string. `SameName`
answers on what both sides know - strict once both carry a realm - so `Family/Wide.lua` stopped
attributing a refusal to every link holding a namesake without being touched.

Nine mutations, every one caught. The seventh caught a check of my own that was passing on the
fallback rather than on the resolution, because the fixture's realm was the realm the harness
plays on; L-049.

### A sibling's crafting cooldowns: the path works, the data was not arriving — ANSWERED 2026-09-05

Reported from play 2026-09-05, with two screenshots: the summary's professions set lists a
linked family's six characters, one of them an alchemist, and the crafting set lists only our
own three.

**Measured, and every step of the path is right.** `Family/Wide.lua` `offering` copies
`craftCooldowns`, `cooldownItems` and `itemCooldowns` out of the meta for any member whose
`professions` grant is on; `Wide:Siblings` passes a borrowed `meta` through untouched;
`gatherSiblings` in `Family_UI/Summary.lua` applies the crafting set's `only` to that meta;
and `Cooldowns:Crafting` reads `meta.craftCooldowns` with no ownership test in the way.

**Nothing covered it, and that was the real gap.** There were checks that the field is sent and
checks that our own cooldowns are drawn, and none that a *borrowed* one reaches the set that
draws only members who have one. Written 2026-09-05: a link whose sibling carries a cooldown now
has to appear on that set, and a mutation that stops gathering siblings or stops reading the
field fails it.

**So the remaining explanation is the sender.** The three fields were folded into the
`professions` grant on 2026-09-04, and a linked family running a Family older than that sends
`skills` and not the cooldowns - the same grant, fewer fields. Handed over as a probe rather
than guessed at:

    /run for _,m in ipairs(Family.Wide:Siblings()) do print(m.memberKey,
        m.meta.craftCooldowns and #m.meta.craftCooldowns or "none",
        m.meta.skills and "skills" or "no skills") end

Skills present and cooldowns absent says it is their build. Both absent says the grant is not on
for that member. Cooldowns present says the fault is somewhere this entry has not looked.

**Answered the same day.** All six siblings came back `none skills` - the grant is on and the
fields are not in it. So it is the sender's build, and there is nothing to fix here.

**One thing worth saying out loud, because Alberto's own reading of it was that the other family
had not granted the cooldowns.** There is nothing for them to grant. The three fields live inside
the `professions` category, which is why `skills` arrive from the same consent - the note at
`Family/Wide.lua` line 52 says a link that granted Professions starts sending them at the next
exchange without being asked again. The other side has to **update Family**, not tick anything.
That distinction is the difference between a message that fixes it and one that sends somebody
looking for a box that does not exist.

---

### Two things about the summary's letter unfold that no check reaches — PAID 2026-09-05

**The fold.** `UI:FoldEverything` runs every registered folder and the harness counts them, so a
panel that never registered one is caught - but nothing pins that the summary's folder clears
the right thing, because `openMail` and `openBoon` are file locals in `Family_UI/Summary.lua`.

**And the read.** The same unfold was asking `Family.Database:Payload` for a member whose key may
be borrowed, so a sibling's letters drew none (L-052). That is fixed, and the mutation putting it
back fails nothing.

Both want the same thing: a check that finds the mail figure on a drawn row and clicks it.
Nothing in the harness does that yet, and until it does these two are covered by reading rather
than by measuring.

**Not to be closed with a check that reads the panel's source and calls it proof.** There is one
of those in this file already, about this same unfold, and all it says is that a line of code
exists.

Written down 2026-09-05.

**Paid the same day, and the condition above is what shaped it.** Nothing reads `openMail` or
`openBoon`, because nothing outside `Summary.lua` can: the way in is the rows they cause to be
drawn. So the check finds the figure on a drawn row - by what the row carries, never by where it
sits in `frames`, which grows - clicks it, counts the rows up, folds everything, and counts them
back down. Sixteen checks in two blocks: *the letters, put away with everything else* and *a
linked family's letters, unfolded on the summary*. No addon code changed.

Four mutations, and the fourth is the one worth recording. Deleting the panel's folder
registration outright left *the summary has a folder of its own to run* green, because
`FoldEverything` counts every panel's folders and three others had registered one - so that
check was deleted rather than kept beside the ones that work. What pins the two locals being
two is the boon: clearing only `openMail` fails exactly one check, and it is the boon's.

The third mutation puts L-052 back - `Family.Database:Payload` for a borrowed key - and fails
three. That was the site this section called covered by reading rather than by measuring, and it
is the last of the three.

---

### What a tooltip lane leaves behind when the client will not answer — ANSWERED 2026-09-05

Measured rather than guessed, after the guess had already been made once:

    /run local t=GameTooltip t:SetOwner(UIParent,"ANCHOR_CURSOR") t:ClearLines()
        t:SetHyperlink("quest:999999:60")
        print(t:NumLines(), t:IsShown(), t:GetOwner() ~= nil)

    0  false  false

So a declined link is not merely silent: it **hides the tooltip and drops the owner**, and
anything written afterwards goes nowhere. The stub models that now, which is what makes the
fallback's own `SetOwner` checkable instead of a precaution nobody could measure.

**And measuring it found the real fault, which was not the owner at all.** The quest branch of
the character panel's tooltip resolver handed over the id and **not the row's fallback lines**,
so a quest the client will not describe had nothing to fall back to and the tooltip was hidden.
That had been true since the branch was written; it only became visible when the lane started
asking in a form the client sometimes answers, because before that it never answered for
anything and every quest row was equally blank.

---

### Three probes are out — all three answered 2026-09-05

Handed over 2026-09-04, needed before their entries can start:

- ~~**Entry 9** — whether the client will name a hunter's stabled pets while the stable is
  shut.~~ **Answered 2026-09-05: yes**, with names, levels and families, and with slot 0
  repeating slot 1.
- ~~**Entry 10** — whether the warlock demon-ability tab exists without the demon summoned.~~
  **Answered 2026-09-05: no.** `HasPetSpells()` is `nil` with no demon out and `4, DEMON` with
  one, on both clients.
- ~~**Entry 2** — whether a tooltip can be redrawn while a modifier is held.~~ **Answered
  2026-09-05: yes**, and the entry shipped. What the answer left out cost a day afterwards: the
  *event* it was built on does not arrive while a search box has the keyboard, so the swap was
  dead on every whole-family reading. L-056.
- ~~**The complaint above** — whether the client's *no player named* message carries the realm
  when the whisper was addressed with one.~~ **No longer gates anything, 2026-09-05.** The
  refusal is attributed from what Family addressed inside the window instead: one character of
  that name whispered decides it whatever form the client sends back, two decides nothing. An
  answer would widen the first case and is not needed for either.

---

## 14. Guild share: a filter for the guildmates who run Family — DONE 2026-09-05

**Received:** 2026-09-05, from Alberto.

**Asked:** on the Guild share panel, a filter at the top for *only the people running Family*.
A large guild is a long list, and most of it is people this panel can never exchange anything
with.

**Today:** not measured. Whether the panel already knows which guildmates have answered is the
first question and it is a read, not a guess - `Family/Guild.lua` records what has been heard
from whom, and the panel may or may not have that in its hand where the rows are drawn.

**Read 2026-09-05, and it does.** `Family_UI/Guild.lua` computes `RunsFamily` per row, right
where it draws them - it is what fills the dot green and what the status line counts. So this
was a switch and not a new fact.

**Done the same day.** A third button beside *Online only*, off by default: a guild of a hundred
with two users in it would otherwise open on two rows and look broken, and the ordinary state of
a guild is exactly that, which this panel says out loud in its status line.

One thing in it is not obvious and is checked on its own: **our own rows survive the filter.**
`RunsFamily` answers on what has been *heard*, and nothing is ever heard from our own
characters - the panel's own counting already treats the two apart for that reason. A filter
asking `RunsFamily` alone would hide the player's own row from a list of the people running
Family, which is the one row they can be certain about.

---

## 15. What is left to level: weapon skills, lockpicking, and a Skills set — DONE 2026-09-06

**Received:** 2026-09-05, from Alberto.

**Asked:** lockpicking is read and shown on Abilities & Talents because it is an ability rather
than a profession, and that is right — but the reason for reading it is a question that is
bigger than lockpicking: *what have I still got to level on this character?* Across a family
that is four kinds of thing:

- **professions** — tracked, and the answer is already on *Overview / Professions*
- **weapon skills**, Unarmed included — not recorded
- **lockpicking**, rogues only — recorded
- **poisons**, rogues only — recorded, filed with the professions, which is what it behaves like

So: read the weapon skills too, and put those plus lockpicking on a Summary column set of their
own, **Skills**.

**Read 2026-09-05, and the recording half is nearly free.** `Scanners/Professions.lua` already
walks *every* skill line the client has — `GetNumSkillLines` and `GetSkillLineInfo`, from index
1 — and throws the weapon skills away on purpose: the comment at line 170 says what separates
them is that a profession can be given up and Swords cannot. So there is no new call to make and
no new window to open. What is missing is an identity to file them under: `tools/skill-lines.py`
takes category **11** (primary professions) and **7** (lockpicking, by id), and the weapon skills
are in neither. Which category they are in is a question for the SkillLine table on wago, not for
the client.

**Whether Mists has them at all is unmeasured** and is the same question lockpicking turned out
to have — weapon skills were taken out of the game in Cataclysm, so the 5.5.4 table probably
carries none, and the generator needs no rule for that (a build whose table has no line
contributes no name). Worth confirming from the table rather than remembered, exactly as
skill line 633 was.

**The space problem is real and here is the number.** The set buttons share one row:
`CHOOSER_WIDTH` 740 less `FACTION_ROOM` 76, divided by however many sets there are, less 2. With
the seven that exist that is **92 pixels each**, and `SET_BUTTON_MINIMUM` is **88** — so the row
is four pixels from its own floor. An eighth set makes it **81**, and `Summary.lua` prints a
complaint at the player when that happens, which it was built to do precisely so this could not
be discovered in a screenshot.

So an eighth set cannot simply be added. Three ways out, none of them chosen yet:

- **Two rows of set buttons.** The most room, and it costs a row of the table.
- **Fold Skills into an existing set.** *Professions* is the natural neighbour and is already the
  answer to the same question for professions; the cost is that its narrowing picker is about
  professions and would have to mean something else there.
- **Shorter labels.** Refused before, on 2026-09-04, and for a reason that has not changed: we
  would have to know the abbreviation for every category in every language.

**The second of those three was taken on 2026-09-06 and this entry was not told.** The switch on
the professions set's filter row *is* "fold Skills into an existing set": the scanner records the
weapon skills, `Summary.lua`'s `weaponsOf` draws them, and pressing the switch puts the panel on
them. Lockpicking came back among the secondaries in the same week. So by the time this entry was
opened, the recording half and most of the showing half were built, and what stood between them and
the ask was the cost that option was predicted to have — written down here before it was paid.

**The predicted cost was real.** *"Its narrowing picker is about professions and would have to mean
something else there"* — it did not mean something else, it went on meaning professions: the
control beside the switch was captioned *Profession* over a table of weapon skills, offering trades
as a way to narrow a list of weapons. **Built 2026-09-06:** the picker follows the view. Its
caption, the choices it offers and the filter behind it are all the list on screen, the first
weapon column takes the chosen weapon's name as its heading, and clicking that heading orders the
family by that weapon's rank — which is what *what have I still got to level* was a question about
and what no panel could do until now.

**And the eighth set button is not wanted any more.** A *Skills* set would hold the weapon skills
and lockpicking, and this panel draws both. The 81-pixel arithmetic above still stands and is still
the reason a set cannot simply be added; nothing needs it.

**Two faults came out of the same measurement**, one shape twice. `narrow.passes` and `SORT.prof1`
both tested `not skill.class` — true of the list they were written against, and false from the day
lockpicking joined the secondaries. The picker offered *Lockpicking* and matched nobody with it, so
choosing it hid every rogue and said so in a count underneath; ordering by it answered nil for
every row, which reads as a heading that does not sort. Both fixed the same day, and the mutations
that put either back redden a check.

---

## 16. Where each character logged out — DONE 2026-09-05

**Received:** 2026-09-05, from Alberto.

**Asked:** a *Where* column on Miscellaneous saying where each character was when they logged
out — zone and subzone, in the reader's own language. Possibly more useful than the Hearthstone
column beside it.

**Read 2026-09-05, and almost all of this is already built.** The hearthstone column solved the
identical problem last month and left the machinery behind:

- `Names:Area(id, recorded)` turns an area id into the reader's own language, and it is
  **measured on all three clients** rather than assumed — Era, Burning Crusade and Mists each
  answer in their own language and agree character-for-character with the table wago serves
  (`Names.lua` line 172 says so, and L-018 is why it was measured).
- `Names:AreaFor(word)` finds the id behind a word the client has just said, which is the only
  way there is: `GetBindLocation` returns a word and nothing returns its id.
- `meta.hearth` and `meta.hearthID` are stored as **word and id together**, and both already
  cross a Wide Family link in the `character` category.

So the shape is settled by precedent: record the word *and* the id, show the id through
`Names:Area` with the word as the fallback for a place this client has never heard of.

**The one thing that needs care is when.** `Names:AreaFor` counts ids upward to 20,000, and the
comment on it says outright that this is affordable *because a hearthstone moves rarely*. A zone
changes every time somebody walks anywhere, so the same lookup on every zone change would be a
different proposition entirely. Recording at **logout** — once a session — puts it back in the
class the ceiling was chosen for.

**Probed 2026-09-05: they both answer**, and what is written then reaches the saved variables -
*Searing Gorge* and *Pyrox Flats* came back from a live client. So it is a logout handler and
not a zone watcher, which is the same record for far less work.

**Built the same day.** Word and id together as the hearthstone does it, shown through
`Names:Area`, shared in the `character` category, and drawn on Miscellaneous.

Two things about it were decided by measurement rather than taste:

- **The row had no room.** The five Miscellaneous columns already used 580 of the 584 a row has
  beside the member column, so the width came out of them - Guild gives the most because
  `UI:GuildLabel` stopped drawing the realm on it. The check that every cell fits its column is
  what settled the numbers; two passes of it moved Guild back up and the hearthstone down.
- **Zone and subzone do not fit on one line**, said from play and true of far longer names than
  the example. So the set declares a taller row and the column declares that it may wrap. Both
  are per-set and both are applied on every row, because rows come from a pool and a cell that
  wrapped once would go on wrapping under every set after it.

**Left open:** the id costs a walk of every area id and is paid when the zone word has changed.
That guard is the hearthstone's, and it is weaker here - a hearthstone moves when somebody
decides to live somewhere else, and a logout zone changes far more often.
`C_Map.GetBestMapForUnit` would answer without a search and is worth probing if it ever shows.

---

## 17. A shared character's quests read in the language they were recorded in — DONE 2026-09-05

**Received:** 2026-09-05, from Alberto, on being told it and asking whether I was sure.

**I was, and it is worth having verified rather than asserted.** Four reads, all in the same
session:

- `Family/Wide.lua:64` — the `quests` payload crosses a link.
- `Family/Scanners/Quests.lua` — each entry carries `title` and `category` as **words**, beside
  the quest `id` recorded since 2026-09-05.
- `Family_UI/Quests.lua` lines 143, 232 and 265 — the panel draws `quest.title` and the category
  exactly as recorded.
- `Family/Names.lua` has `Item`, `Spell`, `Recipe` and `Area`, and **no `Quest`**. There is
  nothing that could translate one.

So an English client shows a French sibling's quest list in French, title and zone heading both.
And the tooltip on that same row is in English, because that one goes through the quest id -
which makes the row and its own tooltip disagree on the same screen.

**The title is closeable and the category is harder.**

- A quest **has an id**, and `GetQuestLink(questID)` answers with a link carrying the title in
  the reader's own language. The scanner already makes that call - it is how the id is found in
  the first place - so a `Names:Quest(id, recorded)` is the same shape as `Names:Area` and would
  fall back to the word for a quest this client has never heard of.
- The **category is a zone name** and has no id stored beside it. `Names:AreaFor` could find one,
  but it walks every area id, and a quest log has one category per zone - so it would want doing
  once at scan time and storing, not at draw time.

**Not built.** Recorded here so the question is not asked a third time from memory, and because
it is the same class as the subzone (entry 16) with the opposite answer: that one cannot be
translated because no id exists, and this one can.

---

**Alberto's second question, 2026-09-05: does the whole-family view then show one quest as five,
one per language?** Read rather than answered from memory, and the answer is three answers.

**The grouping already knew.** `Family_UI/Character.lua` keys that view by `"id:" .. quest.id`
and falls back to `"title:"` only where there is no id, and the comment above it was written for
exactly this worry: *a title is a language: a family plays across clients, and the id is the same
word in all of them.* So a quest whose record carries an id is one row however many languages it
was recorded in.

**But ids are two days old.** Nothing recorded before 2026-09-05 has one, and a log only gains
them when it is re-read after that build. Until a character is played again its quests key by
title, and those really do split by language.

**And the zone headings split regardless.** The rows are grouped by `row.category`, which is a
word with no id beside it, so *Hellfire Peninsula* and *Péninsule des Flammes infernales* are two
headings holding one zone's quests. That is the same fault the row keys were fixed for, one level
up, and it is what makes the category half of this entry worth doing rather than optional.

**And the search matches the stored title**, so a quest can only be found by typing the language
it happened to be recorded in - which is the question *who is on this quest* asked in a language
the asker may not have.

So the shape of the work is settled by this: the title wants `Names:Quest(id, recorded)`, and the
category wants a **zone id recorded beside it at scan time**. The second is what actually fixes
the view; the first fixes what it is called.

**The category half is done, 2026-09-05.** The log carries a zone id per heading, both views name
the zone through `Names:Area`, and the whole-family view groups on that - so one zone is one
heading whatever language each record was written in. The check reproduces the case exactly: two
siblings, two languages, one zone, and the mutation that groups on the word again reports the two
headings side by side.

**And the walk that finds an id is now paid once for a place, ever.** Alberto's, on being shown
the arithmetic - a quest log is re-read as often as every fifteen seconds, holds six to ten zones,
and walking twenty thousand ids for each of them would be a hundred and sixty thousand questions
a minute. `Names:AreaFor` writes what it finds into `FamilyDB`, which is the only disk an addon
has, so it survives the session and belongs to the **account**: twenty alts share one answer for
one zone. A place the client does not have is remembered as absent too, or it would be walked for
on every scan for ever - which is the expensive half and the half nobody would notice.

That store is inside `AreaFor` and not beside any one caller, so the hearthstone and the logout
zone got it without being touched.

**The title is done too, the same day.** `Names:Quest(id, recorded)` is the same shape as
`Names:Area`: two routes tried and the answer read back - `C_QuestLog.GetTitleForQuestID` where a
build has it, then `GetQuestLink`, whose title is the part inside the brackets - and the recorded
word as the fallback. Both views use it.

**And the answer to what was left open is no**, measured the same day. The probe printed *nothing
at all*, which is itself the finding: `GetQuestLink` **raises** for a quest the client has no
data for rather than returning nothing, so the error landed before the `print` and a one-line
probe with two arguments said less than it looked like it would. `Family:TryCall` is what turns
that into a fallthrough rather than a broken panel. So the live routes reach only quests the
server has already described to this client - in practice, the ones in your own log.

Alberto then asked the right follow-up: *does wago not give us the titles from the id? and does
the current client not?* Both measured, in `DATASOURCES.md` under *A quest's title is not in the
client's tables at all*. **wago cannot**: `QuestV2` is served for all three pinned builds with
the columns `ID,UniqueBitFlag`, `Quest` and `QuestLine` are not tables there at all, and
`QuestInfo` is 166 bytes naming the *kinds* of quest. There is no file to ship - which is a
different answer from the hearthstone's, where 876 KB was a trade and this is no trade at all.

**So the answers are remembered instead, which is Alberto's own method from the areas store.**
Every quest any character on this account reads is written down by id in this client's words, by
the scanner that already holds both halves, and `Names:Quest` reads that before it asks anything.
A French player whose own alt has done *The Love Potion* then reads an English sibling's record
of it in French. Kept **per language**, unlike the areas store: that one is word to id so a
second language only adds keys, this one is id to word and would overwrite.

**And the floor was lower than it needed to be, which Alberto found the same hour.** A screenshot
of Family's own tooltip: a level 5 character hovering a sibling's level 58 quest, and the client
describing it **in French**. So *the client cannot name a quest it was never given* was wrong,
and the disproof had been on screen since `Tooltip.lua` started asking with
`SetHyperlink("quest:<id>:<level>")` the day before. Two calls failing had been read as the
client failing, when both need the quest to be in the player's own log and the tooltip does not
(L-057).

So the tooltip is the third route, after the store and the two direct calls, and the **level** is
half the question - a bare `quest:84` answers nought lines. Both panels pass `quest.level`
through. The store still earns its place and is what makes this affordable: one tooltip per quest
for the life of the account, rather than one per row per draw.

Now it covers every quest the client will describe, which is every real quest - not only what
this account has read.

**Closed, 2026-09-05.**

---

## 18. `GetZoneText` answers with a word that is not an area name — DONE 2026-09-05

**Found from play, 2026-09-05.** A character who logged out in Ironforge on an English client
kept reading *City of Ironforge* on a French one, while the quest headings beside it translated
correctly. Alberto's probe of the record settled which half was wrong:

    Eccebombo-PyrewoodVillage  City of Ironforge  Ironforge  id nil -> nil

So `Names:AreaFor` walked all twenty thousand ids and found nothing, and then remembered the word
as absent - correctly, because it is. The measurement is in `DATASOURCES.md` under *`GetZoneText`
does not answer with an area name*: Era's `AreaTable` has **no row containing "City of"** at all,
in any locale; Ironforge is area 1537, named `Ironforge` in both English and French; `UiMap`
calls it 1455 and `Map` does not mention it. Meanwhile `GetSubZoneText` in the same spot answered
`Ironforge`, which **is** area 1537 - so the two calls read different tables and only the
subzone's answer is an area name.

Every other caller of `AreaFor` is safe and that is why nothing else showed it: `GetBindLocation`
returns an area name, and a quest log's headings are area names. `GetZoneText` is the one source
that is not.

**Fixed, 2026-09-05, and the probe chose the route.** From Ironforge on French Era:

    GetZoneText()                      Cité d'Ironforge
    GetRealZoneText()                  Cité d'Ironforge
    GetSubZoneText()                   Ironforge
    C_Map.GetBestMapForUnit("player")  1455
    C_Map.GetMapInfo(1455).name        Ironforge

So `GetRealZoneText` is not a second chance - the same word, and that word is in no area table.
The map id is, and 1455 agrees with wago's `UiMap` character for character. `GetBestMapForUnit`
answers it with no search at all, which also **takes the twenty-thousand-id walk out of
`PLAYER_LOGOUT`** - the expensive half, spent looking for something that could not be found.

`mapID` is its own field and never `zoneID`, because a map id and an area id are different
numbering. The area id stays for records that already have one and for a build without the map
call.

And a rule came with it: **the recorded word wins where its language is the reader's own.** A
French client says *Cité d'Ironforge* where its own map is called *Ironforge*, so naming
everything from the id would make a player's own characters read less precisely than before.
`zoneLocale` is recorded and shared for that, and `Names:Where` is the one answer both the cell
and the search box ask.

**And it does not answer during `PLAYER_LOGOUT`**, which is the one thing that was left open and
is now measured - by shipping the live call, logging out in the Military Ward of Ironforge and
reading the record back: `Cité d'Ironforge  map nil  loc frFR`. There is no `/run` that reaches
that moment, because there is no frame left to print to.

So the map is read while playing - `PLAYER_ENTERING_WORLD` and the three `ZONE_CHANGED` events -
and the last answer is kept with the zone word it was the answer for. The logout handler tries the
live call first and falls back to the kept one only where that word matches the place it is
recording; where the player has moved since, the area id carries it as before.

**Still unmeasured:** whether `GetBestMapForUnit` exists on Burning Crusade and Mists. Guarded on
the symbol, and the area-id walk is the path where it is not.

Records already written keep the word they have until that character is played again.

---

**The route as it was written before the probe:** The decision row for entry 16 already
left this open in the other direction - *`C_Map.GetBestMapForUnit` would answer without a search*
- and it now looks like the fix rather than an optimisation, because a UiMapID is an id the
client will translate and needs no walk at all. `GetRealZoneText` is the other candidate and may
simply be the area name. Both, in one line, standing in Ironforge:

    /run local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local i = m and C_Map.GetMapInfo(m)
        print("zone[" .. tostring(GetZoneText()) .. "] real[" .. tostring(GetRealZoneText())
            .. "] sub[" .. tostring(GetSubZoneText()) .. "] map=" .. tostring(m)
            .. " name[" .. tostring(i and i.name) .. "]")

Two things the fix has to carry whichever route wins. A UiMapID is **not** an areaID, so it wants
a field and a naming call of its own rather than being written into `zoneID` where `Names:Area`
would look it up in the wrong table. And whatever is recorded has to answer **during
`PLAYER_LOGOUT`**, which is measured for `GetZoneText` and `GetSubZoneText` and is not measured
for the map API - if it does not, the value wants keeping during play and writing at logout.

---

## 19. A mount destroyed is not a permission lost — DONE 2026-09-06

**Named by Alberto on 2026-09-06, while the shape of the mount column was being chosen, and
deferred by him in the same sentence.**

The column answers *how fast can this character travel* by looking at what they can summon - the
mount spells they know and the mount items they carry. That is the right key, and the reasons are
in `addons/Family/Mounts.lua`: on Classic Era the riding skill is a permission whose value is
always 300, one character can hold several of them, and a paladin's or a warlock's mount teaches
no riding skill at all.

**But owning the mount is evidence of the permission, and losing it is not evidence of losing the
permission.** A character who earned tiger riding, bought a tiger and then destroyed it by mistake
may still buy another, and Family will say they are on foot.

Closing it means reading the riding skills as well and saying two things instead of one - *may
ride: tiger, ram* beside *travels at: on foot*. The skills are already scanned since 2026-09-06,
so the data is there; what is missing is the decision about how to draw two facts in one column's
width, which is the same question the icon overview is about.

**Built 2026-09-06.** The tooltip, not a column - the width was the whole obstacle and the
professions and misc rows had already settled where a fact goes when its cell has no room for it.
Hovering a member on Overview gives the speed and the riding skills they hold, so *earned tiger
riding, destroyed the tiger* is now distinguishable from *never learnt to ride*.

**Two things measured while building it that the entry above had slightly wrong.** The panel does
not say *on foot* for that character: `CELL.mount` returns an empty string, which says nothing,
which is honest as far as it goes. And the rank cannot be shown beside the permission the way the
entry's *may ride: tiger, ram* sketch implies a number might be - on Era every riding line sits at
300 and means nothing, and where the skill is the ladder the cell already reports what the rank
buys. `RidingLadder[300]` is 100%/280%, a rung from a game those Era numbers are not being read on.

**And a third answer the entry did not have**: a member whose bags have never been read. That is
neither a mount nor an empty stable, and the tooltip repeats the cell's dash rather than deciding
which of the two it is (§2.2). The first cut let it fall through and be reported as an empty
stable, and the check written for it is what said so.

---

## 20. On Mists the riding skill sets the speed, and Family reads the mount — DONE 2026-09-06

**Measured 2026-09-06**, from Alberto's question about whether Master Riding upgrades the mounts
you already own. It does, and `MountCapability` is why: on that build each row maps a required
riding skill to the aura that applies the speed, so the mount carries none of it.

| Riding skill | Ground | Air |
|---|---|---|
| 75 Apprentice | +60% | — |
| 150 Journeyman | +100% | — |
| 225 Expert | +100% | +150% |
| 300 Artisan | +100% | +280% |
| 375 Master | +100% | **+310%** |

`Mounts:Fastest` reads the mount, which is right on Classic Era and Burning Crusade and **wrong on
Mists**: a character there with Master Riding and an old 100% mount would be reported at whatever
that mount's own aura says rather than at 310%.

The fix is small and the data is already scanned: skill line 762's rank is recorded since riding
was added to the table the same day, so it is a lookup against the five rows above, chosen by
build.

**The first version of this entry gave a bad reason for not doing it** - *nobody in this family is
on Mists* - which confused Alberto's own characters with the people the addon is released to. Mists
is a shipped build and the harness has covered it since long before this: it puts that build in
force twice and reloads the panel under it, and one block runs against all three. Corrected here
rather than quietly, because a wrong reason for not doing something is worse than no reason.

**What is genuinely missing is one measurement, and the harness cannot supply it**: whether a live
Mists client still lists *Riding* among `GetSkillLineInfo`'s rows, and at what rank. The harness's
skill list is a fixture written by hand, so asking it that question would be asking my own guess -
which is the shape of L-037 and L-053 both, and the shape of three separate faults in the week this
was written.

**And there is no such thing as a 310% mount**, which is Alberto's question asked the other way
round. `MountTypeXCapability` settles it: a mount has a *type*, and the type is what holds the
ladder.

| Mount type | Mounts of it | Riding rungs it has |
|---|---|---|
| 230 (ground) | 291 | 75, 150 — **and no more** |
| 248 (flying) | 208 | 75, 150, 225, 300, 375 |
| 263 (special) | 16 | 75 … 375, with extra rows |

So a flying mount serves every rung: bought at Expert it flies at 150%, and the **same** mount
flies at 310% the day Master Riding is learned. Nothing is gated by being too fast for its owner,
and nothing has to be bought again. The mirror is true too and is the part worth remembering: a
ground mount tops out at Journeyman's 100% however high the riding skill goes, because its type has
no rung above 150.

**Which makes the fix two lookups and not one.** The rank alone is not enough - a character with
Master Riding and none but ground mounts flies at nothing - so it wants the mount's type as well.
`Mount.db2` carries `MountTypeID` against `SourceSpellID`, 526 rows on that build, so the shipped
table would gain a type per spell and the rank would do the rest.

**Built 2026-09-06**, once Alberto said he had a Mists client and measured on it. `Mounts:FromJournal`
reads `C_MountJournal` where there is one - keeping the rows whose fifth return is true, which is
*usable by this character* and already accounts for the rank - and multiplies possession by the
rung: the rank says how fast, the journal says whether there is anything to be that fast on and
whether any of it flies. The five rungs and the 225 mounts whose type can fly are generated by
`tools/mounts.py` from `MountCapability`, `MountTypeXCapability` and `Mount`.

Both halves of his question are checks now: the same mounts read *100%/150%* at Expert and
*100%/310%* at Master, and a character with nothing but a ground mount flies at nothing however
high the rank goes.

---

## 21. The check that every cell fits its column never draws a narrow window — DONE 2026-09-06

**Found from play 2026-09-06**, an hour after the Mount column shipped: a druid's `100%/150%` came
back cut off at `100%/1`, and the check that exists to catch exactly that had passed.

It passed honestly. It draws the panel at its full width, measures each cell against the width its
column *declares*, and nine characters at the harness's 6.5 pixels each is 58 against a column of
70. What it never does is draw the panel **narrower than the sum of its columns**, which is when
`UI:FitColumns` shrinks every one of them - and the cell that suffers is whichever carries the most
text, which was this one.

So the check measures the layout as designed and not the layout as squeezed, and every set on the
summary has the same blind spot.

**What closing it would take**: a second pass of the same loop with the window set narrow enough to
force the shrinking, and a rule for what "fits" means then - a column that has given up room is
allowed to clip its heading, so the test cannot simply be *nothing is wider than its column*.

Worked round at the time by making the cell shorter - one per cent sign for the pair rather than
two - and by giving the column eighteen more pixels out of Money. That is a smaller cell, not a
check.

**Built 2026-09-06, and the entry above has its own bug slightly wrong.** "Never draws the panel
narrower than the sum of its columns" reads as though a narrow window were the trigger. The window
is a fixed width and never changes. What shrinks a column is a **heading**: `UI:FitColumns` widens
any column too narrow for its own heading and takes the difference back from whatever is carrying
the most text. The Miscellaneous set's columns add up to exactly the row's budget, so that happens
in every language, including the one the widths were chosen in.

So the second pass does not narrow anything. Per set and per language it takes the columns as
drawn, asks `Family.L` for the heading that language would really use - it resolves through
`Family.locale` at lookup, so it can be asked without reloading - re-fits against the row's real
budget, and measures every cell of every member row against the width that came back.

**The rule this entry expected to be hard was not needed.** `shrinkToFit` never takes a column
below its own heading, so a heading always fits and it is only ever cells that give. "Every cell
fits its drawn width" is the whole rule.

**And it found a second blind spot immediately**, one this entry never suspected: the old check
filtered to `__width <= 130` to skip captions, and in doing so skipped every *column* wider than
130 - the ones carrying the most text. The guild column is 164, and *Loch Modan Yachting Club* was
running over the edge of it in a shipped build, in English. That cell is clipped now like the two
beside it, with the whole name on the row's tooltip and only where it is actually cut. L-060.

---

## 22. The item names are asked for again every session, and never written down — DONE 2026-09-06

**Agreed with Alberto on 2026-09-06, in design, and then not written down anywhere — which is
the reason this entry exists at all.** It has been carried in a conversation since, and a
conversation is not a file.

**Today.** Nothing on disk holds an item's name. Family persists two other name stores and
neither covers items:

- `FamilyDB.areas`, word to id, one store for every language — `Names.lua:277`. A second
  language only adds keys, so it needs no per-locale split.
- `FamilyDB.quests[locale][id]`, id to word, split by language *because* it is that way round —
  `Names.lua:334`, with the reason written beside it: a player who switched clients would
  otherwise read every quest in the language they left.

An item name is the same shape as a quest title — id to word — and has no store at all.
`UI:WarmRecipeNames(budget)` (`Slash.lua:800`) asks the client for a few ids per call from
login, which is what stopped the Professions panel freezing a cold client for ten seconds. It
warms **the client's own cache**, from nothing, every session.

**And the client's cache does not survive a relog.** Recorded here because the session that
built the warm-up claimed it did and was wrong: Alberto refused the claim from play — *la cache
sta su disco, ma evidentemente la cancelli ogni volta! Altrimenti perché uscendo dal gioco e
rientrando se la ricostruisce?* The warm-up runs from scratch at every login, which is exactly
the work this entry would stop repeating.

**The shape agreed.** `FamilyDB.itemNames[locale][itemID]`, written whenever the client answers.
Read back **only for the current locale**, and checked **item by item** rather than by trusting
the whole store: a player who switches language keeps the other languages inert on disk instead
of losing them. Alberto's judgement on the cost, in his words: the disk taken by a multilingual
dump is not a concern.

**Built 2026-09-06.** `FamilyDB.itemNames[locale] = { at = <build>, names = { [id] = word } }`.

**The ceiling was decided rather than deferred: there is none.** `FamilyDB.quests` is the same
shape and has none either.

**Measured properly on 2026-09-06**, after Alberto asked what happens to a user of his with
**210 characters** - three full realms at seventy each. The reasoning first written here said
the store is bounded by the family and that "forty alts fill it and it stops", which reached the
right conclusion by the wrong argument, and quoted the wrong table with it: 1,406 is
`RecipeMadeBy`, the products Family can name a maker for, where the warm-up asks about whatever
a scanned recipe *makes*.

**The store is keyed by item id, so it does not scale with characters at all.** Two hundred and
ten alts and four converge on the same ids: blacksmithing's recipes are the same recipes whoever
knows them. What bounds it is the game's own item table, not the account's:

| | ids | at 36 bytes a line |
|---|---|---|
| every item any recipe in any of the three builds makes | 2,647 | **98 KB** per language |
| every item in the whole Era client | 24,442 | 907 KB per language |

The first row is the real ceiling for the recipe half and it is reached only by a family that
knows every recipe in the game. The second is unreachable - it would need every item in the
client to have passed through a panel. Bags and bank add ids on top of the first row and overlap
heavily, since forty characters carry the same consumables.

So the answer for 210 characters is that this store costs them what it costs anybody: **under
a hundred kilobytes per language in practice.**

**Confirmed in play 2026-09-06**, which is the only place it could be: on the first login after
the deploy, opening Professions was slow the way it always was; on the second it opened at once.
That is the whole claim - the client's cache does not survive a relog and this one does.

**And it refreshes, which Alberto asked for while it was being written**: *il fatto di conoscere
la traduzione non ci deve impedire di accorgerci che dobbiamo rinfrescare il dato perché è
cambiato dall'origine.* He was right that the first draft could not. The client is asked before
the disk and overwrites it, but that only corrects items the client has loaded - and on a cold
client it has loaded almost none, which is the whole reason this store exists. So the store
carries the build it was written at and **a build it does not recognise empties it**, for the
language being played and no other. The build is the trigger rather than a timer because item
names live in the client's own data files: they change when the client changes and at no other
moment. It empties rather than marking each entry suspect because half a store that cannot say
which half is worse than none - the session after a patch then costs exactly what every session
costs today, which is the thing being replaced.

---

## 23. A specialisation's own picture, in place of its profession's — DONE 2026-09-06

**Received 2026-09-06, from Alberto, immediately after the branches reached the tooltip.**

**Asked:** where a character has taken a branch, the cell on *Professions* should draw the
branch's picture rather than the trade's — an Axesmith shows the Axesmith icon, not the generic
blacksmithing one. Alberto is compiling the icons for the three clients himself and asked that
nothing be built until that list arrives.

**Today.** `Family.Specialisations` holds 16 branch spells across 5 professions
(`addons/Family/Specialisations.lua`, generated), and a character's own are on
`meta.specialisations` since 2026-09-06. The cell's picture comes from
`Family.SkillLines[professionID(id)].icon` — one picture per skill line, with no room in that
table for a per-character one, so the branch's image would have to be chosen at draw time.

**Two things to settle before the list is worth acting on**, both raised with him the moment he
announced it:

- **The client may already answer.** `GetSpellInfo(spellID)` returns an icon as well as a name,
  and `Names:Spell` already receives it and drops it. If those sixteen icons are real rather
  than generic, the whole list is a screenshot of `tools/FamilyIconSheet` per client instead of
  a hand-compiled table — which is how the skill line pictures were settled, and for the same
  reason: a texture cannot be probed, but the sheet can be looked at.
- **A profession can carry two branches.** A blacksmith may be a Weaponsmith *and* a Master
  Axesmith, and both are recorded. Proposed: the more specific wins — Axesmith over Weaponsmith,
  being the branch taken second. Not decided; it is his call and it changes what the list needs
  to contain.

**Built 2026-09-06**, once the icons arrived. Both questions were answered by him: the list
made the icon sheet unnecessary, and the deeper branch covers the shallower - a Master Axesmith
draws the axe rather than the Weaponsmith they necessarily also are.

**What his list did not settle, and he said so himself:** the names in it were labels for icon
codes, not the game's names for the spells. Those came from wago's `SpellName` - see *Which
branch is which* in [`DATASOURCES.md`](DATASOURCES.md) - and it mattered: **17040 is Master
Hammersmith and 17041 is Master Axesmith**, the opposite of the obvious guess and the opposite
of what an earlier session had written into a test fixture from memory.

**Mists' cooking ways are not in this** and are entry 24.

**Confirmed in play 2026-09-06**, on Alberto's own client, and this is the part no harness
could have given: the sixteen file ids are pictures, and a picture cannot be probed - the client
hands back whatever path it was given, so a wrong id and a right one are the same answer from
inside. What was checked is that the branch cell draws the branch, that riding is gone from the
professions page's grey line, and that mining is not swept in with the gatherers. The mapping
being right rather than merely consistent - **17040 Master Hammersmith, 17041 Master Axesmith** -
rests on that look, not on the generator.

---

## 24. Mists' six cooking ways — SET ASIDE 2026-09-06

**Named 2026-09-06**, inside Alberto's icon list for entry 23: on Mists every branch of every
trade was removed except alchemy's, and cooking gained six of its own - Way of the Grill, Oven,
Steamer, Pot, Wok and Brew, with icons 629054 to 629059.

**They are a different mechanism from every other branch**, which is why they are here rather
than in entry 23. Measured in the cached tables at build 5.5.4.69078:

- They are **child skill lines**: `SkillLine` 975 to 980, `ParentSkillLineID` 185, category 9.
  They are the only rows on any of the three builds with a parent that is not a cooking rank.
- They are **not spells taught under a profession**. The only `SpellEffect` 47 rows under
  cooking are the Apprentice-to-Zen-Master chain, so the sieve that finds every other branch
  cannot see these and neither can the spellbook the others are read from.
- The spells that grant them exist - 124694, 125584, 125586, 125587, 125588 and 125589, by
  `SpellEffect` 118 naming 975 to 980 - but a skill-granting spell is normally the trainer's
  and is not kept in the book afterwards.

**So the first thing needed is a probe, not code**, and it is one line on a Mists cook:

    /run for i=1,GetNumSkillLines() do local n,h,_,r,_,_,m=GetSkillLineInfo(i)
        if not h then print(i,n,r,m) end end
    /run for _,s in ipairs({124694,125584,125586,125587,125588,125589}) do
        print(s, IsSpellKnown and IsSpellKnown(s), (GetSpellInfo(s))) end

If the ways come back from the **skill list** with a rank, they need no new mechanism at all:
`Scanners/Professions.lua` already walks every skill line, and what is missing is only their
names and pictures in the shipped table - `tools/skill-lines.py` takes category 11 and five
named ids, and 975 to 980 are in neither.

**And then a question about what a cell should show.** Every other branch is one per profession,
so replacing the trade's picture with the branch's is unambiguous. A cook can learn **all six**
ways, so there is nothing to replace cooking's picture with. Six extra cells, or a picture that
stands for "several", or leave cooking alone - undecided, and not decidable before the probe
says what is actually recorded.

**Set aside by Alberto on 2026-09-06**, the same day it was written: *lasciamo stare le Way di
Mists*. Left here rather than deleted because the measurement in it is the expensive part and
would otherwise be made twice.

---

## 25. The login warm-up walks every character, however many there are — DONE 2026-09-06

**A cost this entry did not see, found 2026-09-13.** Stepping past a member also meant never
decoding it, and the walk had been the only thing decoding records ahead of time. From the second
session on, the first whole-family question decoded every record in one frame - 31 records, 524 ms,
measured with `/family decodecost` after two *script ran too long* reports. Decoding is now its own
login job in `Database.lua` (L-094).

**Found 2026-09-06**, answering Alberto's question about a user with **210 characters** - three
realms at seventy each. It is not the item name store that suffers; it is the walk that fills
it, and this was true before that store existed.

**Measured, in `addons/Family_UI/Slash.lua`:**

- `UI:WarmRecipeNames` decodes **one member's payload per call**, deliberately, because
  decoding thirty at once is its own stall.
- The timer that drives it fires **once a second** until the queue is empty.

So the walk takes **one second per character**: about four seconds for a small family, and
**three and a half minutes for 210** - at every login.

**And it decodes them all whether or not there is anything to learn.** The decode happens before
the ids inside it can be looked at, so on the second session - when the names store already
holds every answer - 210 payloads are decoded to discover that nothing needs asking.

**They are also all held.** `Database:Payload` caches into `decoded[key]` and nothing ever
evicts it (`addons/Family/Database.lua:167`), so a warm-up that has walked the whole family has
every member's decoded payload in memory for the rest of the session. That is by design for a
family of forty; for 210 it is a number nobody has measured, and this session did not measure it
either - Lua's memory is not something this harness can weigh.

**What closing it would take.** Skipping the decode needs a way to tell, without decoding, that
a member has nothing new: the encoded payload is on disk as a string, so its length or a hash of
it is a candidate fingerprint - remembered per member beside the names store and cleared when
that store is cleared. That is a design, not a line, and it is worth doing only if the walk is
actually hurting somebody.

**Not built, and Alberto proposed a different answer on 2026-09-06**: rather than making the
walk cheaper, say that it is happening. *Potrebbe bastare un warning in occasione della prima
lettura.*

**Built as two lines, not a popup.** Family's two popups both ask a question and wait for an
answer; one that only informs is a modal to dismiss, arriving during login, which is the worst
moment there is - and nothing is broken, something is merely slower than it will be tomorrow.
So: one line in the chat frame when the walk starts and has real work and the family is longer
than 25, and one on the professions window itself for as long as the walk is unfinished.

**The second is the one that matters, and it took a correction to find that out.** The first
version said it only in the chat frame, on the reasoning that the wait is at login. Alberto
corrected that: the wait he means is the hourglass **the first time the professions window is
opened**, when the walk has not yet reached that member and their window pays for it. A line in
the chat frame is not where somebody staring at an hourglass is looking.

**It still cannot be drawn during the wait**, and that limit is unchanged - nothing can, which
is why the original notice was refused. It is drawn either side of it, for as long as
`UI:RecipeWarmUpLeft()` says there is walking left.

**The fingerprint design above is still not built**, and the notice does not remove the case for
it: three and a half minutes of decoding at every login is still three and a half minutes, and
it is still provably pointless from the second session on. What the notice removes is the
*mystery*, which is what was actually hurting.

**Confirmed quiet in play 2026-09-06.** Alberto's own thirty-member family now warms in silence -
*la passeggiata è muta, già da un paio di deploy* - which is the names store and the language
skip working together: nothing is asked, so a notice that only fires on real work never appears.

**That lowers this entry rather than closing it.** What is left is the walking alone: a second
and a payload decode per character, buying nothing, on every login after the first. Invisible at
thirty and three and a half minutes at two hundred and ten. Worth building when somebody says
their login is slow, and not before.

**And the reading that would make that a false negative, written down so it is not forgotten:**
the notice is also silent for a family of 25 or fewer, and silent when the walk finds no work at
all - so a quiet walk proves the walk found nothing, not that the notice works. His family is
thirty and `/family recipes` still shows two of Deiana's lists in French, so there was work to
find and the store had already found it.

### What the walk actually costs, read out of the code 2026-09-06

Alberto asked whether thirty blacksmiths make Family walk three hundred recipes thirty times.
Read rather than recalled, and the answer is in two halves.

**The asking does not repeat.** `Slash.lua` checks `Names:CachedItem(id)` per id and skips a
known one **without spending the budget** - the comment beside it says why, and the session cache
and the disk store both answer. So the number of questions put to the client is bounded by the
**distinct** item ids across the whole family. Twenty blacksmiths cost what one costs, plus
whatever the twentieth knows that the first did not.

**The walking does repeat.** The queue advances one member per call and the timer fires once a
second, so a member contributing nothing still costs a second and a payload decode. Ten
characters is ten seconds; two hundred and ten is three and a half minutes, for the same
questions. That is the half the fingerprint above would fix, and it is the whole of the
difference between his ten-alt user and his 210-alt one.

### The third thing was already answered, and answered the other way

I claimed most recipes are named from their spell and that the walk therefore asks for item
names nothing will read. **It is the opposite, and it was measured and written down in February
of this work** - `DATASOURCES.md` §2, *Recipe links, measured rather than assumed*:
`GetTradeSkillRecipeLink` returns **nothing at all** on Classic Era, so every recipe there has an
item id and no spell.

Alberto ran `/family recipes` and it came back with the same three numbers that section already
quotes, off the same character: **150 leatherworking, 67 cooking, 12 first aid, an item id on
every one and a spell id on none.**

So there is nothing to trim. Every recipe on Era needs its item name, the walk's asking is real
work, and with the names store it is real work done **once ever** rather than once a session.

**What is left is only the walking**, one second and one payload decode per character whether or
not that character contributes anything - which is what the fingerprint at the top of this entry
would fix, and it is worth exactly the sessions after the first.

**And this is L-026 biting a second time**: reasoning about a data source without opening
`DATASOURCES.md`, which the routing table says beats everything on data. It cost Alberto a
command he did not need to type.

---

### Built 2026-09-06, and it is the fingerprint the top of this entry designed

Alberto asked for it before the release, in those words: *we do need a way to significantly
optimise "login burden" for people with 100 - 200 - 300 alts.*

**What the walk does now.** Before it picks a member up it asks `Database:PayloadMark` for a
short mark of that member's record *as it sits on disk*, which costs a fold over a string and no
decode at all. If the mark matches what the last walk wrote down, the member is stepped past. Up
to `UI.WARM_SKIPS` of them per call - twenty - and a call that fills its cap ends there rather
than reading a twenty-first record it has already been told is empty.

**Measured in the harness**: twelve members cost **13 ticks** on a cold walk and **2** once
settled. The arithmetic that follows from the cap is that a settled family of 300 costs
`ceil(300 / 20)` ticks and a few more for members with no record at all - about sixteen seconds
against five minutes.

**A mark is written only where every name answered.** A member with an id the client would not
name is left unmarked, so the next walk comes back for it - the walk is the only thing that ever
asks. That makes the *second* session the one that pays on a truly cold client: the first learns
the names and marks nobody, the second finds them all on disk and marks as it goes, and every
login after that steps past the family. Two logins to warm, and then free.

**The marks live inside the item-name store** - `FamilyDB.itemNames[locale].walked` - and not
beside the members. A mark says *everything this record asks for is in this store*, so when the
store is emptied, which is a new client build or the first session in a language, the record
holding it is replaced whole and the marks go with it. Nothing has to remember to clear them.

**Only where the record is a string.** Stored plain - the fallback with no compression libraries
- the payload *is* the table and `Codec:Decode` hands it straight back, so there is no decode to
skip and folding it would cost more than the walk. No mark means the member is read as before,
which is also what happens to a linked family's members: theirs arrived over the wire as a table
and were never encoded.

**And the shortcut that was tried first is written down in L-061.** The mark folded only the
length and the first and last 256 bytes, which is sixty times cheaper - 0.017 ms against 1.0 ms
for a 30 KB record - and wrong: a member's language is four bytes in the middle, `enUS` and
`frFR` are the same length, and the harness flips one. Three existing checks went red. The whole
record is folded now and the number that made the shortcut tempting pays for the cap instead.

Ten checks, eight mutations, all reddening.

## 26. The warm-up asks for names the reader's own language makes unnecessary — DONE 2026-09-06

**Found 2026-09-06**, from Alberto asking why recipe *names* are still stored at all when the
plan had always been to keep ids and look names up. The answer to his question is that both are
kept and the ids are the identity - `DECISIONS.md` 2026-08-28 says a recipe is named from its
spell id at display and the recorded word is only the fallback, with a second row adding that it
falls back to the item's name before it falls back to the word. But reading the code to answer
him turned up something else.

**`Names:Recipe` has a fast path before either id.** Its first branch:

    if locale and locale == Family.locale and recipe.name ~= "" then return recipe.name end

`locale` there is `record.locale`, written by the scanner as `entry.locale = Family.locale`. So
**a profession record written in the reader's own language is drawn from the recorded word and
neither id is touched at all** - no spell lookup, no item lookup, no request, no waiting. For a
player who reads their own family on the client they scanned it with, that is every recipe.

**The warm-up does not know that.** It queues `recipe.itemID` for every recipe of every member
regardless of `record.locale`:

    for _, record in pairs(payload.professions or {}) do
        for _, recipe in ipairs(record.recipes or {}) do
            if recipe.itemID then warmPending[#warmPending + 1] = recipe.itemID end

So for a single-language player the entire walk may be asking the client for names that nothing
will ever read.

**Which would also explain the freeze that started all of this**, and this is the part to
confirm before acting. Alberto's `/family recipes` on 2026-09-06 came back with recipe names in
**French** and item names in **English** - *Bandage épais en étoffe runique* against *Heavy
Runecloth Bandage*. `Names:CachedItem` asks the live client first, so English item names mean an
English client, and French recipe names mean records scanned on a French one. That is precisely
the case where the fast path does **not** fire and every item name is genuinely needed.

**So the premise is one question, not a probe:** is he reading French records on an English
client? If yes, the freeze he reported is the mismatched-language case working as designed, most
users never pay it, and the fix is one condition in the warm-up. If no, the fast path is not
firing when it should and that is a different and worse fault.

**Confirmed by Alberto the same evening**, and the question was a bad one as asked - *e come
faccio a sapere se sto leggendo record francesi?* He could not, and his own observation says why:
*visto il lavoro ottimo che abbiamo fatto, ora non vedo nemmeno più quali sono, perché Family me
le traduce al volo.* The answer he could give was better than the one asked for: he has been
switching an Era client between English and French for days, so some of his lists are French and
some are not.

**So `/family recipes` now says it outright** - per profession, the language the list was read in
beside the language the reader is in. That command exists to answer "why is this recipe in the
wrong language" and was leaving its most useful fact to be inferred from which of the printed
words happen to look French.

**And the warm-up skips a record whose locale is the reader's.** Every call site that can
*request* an item name was read before the change, not after: `Professions.lua` passes
`record.locale` and short-circuits; `Cooldowns.lua` passes nil on purpose - a Mooncloth recorded
in French was headed *Etoffe lunaire* on an English panel - but it asks about cooldown recipes,
which are a handful and have a warm-up of their own; every other call site names a recipe with
no callback and so cannot ask the client for anything.

A record with no locale is warmed like any other, because the fast path cannot use one either.

**What this does not fix** is the walking - one second and one payload decode per character
whether or not that character contributes anything. That is entry 25's fingerprint and is
untouched.
---

## 27. The warm-up covers our own family and not the one we borrowed — DONE 2026-09-06

**Asked 2026-09-06 as a school case**, and answered by reading rather than by reasoning: a user
with 200 English alts, always English, links with a French family of 100 and shares his own back.

**During the first sync: nothing.** `Wide.lua` names nothing - it contains no call into `Names`
at all. What crosses is the payload, already a table, and the `professions` category carries the
whole record including its `locale`, so a borrowed list arrives knowing which language it was
read in. No client is asked anything.

**The first time Professions is opened on a French sibling: the freeze is back.** The warm-up
walks `Family.Database:Members()`, which is `FamilyDB.members` - **ours only**. Borrowed members
live under `FamilyDB.wide` and are reached through `UI:Payload`, which the panel uses and the
warm-up does not. So a sibling's list is never warmed, its locale is `frFR` against a reader in
`enUS`, `Names:Recipe` falls through to the item id, and every name is asked for at the moment
of the click - which is precisely the stall the warm-up was built to move off the click.

**After a logoff: it does not happen twice.** Whatever was learnt went into
`FamilyDB.itemNames[enUS]` and is read back at the next session, so the second opening is
immediate. The store does not care whose character taught it a name.

**And it is symmetrical.** The French friend receives 200 English lists and pays the same on his
side, in reverse.

**What would close it.** Put borrowed members in the warm queue. They are unusually cheap to
walk - a borrowed payload was never encoded, so there is no decode to spread, which is the whole
of what makes our own members cost a second each. And they are exactly the case where a locale
mismatch is not a coincidence but the point: you link with a French family *because* they are
French.

**The cost to weigh:** a hundred more members in the queue at a second each, against a freeze at
the click. The notice now explains the wait either way, and the names store means it is paid
once ever rather than once a session.

**Built the same evening**, Alberto's call. `Wide:BorrowedMembers()` joins the queue and the
walk reads through `UI:Payload` rather than `Database:Payload`, which knows only ours (L-052).
The language rule applies to a borrowed list exactly as to one of ours: the rule is about the
record, not about whose it is.

**Two things Alberto observed about the store while it was being written, both true:**

- **What a borrowed list teaches outlives the friendship.** The store is keyed by item id and
  by the *reader's* language, and is filed under nobody: unlinking a family, or forgetting every
  character in it, takes none of it away. The next French family found already answers most of
  what it needs. Nothing outside `Names.lua` touches that table, which is what makes this true
  rather than merely likely - and there is now a check that unlinks a family and looks.
- **Nothing is stored twice.** `FamilyDB.itemNames[locale][itemID]` is a map: meeting *Blue
  Dragonscale Breastplate* on thirty characters writes one entry, and a second write to the same
  id overwrites rather than appends. The pending *queue* is a list and can hold an id twice, but
  the second one is skipped at the moment of asking, without spending the budget - which is what
  the check for a warm client asking for nothing already pins.
---

## 28. Shipping the item names instead of learning them — CLOSED 2026-09-06, measured and recommended against

**Asked out of curiosity 2026-09-06**: why not ship a table of every translation and skip the
learning entirely? Measured rather than guessed, so that nobody has to derive it twice.

**What it would have to hold.** Only the items a recipe makes - the rest of an item's name is
wanted by bags and mail, which this would not help. Counted from `SkillLineAbility` against
`SpellEffect` 24, one owner per spell:

| build | recipes that make something | distinct items made |
|---|---|---|
| Classic Era | 1,468 | **1,462** |
| Burning Crusade | 2,036 | 2,025 |
| Mists | 4,851 | 4,807 |
| union | | **5,244** |

**What it would weigh.** The per-language cost is measured off `SkillLines.lua`, which Family
already ships in five: German x1.13 of English, French x1.10, Spanish x1.19, **Russian x3.35** -
two bytes a letter in UTF-8 - for a mean of x1.55. The mean English item name is 20.6 bytes.

| | rows | file |
|---|---|---|
| Era only, one language | 1,462 | **69 KB** |
| Era only, five languages | 7,310 | **343 KB** |
| all three builds, five languages | 26,220 | **1.2 MB** |

Against an addon that is 1.6 MB and 752 KB today, whose largest single file is
`RecipeTeaches.lua` at 228 KB. The full version would be **the biggest thing in the addon by a
factor of five**, and four fifths of it would be languages the reader is not using, loaded into
memory at every login for everybody.

**What it would buy.** It removes the walk for recipes entirely - not merely the asking, the
whole thing - because there would be nothing to ask the client for.

**What it would cost beyond the bytes.**

- **It duplicates data the client already has**, correctly, in the reader's own language, for
  free. Family's whole shape is asking the client rather than carrying a copy: §2.1 stores ids
  and looks names up for exactly this reason.
- **It goes stale in a way the store does not.** `FamilyDB.itemNames` carries the build it was
  written at and empties itself when the client changes. A shipped table has no such escape: a
  patch renames an item and the addon says the old name until somebody regenerates and releases.
- **It helps recipes and nothing else.** Bags, bank, mail and the possessions search want item
  names too, and a recipe table answers none of them.
- **It is the wrong side of a standing decision.** *No item library, and no catalogue of where
  items come from* - `DECISIONS.md` 2026-08-09 - is about advising rather than about naming, so
  this is adjacent to it rather than forbidden by it. Said plainly rather than stretched.

**And the cost it removes is already one-off.** Since the names store, the walk is paid once
ever rather than once a session, and only for lists in a language that is not the reader's. A
1.2 MB shipped table would buy back a wait that now happens once, on a first login, with a line
on screen explaining it.

**Not built, and the recommendation is not to.** Written down so the numbers exist.
---

## 29. An unlearned profession is forgotten by the panels and remembered by the search — DONE 2026-09-06

**Asked 2026-09-06**: what happens when an alt unlearns a profession? Read rather than reasoned,
and the two halves of the record answer differently.

**Meta forgets it within a second, on the character it happened to.** Unlearning changes the
skill sheet, so the client fires `SKILL_LINES_CHANGED`; the scanner has been listening for that
since the beginning and books a scan one second later. `ReadRanks` reads the **whole** sheet,
`Scanners/Professions.lua` writes `skills = summary`, and `Database:SetMeta` replaces a field
rather than merging into it - so the whole skills table is the new one.

**Only on that character, and that is the whole of the limit.** A scan reads the client, and the
client is one character. Family cannot learn anything about an alt nobody is playing, so an
unlearn on Deiana is known the moment it happens and an unlearn on Eccebombo is unknown until
somebody logs in on them. That is true of every fact Family holds and is not special to this.

**And the event is not the only chance, which answers the case where Family was switched off for
it.** `PLAYER_ENTERING_WORLD` books the same scan four seconds after every login, and that scan
reads the whole sheet and replaces `meta.skills` with it. So a profession unlearnt on a machine
without Family - or during a lag that swallowed the event, or on a client that never fired it -
is noticed the next time somebody logs in on that character. Alberto proposed exactly this check
on 2026-09-06; it is already there, and the readers now gate on the thing it writes.

The scan refuses to file anything when the sheet comes back empty (`if not next(everything) and
not includeRecipes then return end`), which is what stops a client that cannot read skills from
wiping them.

**So the login pass already closed the display half. Pruning the payload bought bytes and
nothing a reader can see** - the recipes stayed on disk and a link went on sending them - and
Alberto asked for it anyway on 2026-09-06, so it is built. See *the prune, as built* below. Everything that reads skills loses the profession with it:

- the summary's professions cells, which are built from `skillsOf(meta, …)`
- the professions panel, whose loop is `for id, skill in pairs(skills)` and looks the recipe
  record up by that id rather than the other way round
- **the guild share grid**, which walks `meta.skills` at `Guild.lua:815` - so an unlearned
  profession stops being offered and nothing about it crosses to a guildmate. The outward-facing
  path is safe.

**The payload remembers it for ever.** The recipe scan begins `local stored = payload.professions
or {}` and only ever assigns into it; nothing prunes.

**Why it cannot prune, which is worth stating rather than asserting.** The two halves of that
scan see different amounts of the world:

- `ReadRanks` reads the **whole skill sheet** in one go. It knows every profession the character
  has, so replacing `meta.skills` wholesale is a claim it is entitled to make.
- `ReadRecipes` reads **one window, the one that happens to be open** - the comment above it says
  so: *recipes only when a window is actually open, and only for the one profession it is open
  on. Everything else keeps whatever it last saw.*

So a scan that pruned the payload to what it just read would delete a member's alchemy list
because they opened the forge. That is §2.2 exactly: not-seen is not empty, and the recipe reader
is told about one profession and nothing at all about the others.

**Which also says how it *could* be pruned**, if it ever needs to be: not by the recipe reader,
which has no basis, but at the moment `ReadRanks` hands back a full skill sheet - drop payload
entries for professions that sheet does not have.

**And there is a mine in that, found by reading rather than by trying it.** Some professions are
in the payload and in **no skill sheet at all**. A death knight's runeforging is *a window full
of things they can make and no skill anywhere*; the recipe scan says so itself and injects such a
profession into `skills` from what the window reported, precisely because the sheet will not. A
prune that trusted the sheet would delete every death knight's runeforging list at every login,
and a recipe list is not rebuildable - it needs that window reopened on that character.

So the rule would have to be **prune only a profession whose key resolves to a skill line the
shipped table knows, and which that sheet does not have**: runeforging resolves to nothing and is
kept, and anything the table has never heard of is kept for the same reason `stillHeld` keeps it.
Guarded, as above, on the sheet being non-empty.

**No exception list is needed for that, and one would be worse.** Alberto proposed naming
runeforging outright - *aggiungiamo l'eccezione e storia finita*. Checked: `Runeforging` is in
neither `SkillLines.lua` nor the generator's inputs, so `SkillLineFor` answers nothing for it and
the rule above already keeps it, without it being named. A hand list of one is a list that is
wrong the first time a class or an expansion adds a second.

**And the second half of his proposal needs nothing at all.** He asked that professions *without*
recipes - herbalism was his example - also be forgotten, or an unlearnt one would go on being
listed under Overview and in the professions page's grey line. Read rather than assumed:
`meta.skills` is built at `Scanners/Professions.lua:818` from the freshly read sheet alone, with
nothing carried over from what was there before, so an unlearnt herbalism leaves it at the next
scan and both of those screens lose it with it. Nothing accumulates on that side; only the
payload does, and only for professions that have a window to accumulate from.

The unpruned payload is wrong for two readers that walk it **without asking whether the member
still has the skill**:

- `Recipes.lua:328`, the crafters block: *who can make this*, on an item's tooltip
- `Recipes.lua:592`, the whole-family recipe search

So Family goes on saying a character can make things they can no longer make, on the two screens
whose whole job is answering that question.

**With one tell, and it is not a good one.** The rank in that block is read from meta -
`rank = (meta.skills or {})[profession] and meta.skills[profession].rank` - so an unlearned
profession lists the member with **no rank at all**, which is exactly how a member whose rank was
never read appears. The two cases are indistinguishable on screen.

**It never corrects itself**, short of re-learning the profession or forgetting the member.

**What closing it would take.** Both walks already have `meta` in hand; each needs to skip a
profession the member's skills no longer hold. The one subtlety is the key: a record written
before professions had ids is filed under a word, so the test has to resolve it the way
`Guild.lua:820` already does - `type(id) == "number" and id or Family:SkillLineFor(id)` - or an
old record would be pruned from the search for having the wrong kind of key, which is a worse
fault than the one being fixed.

**Built 2026-09-06.** `stillHeld(meta, profession)` in `Recipes.lua`, and both walks pass their
recipe list through it. Both sides of the key are resolved through `SkillLineFor` before
comparing, and the answer is **yes wherever the question cannot be put** (§2.2): a member with no
skills recorded is one nobody has read rather than one who has unlearnt everything, and a key no
shipped table knows cannot be judged either way.

**Six mutations, and two of them caught nothing at first.** The two word-against-id checks had the
same kind of key on both sides, so the first branch answered and the resolution below it was
never reached - they passed with it mutated away. Rewritten to cross it in one direction each,
plus a third where the word resolves to a trade the member does *not* have, which is what pins
that the word is resolved rather than merely tolerated.

### What this reaches, and what it does not

**Ours, on our own screens.** `KnowersOf` and `Crafters` - the two that feed an item tooltip's
*can be made by* - walk `Database:Members()` and nothing else, so they are about our own family.
`Search` walks ours **and our siblings**, which is the population every whole-family list uses.

**The guild stops being told.** The share grid is built from `meta.skills` (`Guild.lua:815`), so
an unlearned profession stops being offered; the next announcement carries a character entry
without it, the receiver replaces that entry wholesale, and the walk right after drops any recipe
list held for a profession no longer offered - *a withdrawn profession must stop being answerable
the moment its owner says so*, which is already written there.

**A linked family is a different mechanism with the same outcome.** What crosses is the whole
`professions` payload, and the payload is never pruned - so the stale list **does** still cross
the wire. It stops being shown because the same category carries `skills` in meta, and the reader
runs `stillHeld` against their borrowed copy. The guild *stops sending*; a link *goes on sending*
and the reader *stops believing*. Both end in the reference disappearing; only one of them stops
spending bytes on it.
---

## 30. The prune, as built — DONE 2026-09-06

**Where.** In `Scanners/Professions.lua`, beside the older prune that drops a profession's
name-shaped key once it has an id - the two read as one idea: drop what no longer belongs. It is
in the scan that reads the **whole** skill sheet, never in the recipe reader, which is told about
one window and nothing about the others.

**The rule.** A stored profession is dropped when the sheet was read at all, the profession is
absent from it, and `onSheet` says the sheet has carried it before.

**`onSheet` is the half the first version got wrong**, and the harness caught it inside a minute.
A profession can reach the record from its **window** rather than from the sheet: a death
knight's runeforging is *a window full of things they can make and no skill anywhere*, and the
scan injects such a thing into its own skill list from what the window reported, precisely
because no sheet will ever list it. At the next scan with that window shut it is missing - and
the first rule read that as an unlearn and deleted it. Something that has never been on a sheet
cannot be missed from one.

**Rogue poisons were named as a second example of that, in this file and in the scanner, and it
was wrong.** Alberto sent the Skills tab of an Era rogue on 2026-09-06: *Class Skills* -
Assassination, Combat, **Lockpicking**, **Poisons**, Subtlety - sits on the same list as
*Professions* and *Secondary Skills*, and that list is what the scanner reads. So poisons comes
off the sheet like anything else. Whether runeforging is the same on Mists is unconfirmed and he
has a death knight to look with.

**The rule did not care, and that is the property worth keeping.** `onSheet` records what a
client's sheet actually said, so it is right about poisons whichever of us was right about them,
and it will be right about runeforging without anybody having to settle it first.

**And they cannot be unlearned anyway**, which Alberto pointed out and which closes the worry
underneath the question: a skill that can never leave the sheet can never be read as having left
it, so the prune cannot reach lockpicking or poisons however the marking works out. Burning
Crusade is the same as Era - he checked. See *What the skill sheet actually holds* in
[`DATASOURCES.md`](DATASOURCES.md).

**And runeforging is confirmed**, from his own Mists death knight: Mists has no skill sheet at
all, its *Professions* page does not list runeforging, and the spellbook carries it as a passive
present in every branch. So the window branch this whole rule was written around has a real
client, and `onSheet` keeps runeforging safe without anybody naming it.

The mark is set once and never unset, which is not decoration: a scan whose sheet could not be
read at all, with that profession's own window open, would otherwise clear it - and one bad read
would disable the rule for that profession for ever.

**Six mutations, and the first pass was worth less than it looked.** Three of them killed the
harness rather than reddening a check - a pruned record made a fixture two thousand lines away
index a nil - which reads as an infrastructure fault rather than as a finding, the same lesson as
the loop that once hung the run. That fixture now says what went wrong. And two checks were
weak: the §2.2 guard passed with the guard removed, because a scan with no recipes gives up long
before reaching it, so it is exercised with a window open now; and the remembered mark was pinned
by nothing until the bad-read case above was written down as a check.
---

## 31. Every grant re-sends everything, and the wire is 2 KB a second — DONE 2026-09-06

**Reported by Alberto on 2026-09-06**, from linking with the family aliased *Serena* the day
before: she ticked her columns quickly, and on his side the marks took *"a good minute or two"* to
appear, arriving in bursts — one, then another, then ten at once, then a pause.

**Measured 2026-09-06, and it is exactly what the code does.**

- `Comm.lua` drains its queue at `PER_TICK = 2` every `TICK = 0.2` — **ten messages a second** —
  and `CHUNK = 200` bytes fit in each. So the wire is **2 KB a second**, deliberately: the comment
  there says ten a second is the rate the community's throttling library settled on and it is not
  worth being cleverer.
- `Wide:Grant` calls `grantsChanged`, which calls `ExchangeWith` — **one whole exchange per
  checkbox**. `Wide:GrantMany` exists so that a column is one exchange instead of eleven, and its
  comment says why.
- But **an exchange sends the data, not the decision**. `ExchangeWith` sends `self:Offering(link)`,
  which is `offering()` for every granted member — their bags, equipment, professions, quests,
  mail, auctions, reputations, money, currencies. What actually changed when a box is ticked is
  one flag.

So thirteen category columns are thirteen full transfers of everything granted so far, each one
larger than the last. At 2 KB a second a 20 KB offering is ten seconds on its own.

**And the burstiness is the reassembly, not the network.** `Comm.lua` completes a transfer only
when the last chunk lands — `if entry.have == entry.total then complete(...)` — so nothing appears
while a payload trickles in at ten messages a second, and then the whole of it appears at once.
One tick, a pause, ten in a flash: that is a small payload, then a large one arriving whole.

**The waiting half is built, 2026-09-06.** Alberto's decision, and it made the entry below mostly
unnecessary: knowing a friend is mid-click is something he can live without, and not packaging
anything while they are still clicking is worth a three-second wait. So `grantsChanged` defers
through `Family:After`, which restarts its delay under the same key rather than queueing - a
debounce that was already in the codebase. Fourteen columns are one transfer now instead of
fourteen, and no protocol changed, so nothing an older Family has to ignore.

The second question answered itself: the withdrawal promise survives, because it still goes with
nobody pressing Update. Three seconds later is still a promise.

**What is left, and it is smaller than it was.** The transfer that does go still carries the whole
offering rather than the flag that changed, so the *first* time a family grants a lot of members
it is still every record on the wire at 2 KB a second. That is the shape below, and it is now a
question of how big one exchange is rather than how many there are.

**And built the same day, once the premise above was measured and found wrong.** This entry said
the fix was "a protocol addition and has to be readable by a Family that has never heard of it".
It is not. `onData` **merges** `members` and forgets on `offering` — it has done since it was
written — so a partial `members` is already correct on every client in existence. Nothing new goes
on the wire; what changed is how much of the old thing does.

Each side now keeps a mark per member in the link, on disk, and carries only the members whose
records have moved since it last sent them. The `offering` list is still sent whole, always: it is
a list of keys, it costs nothing, and it is what keeps *unchanged* and *withdrawn* two different
sentences. A grant settling also stops sending `want`, so a decision about our own flags no longer
makes the other side reply with their entire offering.

*Update now* sends everything, because that is the button somebody presses when a thing looks
wrong. A link made or remade forgets its marks rather than forcing a full send, which says the
true thing: we do not know what they hold.

---

## 32. The possessions search repeated the item on every line, and put the count in its name — DONE 2026-09-06

**Reported 2026-09-06** from play, with a screenshot of *Possessions / Whole family* searching
`bronze`, in two parts.

**The number read as part of the name.** The item column drew `Bronze Bar 209`, and that 209 is
not a fact about the item - it is how many *that line's* character holds. Alberto: *it took me a
sec to understand what the numbers after the item meant.* He named the fix himself and named the
precedent for it: put the total at the head of the right-hand column, in front of the breakdown,
`209 (62 bags, 147 bank)` - *exactly as it happens on the tooltip after all*.

**And the item was written five times for five holders.** *Why didn't we adopt a consolidated
left column model, like the format used for Whole Fam Reputations search? On the left column
Bronze Bar only once, on the central column the list of all having some, and on the right the
quantities each. Chars having the product should be listed from the one owning the highest amount
down.*

**Why it was not, read rather than recalled.** Entry 13 above is where these rows got their
present shape, and it never considered the question: the panel began as a set of bags, the
whole-family search was bolted on as a flat list, and the ordering slice added a sort bar over
that flat list without touching how it was drawn. The order captions have been describing blocks
since the day they were written - *by item, and under each of them whoever has the most* - and the
drawing never caught up with them.

**Built the same day.** The sorted list is cut into runs sharing the order's group key, and the
value that made the run is written on its first line only. The columns keep their meanings
whichever order is on - item, then who, then how many and where - so grouping only stops a column
repeating itself, rather than swapping what the columns hold. Five holders are drawn and the rest
fold behind *and %d more*, which is the reputations list's own mechanism.

**Three, and it was written as five first.** The reasoning for five was that the item tooltip
names five holders and a panel should not hide what a tooltip already says. Reported the same day
with a screenshot of a four-holder block and a five-holder block both refusing to fold: *it fails
to implement the "and n more" system above 3 item holders.* Three is `FACTION_PEOPLE` in
`Character.lua`, which is the list this shape was asked for by - the precedent that matters is the
panel he pointed at, not a tooltip that answers about one item at a time.

**And the block's own first line opens and closes it**, which is the other half of the same
comparison and arrived the moment the fold started working: *on the Reputations panel, collapsing
an expanded list happens both by clicking on fewer OR by clicking on the first element of the
list.* The first line and the fold line, and nothing between them - a holder's own line collapsing
the block under it would be a surprise, and lighting every line of a block says every line does
something. That last part was proved by nothing until a check was written for it: the mutation
that hands the click to every line of the block passed everything.

**Grouped on the key and never on the word**, because two characters of one name on two realms are
two characters (§2.1) and two items can share a name. The item's id joins its name in the order
for the same reason: without it, two items sharing a word interleave by how many are held and each
comes out as four or five blocks under one heading.

**And the sentence in the right-hand column is now the tooltip's own**, moved to `UI:HeldWhere` in
`Window.lua` and called by both. The panel had its own copy of the same four phrases; one question
should have one sentence wherever it is asked.

*The "How many" order groups nothing, deliberately: "most first, wherever in the family they
happen to be" has no block to head, so every line there says all three things.*

Twenty-one checks, fourteen mutations, all reddening - and three only after the check they were
aimed at was rewritten. The first grouped the key and the column under one literal, so a mutation
of the key silently turned the column off and reddened the wrong thing; the second tried to prove
the id in the order by looking for a block holding two items, which cannot happen because blocks
are cut on the id - what the id buys is that one item is **one** block, and counting headings is
what says so.

---

### CTRL stops swapping a recipe row after the window loses focus — ANSWERED 2026-09-06, nothing to build

**Reported 2026-09-06** from play: *sometimes the CTRL trick stops working, but I'll be damned if
I can understand what makes that happen.* Alberto found the conditions himself, which is the whole
of why this took one probe instead of five: WoW windowed on one screen, something clicked on a
second screen, then back over a recipe row **without clicking**. Tooltips still appear and CTRL
does nothing. Clicking anywhere in the Family window wakes it. Clicking another application on the
*same* screen never breaks it - because getting back to WoW from there means clicking WoW.

**The measurement.** A probe recording one sample a second, the first letter `IsControlKeyDown()`
and the second whether the modifier watcher was shown:

`17 .. .. .. .W .W .W .W .W .W .W .W .. .. .W .. .. C.`

Seventeen samples in seventeen seconds, so the client runs scripts perfectly well unfocused - the
watcher is not asleep and `OnUpdate` is not throttled. The eight consecutive `.W` are the seconds
he held CTRL on a row: **awake, on a row, and the client saying no key was down.** The final `C.`
is the same probe seeing CTRL the instant the window had focus back.

**So the key never reaches the game.** `IsControlKeyDown` is the only source there is, and it
answers about what the client was given. Nothing in Family can read a key the client never
received, and nothing can work around it either: even if the window could be asked whether it has
focus, that would not say whether a key is being held.

*Two things worth keeping from this. The swap lives in exactly one place -
`Family_UI/Professions.lua:706`, the recipe rows - and my first instruction said "hover a quest or
item row", which was wrong and Alberto corrected it. And the first probe printed nothing at all,
not even before the window lost focus, because a fault inside an `OnUpdate` is silent while
`scriptErrors` is off, which is the default. A probe that does not announce itself cannot be told
from a probe that found nothing.*

---

## 33. A sibling who can make it is on the panel and not on the tooltip — DONE 2026-09-06

**Reported 2026-09-06** with two screenshots of Professions / Whole family. The row for *Dry Pork
Ribs* read `Eccebombo 359, Rolando of Serena 125   guild Rolando`; the tooltip for the same recipe
said *Can make it 2*, naming Eccebombo and the guild's Rolando and not the Wide Family one.
*Same for another profession. Same also for professions not shared via guild* - so it was not the
guild half crowding anybody out.

**And the possessions half of that same tooltip was right the whole time**, which Alberto pointed
out and which is the useful half of the report: *tooltips do regularly show siblings' possessions,
only the "can make" list is lacking.* One tooltip, two sources - `Family/Index.lua`, which has
answered for borrowed keys since linking was built, and `Family/Recipes.lua`, which had not.

**The cause.** `Recipes:KnowersOf` and `Recipes:Crafters` both walked `Database:Members()`, which
has never heard of a borrowed key. `Recipes:Search` in the same file was fixed on 2026-09-05 for
exactly this, with a comment naming L-052 - so the file had one reader answering for everybody
and two answering for half, and nothing said so.

**Fixed with one gatherer rather than three.** `everybody()` returns our own members and then the
siblings a link has shared, and all three readers call it. The 2026-09-05 fix put its gathering
inline beside a comment about the body below being too long to have two copies of; the gathering
was the part that needed one copy. `familyName` rides on the result the same way it already did
out of `Search`, and the tooltip says *Baker of Baker-Thunderstrike* through one `whose()` helper
that the possessions block now shares - it had been spelling the same sentence out itself.

**The grep in L-052 was the wrong grep**, and that is the lesson this adds: it looked for
`Family.Database:` inside `addons/Family_UI/`, and all three of these are in `addons/Family/`.
The rule is not about which addon a reader lives in - it is that any reader answering about *the
family* has to be asked which family it means.

*Not swept further, deliberately.* `Database:Members()` has thirty-odd call sites and most are
right: scanners, the broker asking about the character being played, guild sharing, which is about
our own characters by definition. `Family/Cooldowns.lua:334` is the one that looks worth a reading
on the same grounds, and it is written here rather than changed on a hunch.

Nine checks, four mutations, all reddening.

**Confirmed in play 2026-09-06.** *Herb Baked Egg* on Eccebombo's cooking list now reads *Can make
it 4* - Eccebombo at 359, Rolando of Serena at 125, Spazzacamino of Serena at 9, and the guild's
Rolando - so both siblings arrive and both are named with the family they belong to, which is the
half that stops a rank against a name reading as somebody to log into.

---

## 34. A sibling's crafting cooldown has a row and no column — DONE 2026-09-06

**Reported 2026-09-06**, hours after entry 33 and the same class again: *Malachia is an alchemist,
but does not show ready for the transmute (it is, indeed!).* A screenshot of Summary / Crafting
with Malachia listed under **Serena Thunderstrike (2)** and every cell on her row blank, while
Rolando one line above her showed a salt shaker ready.

**Both halves of the set were right on their own.** The set narrows itself with
`only = function(meta) return #Family.Cooldowns:Crafting(meta) > 0 end`, which is asked of each
member's meta and sees a sibling perfectly well - so she was listed, which is the panel saying she
has one. `craftingKinds` walked `Database:Members()`, so no column was ever built for a cooldown
only she has. The cell function and the sort beside it were fine: both take a meta.

**And a blank cell here already means something else.** The caption under this set says *blank
means Family has not seen that member's, which is not the same as nought* - so a member with a row
and no column is drawn exactly like a member nobody has watched. Third time in one day that a
half-blind reader produced the careful answer's own words.

**The neighbour had it too, unreported.** `currenciesHeld` is the same line of code one function
up: a currency only a sibling holds had no column either. Both now read one `everyMeta()` -
our own members, then the siblings a link shares.

**Not the totals.** `gather` deliberately leaves siblings out of the money and bag-slot figures,
because that line says what *this* family has. What a column is ordered by is a different question:
both readers order columns by how many hold a thing, and that should count everybody drawn under
them.

*And this is the entry 33 note coming due.* That entry wrote down `Family/Cooldowns.lua:334` as
worth a reading on these grounds. It was the wrong line - `Cooldowns:Ready()`, the login message,
which is about our own characters by design - and the right one was three functions away in the
summary. The note was still what made this quick.

Four checks, one mutation, reddening both column checks.

---

## 35. A shared timer headed by whichever recipe Family happened to watch — DONE 2026-09-06

**Reported 2026-09-06**, from the Crafting set: *Alchemy cooldowns should all be tagged "Alchemy".
Or do they?* A column headed `Transmute: Fir...` over a linked family's alchemist.

**They did not, and the rule was deliberate.** `Cooldowns:Crafting` groups a member's timed
recipes by profession and by the moment they come back, then heads a group of one with the
recipe's name and a group of several with the profession's - *"Transmute: Arcanite is a lie about
the other four"*. Malachia had exactly one transmute recorded, so she got its name.

**The count is a proxy for "these share a timer", and it fails precisely where it matters.**
Recipes of one profession carrying the same `readyAt` really are on one timer - that is what
sharing *is* - but once they are ready there is no `readyAt` to compare, and every ready recipe
looks like every other. So the inference works for an alchemist caught mid-transmute and not for
one whose timer has come back, which is the moment somebody reads this panel.

**Answered from the client's own tables instead**, which turned out to be already measured and
already written down: `SpellCooldowns` distinguishes `RecoveryTime` from `CategoryRecoveryTime`,
and `DATASOURCES.md` has said since 2026-09-01 that the second *is* the distinction players
describe as all the transmutes sharing one cooldown. The generator collapsed the two with a
`max()`; it now keeps which one answered and emits a `shared` lane of skill lines.

**And that beats the hand-written table this entry was going to be.** Alberto chose *teach Family
that alchemy's transmutes share one timer* out of three options, and the sourced version covers a
case the hand-written one would have got wrong on his own screen: Enchanting's Void Sphere and
Prismatic Sphere are one timer on the Burning Crusade and on Mists, and neither exists on Era. So
`Prismatic Sphere` becomes `Enchanting` there, correctly - it was a lie about Void Sphere - while
Jewelcrafting's Brilliant Glass keeps its own name, because its timer really is its own.

*Counting still decides for anything the table has never heard of, which is what watching was
always for.*

Two fixtures had to change and both were reading the old rule by accident: the login notice's used
`profession = 170 + index`, which made its first timer Alchemy, and the Salt Shaker block sat on
the same member. They now use professions whose timers are their own, and say why.

Five checks, four mutations, all reddening - one of them on the generator, regenerated from the
cache to prove the lane comes out of the data and not out of the Lua.

---

## 36. The login notice tells you about everybody but yourself — DONE 2026-09-06

**Reported 2026-09-06** with a screenshot of the login line reading *crafting cooldowns ready:* and
naming Uga alone, while Eccebombo - the character being reloaded on - had one ready too.

**Working as written.** `UI:CooldownNotice` skipped `Family:CurrentMember()`, with a comment
saying a transmute you can cast is already on your own action bar.

**And the rule was wrong, which is Alberto's call**: *when you log in, it makes a lot of sense to
be notified that YOU, first of all, have something to do.* The one character you can act on
without logging out is the one most worth naming, and a notice that lists everybody except the
person reading it is a notice that has to be explained rather than read.

**Two places, not one.** `WarmCooldownNames` had the same exclusion for the same reason - it asks
the client for the item names this line is about to print, and an item's name is a fact about the
session rather than about the account. Left alone, your own salt shaker would have been announced
as *Item #15846*.

*The check for that half counts what the warm-up covers rather than watching for a request going
out.* The first version watched, and went green for the wrong reason: that item's name had been
learned by an earlier block in the same file and was still in the session cache, so `Names:Item`
answered without asking the client anything.

Two checks changed, one added, two mutations, both reddening.

---

### The two Malachias were the point — ANSWERED 2026-09-06, nothing to build

A probe listing every sibling came back with **Malachia** twice, one with a crafting cooldown and
one without, which looked like a duplicate record. It is not: *Serena has 2 Malachia - we made a
second one on another realm with the same name as the first one precisely as a test.* The summary
draws them under **Serena Spineshatter (1)** and **Serena Thunderstrike (6)**, two realm groups,
which is §2.1 doing its job. Written down because the same shape will look like a bug again.

---

## 37. Your own name over your own objectives — DONE 2026-09-06

**Reported 2026-09-06** with a screenshot of Nervina's Quests page: *why has the tooltip the
"mixed" progress presentation, typical of when we have an original in another language which we
are translating on the fly?*

**It is not a translation fallback and never was**, which is the first half of the answer. The
line Family asks the client for is `SetHyperlink("quest:2603:55")`, which draws the quest's
description and its requirement list and **carries no progress figures at all** - that is why the
client's half reads `- 1 x Extinguish the Brazier of Pain` with no numbers. The `1/1`, `0/1`
underneath come only from Family's record, and they appear in every language, for every member.

**What was wrong is the name over them.** The client writes *You are on this quest* above that
block whenever the player has the quest, so on any other member's page the name says whose the
numbers underneath actually are - two claims about two different characters, and nothing else
telling them apart. On the page about the character being played the two claims are the same
claim, and a name there reads as though something needed disambiguating.

So the name is dropped on that one page and kept everywhere else. **The whole-family view keeps
its name on every row**, deliberately: there each row is a different character and the name is
what tells them apart, so dropping it from one row would make that row the ambiguous one.

*The check for the other half had to move who is being played.* The panel follows the played
character unless somebody has picked by hand, so stubbing that alone moved the page with it and
the branch was never reached. The member is chosen through the picker - which is what `chosen` is
for - and the played character is then moved out from under it.

Two checks changed, three added, two mutations, both reddening.

---

## 38. The Crafting set, turned on its side — DONE 2026-09-06

**Asked for 2026-09-06**, out of a question about whether a fifth column would fit. It would not:
`floor((714 - 130) / 120)` is **four**, and the fifth was dropped with a line saying so.

**And the answer was not more room.** Alberto's: *if really the different cloths are separate CDs
then we need to treat them as separate columns, as one might have many alts, of which n
Spellcloth tailors, m Mooncloth tailors, k Shadoweave tailors. All this tells us to transpose the
matrix.* The Burning Crusade's three tailoring cloths are three separate timers - measured out of
the cached `SpellCooldowns`, where tailoring's three carry `RecoveryTime` and not the category
timer alchemy's and enchanting's do - so a family really can hold three of them at once, and any
design where real answers compete for four slots is wrong at the root rather than short of pixels.

**So: a block per timer.** The timer on the left written once, its crafters underneath, and *ready*
or the time left on the right. Three crafters and then *and %d more*, which is the reputations
list's fold and the possessions search's - three panels, one fold, and a reader who learns it once.
The block's own first line opens and closes it, as on both of those.

**Crafters are ordered by readiness**, ready first and then whoever comes back soonest, which is
the order somebody deciding who to log into is reading in. Asked for in those words.

**And the timer's own line says how many of them are ready**, in the same green the right-hand
column says it in. Asked for from play once the fold existed, and the reason is the fold: three
names showing and no way to tell whether the fourth was ready or four days out. Only where there
is at least one - *0 ready* is a row saying nothing.

**What it cost elsewhere, all of it written down rather than worked around:**

- `columnsOf` gained a `whole` flag. Every other set is a row per member, so the member column is
  put in front of whatever the set builds; this one is a row per *crafter of one timer*, so it
  brings its own first column.
- The row's click handler refused anything without a member key, which made the fold line inert.
  Left-click now uses `opens` whether or not there is a member; removing one still needs it.
- **A sibling had been named by the realm and family headings the grid was drawn under**, and
  those go with the grid. The line names them itself now, in the string every other panel uses.
- The caption lost its *blank means Family has not seen that member's* clause, which was true of
  a grid and is not true of a list where every row carries a value, and its *N more not shown*
  clause, which counted columns that no longer compete. New string in five languages; the old one
  removed from four.
- **Lua's sixty-upvalue ceiling, for the third time in this file.** The draw went over it twice
  while this was being written. `openCrafting` and the fold cap live on `UI`, and the clipping the
  label needs is reached through `UI:Shortened` rather than as a seventh new local.

*And one fixture fault worth keeping: `readyAt = index <= 2 and nil or when` is the Lua and/or
trap - `true and nil` is nil, so that expression is `when` for every member, and the first draft
of the ready-count check was measuring five running alchemists and asking why none were ready.*

Eight checks, six mutations, all reddening. Six existing checks moved from columns to blocks.

**Confirmed in play 2026-09-06** - *love it.* Four timers as four blocks: Salt Shaker with Rolando
of Serena ready above Ocio at 1d 11h, then Alchemy, Brilliant Glass and Enchanting each with their
one crafter, every block carrying its *1 ready*. Two of the four crafters are a linked family's
and are named as such on their own line, which is the half the grid's headings used to carry.

**And on Classic Era the same day**, on a family of thirty: Alchemy with three crafters all ready
and its *3 ready* beside it, then Salt Shaker with two and Mooncloth with one, both of those
carrying no count at all because none of theirs are back yet - which is the *0 ready is a row
saying nothing* rule, proved by a mutation and now seen. Alchemy's three fit without folding,
three being the cap rather than the trigger.


---

## 41. What the `have` list costs on a real client

**Measured 2026-09-12, and the measurement was of an empty list.** `/family widecost` against
Serena: *0 marks held of theirs, 116 bytes on the wire, 85 bytes before compression* - the
compressed form larger than the raw one, which is what deflate and a printable encoding do to
nearly nothing. The list was empty because **marking had never worked** (L-090): no member was
ever marked, so no mark ever travelled with one, so there was never anything to hand back. The
question this entry asks can only be answered once both sides run the fix and have exchanged at
least once. It stays open, with the probe now in place to answer it in one line.

**And the first real reading, the same evening**, once both sides ran the fix: *5 marks held of
theirs, 236 bytes on the wire, 264 bytes before compression*. About 53 bytes a member serialised,
and deflate saving a tenth - which is what it does to a few hundred bytes and says little about
what it does to eleven thousand. The question needs a link with a large family behind it.

**A second reading, 2026-09-13, from Serena's side** of the same link with Alberto offline: *30
marks held of theirs, 727 bytes on the wire, 1.1 KB before compression*. Two points now: 5 marks
at 236 bytes and 30 at 727, so about **20 bytes on the wire for each member held**, and deflate
saving about a third once the list is long enough to repeat itself. Carried straight on - which a
list of similar strings should at least match - two hundred and ten members is about 4 KB, a
couple of seconds at the rate `Comm` sends. Still arithmetic past the largest list read, so the
entry stays open for a reading on a family that size; it no longer looks like a cost to design
around.



**Asked:** 2026-09-08, by this session rather than by a player, as the one loose end of the
transfer work done the same day.

**Today:** every `want` carries `have` - one entry per member of theirs this side holds, each a
member key and the short mark that member arrived with. That is what makes an interrupted
transfer resume rather than restart, and what stops either side's bookkeeping from having to be
right (`docs/WIDE-TRANSFER.md` §4). It is sent at every exchange, and there is one at every login
of either side.

**What is counted, and what is not.** A member key is about twenty characters and a mark is ten,
so two hundred and ten members is about 6.5 KB before compression - counted, not estimated - which
at 2.3 KB a second is at most three seconds of wire. What it compresses to has **not** been
measured: a list of similar strings compresses well and this is the best case for deflate, so the
real figure is expected to be a fraction of that, and expected is not measured. The `want` also
goes at level 5 rather than the bulk level 1, because it is not sent through the batching path.

**The probe:** on a live client with a large link, time an exchange with `/family widetime` before
and after, and read the message count off `Comm:Pending()` while the `want` is going out. Three
seconds a login against a whole family resent is not a trade worth reversing; three seconds a login
against nothing is, and only the reading says which it is.

**The cheaper form, if it turns out to be wanted:** a fold of the whole `have` set sent first, with
the list itself sent only when the fold differs from the one the other side last acknowledged. It
costs a round trip to save a few kilobytes, which is why it is not built now - the round trip is
the thing this whole feature is short of.

---

## 42. Which ways of ending a session write the saved variables

**Asked:** 2026-09-09, by Alberto, reading `WIDE-TRANSFER.md` §5 — *quali morti le scrivano non
è stato misurato qui*. Fair: it is written there as an unknown, and it is one of the few
unknowns in this repository that costs nothing to settle.

**Why it is worth settling, and it is not the marks.** If a hard kill loses the session's saved
variables it loses far more than Wide Family's bookkeeping: it loses **everything scanned since
the last save** - the bags opened, the quests turned in, the money spent, the recipes learned.
The marks are the least of it, and they are the part that repairs itself (a mark rolled back
resends a member the other side already had, which is the safe direction, and the `have` list
corrects it anyway). So the answer changes no code. It changes what `MANUAL.md` can honestly
tell a player about closing the game, and that is worth a paragraph.

**It does not need the game's cooperation.** The file is on disk and its content and modified
time are both readable from outside, which makes this the rare question that can be answered
without asking the client anything.

**The probe.** For each client, the file is

    <client>\WTF\Account\<ACCOUNT>\SavedVariables\Family.lua

- `C:\World of Warcraft Classic\World of Warcraft\_classic_era_\`
- `C:\World of Warcraft Classic\World of Warcraft\_anniversary_\`
- `D:\World of Warcraft\_classic_\`

In game, stamp the table with something that cannot already be in it, and note the wall clock:

    /run FamilyDB.probe = date() print(FamilyDB.probe)

Then end the session **one way**, and before starting the game again read the file:

    powershell -Command "Get-Item '<path>' | Select LastWriteTime; Select-String -Path '<path>' -Pattern 'probe'"

Reading it **before restarting** is the whole method: the client loads the old file at launch and
writes it again at the next logout, so a game that has been restarted answers about the restart
rather than about the kill.

Six endings, each with a fresh stamp: `/reload`, logout to character select, Exit Game from the
menu, alt-F4 on the window, End Task, and a disconnect forced by disabling the network adapter.
The last of those is the one that matters most - a disconnect is common where alt-F4 is not - and
it is the one whose answer is least guessable, because the client returns to the character screen
on its own and may well save on the way.

`Family.lua.bak` sits beside the file and is the previous save; read both, because a `.bak`
holding the stamp and a `.lua` that does not is itself an answer.

---

## 43. A prompt acknowledgement instead of a lazy one — DONE 2026-09-09

**Asked:** 2026-09-09, by Alberto, as *e che dobbiamo fare per garantirlo* about delivery.

**Today, and it is further along than it sounds.** The addon channel acknowledges nothing
(§11.1), so Family built its own acknowledgement on 2026-09-08 - it is just a lazy one. `have`,
the list of marks a `want` carries, is a cumulative acknowledgement of everything the other side
holds: anything not in it is sent again. That already makes delivery **eventually** certain for
any pair who both run Family and are eventually online together, which is the strongest promise
anything here can make. What is missing is not certainty. It is *promptness* and *honesty*:

- The reconciliation happens at the **next exchange** - the next login, or *Update now*. Inside
  one long transfer, nothing is confirmed and nothing is retried.
- The panel says *sent*, meaning queued and taken by the client. It cannot say *arrived*, so a
  transfer that vanished looks exactly like one that worked.
- Backlog 39's escape hatch has no signal to act on: a count that sits still is the only symptom
  a stalled transfer has.

**What it would take.** One short message, `got`, sent by the receiver after each `data` batch,
naming the marks it stored. Then: the sender knows within a second or two, retries the unacked
batches a bounded number of times instead of waiting for the next login, and the panel can say
*183 of 210 confirmed* rather than *sent*. The cost is one small message per batch - eighteen for
two hundred and ten members, against the hundreds the batches themselves take - so it is
arithmetically free.

**What it still would not guarantee**, and this is why the framing matters more than the feature:
that their client is running, that the server carries the whisper, or that they do not quit
halfway. Prompt is not the same as certain, and no design here reaches certain.

**A protocol change inside §6**, so it is Alberto's to take rather than mine. It is backward
compatible in the usual shape - a Family too old to send `got` is simply never acknowledged, and
falls back to the `have` reconciliation it already understands.


**BUILT 2026-09-09**, as the acknowledgement and not the retry.

A side that stores a batch answers with `got`, carrying the marks of what it stored - the marks
and not the keys, because a member is sent again when its record moves and a key alone would
confirm the copy they hold rather than the copy they just sent. Nothing is answered for where
there is nothing to confirm by: the offering-only message a grant settling sends carries no
members, and so does a Family too old to put marks on them.

**From then on a mark means their disk has it**, where before it meant our client took it - the
strongest thing observable on a channel that confirms nothing (§11.1), and now not the only thing.
A batch handed over and never acknowledged stays unmarked and is offered again by the next
exchange, which is the repair happening by itself rather than by the `have` list catching it.

**Learned, not declared.** `link.acks` is set the first time a `got` arrives from that link, and
until then the delivery-marking every version has relied on carries on exactly as before. An older
Family sends no `got`, nothing is asked of it, and nothing breaks. That is the only shape a
protocol change inside §6 may take.

**And the panel says it**: *%d of %d confirmed* on the link's own line, drawn only where they
answer - against a Family that does not, what this side records is what its own client took, and
printing that as *confirmed* would be the guess the whole thing exists to stop.

**What was deliberately not built: the retry.** The entry proposed retrying unacked batches a
bounded number of times, and that is a second sender on a channel with no flow control - which is
exactly the amplification backlog 46 describes, reached from the other side. What is unconfirmed
is already offered again at the next exchange, so the retry buys promptness at the cost of the one
failure mode this feature keeps finding. Worth revisiting once 46 is built and there is somewhere
for a repeat to be coalesced.

Ten checks, seven mutations, all caught - including one that acknowledged an empty message, one
that took a mark that was not a string, and one that let the delivery mark first so that the
confirmation could do nothing and still pass.
---

## 44. Whether a link can cross factions

**Asked:** 2026-09-09, out of the same question. Reach was the one thing `WIDE-TRANSFER.md` §7
said was uncertain, and it named the wrong uncertainty.

**What was taken as settled, and is not (corrected 2026-09-13):** realm is a boundary after all -
Soulseeker and Pyrewood Village refuse each other's whispers, same faction, typed by hand too; see
specification §11.1 and backlog 73. The 1.0.0 pass that said otherwise did not record its realms.
The other measured failure in this area is a
different one: a character on a partner realm cannot **send** on the `GUILD` addon channel
(DATASOURCES, measured on Mists 2026-08-30), which is Guild share's opening and not a whisper.

**What is not measured anywhere in this repository: faction.** A whisper between Alliance and
Horde is refused by the server on these clients, and if that is so then a Wide Family link across
factions cannot work at all - and Family would report it as *none of their N characters are
online*, which is a sentence about them being offline when they are sitting there. §11 asks for
the opposite: say the boundary plainly rather than appearing broken.

**The probe:** two accounts, opposite factions, one realm - link them and press *Update now*.
Then read `/family guild test` for what the client answered to each send. Alberto has the two
accounts, which is why this is answerable at all.

**If it comes back refused**, the work is one sentence and where to put it: the panel says a link
cannot cross factions, and it says so when the link is asked for rather than after an update that
looks like it timed out.

---

## 45. *Update now* refuses for the whole queue, and says something untrue while it does — DONE 2026-09-09

**Asked:** 2026-09-09, by Alberto — *quando uno dei due esce durante il trasferimento il pulsante
update now resta grigio?* It does not go grey, deliberately, and that part is right. What it does
instead is worth fixing.

**Today.** The button never greys: a greyed control reads as broken, and §6 asks for progress
reported rather than a hang. It stays pressable and refuses with a sentence when `Comm:Pending()`
is above nought. Two things about that guard:

- **It counts the whole queue**, every link plus a guild announcement, and the sentence admits as
  much — *everything it has to send, not only this link*. But the clause after it does not:
  *what you are asking for is already on its way* is **untrue** for a link whose own share of the
  queue is empty and which is simply waiting behind somebody else's transfer. Fifteen linked
  families of 210 members keep the queue busy for about ninety minutes, and for all of it the
  button on every link says that.
- **It asks `Comm` and not `Wide`.** `Wide:Batching(familyID)` knows how many batches a link still
  has to post and nothing consults it, so a link with fifteen batches to come whose queue happens
  to be momentarily empty — which a small transfer manages between batches, though a large one
  never does — can be started a second time alongside the first.

**Recommended shape**, and it is small: refuse when *this link* has something in flight — its own
queued pieces (`Comm:PendingTo(target)`, which the queue can answer because every entry carries
its target) **or** a batching job (`Wide:Batching`). Otherwise do what was asked, and where the
queue is busy with other traffic, say what it is queued behind rather than refusing on somebody
else's behalf.

**Why it matters more than a wording fix.** `WIDE-TRANSFER.md` §7 names one genuine way a transfer
can jam — a channel that accepts everything and delivers nothing, where no refusal ever comes back
and so nothing is ever repaired. The escape hatch from that is exactly this button, because it is
the only caller that asks for `full`. An escape hatch that is unavailable for ninety minutes at a
stretch is the wrong escape hatch, and this is backlog 39's question with a concrete case attached
at last.

**Built 2026-09-09, as described.** `Comm:PendingTo(target)` counts one character's share of the
queue - through `fullKey`, because a bare name and the same name with its realm are one character
and two strings - and `Wide:InFlight(familyID)` adds that to `Wide:Batching`. Both halves are
needed and neither covers the other: a batching job only lives while batches are being *posted*,
one a second, so eighteen seconds for two hundred and ten members, and the queue then takes six
minutes to carry them. The button refuses only for its own link; where the queue is busy with
somebody else's traffic it does what was asked and says what it is queued behind. The link's
status line stopped printing everybody's number on every row and prints its own.

Nine checks, seven mutations, all caught. One of the mutations found something else: the old check
that the button *had not* said "Sent" was matching a string the panel never prints - the sentence
with its `%d` blanked, which is "Sent  member(s)" with two spaces - so it passed for the wrong
reason and would have gone on passing if the button had said "Sent" every time. Asserting the same
string present as well as absent is what caught it.

**And it opened backlog 46**, which is the same disease reached from the other side.

---

## 46. The other side's button can queue our transfer twice — DONE 2026-09-12

**Built 2026-09-12 in the shape written below.** A `want` that arrives while `Wide:InFlight` is
above nought takes its `have` marks at once and starts no job; the answer is made once, when the
link has nothing in flight, however many requests arrived meanwhile, and in full if any of them
was from a client too old to send a list. The drain is looked at every two seconds, since `Comm`
has no per-target callback for an empty queue. One edge is left, and it is small: on a link that
acknowledges, a batch taken by the client and not yet acknowledged when the queue empties is
offered again in the answer - the safe direction, and the next `got` repairs the marks either way.

**Found:** 2026-09-09, while building 45, and it is the same fault reached from the other end.

**What happens.** A is mid-transfer to B. B presses *Update now*, which sends a `want` carrying
B's `have`. A's `onWant` answers it by calling `postMembers`, which **replaces** `batching[id]`
with a fresh job - and the batches the old job had already put in `Comm`'s queue are still in
`Comm`'s queue. So A now has the remainder queued twice. Press again and it is three times.

The arithmetic is 45's: at 1.6 seconds a member, a press one minute into a transfer of two hundred
and ten members re-queues about 154 members while about 154 are still waiting. Nothing is
corrupted - the far side merges, and the marks are written on delivery either way - but the wait
doubles, and it doubles for the person who pressed the button to shorten it.

**45 did not create this and does not much worsen it.** B's guard counts what is queued *from B*,
and during an incoming transfer B has almost nothing outgoing - so B's button was already
available before today, under the old global guard, as soon as B's own small share had drained.

**Why the obvious fix is wrong.** Ignoring a `want` while a job is running would break the thing
`have` exists for: a side that comes back having lost data says so in exactly that message, and
being ignored for the length of a transfer means being ignored until the next login. The `want`
has to be honoured; what must not happen is a second copy of the same bytes.

**The shape that works** is to coalesce rather than to refuse: take the marks from `have` at once,
because they are free and they are the truth; start a new job only where none is in flight; and
where one is, note that a re-answer is due and make it once, when the queue for that character has
drained. `Wide:InFlight` - built for 45 - is the test for *in flight*, which is why this is
written down now rather than guessed at earlier.

**Worth doing after 43**, if 43 is done: a `got` acknowledgement makes *what have they actually
received* a fact rather than an inference, and this becomes a smaller question asked of a better
answer.

---

## 47. Turning automatic exchange back on begins nothing — DONE 2026-09-12

**Built 2026-09-12, on Alberto's word** - *fai il 46 e poi il 47* - which settles the question
below of whether it was his to allow. Switching from off to on sends the login's own `hello` to
each link at once; setting it on when it was already on sends nothing. `/family wide on` does not
announce, for the reason given below: that path asks for a reload, and the login after it does.

**Asked:** 2026-09-09, by Alberto, as the tail of three questions about what the switch does to a
transfer that is already incomplete. The first two answers were reassuring and this one is not.

**Today.** `Wide:SetAutoUpdate(true)` writes one flag and returns. Nothing is announced, nothing
is exchanged, and the next thing that acts on the switch is the next login announcement - ours or
theirs. So somebody who switched it off yesterday, switched it on today, and is looking at a
linked family whose records are two days old has done the thing that should fix it and watched
nothing happen. The panel does not lie to them - it says how old the records are - but the switch
reads as inert, which is how a working control comes to be reported as broken.

**What it would take:** the same announcement the login path already makes. One `hello` per link,
sent when the switch goes from off to on, which is a handful of small messages and is exactly what
the player just asked for by ticking it. Everything downstream already exists.

**Why it is not built yet.** It changes what leaves the machine in a circumstance where nothing
left it before, and that is Alberto's to say rather than mine - even where the circumstance is a
person deliberately ticking the box that means *talk to them*. There is also a smaller question
underneath it: whether the same should happen when Wide Family itself is switched on with
`/family wide on`, where the answer is probably no, because that path already asks for a reload.

---

## 48. A login against an offline family costs one whole exchange per character tried — DONE 2026-09-09

**Found in play 2026-09-09**, by Alberto, on the trial deploy — at login, with *Update now*
never pressed. Linked family *Serena*, seven characters, none online:

    wide: Spazzacamino-Thunderstrike is not online - trying Rolando-Thunderstrike
    wide: exchanged with Serena (15 offered, 15 sent, 0 unchanged, the last one was offline)
    wide: dropped 3 member(s) still to go to Rolando-Thunderstrike, and unmarked ...
    wide: Rolando-Thunderstrike is not online - trying Grella-Thunderstrike
    wide: exchanged with Serena (15 offered, 15 sent, 0 unchanged, the last one was offline)
    ... six times

**What is right about this** is everything except the cost. The login sends one `hello`; the
client refuses it; `Comm:OnAbsent` reads that as *one candidate eliminated rather than an answer*
and tries the next character, which is the design and is what a family being a person requires.
The unmarking lines are the 2026-09-08 work doing exactly its job, and `0 unchanged` on every
retry is that work visible: each abandoned transfer takes its marks back, so the next attempt
honestly offers everything again.

**What is wrong** is that the walk escalates. The login announced with a single message, and the
refusal of that single message starts a **full exchange** against the next name - offering built,
packed, batched, queued - and then the refusal of *that* starts another. Six characters tried is
six complete offerings assembled for a family that is not there.

Fifteen members made this invisible. Two hundred and ten would not: six offerings built and
packed at a login, with the first batch of each on the wire, for nobody. It is the login cost that
`sendingMark` was written to remove, arriving by a different door - and this repository told
Alberto on 2026-09-09 that a family which never comes back costs *one hello and one walk of their
characters*, which was written from the design and not from a log. It costs six exchanges.

**The fix, and it makes the walk consistent rather than clever:** carry the *intent* down the
walk. A walk that began with an announcement continues with announcements - one message per
candidate, and the moment one lands, the other side's `onHello` starts the exchange itself, which
is exactly what a login already relies on. A walk that began with *Update now* continues with
exchanges, because a person asked for one. `Wide` is the only place that knows which, so the flag
lives there and `Comm:OnAbsent` reads it.

**Cost of not doing it:** every login, for every linked family that is offline, times the number
of characters they have. For the two-account player who prompted all of this, that is every login.

**And *Update now* has the same shape**, confirmed in the same session. The press itself is one
exchange and that one is right - a person asked for it - but its refusal escalates into six more,
exactly as the login's announcement did. So the rule cannot simply be *announcements walk with
announcements*: the honest version is **probe, then commit**. The walk tries the next character
with a single `hello`; if no refusal comes back inside the window `Comm` already waits for its
canary, that character is there and the exchange follows. A family that is entirely offline then
costs one small message per character instead of one offering per character, whichever path
started the walk, and without depending on the other side's automatic-exchange switch.

**One sentence to fix while in there.** The button prints *Sent 15 member(s) and asked for theirs*
and then, three seconds later, *None of Serena's 7 characters are online*. Both are true - the
first means queued and taken by the client, which is all `Comm` can promise - and together they
read as a contradiction. It is the *sent* that is wrong to say so early rather than the second
line; backlog 43 is what would let the button say *sending* and then the truth.


**BUILT 2026-09-09.** A step of the walk is `probeNext`: one `hello`, and the exchange follows only
after that message has been given `Comm`'s own probation plus a moment to come back refused. Three
outcomes, all checked - **refused**, and the walk has already moved on without it; **answered**,
and their `onHello` has started an exchange whose `want` pulls our records out of us, so
committing on top would be a second copy of everything; **silence**, and the exchange this stood
in for follows. The first attempt is still whatever the caller asked for, so *Update now* sends a
real exchange to the first name and only its retries are probes.

*And a fault of my own worth keeping.* The first version asked `Comm:HeardFrom` for an **age** and
compared it against the wait, which answers *heard from recently* - also true of somebody heard
from two seconds before the probe went out, so the probe read its own setup as a reply to a
message it had not yet sent. `HeardFrom` now answers with the moment, and the caller compares two
readings of one clock: an order rather than an equality, and no float to be on the wrong side of.

---

## 49. Two characters of one name defeat the abandon, and the queue drains into the void — DONE 2026-09-09

**Found in the same log**, and it is the reason that login produced about a hundred and ten
refusals. *Serena* has two characters called **Malachia**, on Spineshatter and on Thunderstrike.

    wide: Malachia-Spineshatter is not online - trying Malachia-Thunderstrike
    wide: exchanged with Serena (15 offered, 15 sent, 0 unchanged, ...)
    comm: the client says Malachia is not playing, and 2 characters of that name were
          whispered - so marking none of them
    ... about a hundred more of those

**Why it happens.** The client complains about a **bare** name. `Comm` asks which character it
addressed under that name inside the fifteen-second window, finds two, and correctly refuses to
guess: two Rolandos on two realms can be played from two accounts at once, so marking both would
take an online character off the list. §2.2, and the guard is right.

But the early return that implements it happens **before** `Comm:AbandonTo`. So nothing is
abandoned, the canary expires after its second and a half, and the **entire** queued exchange
drains into a character who is not there - one server refusal per message. Fifteen members is
about fifty messages. Two hundred and ten would be about three thousand four hundred, over six
minutes, which is the shape of traffic backlog 40 warns about.

It ends by itself after fifteen seconds, when the first Malachia's entry ages out of the window,
the next complaint is unambiguous, and the walk finishes correctly with *none of Serena's 7
characters are online*. So it is expensive rather than broken.

**Why the obvious fixes are wrong.** Both amount to guessing which Malachia the complaint is
about, and **today's guard is protecting the case that works**: if the second Malachia is
*online*, no complaint about them ever arrives - only stragglers about the first, from messages
that had already left - and the ambiguity is what stops those stragglers being read as *the second
one is offline too*. Narrowing by *all but one are already known absent* reads exactly that
straggler as an answer, and would abandon a transfer to somebody who is there. Abandoning both
queues has the same fault with the same likelihood.

**The fix with no trade-off is to never create the ambiguity.** Do not whisper a second character
whose bare name matches one whispered inside the window - defer them, and come back when the
window has closed. The walk pauses for fifteen seconds on a family that has two same-named
characters, and nothing else changes: no guess, no attribution, and the complaint that arrives is
about exactly one character, which is the case every line of this code was written for.

Wants `Comm` to answer *is this name shadowed by another we have just whispered*, and `Wide` to
defer rather than declare when that is the only reason a walk ran out of candidates.

**And one cosmetic thing in the same log:** *comm: the client says Malachia is not playing, and we
asked* is printed **twice per complaint**. That line is written from the chat filter, and a filter
registered on `CHAT_MSG_SYSTEM` runs once per chat frame that shows system messages - so a second
frame doubles it. Not measured, and it is a debug line either way; the fix if it is that is to
narrate from the event handler, which runs once, rather than from the filter, which does not.


**BUILT 2026-09-09, as the deferral rather than as a guess.** `Comm:Shadowed(name)` answers
whether whispering that character would make the client's next complaint impossible to place, and
`reachableName` skips such a candidate and counts it separately. A walk that runs out of
candidates *only* because of that says nothing to the player and comes back when the window has
closed; `nobodyThere` has a sentence of its own for it, because **waiting** and **none of them is
online** are two different claims and §2.2 is about exactly that difference.

Seven mutations across the two entries, all caught - including one that shadows a character
against itself, which reddens twenty-six checks three hundred lines away and is the shape of
error this guard exists to avoid.

---

## 50. Pet training points, added up on the panel — DONE 2026-09-09

**Asked:** 2026-09-09, by Alberto, after confirming in play that Family now reads a pet ability's
training-point cost one summon at a time and remembers it. *For Ranghesante, which really has 77
of 350 left because it is a Burning Crusade pet, we ought to be able to say what each of its
abilities cost and see whether they add up to 350 − 77.*

**What exists.** Two readings of one character, and they already meet in the payload:

- the creature's **book**, read while it is out, gives every ability it holds by **spell id** with
  the rank word beside it (`Scanners/Pets.lua`);
- the **trainer's window** - a Craft window, recorded with the professions - gives each row's
  **cost in training points** and required pet level, by the same spell id
  (`Scanners/Professions.lua`, and DATASOURCES on the ids agreeing: 24500 out of the book, 24501
  and 27052 out of the window, one series);
- `GetPetTrainingPoints` gives **total and spent**, settled by a second pet: 350 and 273 for a
  creature whose window said 77 free.

`Pets:Training(payload)` puts them together and `/family pettp` prints the working - what each
ability costs where a price is known, how many could not be priced, and what the priced ones come
to. Built 2026-09-09; ten checks, four mutations, all caught.

**What is not known, and is why the panel half is not built.** Whether the trainer's window
prices a rank the creature **already holds**. DATASOURCES has the window pricing *what the
creature that is out can learn*, and a cat measured against every rank of Claw and nothing against
Bite, Gore, Charge or Growl - the families it does not belong to. Whether *can learn* includes
*is already on* is exactly the difference between the sum matching and the sum falling short by
whatever the creature already knew. Nobody has read it.

**So the reading comes first**, and it is a reading of data Alberto already has rather than a new
probe in the game: run `/family pettp` on the Burning Crusade hunter with Ranghesante recorded and
read the last line. Three outcomes, and each says what to build:

- **The priced ones come to 273** — the model holds. The panel can show a cost against each
  ability and *273 of 350 spent* under the creature, and the arithmetic is Family's to state.
- **They come to less, and the unpriced ones are the ranks the creature already holds** — then the
  window does not price what is already known, the shortfall is expected, and the panel should say
  *what is priced* rather than a total that would look wrong.
- **They come to something else entirely** — then the model is wrong in a way worth writing into
  DATASOURCES before anything is drawn from it.

**The one thing that is already worth drawing either way**: the per-ability cost, beside the
ability, on the Pets section - because that is a fact from the trainer's own window and does not
depend on the arithmetic working.


**Read 2026-09-09, and built the same day.** Ranghesante, a Burning Crusade Ravager: **ten of
twelve abilities priced, coming to 248, against the 273 the client says are spent.** The two
unpriced are Avoidance and Growl Rank 7. Twenty-five missing across exactly two rows Family has
never seen a price for, which is a model that holds rather than one that is wrong in shape.

The full reading is in `DATASOURCES.md` under *A creature's abilities against what it has spent*,
along with the one line that would settle what the reading still cannot: whether the trainer's
window prices a rank the creature already holds, or whether the recorded 45 against Arcane
Resistance Rank 3 is a memory of when that rank was still to be learned. The crafts record
accumulates across every time the window has been open, so the two are indistinguishable from the
record alone - and neither changes what the panel may say.

**What is drawn:** the cost against each ability that has one, in the left column where the
creature's own page has room for it, and a line under the creature reading *248 of 273 Training
Points accounted for, and 2 abilities have no price recorded*. Accounted for, never a total: the
page adds up what it has read and says how much of the spend that covers, and never fills the rest
in. A price nobody has read is not a nought.

---

## 51. The one ability a pet holds that Family cannot price — DONE 2026-09-09

**Found:** 2026-09-09, by closing the arithmetic. Ranghesante's training points come to **248
priced + 25 for Avoidance + 0 for Growl = 273**, which is exactly what the client says is spent -
so the model is confirmed and what is left is a single ability that could not be matched.

**Why Avoidance was not priced.** The pet's own book calls it *Avoidance*, **Passive**, with no
rank word; the trainer's window carries *Avoidance Rank 1* at 15 and *Avoidance Rank 2* at 25.
The arithmetic says the creature holds Rank 2. So the two readings describe the same ability and
Family failed to join them, which leaves three candidates and no reading between them:

1. the book's id for Avoidance is not the window's Rank 2 id - two ids for one ability, the way
   `GetSpellInfo("Arcane Resistance")` answered 27350 where the book answered 24500;
2. the window's Avoidance rows carry **no** id, because `AgreesWithRow` refused what the tooltip
   gave - the row says *Rank 2* and `GetSpellSubtext` may say nothing for a pet ability, which is
   the lane that was added for exactly this and may be answering wrongly here;
3. the book's Avoidance entry carries no id at all.

**The probe**, and it needs the pet out with Beast Training open:

    /run local t=GameTooltip t:SetOwner(UIParent,"ANCHOR_NONE")
        for i=1,GetNumCrafts() do local n,r=GetCraftInfo(i) if n=="Avoidance" then
        t:ClearLines() pcall(t.SetCraftSpell,t,i) local s,d=t:GetSpell()
        print("window",i,r,tostring(d),tostring(GetSpellSubtext and GetSpellSubtext(d))) end end
    /run for i=1,HasPetSpells() do local n,r=GetSpellBookItemName(i,"pet")
        if n=="Avoidance" then local t=GameTooltip t:SetOwner(UIParent,"ANCHOR_NONE")
        t:ClearLines() pcall(t.SetSpellBookItem,t,i,"pet") local s,d=t:GetSpell()
        print("book",i,tostring(r),tostring(d)) end end

Two ids that differ says candidate 1 and the join needs a second key - name and rank, which every
other reader in `Scanners/Professions.lua` already falls back to. A window id of nil says candidate
2, and the rank cross-check is refusing a good id. A book id of nil says candidate 3, and there is
nothing to join with.

**Small either way**, and worth doing because it is the last thing between the Pets page and a
sum that always closes.

**Narrowed 2026-09-09, from the panel rather than from a probe.** The Beast Training appendix
draws *Avoidance (15 Training Points) Rank 1* and *Avoidance (25 Training Points) Rank 2*, both
named in the reader's own language - which they can only be if the window's rows carry ids.
Candidate 2 is out and candidate 3 is out with it, since the Pets page names Avoidance too. So it
is candidate 1: **two ids for one ability**, the book's for the passive the creature holds and the
window's for the spell the trainer teaches, exactly the shape `GetSpellInfo("Arcane Resistance")`
answering 27350 had.

**And the reading no longer needs a macro.** Both sides are already recorded, so `/family pettp`
now prints each ability's own id and, for one it could not price, every row the window holds under
the same word with its rank, id, cost and level. Two lines of chat instead of two probes that will
not fit in a chat box.

**What it does not do is join by that word**, and will not: a word is the reader's own language
and two ranks of one ability share it (§2.1). What to join by instead is the open question, and
the level is the candidate worth measuring - Rank 1 wants a creature of 30 and Rank 2 one of 60,
and Ranghesante is 70, which narrows nothing on its own but does when the book says which rank it
is holding. Read the two ids first.

**Read 2026-09-09, and it is candidate 2 — the narrowing above was wrong.** Two readings from a
live Burning Crusade client, side by side:

    window 53   Rank 1   35694
    window 54   Rank 2   35698

    Avoidance   Passive   -   35698
      Rank 1   -   15   30
      Rank 2   -   25   60

The book's id for the passive the creature holds is **35698**, and the window's Rank 2 — the 25
that closes the sum — is **35698**. They are the same id. There is no second key to find and no
join to design: it is a plain id join and it already works everywhere else.

What is missing is the id on the *stored* row. The two window rows come back from the record with
their rank, their cost and their level and **no spell id at all**, which is what the `-` in the
second column of each near line says. So the tooltip answered — the probe above read 35694 and
35698 out of the same door, `SetCraftSpell` — and the answer was thrown away between there and
disk. There is exactly one place that throws one away: `Scanners/Professions.lua:600`, where
`Professions:AgreesWithRow` (same file, 745) refuses an id that does not agree with the row.

**Which arm refused is the last unknown**, and both are visible in one line of chat with nothing
open:

    /run print(GetSpellInfo(35694),GetSpellSubtext(35694),GetSpellInfo(35698),GetSpellSubtext(35698))

The rank arm is the candidate. The guard asks the window's `subText` and the spell's own
`GetSpellSubtext` to be the same string, and on Beast Training they are not asking the same
question: the window draws the trainer's ladder — *Rank 1*, *Rank 2* — while the spell carries its
own subtext, which for a passive is the word the pet's book prints beside it, **Passive**. Two
readings that disagree because they are about different things, and the guard cannot tell that
apart from the bleed it was built to catch.

**What the guard is actually for**, and what a replacement has to keep: five rows all called
*Arcane Resistance*, where a tooltip answering the row below would silently price the wrong rank.
The measurement that motivated it is in the comment at `Scanners/Professions.lua:588` — row 2
answering 24501 and row 3 answering 27052. The candidate replacement is **uniqueness across the
window** rather than agreement with a second reading: a tooltip id that also belongs to another
row of the same window is bleed and goes; an id no other row claims stays, whatever word its
subtext carries. It catches the failure the rank arm was built for, without asking a passive to
call itself *Rank 2*. Decide it once the line above is read — if the *name* arm is the one that
refused, the diagnosis is different and so is the fix.

**Built 2026-09-09, and it is the rank arm.** `GetSpellInfo` and `GetSpellSubtext` answer
*Avoidance* and *Passive* for both ids, so the name arm was content and the rank arm refused: the
row says *Rank 2*, the id says *Passive*. They disagree because the row is the hunter's ranked
teaching spell and the id is the passive the pet ends up holding - Alberto found the teaching
spells filed separately as 35699 and 35700, and the client says the same by itself.

Neither the veto nor uniqueness was the answer. The rule is that **a rank reading which answers
the same word for every row of an ability is not telling those rows apart**, so it is no evidence
about any of them; one that answers differently still refuses, which is what keeps an id naming
Bite Rank 6 off the Bite Rank 9 row. Two rows at least, and a row whose id answers nothing is
passed over rather than counted as disagreement. The tooltip's ids are therefore judged once the
window has been walked rather than row by row, and `MergeCrafts` reads the window the same way or
it strikes back what the scan just kept. Four checks, five mutations, all caught.

---

## 52. A low-level character's spellbook is full of abilities they do not have — DONE 2026-09-09

**Reported from play 2026-09-09**, on a level 3-4 hunter on Mists of Pandaria. The Abilities &
Talents page lists Stampede, Trueshot Aura, Trap Launcher, Scatter Shot, Serpent Spread and the
rest of the class's list - none of which a character of that level has - and among them a row
reading **Spell #9**, drawn with no icon.

**One cause, two symptoms.** `Character:ReadSpells` walks the spellbook and keeps the *second*
return of `GetSpellBookItemInfo`, discarding the first:

    local _, spellID = Family:TryCall(GetSpellBookItemInfo, position, "spell")
    if spellID then school.spells[#school.spells + 1] = spellID end

`addons/Family/Scanners/Character.lua:221` is the function; the two lines above are 235 and 236.
The first return is what *kind* of row this is, and nothing in Family has ever looked at it. So
every row the window draws is stored as an ability the character knows - including the greyed
ones the game shows to say *you will learn this at level 60*, which is the whole of the first
symptom. And a row that is not a spell at all carries an id that is not a spell id, which the
client will not name, which is `Spell #9` in `Family_UI/Talents.lua:448`.

**Nothing here is measured yet.** The kinds the call can answer with, and the words it answers
with, have not been read on any client in this repository - the screenshot says what is wrong and
not what the client calls it. One line settles it, on the hunter that reported this:

    /run for i=1,200 do local t,d=GetSpellBookItemInfo(i,"spell") if t~="SPELL" then print(i,t,d) end end

**Where it reaches.** The book is not only drawn: `Character:ReadSpecialisations` reads it, and a
linked family is sent it. So a character can be sharing a claim to abilities they do not have, and
the fix has to correct records already written rather than only new ones - a stored book cannot be
re-filtered, because what was dropped on the way in is the only thing that would say which rows to
strike. Re-read on the next login of each character, as `docs/DATASOURCES.md` describes for the
other scans.

**Probably one line and a re-scan**, but the reading comes first.

**Read and built 2026-09-09.** The probe came back with fifty-two rows: `FUTURESPELL` for every
greyed *you will learn this later* row, and `FLYOUT 9` four times. Both are recorded in
`docs/DATASOURCES.md` under *A spellbook row is not always one of this character's spells*.

The rule is a **refusal of the two kinds that were read**, not an acceptance of the one that was.
Only Mists has ever answered this call here, so keeping only `SPELL` would empty every spellbook
on a client that answers with some other word - worse than the fault being fixed, and the trade
§2.2 refuses. Anything that is neither measured kind nor `SPELL` is kept and narrated once, so the
next reading arrives without anybody going to look for it. Four checks, four mutations, all
caught - including the positive filter, which the §2.2 check reddens.

No migration: a stored book carries no kinds and cannot be re-filtered, so each character corrects
itself the next time it is played, and a linked family gets the corrected book at the next
exchange.

---

## 53. A specialisation tab is a price list, not a record of what a character holds — DONE 2026-09-09

**Reported from play 2026-09-09**, on the same low-level Mists hunter as backlog 52 and with 52's
fix not yet deployed. The Abilities & Talents page draws two schools:

    Hunter (5)          Arcane Shot, Auto Shot, Focused Aim, Revive Pet, Steady Shot
    Beast Mastery (59)  Arcane Shot, Aspect of the Cheetah, Aspect of the Hawk,
                        Aspect of the Pack, Auto Shot, Beast Cleave, Beast Lore, ...

**Most of the 59 is backlog 52** - the class's whole future, greyed, and that fix removes it. What
52 does not answer is **Arcane Shot and Auto Shot appearing under both headings.** If the client
lists a known spell in the class tab *and* in the specialisation tab, then the duplication
survives 52 and is its own fault; if it lists it as a future spell in the second, it goes with the
rest.

`Character:ReadSpells` stores a school per tab and keeps whatever each tab holds, and
`Family_UI/Talents.lua:466` draws every school in turn with a count beside each - so nothing on
either side would notice one id in two schools.

**The reading, on the hunter that reported it, after deploying 52** - it prints exactly what the
fixed scanner will record, tab by tab:

    /run for t=1,GetNumSpellTabs() do local n,_,o,c=GetSpellTabInfo(t) for i=o+1,o+c do local k,d=GetSpellBookItemInfo(i,"spell") if k=="SPELL" then print(n,d,GetSpellBookItemName(i,"spell")) end end end

Arcane Shot under two tab names says the duplication is real and has to be decided; under one says
52 covers it.

**And if it is real, what to do is not obvious**, which is why this is written down rather than
guessed at. The schools are the game's own grouping and are worth keeping; drawing one ability
twice is not. The candidates are to keep the first school an id appears in and drop the later ones,
or to keep every school and let the page draw an id once. Both need the reading first, because the
counts beside the headings have to keep meaning something either way.

**Read 2026-09-09, and the duplication is a symptom rather than the fault.** The probe was run on
the same hunter with 52 deployed, keeping only the rows answering `SPELL`:

    Marksmanship  57 rows      Survival  56 rows      Beast Mastery  at least 13

The General and class tabs were lost off the top of the chat frame and Beast Mastery is cut, so
those two counts are whole and the third is a floor. It changes nothing: **Stampede, Camouflage,
Kill Shot, Chimera Shot, Mastery: Wild Quiver, Explosive Shot, Black Arrow** all answered `SPELL`
on a character of level three or four.

So `FUTURESPELL` is how the **class** tab marks what has not been learned, and a **specialisation**
tab does not mark it at all - it lists what the specialisation can do, the way the trainer's Craft
window lists what a trainer can teach. 52 fixed the class tab, which is why the page now reads
*Hunter (5)* correctly, and left three tabs each claiming the whole class.

The overlap follows from that and needs no rule of its own: of the 72 distinct ids visible, **46
are under more than one tab and 8 under all three.**

**What is not read yet is how to tell a specialisation tab from the class tab.** `GetSpellTabInfo`
returns more than the four values `Character:ReadSpells` takes, and what the rest say has never
been read here. One line, on the same hunter:

    /run for t=1,GetNumSpellTabs() do print(t,GetSpellTabInfo(t)) end

Five or six lines of output, which the chat frame will not eat. Whatever separates them decides
whether this is one condition in the walk or something that has to be asked per spell.

**Do not reach for `IsSpellKnown` before that reading.** It would answer per spell rather than per
tab, at a hundred and eighty calls a scan, and it is a client call nothing in Family has made on
any of the three builds - so it needs a capability probe of its own (§2.3). The tab is the cheaper
question if the tab can answer.

**Live consequence, worth knowing while it stands:** a Mists character is recording and *sharing*
around a hundred and eighty spells it has not got. Nothing is lost - the record corrects itself on
the next login once this is fixed - but a linked family is being told something untrue in the
meantime.

**Read and built 2026-09-09.** `GetSpellTabInfo` answers with eight values, and the sixth is
nought for General and the class tab and a specialisation's id for the other three:

    1 General  0 28 false 0 false nil        3 Beast Mastery  78  60 false 253 false 253
    2 Hunter  28 48 false 0 false nil        4 Marksmanship  138  58 false 254 false 254
                                             5 Survival      196  57 false 255 false 255

A tab that answers with a specialisation is not read. *Absent* is not a specialisation, for the
same reason `NOT_HELD` is a refusal: Era and Burning Crusade have never answered this call here and
must not lose their spellbooks to a nil - a mutation that treats a silent tab as a specialisation
reddens the ordinary spellbook checks, which is the guard working.

**And an ability is recorded once**, under the first tab that holds it. That is the reported
duplication, and it also covers the case the reading could not reach: this was read on a character
too low to have chosen, so all three tabs are somebody else's. A character with an *active*
specialisation may answer nought for that tab, and its spells would then be both that tab's and the
class tab's - so the tab rule alone would remove the repetition below level ten and leave it above.

Four checks, four mutations, all caught. No migration: each character corrects itself the next time
it is played, and a linked family gets the corrected book at the next exchange.

---

## 54. Vendor prices on the item tooltip — DONE 2026-09-10

**Asked 2026-09-10**, by one of Alberto's users, who wants what a dedicated vendor-price addon
gives: what a vendor pays for a thing, and what a vendor charges for it.

**The first half is free and needs nothing.** `GetItemInfo` hands the sell price with the item,
anywhere in the game. It passes §2.5 without an argument - the client said it - and the useful
part is the stack: *this pile is worth 4g 98s* is the question, and it is a multiplication.

**The second half is measured and written up** in `docs/DATASOURCES.md` §3, under *The two prices,
and what only one of them means*. In short: `ItemSparse.BuyPrice` exists, is not derivable from
`SellPrice`, weighs about 253 KB for Era alone - and is set on 4093 epics and 29 legendaries that
nothing sells, so drawing it as *what this costs* states a price for things no vendor has. Which
vendor stocks what is server data, and §2.5 names it.

**Three ways to build it**, and the choice is Alberto's because it is a question of what Family is
rather than of what it can do:

1. **Sell price only**, from the client, off by default, no table shipped. Small, always true.
2. **Sell price always, plus the buy price while a merchant window is open**, read from that
   merchant's own list. True by construction, and it carries the reputation discount, which no
   shipped table can. Costs nothing but the code.
3. **Ship `ItemSparse.BuyPrice` for all three clients** and label it as a list price rather than
   as a price you can pay, correcting what is actually on sale from vendors as they are visited.
   Honest only if the label is honest, and the correction takes a long time to be worth anything.

   **Checked 2026-09-10 against Alberto's own spot check** and it is 3 that the checking rules
   out, not 1 or 2. `Weak Flux` (2880) reads buy 100, which is exactly the 1 silver a vendor
   charges - the price is right. `Sulfuras` reads 166 gold, `Nightslayer Chestpiece` 21 gold and
   `Scale of Onyxia` 2 gold, and nothing sells any of them. Only **4** items in all of Era have a
   sell price and no buy price, so an absent buy price does not mark *unbuyable* either.

   And then the argument closes on itself: draw the price only where the item was seen on a
   vendor and the shipped table buys nothing, because the vendor's own list carried the price
   already, discounted. Draw it anywhere else and Family says 166 gold for a legendary nobody
   sells. The table costs 253 KB per client to purchase exactly the case where it must lie.

**Recommended: 1 and 2 together.** It answers the whole of the user's question with no shipped
table, and the half that a table would answer worse.

**What this is not:** adopting a new data source. `wago.tools` has been this project's source
since the beginning (DATASOURCES §3) and `ItemSparse` is already one of the tables Family reads.
The first answer given to this question said otherwise and was wrong.

**Asked 2026-09-10 whether the availability flag could be fetched once from wago.tools** - not
which vendor, only *is there at least one* - and the answer is that there is no such table to
fetch. The served list holds nothing mapping a vendor to its stock; `CollectableSourceVendor`,
`CollectableSourceVendorSparse` and `PerksVendorItem` are retail tables about collectables and the
Trading Post and answer *Table not found* for the pinned Era build. Vendor inventories are in the
server's database and are published nowhere.

That leaves two sources for the flag: **a compilation somebody else gathered** - reserved, and the
case §2.5 describes - or **the merchant frames this player opens**, which is what such a
compilation is made of in the first place. Option 2 is therefore not a lesser version of the
shipped table; it is the same mechanism, for one account, exact, and with the reputation discount
included.

**Built 2026-09-10 as 1 + 2, remembering what it sees.** `Scanners/Merchant.lua` reads a merchant's
shelf on `MERCHANT_SHOW` and `MERCHANT_UPDATE` and writes `FamilyDB.vendorPrices[itemID]`, account
wide and with no language in it. The tooltip block draws the client's sell price for any item and
the learned price for an item that has been seen for sale, under a switch that ships off.

Three rules the checks hold it to. **The highest sighting wins**, because a reputation discount
only lowers what a vendor asks, so the largest figure any character was quoted is the closest thing
to the base and every further sighting can only improve it. **A stack is divided**, and only where
it divides exactly. **Anything with an extended cost is passed over** — badges, honour and marks
make the money figure a part of the price rather than the price, which would put a few silver
against an epic.

Ten checks, six mutations, all caught. An eleventh check and L-066 came out of the build rather
than the feature: the harness keeps its own copy of the addon's file list, and a new scanner in one
and not the other would go untested in silence.

---

## 55. Reading everything on sale, and a panel for what it is all worth — CLOSED 2026-09-12, both slices shipped

**Slices 3 and 4 of the price work**, split off 2026-09-10 when 1 and 2 landed. 1 is the passive
reader - what is on the browse list while the player searches - and 2 is `/family ah`, the
capability probe.

**3. A full read, on request only.** Alberto is right that safe scanners exist; what is missing is
a reading rather than a design. Nothing in this repository has ever called `QueryAuctionItems` or
`CanSendAuctionQuery` or asked for `getAll`, so their shape here is hearsay. `/family ah` answers
it on the three clients, and until it has, nothing is built.

What is already decided about it: **off by default** - *read everything, I will wait* is a thing
somebody asks for, never a thing that happens; **never a query the client has not said it will
accept**; **progress said out loud and cancellable**, because a client that stops answering for a
minute is indistinguishable from one that has crashed; and **never `getAll`** unless a reading
shows it both available and safe on that build, since it is the route that freezes and disconnects.

**Picked up 2026-09-10, and it stopped on the first step - which is the point of taking it in that
order.** A page walk has to vary `page`, and where `page` sits in `QueryAuctionItems` is not the
same on all three builds. Lua cannot ask a C function what it takes, so it is measured: `/family ah
query` sends **one** query with one of two candidate layouts, gated on `CanSendAuctionQuery`, and
prints what came back on the next list update. Two runs cover both layouts. `/family ah` also
prints, now, the **total** on sale - the second return of `GetNumAuctionItems`, which nothing here
had ever read - and whether the newer house has the calls that page past its first five hundred.

**Measured 2026-09-10, and the answer removes the whole design that was being argued about.** The
client sends **nine** arguments on Burning Crusade, the page is the fourth, and `getAll` is the
seventh - which is where the guessed layout had been putting the page, with `0` in it, and `0` is
true in Lua. So Family does not compose a query at all now: it replays the client's own last one
with the page changed, and works out which argument is the page from two of the client's queries
differing in one numeric place. Era and Mists still to read. L-071.

**And then measured the cheap way instead.** `/family ah watch` hooks the client's own
`QueryAuctionItems` and prints the next call it makes when Search is pressed - the arguments that
are right for that build, from the build itself, with no traffic of ours and nothing that can
disconnect anybody. It is what should have been tried first, and the two runs below are what it
took to go and look for it.

**Run for the first time the same day, on Burning Crusade, and it went wrong.** The `long` layout
answered nothing in ten seconds; the command as first written then took the *other* layout on the
next run, and the client crawled for minutes. Nothing was lost - `/reload` went through. The
command has been narrowed to match: the layout is typed out in full, and a second query is refused
while the first has not answered. L-070, and the reading itself is kept in DATASOURCES because ten
seconds of silence after an accepted query is a measurement.

The full writing-up is in [`DATASOURCES.md`](DATASOURCES.md) under *What a full read still needs*.
**Nothing walks anything until Alberto has run that on the three clients** and the totals have been
held against what the auction window says on screen, because a layout the client accepts can still
have queried the wrong thing - and rows arriving is not evidence that it did not.

**Slice 3 landed 2026-09-11 for the two older builds**, as `/family ah scan go` - a page walk
clocked by the server, 3,605 pages on a house of 180,205 auctions, stoppable and resumable by
simply doing it again. What is left of it is **the newer house**, which is a different shape
rather than a different call: one row per item with a count beside it, no pages, and 495 prices
off a single ordinary search. Its full read is `SendBrowseQuery` then `RequestMoreBrowseResults`
until `HasFullBrowseResults`, none of which has been read yet - so the walk refuses there and says
which house it is looking at. DATASOURCES carries both readings.

**Next step, built 2026-09-11:** `/family ah watch` now hooks that house's own `SendBrowseQuery`
too and prints the table the client passes, field by field. The full read there is the same shape
as the old one - replay what the client asked for - and the two things still unread are what that
query holds and whether `RequestMoreBrowseResults` and `HasFullBrowseResults` behave as their names
suggest. Presence is not behaviour, which this file has already measured twice on this build.

**4. A panel for what everything is worth.** Over the index Family already keeps, so the arithmetic
is a walk rather than a scan. It has to be honest the way the pet training line is: never a total
that quietly leaves out what it has no price for.

    What everything you own is worth
      1247 items, 892 with a price - 4310g
      355 unpriced, and the oldest price is 12 days old

Worth doing **after** the store has had some days in it. A panel over an empty record cannot be
judged, and how stale prices go in ordinary play is what decides how the age should be drawn.

**Known imprecision, recorded now so it is not discovered from a strange total later:** the neutral
auction house is a third market, and a price read there is filed under the reader's own faction. It
is what they would pay there, and it is not what their own side's house is asking.

**Sharpened 2026-09-11 by Alberto, and it turns an accepted imprecision into entry 66.**

**Closed 2026-09-12, both slices shipped.** Slice 3 is the whole-house read: the walk that replays
the client's own query with the page changed (entry 61), the slice reader that takes a list
somebody else's addon loaded, and the Family tab on the auction window carrying the button and
its progress. Slice 4 is the Worth column and its panel (entry 58). The one thing this entry
raised and did not settle is entry 66, which stays open on its own.

---

## 56. The auctions scanner has never worked on Mists — DONE 2026-09-10

**Found 2026-09-10 by `/family ah`**, while chasing why the new price reader learned nothing on
that build. It is not about the prices: `Scanners/Auctions.lua` reads `GetNumAuctionItems` and
`GetAuctionItemInfo`, and on Mists those exist and answer nothing - `list`, `bidder` and `owner`
all nought, and `AUCTION_ITEM_LIST_UPDATE` not firing once across a session of browsing. That build
has the newer auction house: `C_AuctionHouse` carries `GetBrowseResults`, `SendBrowseQuery`,
`GetNumReplicateItems`, `QueryOwnedAuctions` and `SearchForFavorites`.

**So *what a member has up for sale* has been empty on Mists since Family first ran there**, along
with the summary's auction columns and the auction age Wide Family shares. Nothing ever announced
it, because nought auctions is exactly what somebody with no auctions has - §2.2 read from the
wrong side, and the reason a capability that asks *is the symbol present* would have answered yes.

**The reading needed**, which `/family ah` now takes: which of the newer events arrives while a
player browses and while they open their own auctions, and what `GetBrowseResults` and
`GetNumOwnedAuctions` hold at that moment. The commodity and item searches are separate there and
answer separately, which is a structural difference from the one list Era and Burning Crusade have,
not a renaming.

**The browse prices are done**, 2026-09-10 — 497 taken from 500 results on a live Mists client,
with `AUCTION_HOUSE_SHOW` firing so the visit rule works there too. Both routes are registered on
every client and neither is gated, which is the shape the repair below should follow.

**The owner list is what is left, and it is the one that matters**, because it is a feature players
already believe they have. `GetOwnedAuctionInfo` and `GetOwnedAuctions` are both present on that
build and the count moves when something is listed. **The one reading still missing is the shape of
a row**, which needs `/family ah` run on a character with something actually up for sale — the
probe prints it and the last run had nothing listed, so it printed the two call names and no row. Both behind a capability that asks **which auction house this is** rather than whether a
symbol exists - the shells are the argument for that, and are worth quoting wherever it is written.

**Repaired 2026-09-10.** `readModernOwned` reads `GetOwnedAuctionInfo` and is tried whenever the
older list answers with nothing - both routes registered everywhere, neither gated, each silent
where it does not apply, which is the same arrangement the prices use and for the same reason.
`QueryOwnedAuctions` is asked for at the window the way `GetOwnerAuctionItems` already was: the
same act under another name, not a bolder one.

Eight rows read on a live client, with Auctionator and without it, identically - and a stackable
good carries the same fields as a single item, which one row could not have shown.

**The reading that decided it was not in the dump.** `buyoutAmount` is the price of *one*,
confirmed by the person who typed it rather than inferred from the numbers, and the record this
writes into has always held the whole auction's buyout - so it multiplies. Backwards, the summary
would have been out by whatever somebody's stack sizes happened to be and said nothing: one row of
152 Solid Stone is the difference between 3s98c and 605g.

Five checks, five mutations, all caught. **Not repaired: the bidder list**, which has no reading on
the newer house - it stays what the older call answers, which on Mists is nothing, honestly rather
than wrongly.

---

## 57. Is the older auction house's buyout the stack or one of them? — DONE 2026-09-10

**Asked by Alberto 2026-09-10**, immediately after the newer house turned out to price a stackable
good by the unit: *that could differ on Era and Burning Crusade, better check.* He is right that it
is the sort of thing that differs, and it has never been read here.

**What rests on it.** `readList` stores the buyout as the whole auction, which is what the summary
sums. And the browse-price reader **divides** by the quantity to get the price of one. If the older
call already answers per unit, both are wrong - the record by nothing, the prices by a factor of
whatever the stack size was, silently, because a price that is twenty times too low still looks
like a price.

**The reading**, on Era or Burning Crusade with a **stack** listed - one where the quantity is not
one, so the two answers differ:

    /family ah

It now prints the older house's own listings: item, quantity, minBid, buyout. Hold the buyout
against what was typed when the auction was posted, exactly as the newer house's question was
settled.

**Small either way**, and it decides whether anything has to change or whether the existing
assumption gets a measurement under it at last.

**Read and answered the same day: the stack.** `minBid` was 28463 against a quantity of three,
which does not divide - and a price of one cannot be a fraction of a copper, so that field is a
total and the buyout beside it is the same kind of field. The typist confirmed it. Nothing had to
change in the record or in the division; what changed is what happens when the division is untidy.

**The fault the question uncovered.** The browse reader kept a price only where the stack divided
exactly, which on a house where a person types the total for the stack throws most of them away
without a word. It rounds down now, and refuses only a share that comes to nought. Three checks,
three mutations, all caught.

Recorded in `docs/DATASOURCES.md` under *The older house prices the whole stack*, along with the
negative that makes the ungated design safe: Era has no `C_AuctionHouse` at all.

---

## 58. The panel for what everything is worth — DONE 2026-09-10

**The arithmetic landed 2026-09-10** as `Index:Worth` and `Index:WorthTotal`, checked and with no
interface on it. What is left is where it is drawn, and that is a real question rather than a
formality: **the summary's column sets read `meta` and nothing else**, on purpose, which is what
lets them cost the same for forty members as for four. This walks the index, so it cannot be a
`CELL` without giving that up.

Two shapes worth weighing. A **set of its own** on the summary, computed once per refresh and held
for the session - it fits the existing furniture, gives per-member rows and the realm and grand
totals for nothing, and needs the refresh path to learn that one set is expensive. Or a **section**
of its own beside Possessions, where a slower page is expected and the unpriced count has room to
be a sentence rather than a column.

Whichever it is, the line under it says what was left out. *4310g across 892 items, 355 unpriced,
oldest price 12 days* - never a bare total.

**Where it landed, 2026-09-10.** Both shapes were tried and only one survived contact. A section of
its own was built and removed the same day - *the panel put there is inconsistent with the rest of
the logic* - and the figure now sits twice: as a line on a member's **Possessions** page under the
seen-dates, over bags, bank, mail and auctions; and as a **Stock** column on the summary's Overview
set, walked once per refresh, with the breakdown in the row tooltip. Clicking a Bags row opens that
member's Possessions, the way a profession row already opened Professions.

---

## 59. Disenchanting on the tooltip — DROPPED 2026-09-10

**Alberto's word, the day it was measured:** *non ci interessa, eliminiamo.*

The heading stays because entry numbers are addresses — commits and `DECISIONS.md` rows point at
them — and the measurement that killed it is not lost: the odds are **not available on any of the
three builds**, `ItemDisenchantLoot` gives a band and a group id and no client table says what a
group yields, and that is written up in [`DATASOURCES.md`](DATASOURCES.md) under *Disenchanting:
the client knows the band, not what comes out of it*. Nothing was built.

---

## 60. What the worth figure does in Whole Family mode — CLOSED 2026-09-10, answered elsewhere

**Alberto:** *non serve piu, abbiamo sistemato la questione worth con l'inserimento in overview.*

The question was what a member's Possessions page should do with *Whole family* switched on, and
the tick box he had proposed for it. It does not need answering: the **Stock** column on the
summary's Overview set is the whole-family reading, with a row per member and the realm and grand
totals for nothing, and the figure on Possessions stays what it is — one character's things. So
the search keeps that mode to itself, which is what it was for, and no control was added to it.

---

## 61. The profession button arms itself and casts nothing — DONE 2026-09-11

**Reported 2026-09-10, from play:** the yellow note under a profession's own page says clicking
the profession opens its window, and on Leatherworking clicking it *"just goes back to normal
status"* - the page folds and redraws, and no window opens.

**Two readings, both Alberto's, both taken that day.**

1. The word is right and it is stored. The probe over `Family.UI.__professionsFound` answered
   `165 75 Leatherworking`, so `record.openWith` for that member is the profession's own name as
   the client gave it.
2. `/run CastSpellByName("Leatherworking")` **opens the window** on that build. So the name casts,
   from insecure code, at that moment, for that character.

**Which leaves the secure button**, `Family_UI/Professions.lua` - `skillButton` builds it from
`"UIPanelButtonTemplate,SecureActionButtonTemplate"` (line 728) and `armButton` (line 240) sets
`type="spell"` and `spell=<openWith>`; the draw at line 1319 arms it only where the row is the
member being played. Family's own work is in `PostClick` precisely so that the template's own
`OnClick` - the part that casts - is not taken away, and the fold and the redraw the player sees
are that `PostClick` running. So the click arrives; the cast does not happen.

**What is not measured, and is the next thing rather than a fix:** what the button actually holds
when it is clicked. `GetAttribute("type")` and `GetAttribute("spell")` read back inside that
`PostClick`, plus whether `armButton` returned true at draw time at all - it answers false and
silently without arming when `InCombatLockdown` is true or `SetAttribute` is missing, and neither
of those shows up anywhere on the screen. Three values and the question is closed.

**Built 2026-09-10 as `/family openwith`**, which arms a one-shot: the next click on a profession
prints the stored word, what arming answered at the last draw, whether the client was in combat,
the two attributes read back, whether `GetScript("OnClick")` is still a function - the template
*is* the casting, so a missing one means no attribute was ever going to be acted on - and what
`IsProtected` says. It prints and decides nothing; which value is the odd one decides the repair.

**And it answered, the same evening, on the live client:**

    openWith Leatherworking    armed true    inCombat false
    type spell                 spell Leatherworking
    OnClick function           protected true    explicit true

Every one of those is what a working button looks like. So the three candidates this entry named
are all ruled out - the word is stored, arming ran, the attributes took, the frame really is
protected - and one thing is left that none of those lines can see. The button is made from
`UIPanelButtonTemplate,SecureActionButtonTemplate`; **both install an `OnClick` and only the second
casts**. A surviving handler from the first reads exactly like the list above and does exactly what
was reported: plays a sound, folds the page, opens nothing.

The probe now prints whether that handler **is** `SecureActionButton_OnClick`. If it says false,
the repair is to stop asking one frame to be both things - the look and the casting - which is a
smaller change than it sounds, and the recipe rows next to it already work.

**The likely repair, not to be written before that reading:** cast from `PostClick` with the name
that demonstrably works there - `CastSpellByName(openWith)` - and keep the secure attributes as
they are, so a build that honours them goes on doing so. It is the one route the measurement above
has already shown open on this client, and it is insecure code calling the same function Alberto
called by hand.

**Why this is not "the note lies".** The note is honest about what Family knows: it says *click to
open* because Family has seen that window once and recorded what opened it. The fault is between
that record and the cast, and on at least one profession the record is fine.

---

**And the second reading killed that too, 2026-09-11:**

    secureOnClick true    secureGlobal function    unit nil

So the handler on the button **is** `SecureActionButton_OnClick`, on a frame that is genuinely
protected, armed with the right spell, out of combat, with no unit attribute in the way. Every
single thing that can be read about that button says it should cast, and it opens nothing.

**What is left to separate is where the call is made from.** `CastSpellByName("Leatherworking")`
typed into a macro opens the window; the secure handler makes the same call and nothing happens.
Either it works from inside the click too - in which case the repair is one line, `PostClick`
doing by hand what the template will not - or it does not, and the subject is taint rather than
templates.

`/family openwith cast` was that measurement, and it was also the candidate repair: it armed the
same one-shot and additionally cast `openWith` from the `PostClick`, then looked a second later at
what `GetTradeSkillLine` said.

**Measured on Burning Crusade 2026-09-11, on Leatherworking - the exact profession reported:**

    cast Leatherworking    callWorked true    callSaid -    windowNow Leatherworking

and the window opened. Confirmed on Mists with Cooking the same evening.

**So the repair shipped**: the `PostClick` asks the client to open the profession by its stored
word, under the same two conditions arming has - the member being played, and a word Family has
actually seen. The secure attributes are kept rather than replaced, so a build that honours them
goes on honouring them and this is a second way of asking rather than a different one.

**Why the cast is in `PostClick` and not where the arming is:** the button is re-armed on every
refresh, and a cast written there would open a window on every redraw of the panel. There is a
check for exactly that, and the mutation that moves it turns three lines red.

`/family openwith cast` is gone with the question it answered - the product does that now, and a
probe that cast as well would have cast twice. `/family openwith` still prints what the button is
holding, which is the part that is worth keeping.

---

## 62. The stack multiplication, away from the bags — **done 2026-09-12**

**Built, after the first version shipped a wrong number and Alberto found it in one hover.** The
readings that settled it, and what each one cost:

*With Auctionator and without*, the owner is `BrowseButtonNItem` with an id of nought inside
`BrowseButtonN` with id N. Auctionator drives the client's own browse list rather than replacing
it, which is the same reason Family harvests its scans for nothing.

*Scrolled*, the counts are wrong. Two faults behind one symptom. The client names its fifteen
browse buttons once and never renumbers them, so N is the **slot on the screen**; the row is
`FauxScrollFrame_GetOffset(BrowseScrollFrame)` plus it. And the guard that was supposed to catch
exactly this could not: *the link at this index matches the tooltip* is satisfied by every row of a
browse list, because a browse list is twenty rows of the same item. See L-087.

*Row to row*, the tooltip kept the previous row's count, because the redraw guard was keyed on the
item and two rows of one item are one key. A count belongs to the row.

The frame is now admitted by identity - `_G["BrowseButton" .. slot]` must be that very frame - so
an unknown row, or an offset the client will not give up, draws nothing rather than something
plausible. **The rule the entry was written around held throughout and is what makes that safe.**

**All three read, and no two are alike** - which is the whole argument for having taken the
hovers instead of writing what the API "obviously" does:

| | where the number is | which return is the quantity |
|---|---|---|
| auction | `BrowseButtonNItem` id 0, inside `BrowseButtonN` id N | third of `GetAuctionItemInfo` |
| merchant | `MerchantItemNItemButton` id N, inside `MerchantItemN` id 0 | **fourth** of `GetMerchantItemInfo` |
| loot | `LootButtonN` id N, inside `LootFrame` id 0 | **third** of `GetLootSlotInfo` |

The number is on the child in one and on the parent in another; the quantity is the fourth return
in one and the third in the other two. Three arrangements out of three possible, from three
hovers.

The auction half is confirmed in play, scrolled and unscrolled. **The vendor's second page was
read too**, because every other reading had been taken on a first page, where the slot on the
screen and the index into the list are the same number - the coincidence that hid the auction
scroll fault for a day. On page two `MerchantItem8ItemButton` carries **18**: the button's own id
is the index into the list, which is what the code already reads. Nothing left open.

---

## 62 (as written, before the readings). The stack multiplication, away from the bags

**Slice B of the CTRL work**, split off 2026-09-10 when slice A landed. A is *what the family's lot
is worth*, which needs no pile at all; this is the other half Alberto asked for — **pila di N**, on
an auction row, the way it works in the bags.

**Why it is not built with A.** The bags line is safe because the count is checkable: the frame the
tooltip was opened for gives a bag and a slot, `Bags:SlotContents` says what is in that slot, and
the line is dropped where that disagrees with the item being described. Away from the bags there is
no such check. Alberto's own report was made with **Auctionator** loaded, so the row under the
pointer is a frame Family did not draw and knows nothing about.

**The reading that would settle it**, and it is one hover:

1. What `GameTooltip:GetOwner()` actually answers on an auction row on that client — the frame, its
   `GetID`, its parent and that parent's `GetID`.
2. Whether anything on it yields a count, and whether that count can be **checked against the item**
   — for the default browse list `GetAuctionItemLink("list", i)` names the item at index `i`, which
   is exactly the check the bags case has; for somebody else's frame there may be none.
3. The same two on a merchant frame and a loot window, which are the other places a pile sits in
   front of you.

**And the rule that decides it, written before the reading rather than after:** where a count cannot
be checked against the item, the line is not drawn. A missing line costs somebody a keypress; a
count against the wrong item is a wrong number that reads exactly like a right one, and this project
has already refused that trade once.

---

## 63. An auction price is a price for the unbound version — DONE 2026-09-11

**Reported 2026-09-11, by Alberto, and it is a correctness fault in the worth arithmetic rather
than a feature.** Family values what a member holds at what the auction house was last seen
asking. That figure is what somebody is charging for **an item nobody has bound yet**. A
soulbound one cannot be sold there at all, at any price, and its only buyer is a vendor.

**His own example, and it is the shape the fix has to fit.** Two of the same sword on one
character, both bind-on-equip; one has been worn and one has not. The auction house says ten gold
and a vendor says half a gold. The first is worth ten gold and the second is worth half a gold,
and they share an item id.

**Three cases, and only one of them is per-instance:**

| what it is | sellable at auction | what says so |
|---|---|---|
| never binds — grey, white, materials, most trade goods | yes | the **item** |
| bind on pickup — boss loot | never, so no auction price can exist for it either | the **item** |
| bind on equip, not yet worn | yes | the item, and this instance |
| bind on equip, already worn | no | only this instance |

**And this week made the worst half worse.** Equipment went into the perimeter on 2026-09-11 and
is valued at auction prices like everything else - and worn gear is the one category that is
almost always bound. The figure went up on exactly the items where it should not have.

**What has been built so far is the reading, not the fix.** `Family:BindingIn(bag, slot)` and
`Family:BindingWorn(slot)` read the instance off its own tooltip, in the client's own words - the
same machinery the charges reader uses, and for the same reason: a link describes the item and
binding is not in a link. `/family bind` prints what this client has to say: the game's binding
strings, whether `C_Item.IsBound` exists, what each worn piece answers, and **every return of
`GetItemInfo` numbered from 9 to 15**, because which position carries the bind type is not written
down anywhere in this repository and is not going to be guessed.

**What the fix needs from that reading:** whether the bind type can be had from the item (cheap,
one call, no tooltip) for the two cases that do not need the instance, so that a tooltip scan is
spent only on bind-on-equip. Scanning every slot of every member would be a tooltip built for
every item a family owns.

**Read 2026-09-11 on Mists, and most of that is answered.** `GetItemInfo`'s **fourteenth** return
is the bind type - 1 pickup, 2 equip, 4 quest - measured by holding it against each item's own
tooltip over ten items of three kinds, and written up in DATASOURCES. So the two cases that do not
need the instance are one call each, and the tooltip is spent on bind-on-equip alone.

**And the shortcut that would have been written without it is wrong.** `worn slot 4, item 4334:
nil` - a shirt, worn, saying nothing about binding, so it never binds and can be sold while being
worn. *Equipped means bound* is false, and false on exactly the items somebody would have reached
for it over.

**Closed the same day by the last reading, on Classic Era.** A pick, a pole, a hammer and a fish
attractor all read **0** with nothing on their tooltips, so 0 is *never binds*; and a bind-on-use
item already used read **3** and said `soulbound`, which is what says 3 needs the instance exactly
as 2 does. Full mapping and the items it came from are in DATASOURCES.

**So the fix is the cheap one.** Only bind-on-equip and bind-on-use are asked about by tooltip; 1
and 4 are bound wherever they sit and 0 never is, one call apiece. The bags, the bank and the worn
gear record `bound` on the slot; the index counts how many of a member's copies are bound; and the
worth values those at what a vendor pays and never at the auction house. Alberto's two swords are
a check, by name.

**What is deliberately not recorded:** mail and auctions. Nothing soulbound can be posted or
listed, so those are unbound by the game's own rules rather than by a reading here - and neither
is reachable by a tooltip anyway. The guild bank is the same and is outside the worth in any case.

**Where the answer has to live.** The index stores counts per member per item id, and this is a
property of a slot rather than of an id - so either the scanners record it beside the item
(`slots[n].bound = true`) the way charges already are, or the worth cannot tell the two swords
apart. Recording it at scan time is also the only moment the instance is reachable at all: the
tooltip can only be pointed at a bag the client is holding, so a sibling's sword can never be
asked about and whatever was recorded when they scanned is all there will ever be.

---

## 64. Fold only what does not fit on the page — DONE 2026-09-13

**Built 2026-09-13, to Alberto's rule of 2026-09-12 below.** `UI:FoldDepth` (`Window.lua`) takes the
length of every block on a page, the rows that are in no block, the rows the page has, and the depth
the page folds to first (the old caps, ten): nothing folds where everything fits; otherwise every
block folds to the deepest depth from ten down to three that brings the page back under its rows;
three where nothing does. The four lists that fold use it - the possessions search, the
whole-family reputations and quests, and the crafting set. **The room is measured, not derived**:
`UI:RowsThatFit` asks the list's scroll frame for its height and divides by the panel's row height.
An unmeasured frame answers *unknown*, which folds as before, and asks for one redraw a moment later.
So the screenshot this entry owed is no longer what the number rests on; it is still the way to
confirm it in play.

**Half of it landed 2026-09-12 without being called that**: the crafter rows now fit *as many
names as the line will take* rather than a constant four, measured with `UI:FitNames`. That is
this entry's rule applied to one line. What the entry is still about is the **page**: folding a
list only when not folding it would overrun the rows the panel has, which is a decision about
twenty-one rows and not about one row's width.



**Alberto's own reading of the French player's report, 2026-09-11**, and the better rule: *se la
lista è di una decina di righe, quindi meno di quelle che stanno su una pagina, a che serve
contrarre?* The criterion is not how many a fold hides, it is whether the whole thing fits.

**What was done instead, and why.** The caps went from three to ten and a list one over a cap is
drawn whole - which covers the case reported and every case like it, and needed no geometry. The
rule as stated needs the number of rows a panel can show, and that is a measured height: the
panels read their scroll frame's size while refreshing, and on a first draw that answer is nought
(`Window.lua` carries the note and the fault it caused). Deriving it from the window's own
constants would be arithmetic over layout code rather than a measurement.

**What it would take:** a content height that is known before any frame is laid out, the way
`UI.CONTENT_W` already is for width - which is a screenshot job rather than a reading, since the
only honest way to confirm rows-per-page is to look at a full one.

**And it is worth weighing before building.** With several groups on one page, *everything fits*
is a property of the page rather than of a group, so a long block would stay open while a short one
folds - which reads as arbitrary unless the page says why. Ten is a number a reader can learn.

---

### The rule, as Alberto put it 2026-09-12

> Pieghiamo i risultati multipli solo se, non piegando, sforiamo la capienza nativa della pagina.
> Se il numero di righe espanse e > max applichiamo le pieghe, calcolando quanto ci serve piegare
> per tornare sotto il limite - pero con la piega minima che lascia per ogni sottoelenco multiplo
> 10 unita visibili, e la piega massima che ne lascia solo 3. Se nonostante le pieghe massime
> l'elenco sfora la capienza massima della pagina, ovviamente resta cosi.

**It answers the objection above**, and that is the point of it: the fold depth is a property of
the **page**, and every multi-block on that page is folded to the same depth. Nothing is folded
because of how long it happens to be, so there is nothing arbitrary to explain.

**And the obstacle this entry recorded turns out to be already solved in the file.** *A content
height that is known before any frame is laid out* is exactly the shape `UI:ListWidth` already
has: ask the scroll frame, and where the answer is too small to be real, fall back to a shipped
constant. The window is **not resizable** - `Window.lua` sets 924 by 560 and nothing offers a
handle - so one measured fallback is right for everybody.

**It is not one number, though.** A possessions result row is 20 pixels and a professions row is
32, so the same content height is about 21 rows on one panel and about 13 on the other. The number
is a division rather than a constant, with the row height each panel already has.

**What is still owed is a screenshot**, which this entry said from the start: rows-per-page is the
one thing that can only be confirmed by looking at a full one.

**One consequence, named rather than discovered.** On a broad search - 78 lines for *cr* - no cap
fits, so every block goes to three. The fold then no longer buys *no scrolling*; it buys more
distinct items per screen. Still worth having, and a different benefit from the one the rule is
stated for, so a reader should not be told the first.

**Composes with the cap rule already there.** `UI:ShowAtMost` draws a block whole when it is one
over the cap, because *and 1 more* costs exactly the line it hides. That survives whatever the
page picks: the chosen depth is a cap, and the same reasoning applies to it.

---

## 65. The equipment block's picture: the character's own race and gender — DONE 2026-09-11

**Alberto's suggestion, 2026-09-11**, looking at the Equipped block on the possessions page: it
currently wears the icon of a real worn piece - the chest where there is one - and it would read
better as the character themselves. *In this case a male dwarf.*

**And he is right that the client must already hold it**: icons do not travel from a server, so
the picture is in the local files and is addressed by an id of some kind.

**Family has the other half already.** `Identity.lua` records `raceFile`, `raceID` and
`sex = UnitSex("player")` for every member, and they travel with the identity fields (`Wide.lua`
`IDENTITY`), so a brother's race and gender are known too.

**What is missing is how to address the picture, and there is a precedent for exactly this.** The
class icons in `Character.lua` use `CLASS_ICON_TCOORDS` - a table the **client** provides, keyed
by class file name, giving coordinates into `UI-CharacterCreate-Classes`. The rule written beside
it is the one that matters here: *given up on rather than guessed at where the coordinates are
missing, because a wrong corner of that file is a picture of somebody else's class.*

**So the reading needed is one command.** `/family caps` now prints whether this client has
`RACE_ICON_TCOORDS`, `RACE_ICON_TCOORDS_256`, `GetRaceAtlas` or `SetPortraitTexture` - none of
which is confirmed anywhere in this repository - and, where a coordinate table is there, the first
few of its **keys**, because a table keyed `DWARF` and one keyed `DWARF_MALE` are different
features and only one of them can draw a gender.

**Read on Classic Era the same day, and the answer was better than either half of that.**

    CLASS_ICON_TCOORDS  table      RACE_ICON_TCOORDS  nil
    GetRaceAtlas        function   SetPortraitTexture function

No coordinate table, so the class icons' route has no counterpart - and `GetRaceAtlas` makes it
unnecessary. **An atlas is not a texture path**, and that distinction is the whole of why this is
the one picture in Family that can be confirmed in code: a path is echoed back whatever string it
was handed, so a wrong one draws nothing and says nothing, while an atlas is a name the client
either knows or does not and `C_Texture.GetAtlasInfo` answers which. No screenshot needed.

**Built as `Family:RaceAtlas(meta)` in `Races.lua`**, not in the panel that asks - the harness
holds that no panel may read `meta.raceFile` at all, and it is right: there the rule is about the
*word* for a race, which must be asked for so it arrives in the reader's language, while here the
same field is wanted as an identifier. Both are served by race knowledge living in one file.

Which arguments `GetRaceAtlas` takes is confirmed nowhere, so the candidate forms are tried and the
first whose answer the client recognises is kept; a client that recognises none draws what it drew
before, a real worn piece. The answer is worked out once per race and gender.

`SetPortraitTexture` was not used and the entry's own objection is why: it answers for a **unit**,
which is this player and nobody else, so it would draw a person on your own page and a breastplate
on a brother's.


---

## 66. A neutral price crosses the faction line, on that realm and no other — **done 2026-09-12**

**Alberto, 2026-09-11**, from a stack of Thick Leather: *at auction prices 39, at vendor prices 4*.
The four are on a Horde alt of the same realm, and he is right that it is not a gap in the data -

> se il personaggio di opposta fazione è su questo stesso realm, allora il dato dell'AH neutrale si
> applica anche a lui, altrimenti no

**Why it reads that way today.** A price belongs to one realm and one side, which is right and is
checked: an Alliance house says nothing about what Horde pays. But the **neutral** house is shared
by both sides of one realm, so a reading taken there is true for both - and Family cannot use it
that way because of how it files, not because of what it knows. Every reading goes under *realm and
the reader's own faction*, so a neutral reading is stored as though it were one side's, and the
other side's characters fall through to what a vendor pays.

**What has to be measured first: will the client say which house this is?** Recognising auctioneers
by name is §2.1 exactly and is not on the table. `/family ah` now prints, with the window open,
what `UnitName`, `UnitFactionGroup` and `UnitIsFriend` answer for `npc` and `target`, and whether
any deposit-rate call exists - the neutral house takes a different cut, so a rate would say it
without naming a goblin. **None of those is confirmed anywhere in this repository.**

**What it would take once one of them answers.** A third market key for the realm - the same shape
as today's two, with the faction part replaced by a neutral mark - written when the reading was
taken at that house, and consulted as a fallback by **any** character on that realm whose own side
has no price. Never as a first choice: your own side's house is what you would actually pay at,
and the neutral one carries a worse cut and a longer walk.

**Read 2026-09-12, at both kinds of house in one session, and it settles it.**

    Ironforge   Auctioneer Lympkin  / Alliance / true    GetAuctionHouseDepositRate -> 5
    Everlook    Auctioneer Grizzlin / nil      / true    GetAuctionHouseDepositRate -> 25

**Two discriminators, and the build uses the faction.** A house with no side is the neutral one,
and that is the client answering about *that unit* rather than a number recognised from a table.
The rate would have worked and is not used: keying on **25** is recognising a house by a magic
number that is a property of one build, which is the shape §2.1 refuses. It is written down here
because it corroborates the first and because the next reader will wonder.

**And the answer is three-valued, not two.** Nothing targeted answers nil for the faction as well,
so *nobody has been asked* had to be told from *not neutral* - the auctioneer's **name** is what
says somebody is there. Without that, a whole realm's prices would be filed in the shared store
from a tooltip drawn with nothing selected.

**Built the same day.** A reading taken at that house is filed under `realm \30 *` - a star, because
`UnitFactionGroup` can answer **Neutral** for a real player and a key that collided with that would
put one character's prices in the shared store. Valuing tries the member's own side first and the
realm's shared house second, never the other way round: your own house is what you would actually
pay at. Two tables rather than a call per item, because that walk is every item every member holds
on every draw of the summary. Ten checks and four mutations.

**And it would not be retrospective.** Everything already stored was filed under a faction with no
record of where it was read, so the readings taken before this exists cannot be re-sorted - they
stay where they are and are replaced in the ordinary way, by somebody visiting.

## 67. Suffix variants are one item to the index, and should be one only for crafting — **done 2026-09-12**

**Alberto, 2026-09-12.** It began as a question about counting - another addon reports 16,105 items
in a house where Family finds about 6,800 - and his answer cut it into three, not two.

> e fa bene perché sono oggetti diversi con valori di mercato diversissimi !

> Se un mio personaggio ha Whatever Sword of the Whale e l'altro ha Whatever Sword of the Bear, sono
> DUE oggetti distinti ! E se passo il mouse su Whatever Sword of the Bear nel tooltip devo vedere
> che la fam ne possiede UNA

> La variante degli oggetti craftabili che possono portare varianti of the è decisa (random) al
> momento del crafting [...] dal punto di vista degli oggetti sono distinte, ma dal punto di vista
> del "who can craft them", entrambe sono craftabili dal blacksmith

**So the rule is by question, not by item.**

| the tooltip is answering | keyed by |
|---|---|
| how many of these the family has | the **variant** |
| what one is worth | the **variant** |
| who can make one | the **base item** — the suffix is rolled at the forge, so one recipe makes them all |

An earlier draft of this entry said collapsing was right for possessions, on the grounds that three
Superior Swords are one pile in the player's head. That is wrong and Alberto said so: hovering the
Bear one has to say the family owns the Bear one.

**The ground is already laid, which was not obvious.** `Family:ItemString` in `Core.lua` pulls the
whole item string out of a link and answers with it whenever any of the enchant, gem or suffix
fields is non-zero - and its comment records that suffixes are **negative** on these clients, which
is why its pattern accepts a minus sign. Every scanner that records a thing already stores that
string beside the id: bags, bank, mail, auctions and worn. **Nothing needs re-scanning.**

What collapses is later. `Index:Owners` and `Index:Total` walk `entries[itemID]`, and the price
store is keyed by item id, so both questions are answered for the base item however the variant was
recorded.

**What still has to be settled, and neither is a matter of opinion.**

1. ~~How much of anything is suffixed at all.~~ **Counted 2026-09-12, and it is not a footnote.**
   Burning Crusade, a whole-house list read through as another addon delivered it:

       125,310 rows  ->  4,607 items  ->  10,494 once the suffix tells two apart

   **Two and a quarter times as many things.** Of the 4,607 base items, 4,595 have a buyout, so
   nothing here is about auctions with no price; the multiplication is variants alone. Today every
   one of those 10,494 is priced at whichever of its siblings is cheapest.

   It also closes the question this whole thread started from - why that addon reported about
   16,000 items where Family holds about 6,800. That was 70% of the house; the variant count
   extrapolates towards its 16,133, and the base-item count towards Family's 6,877. **The two were
   never counting the same thing**, and neither was wrong. No bid-only auctions: 4,595 of the
   4,607 carry a buyout, so the price side of the gap is nothing.

   ~~No unread rows either.~~ **That half was a claim with nothing behind it**, written the hour
   before the counter that could check it was deployed, and the counter says otherwise: of 155,500
   rows read on the same house, **47,994 - 30.9% - gave back no link at all**. What that costs is a
   different question from what it is, and the only evidence to hand is that the distinct counts
   did not move with the row count. 155,500 rows gave 4,413 items and 9,990 variants where 125,310
   rows hours earlier gave 4,607 and 10,494: **more rows, fewer distinct**, which is house churn
   rather than reading. The variety had flattened long before either figure, so the blanks are
   unlikely to be hiding whole items - though they can perfectly well hide the *cheapest* listing
   of an item already seen, and that is unmeasured. Nothing in the game tells the two apart today:
   `ReadPrices` runs only on `AUCTION_ITEM_LIST_UPDATE`, which stops when the delivery does, and
   the reader carries its place forward, so the same list cannot be walked twice.
2. ~~Whether an enchant is a variant.~~ **Settled by Alberto, 2026-09-12: only the suffix is.**
   *Incantesimi (gemme etc): per il momento non consideriamoli varianti.* So the key is not
   `ItemString`, which answers for any of enchant, gems or suffix - it is the **base id plus the
   suffix alone**, which is the eighth field of the item string as `Core.lua` records its shape:
   `item : id : enchant : gem1 : gem2 : gem3 : gem4 : suffix : unique`.

   What is already stored is enough for that and nothing has to be re-scanned. A plain item stores
   no string at all, and an enchanted one with no suffix stores a string whose eighth field is
   nought - both fall back to the base id, which is what *not a variant* means.

   The **ninth** field is the suffix seed, which scales the same suffix's numbers without changing
   its name. Two *of the Bear* swords with different seeds are the same name and not the same
   stats. It is not used and this entry does not propose using it; it is written down so that the
   next reader knows it was seen and left alone rather than missed.

**What must not be broken, and is easy to break by accident.** Alberto, checking, 2026-09-12:

> gli accessori dell'oggetto vanno letti e conservati a beneficio dei tooltip ! Se possiedo due
> oggetti uguali, con gemme diverse, passando il mouse su uno e sull'altro devo vedere le gemme
> dell'uno e dell'altro. Idem per gli enchant. Questa parte oggi è già così.

It is, and deliberately. `Tooltip.lua`'s `itemlink` lane hands the **stored item string** to
`SetHyperlink` - *an item string carries all of that and an item id carries none of it, which is
why gear is the one place Family keeps the longer form* - and `Contents.lua` passes it in from what
the scanners saved. Bags, bank, mail, auctions and worn all store it.

**The key and the payload are different things**, and that is what makes this safe. The key is what
a thing is counted and looked up under; the payload is what is drawn when somebody points at it.
Collapsing enchants and gems into one key does not remove them from the payload - two swords with
different gems are still two things in a bag, each showing its own, and counted as two. Splitting
the key by suffix later would change which heading they sit under and nothing about what is shown.

Any change here that reaches the **payload** is out of scope and is a fault, not a simplification.

**One name can belong to several suffixes**, which shows up in a list rather than in the filing.
`ItemRandomProperties` carries *of Restoration* under seven ids - the tiers of the same suffix -
so a possessions search shows two blocks with the same words on them and nothing saying why. They
really are two items, at different magnitudes, and the tooltip tells them apart because each row
hovers on its own item string. Telling them apart **in the list** would need the tier's numbers,
which that table does not carry in readable form. Not solved, and written down so the next person
seeing it does not read it as a fault.

**And the lookup has to ask what the filing asked**, or a split is worse than a collapse: a bag item
looked up under a key nothing was ever filed under reads as *nobody has one*, which is a confident
wrong answer where today there is a slightly blunt right one.

---

**Built 2026-09-12.** `Family:VariantKey` in `Core.lua` answers with the item **id** where there is
no suffix and `"id:suffix"` where there is; `Family:BaseItem` turns either back into the id the
client will answer questions about. The index, the auction price store and the two tooltip blocks
that ask *how many* and *what is it worth* key on the first; names, icons, vendor prices and *who
can make one* key on the second. Nothing was re-scanned and nothing saved was migrated: a plain
item's key is the number it always was, so every price recorded before today is still the right
answer for the thing it was recorded about.

**One gap was closed on the way.** A member's own auctions were the single scanner that recorded no
item string, so a suffixed thing they had listed was counted under the plain item - hovering it
said the family had none while one was on sale. It records the string now, like every other one.

**Two things are deliberately left out and are not oversights.**

1. **A vendor's price is still the base item's.** `GetItemInfo` would answer per variant if it were
   handed the item string, but `FamilyDB.sellPrices` is keyed by id and filled from every window an
   item is looked at in, so asking a different question in one place would file a variant's price
   under the plain item everywhere else.
2. **The newer auction house's browse route still files under the base item.** It has no link to
   read a suffix out of - what it has is `itemKey.itemSuffix`, in that house's own numbering, never
   once compared against the eighth field of an item string on that client. Keying on a position
   nobody has read is L-071 in another costume. Its whole-house route does carry a link, guarded by
   existence, and does file by variant.

## 68. A profession's recipes can be recorded from a window that is showing a fraction of them — DONE 2026-09-23, not yet seen in game

**Reported from play, 2026-09-12.** Tanardo at **Cooking 372/375**, recorded as knowing **one**
recipe - *Goblin Deviled Clams*, grey - and seen 13 days ago. Logging him in and opening cooking
again put **75** back. So the reader works and the record was wrong, which means something wrote a
one-recipe record over a seventy-five-recipe one and nothing said so.

`Scanners/Professions.lua` already has a section header saying exactly the shape of this:

> A recipe window lists what it shows, not what the character knows

and it guards **one** way of a window showing less than it holds - a collapsed sub-class header,
expanded before reading and put back after. The window has several other ways, and Family handles
none of them: **Have Materials**, the search box, an item-level range, a sub-class picker and an
inventory-slot picker. Any one of them leaves a window listing a handful of rows on a character who
knows dozens. One grey recipe out of seventy-five is what *Have Materials* looks like when the only
thing in your bags is clams.

**A second explanation fits and is not ruled out**: a window read before it has finished filling.
The reader guards `count == 0` explicitly - *a window that is open and lists nothing is not a window
nobody has opened* - and does nothing about a window that lists one row of an eventual seventy-five.

**Neither is chosen here.** The two are told apart by a reading, and the reading is now buildable:
`/family recipes` says how many rows the window is showing, how many of them are headers, whether
Have Materials is ticked, what the name and item-level filters hold, and which of the six filter
calls this client has at all. Nothing in that probe changes a filter - a probe that repaired the
thing it was measuring could not measure it twice.

**What must not be built before that reading.** A rule of the shape *do not replace a large record
with a much smaller one* is exactly L-086: a player really can unlearn a profession, and a guard
written for a case that cannot happen breaking one that does has cost this project three days in
one week. Whichever of the two it turns out to be has its own fix - clearing the filters and putting
them back, the way the headers already are; or waiting for the window to settle - and both are
mechanical once the reading says which.

**And the trap arms itself now, 2026-09-12**, because the reading cannot be arranged: *purtroppo nel
frattempo ho riletto la professione quindi l'anomalia e sparita, devo aspettare se/che si
ripresenti.* When a stored record of ten or more recipes is replaced by fewer than half as many,
the scanner keeps what the window was showing at that moment - rows, headers, listed recipes, the
Have Materials tick, the name filter, the search box and the item-level range - and `/family
recipes` prints it. **It changes nothing about what is stored**, which is the whole point: the small
record goes in exactly as before. The threshold decides what is written *down*, never what is
written.

**Checked again 2026-09-23, on Alberto's doubt that it was ever real.** His thought: a filter typed
into Family's own Professions panel, unnoticed, showing one row of a full list. **Ruled out** by the
screenshot he sent with the report (2026-09-12, read back from that session): the panel's search
box is empty, and the line under the profession buttons reads *Cooking 372/375 | 1 recipes 1 grey
| seen 13d ago*. That count is `#recipes` of the **stored** record, not of the rows drawn, and has
been since 2026-08-28 (`Family_UI/Professions.lua`, the `%d recipes` status line). So the record
really held one recipe, and the entry stands.

**And the trap could only be read on the character it fired on**, so nobody could know whether it
had fired without logging into every one. `/family recipes` now ends with every member's collapsed
record, whoever is logged in, or *none*. **What is wanted from Alberto:** type `/family recipes` on
any character once, and send the line headed *Collapsed recipe records*.

**Read 2026-09-23, on all three builds.** Era and Burning Crusade: *none*. **Mists: the trap had fired**,
on Eccebombo four days earlier - *Cooking, 54 recipe(s) -> 0; the window showed 0 row(s): 0 header(s), 0
recipe(s), have materials: nil, search box: Search, levels: 0-0*. No filter was on, and the window listed
**nothing at all, not even a header**: it was read before it had filled. That is the second explanation
above, and Tanardo's one recipe of seventy-five is the same thing caught one row in.

**Built the same day: a collapse is read twice before it is believed.** When a read would take a
record of ten or more recipes below half, the scanner keeps the stored list, reads the window again
two seconds later, and writes only if the second read agrees. A window that was filling has filled by
then and is written whole; one closed in between leaves the record alone; a first read more than
thirty seconds old confirms nothing; a profession really unlearnt reads the same twice and is written,
which is the case L-086 says a refusal would break. The trap stays, so `/family recipes` still says
when a collapse was seen.

## 69. Recipe materials on the Professions panel — **done 2026-09-12**

**Asked for 2026-09-12.** Each recipe line carries what it needs, on the right of the row:

> Example: Smelt Felsteel - on the left as it is now, icon and name; on the right the icons of
> the required materials (Fel Iron Bar + Eternium Bar) with the quantities required (3 and 2)
> printed on top.

`GetTradeSkillReagentInfo` answers for a recipe in a window that is open, on the character who
knows it - and this panel's whole point is answering about the *other* forty characters, whose
windows are shut and who are not logged in. So the reagents have to come from somewhere else.

~~Which would be a new data source, and therefore reserved.~~ **Wrong, and Alberto said so:**
*e wago?? nn ci credo che non abbia le composizioni di tutte le ricette.* `wago.tools` is
DATASOURCES §3 - adopted long ago, with eleven generators in `tools/` already fetching from it -
so this is another table from a source the project already uses, not a new source at all.

**Measured 2026-09-12, on the three builds §3 pins.** `SpellReagents` is served for all of them:

| Build | Rows | Spells with reagents | CSV |
|---|---|---|---|
| Classic Era `1.15.9.69109` | 2,305 | 2,297 | 121 KB |
| Burning Crusade `2.5.6.69110` | 2,659 | 2,655 | 139 KB |
| Mists `5.5.4.69078` | 6,781 | 6,362 | 346 KB |

Columns are `SpellID`, `Reagent_0..7` and `ReagentCount_0..7`. Checked against Alberto's own
example rather than taken on trust:

    29360 Smelt Felsteel  ->  23445 x3, 23447 x2      (Fel Iron Bar, Eternium Bar)
    27033 Heavy Netherweave Bandage -> 21877 x2       (Netherweave Cloth)
    38868 Crunchy Serpent -> 31671 x1                 (Serpent Flesh)

Which is exactly what he asked for, down to the two quantities.

**Keyed on the spell id, which is what makes this fit.** Family already stores `recipe.spellID`
for every recipe it records - Tanardo's probe that afternoon read 75 of 75 cooking recipes with one
- and enchanting, which lives behind the older Craft frame, stores the same field. So one generated
table answers for both windows and for every language, and nothing has to be re-scanned.

**How wide a row has to be, counted rather than guessed.** The table has eight reagent slots and
recipes use all eight. On Burning Crusade: 744 recipes need one reagent, 514 two, 725 three, 359
four, 232 five, 65 six, 7 seven, 9 eight. So a row sized for three would truncate a third of the
list, and one sized for five would truncate 81 recipes of 2,655.

~~**What is still open**, and none of it is about where the data comes from any more:~~

**The data landed 2026-09-12.** `tools/recipe-reagents.py` generates
`addons/Family/RecipeReagents.lua` - 1,674 recipes on Era, 2,304 on Burning Crusade, 5,333 on
Mists, 300 KB - narrowed to the spells a trade skill teaches, and `Recipes:Reagents(spellID)`
unpacks it. Per expansion, because 475 spells carry different reagents on different builds and one
merged table would be 219 KB against 344 and wrong about every one of them.

**And the row landed the same day.** The table had gone in for backlog 71 first, and the message
saying so was easy to read as saying both were done - Alberto deployed and found nothing there.
Eight slots on the right of every recipe row, right-aligned so the counts line up down the page,
the quantity printed on the picture as asked and left off where a recipe needs a single one. A
recipe of more than eight shows the **last** eight, because the expensive material is rarely the
first one listed. The name gives up the room the strip takes and takes it back on a recipe with
none - an enchant applied to something makes no item and lists nothing.

Written on **both** lists, the member's own and the whole-family search, because the rows are
pooled between them and a strip left on one would follow a recipe in the other.

Settled on the way:

1. All three builds' tables, per expansion, for the reason above.
2. The quantity is drawn **on** the picture, as asked, in the game's own outlined number font -
   which is what the client does with a stack size and is why it is legible at sixteen pixels.
3. Icons come from `GetItemIcon(id)`, which answers for anything cached and nothing for an item
   this client has never met - the same wait every other item picture in Family handles.

**Still to look at, with eyes rather than a check:** whether eight sixteen-pixel pictures and a
recipe name both fit at the narrow end of the panel, in German and Russian as well as English.

## 70. One bag for everything a character carries, and a search box over the whole family — DROPPED 2026-09-29

**Dropped by Alberto 2026-09-29**: *we won't do it*. Kept below as it was written, for the record.

**Asked for 2026-09-12**, as an extra rather than as part of what Family is.

**Deferred the same day, by the person who asked for it**: *e un progetto ampio, che viene dopo
(come anche honor/pvp)*. The specification below is complete and stays here whole. The one thing
worth doing before any of it is the reading at the foot of this entry - whether a container button
can be reparented and repositioned without losing its secure click - and that reading has to be
taken **twice**, once with a bag addon disabled and once with one installed, because the person
most likely to try this is running one.

> consolidamento delle borse del personaggio, degli spazi in banca e (da tbc in avanti) della
> guild bank [...] oltre a farti vedere un'unico "borsone" anziché tante borse distinte (dandoti
> anche la possibilità di definirne la geometria cioè quante colonne, e la scala) si ricordano
> anche come facciamo noi dei contenuti delle borse negli alt, popola i tooltip etc. Chi usa
> Family non ha bisogno di tale seconda funzione, anzi, la disabilita per evitare sovraffollamento
> del tooltip. Avendo anche la prima, potrebbe fare a meno dell'addon del tutto!

And then:

> gli addon menzionati incorporano nella finestra delle bag consolidate anche una casella di
> ricerca - che potremmo facilmente mettere anche noi. E la nostra sarebbe anche molto più
> potente perché potremmo farla agire su whole family, cosa che gli altri si sognano.

**The argument is a good one and it is about overlap, not about bags.** Somebody running Family
and one of those addons already turns that addon's alt-tracking off to keep the tooltip readable
- so they are carrying a whole second addon for its *first* half alone. The half Family does not
have is the one bag, the geometry and the scale.

**And the search box is the part Family is uniquely placed to do**, because `Index:Search` already
answers *who in this family has one of these* across every member, every container, mail and
auctions - which is exactly what the other addons cannot reach.

**And it is a window rather than a page in the strip.** Alberto, the same day: *deve essere
spostabile in giro per lo schermo come vogliamo; deve stare su uno strato molto alto, e tra loro
(personaggio, banca e gbank) si devono poter sovrapporre.* So three frames rather than one panel,
each dragged where the player wants it, each remembering where that was, on a high strata - and
overlapping each other freely, which means none of them may be a child of another and the one
being dragged has to come to the front. Family already has a strata setting and a movable window,
so neither of those is new ground; three of them at once is.

**None of it is designed here, and one thing has to be settled before any of it is.** A
consolidated bag is not a list of items: it is a grid of the player's own live containers that
things are dragged out of, right-clicked, split and sold from. Every one of those is a secure
action on a button the client owns, and a frame that draws items but cannot be used as a bag is
worse than no frame. So the first question is what a slot in this grid actually **is** - a real
`ContainerFrameItemButton` moved, or a button of ours that proxies one - and that is a reading
somebody has to take on all three clients before a line of it is written.

Three smaller things, all real and none of them blockers: the guild bank is Burning Crusade
onwards and is the guild's rather than a character's, so it is a third section and not a fourth
bag; the geometry and scale are settings and therefore belong wherever the Extras panel keeps
them; and a bag Family draws has to keep working while another bag addon is installed, because
the person most likely to try this is running one.

---

### The specification, dictated 2026-09-12

Written down as given, with what is already answerable marked as such.

~~**This is not the Possessions panel**: it draws the containers of the character being played,
live.~~ **Wrong, and Alberto said so at once:**

> Quando apro la "big bag" vedo, certamente, anzitutto i contenuti delle mie borse MA (!) in cima
> alla finestra avrò un picker che mi permette di richiamare un qualsiasi altro membro della
> famiglia per consultare le SUE borse.

So **the window has two modes and they are not cosmetically different.** On the character being
played it draws live containers, and a slot is a thing that can be dragged out of, split, sold
and right-clicked. On anybody else it draws a record, and a slot is a picture. A grid where those
two look identical and only one of them does anything when clicked is the shape of a bug report,
and which of the two a slot is has to be visible without clicking it.

It also means the picker at the top is the one the rest of the addon already uses, and that this
window and the Possessions panel are answering the same question in two presentations - which is
an argument for sharing whatever reads a member's containers, and not for one of them growing a
second copy of it.

**The border of a slot**, each independently:

- colour it by the quality of what is in it
- colour quest items
- mark grey items

**The background of an empty slot**, by what kind of bag it is - *p. es. le soul bag dei warlock
= viola* - and only for the kinds a given expansion has.

**Where the bags open by themselves.** All on by default except the last:

| on opening | the event |
|---|---|
| the bank | `BANKFRAME_OPENED` |
| the guild bank | `GUILDBANKFRAME_OPENED` |
| the auction house | `AUCTION_HOUSE_SHOW` |
| a vendor | `MERCHANT_SHOW` |
| the mailbox | `MAIL_SHOW` |
| a trade with another player | `TRADE_SHOW` |
| a profession window with recipes in it | `TRADE_SKILL_SHOW`, and the older craft frame |
| the character sheet | **no event** - a frame being shown, so a hook rather than a listener |

The one defaulted off is also the only one with nothing to listen to, which is worth noticing
before anybody treats the list as eight of a kind.

**Configurable, and the bag window and the bank window independently of each other:**

- enable or disable individual bags
- show or hide the character's money
- number of columns
- the gap between columns
- the scale of one slot
- the gap between slots
- one section per bag, the way the Possessions panel already draws them - or no division at all,
  everything as a single very large bag

**Special bags are never merged into the general ones**, and the keyring never at all. Two bags
of the *same* special kind may be merged with each other: two enchanting bags shown as one bag
twice the size.

### What of this is already recorded, and what is not

**Answerable today, from what `Scanners/Bags.lua` already writes.** Each bag record carries
`size`, `free`, **`bagType`**, **`special`**, its own `itemID` and its slots. So *special bags
apart* is `special`; *two enchanting bags may be merged with each other* is two bags with the same
`bagType`; *the background by kind of bag* is `bagType` again; and the keyring is already special
by container number, with a comment explaining that the client will happily answer nonsense about
it if asked the wrong question.

**Quality and the quest flag, and the answer differs by mode.** Quality is a static property of
an item, so `GetItemInfo` answers for anybody's copy once the client has met it - the same wait
every other item picture in Family already handles. The quest flag is not: `GetContainerItemQuestInfo`
is about a slot in a container that is open, so it can be asked on the played character and cannot
be asked about an alt's record at all. Whether the item's own class is a good enough stand-in
there - class 12 is Quest - is a reading nobody has taken.

**The settings live on the bag window itself** - Alberto's call, 2026-09-12, on the observation
that seven per window times two windows plus eight auto-open switches plus three border options is
more than twenty controls, which is more than the Extras panel should grow by. The addons this
would replace put them there and the reason is the same one: a control for how wide a bag is drawn
belongs next to the bag it draws. Extras keeps the one switch that says whether the window exists
at all.

**And none of it moves the question at the top of this entry.** All of the above is decoration on
a slot, and what a slot *is* - a real `ContainerFrameItemButton` moved, or a button of ours that
proxies one - is still the reading nobody has taken.

## 71. What a craftable thing costs to make — **done 2026-09-12**

**Alberto, 2026-09-12.** *Considerato che conosciamo le ricette di tutti gli oggetti craftabili, e
leggiamo la AH, potremmo aggiungere ad ogni oggetto craftabile il costo di produzione e mostrarlo
nel tooltip.* Three caveats came with it and they are the whole of the design:

1. *Se un componente puo essere comprato da piu fonti, la piu economica vince.*
2. *Se di un componente acquistabile non ho il prezzo devo indicare "sconosciuto", non zero.*
3. *Componenti che sono bop drop sommano zero al totale non perche "valgano" zero, ma perche
   comunque non richiedono soldi per acquisirli.*

Built as `Recipes:CostToMake` plus a tooltip block behind an Extras switch, off by default: an
eight-material recipe is nine lines, and nine lines on every craftable thing in the game is a
tooltip somebody turns the addon off over.

**Two sources, and what a vendor *pays* is not one of them.** The cheapest of what a vendor was
seen charging (`Merchant:PriceOf`) and what the auction house was last asking. The sell price the
game states for nearly everything is the price of *selling* one, and using it here would cost a
whole recipe at a quarter of what it takes.

**Priced before bound**, which is what makes caveat 3 come out right: a material that binds on
pickup and is nonetheless sold by a vendor costs what that vendor charges.

**What is still open, and it is a real question rather than a loose end.**

Reading the generated bind-on-pickup set out - 16 materials on Era, 44 on Burning Crusade, 43 on
Mists - shows it holds **three kinds of thing**, not one:

- drops a crafter goes and gets: Skin of Shadow, Blood of Heroes, Ogre Tannin. Alberto's case
  exactly.
- things earned rather than bought: **Primal Nether**, which is a reagent of 114 Burning Crusade
  recipes, and Nether Vortex.
- **crafted intermediates that bind**: Lionheart Blade, Drakefist Hammer, the Runed rods. These
  have recipes of their own, and therefore costs of their own.

All three are true to *no money buys this*, which is why the line says **not for sale** rather
than *farmed* - the first word written there, and wrong for two thirds of them.

But the third kind could be costed properly by recursing: a Lionheart Champion's cost is the cost
of a Lionheart Blade's materials plus its own. Nothing here does that, and it is not obvious it
should - a recursion needs a depth limit, a cycle guard, and a decision about what to say when a
sub-recipe is itself short of prices. Written down rather than done.

A worry that the **rods** were polluting the set as tools nobody consumes was checked and is
unfounded, though the first answer to it was half wrong. Tools proper - Arclight Spanner,
Blacksmith Hammer, Mining Pick, Skinning Knife - are consumed by no recipe at all, so no enchant
ever lists its rod. But *each rod is eaten by the recipe for the next one up* is true only from
Burning Crusade. Alberto corrected it and the tables agree: spell 7795 makes a Runed Silver Rod
out of a Silver Rod, 6 Strange Dust, 3 Greater Magic Essence and a **Shadowgem** on Era, and out
of those three plus a **Runed Copper Rod** from Burning Crusade on - the same spell id, a
different bill, which goes with a better rod standing in for a lesser one there and not on Era.
The deepest chain that creates is **ten** links, and the recursion's depth limit was counted
against it rather than guessed.

~~One thing left unverified: the Era bind-on-pickup set contains eight items with ids above
200,000.~~ **Identified by Alberto, 2026-09-12: Season of Discovery, and out of our perimeter.**
The pinned Era build is the 1.15 client, which carries that content whether or not anybody here
plays it.

**Counted rather than left as a feeling: 309 of the Era table's 1,674 recipes carry a spell id at
or above 400,000 - 13 KB, 22.6% of that table and 4% of the file.** They bring 66 materials
nothing else uses, which is where those eight oddities come from.

**They stay, and the reason is not the 13 KB.** The only cheap way to identify them is a cut on
the spell id, and that cut cannot tell Season of Discovery from **Anniversary** - which runs on
the same 1.15 client, is where Alberto plays, and is very much in perimeter. A filter that drops
real recipes to save four per cent of a file is the trade this project keeps getting caught by.
Left in, inert: a recipe nobody on this realm knows is never looked up, and if somebody does play
that realm Family is right for them for nothing.

---

## 72. Send a changed member's changed categories, not the whole member — DEFERRED 2026-09-13; points 1 and 2 built 2026-09-13

**Built 2026-09-13 as step 6 of the data-path review, on Alberto's yes**: point 1 (a mark per part,
made when the part is written, with the moments left out and the deadlines rounded to the minute)
and point 2 (the clocks travel beside the offering, as `offeringSeen`, and a held-back member's age
is brought forward on the far side). The sending mark carries no clock. **Still deferred**: points
3 to 6 - sending only the categories whose mark moved, the receiver merging them, a partial member
only to a link that has shown it merges, per-category marks in `have`. A member whose mark moves
still goes whole. `docs/WIDE-TRANSFER.md` §4 says what a mark is made of now.

**Deferred by Alberto, 2026-09-13**, with the measurements below in hand: *teniamo da parte questa
sezione di possibile ottimizzazione per il momento. Osserviamo come va Family su una famiglia più
grossa così com'è adesso, poi vediamo se val la pena di implementare.* Nothing of it is built except
the probe, `/family paycost`, which stays. The reading that would reopen it is a large family
exchanging as it is today: `/family widetime`, which now names who changed, and backlog 41.

**Asked 2026-09-13**, by Alberto, off `/family widetime` on Serena's side: *se un personaggio con
200 slot di borse e 600 ricette si sposta solo di zona rimandiamo anche tutte le borse e le
ricette?* Yes, today.

**Today.** A member has one mark (`sendingMark`, `Family/Wide.lua`): identity, the meta fields of
every granted category, the granted ids, `lastSeen`, and `Database:PayloadMark` - which is a mark of
**the whole encoded payload**, not of the granted parts of it. When that mark moves, `offering`
builds everything granted - bags and bank, equipment, professions with every recipe, talents,
quests, mail, auctions, reputations - and the far side's `onData` replaces the member outright
(`link.members[memberKey] = entry`). So a zone change, two coins or a quest ticked resend all of it.

**Found while answering, and it is the part that matters first: a login alone moves the mark.**
`Database:SetMeta` writes `lastSeen = time()` on every scan; `played`, `rested`, `bagsSeen` and the
other `*Seen` stamps move with a login; and **timestamps live inside the payload too** - the quest
scanner writes `quests.seen = time()` (`Scanners/Quests.lua`), the spellbook scanner a `seen` of its
own (`Scanners/Character.lua`) - so a rescan at login rewrites the payload string and moves the one
payload mark whatever was granted. Whether an identical rescan even produces identical bytes is not
measured: `LibSerialize` walks tables with `pairs`. The reading that settles it is written below.

**What it would take.**

1. **A mark per category, made when the record is written.** `Database:SetPayload` holds the decoded
   table at that moment, so fingerprinting each payload key there - with the `seen` stamps left out
   - costs nothing an exchange has to pay, and the exchange stays the cheap fold it became on
   2026-09-08. Meta fields that are clocks (`lastSeen`, `played`, `rested`, the `*Seen` fields) are
   left out of the marks the same way.
2. **The clocks go separately.** The far side shows *seen 12h ago*, and those values are small: they
   travel beside the offering list for members whose record did not change, so a login refreshes
   the age without resending the record.
3. **The sender sends only the categories whose mark moved**, and says which it sent.
4. **The receiver merges** the categories that arrived into the member it holds rather than replacing
   it, and keeps the rest. Absent-because-unchanged and absent-because-withdrawn are told apart by
   `granted`, which already travels with every member.
5. **An older receiver replaces**, and would lose every category not in the message. So partial
   members go only to a link that has shown it merges, learned the way `link.acks` is learned from a
   first `got`; everyone else gets whole members as today.
6. **The `have` list** carries per-category marks, or a member with any category missing is resent
   whole - the second is simpler and costs little, since repair is rare.

**The reading first**, because points 1 and 2 are worth building alone if the payload turns out to be
stable and point 1 is needed whatever it turns out to be. On a shared character: log in, wait for
the scans, `/run print(Family.Database:PayloadMark(Family:CurrentMember()))`; log out, log in doing
nothing, wait, run it again. Same number: the payload is stable and only the meta clocks move. A
different number: the payload's own stamps, or its byte order, move it at every login.

**How big it is worth.** Unmeasured: what one whole member weighs on the wire. Backlog 41's probe
weighs the `have` list; the same approach on `offering` would give the number this entry needs.

### The reading, and the inventory, 2026-09-13

**The reading came back different**: `ld1:7510:2347148292` before an idle relog and
`ld1:7510:1867974627` after. Same codec, same length to the character, different bytes - which is
what a `time()` of the same number of digits looks like, more than a change of key order would
(deflate rarely lands on the same length twice); suggestive, not proven. Either way the payload
moves at a login where nothing was done, so point 1 is needed before anything else is worth it.
**Key order does not matter to it**: `Codec:Fingerprint` sorts keys before folding (`Codec.lua`),
so a mark made from the decoded data is stable where the serialised string may not be.

**Every write of the payload**, read scanner by scanner. Each one reads the whole payload, replaces
its own key and writes the whole thing back through `Database:SetPayload`.

| Payload key | Written by, and when | Moves without anything changing |
|---|---|---|
| `bags` | `Bags:Scan`, 3 s after entering the world and 0.5 s after every `BAG_UPDATE_DELAYED` - **every loot** | none found inside the key |
| `bank` | `Bank:Scan`, when the bank is open | `bank.seen = time()` |
| `mail` | `Mail:Scan` at the mailbox; `addLetter` on posting or winning | `mail.seen`; each letter's `expiresBy = now + daysLeft` - a deadline worked out from time left, so it jitters by the seconds between two readings |
| `auctions` | `Auctions:Scan` at the auction house | `auctions.seen`; each auction's `expiresBy = time() + left` - same jitter |
| `quests`, `questObjectives` | `Quests:Scan`, 4 s after entering the world and on quest events | `quests.seen = time()` - **at every login** |
| `talents` | `Talents:Scan`, 3 s after entering the world | `talents.seen = time()` - **at every login** |
| `equipment`, `reputations`, `spells` | `Character:ScanNow`, 6 s after entering the world and on its events | none found inside the key |
| `achievements` | the stepped walk, 12 s after entering the world and on `ACHIEVEMENT_EARNED` - **split off `Character:ScanNow` on 2026-09-21** | `achievements.seen = time()` - **at every login**, on clients with achievements |
| `pets` | `Pets:Scan`, 5 s after entering the world, hunters and warlocks | `pets.seen = time()` - **at every login** |
| `professions` | `Professions:Scan`, on skill changes and recipe windows | each profession's `recipesSeen`; each recipe's `readyAt = time() + cooldown` - jitter |
| `crafts` | the Craft frame (Beast Training) | `crafts[id].seen = time()` |

**Four keys are in the payload and in no category** - `questObjectives`, `crafts`, `pets`,
`achievements` - so they are never shared and yet move the one payload mark every member is judged
by. A hunter's pet scan at login is enough to resend that hunter to a link that was granted only
their bags.

**Meta clocks** that move with a login or with time alone: `lastSeen` (every `SetMeta`), `played`
and `playedSeen`, `rested`, `bagsSeen` (every bag scan), `questsSeen`, `bankSeen`, `mailSeen`,
`auctionsSeen`, `currenciesSeen`, `specsSeen`; and the deadlines `mailExpiresBy` and
`itemCooldowns`, worked out from time left like the ones above.

**What that means for the design.** Leaving `seen` out is not enough: the deadlines worked out from
time left jitter too, and they are real data - a letter that expires is a letter that expires. They
need rounding before they are marked (to the minute is far finer than anything shown), not
removing. And since `bags` is rewritten on every loot, point 1 costs whatever folding `bags` costs,
times every loot of a session - which is the measurement below.

### What marking a part costs, read on two clients, 2026-09-13

`/family paycost`, read by Alberto just after login (so the counts are a login's, not a session of
play's):

| Part | Eccebombo, Burning Crusade, 70 | Malachia, Era, 55 |
|---|---|---|
| `bags` | 2.4 ms | 3.0 ms |
| `bank` | 2.0-2.7 ms | - |
| `equipment` | 0.7-1.0 ms | 0.8 ms |
| `mail` | 0.0 ms | - |
| `professions` | 13.5-15.7 ms | 9.2 ms |
| `questObjectives` | 0.2 ms | 0.3 ms |
| `quests` | 0.7 ms | 0.9 ms |
| `reputations` | 1.5-2.5 ms | 0.8 ms |
| `spells` | 1.6-1.7 ms | 0.6 ms |
| `talents` | 12.2-12.7 ms | 3.9 ms |
| whole record | 37.2-37.3 ms | 34.7 ms |

A login wrote 5 to 8 times, and opening the bank added one write, of `bank` alone - which is the
part counter reading what it was built to read.

**What it says.** The write that happens all session, `bags`, costs about three milliseconds to mark,
a fifth of a frame, and only when a loot actually moved something. The two expensive parts,
`professions` and `talents`, are written at login and when a window is opened, not while playing.
Folding only the part a write replaced - which the counter already tells apart - keeps the price of
a loot at the price of `bags`, where marking the whole record on every write would be over 35 ms,
two frames, every loot. So point 1 is affordable in the shape of *mark the part replaced*, and not in
the shape of *mark the record*. Not measured: what the write already costs before any mark is added,
since `SetPayload` serialises and deflates the whole record each time.

### Points 1 and 2 read in the game, 2026-09-13

Read by Alberto and Serena after deploying `d7b7319` on both accounts, each at *0 still compressed*
before starting. **Done here**: points 1 and 2 behave in the game as the harness says they do.
**Still deferred**: points 3 to 6, unchanged by these readings.

- **First exchange after updating**: Alberto *31 offered, 31 sent, 0 unchanged*; Serena *5 offered,
  5 sent*. Every member once, as `docs/WIDE-TRANSFER.md` §4 says the recipe change makes it.
- **`/family widetime` straight after**: Alberto *31 of 31 unchanged, marking 25 ms*, against
  *fingerprinting 421 ms* for the old road on the same line; Serena *4 of 5 unchanged, changed since
  sent: Malachia* - the character in play on that side, so a change after the exchange and not a
  fault. Which part moved is not named by the command and was not looked into: backlog 76.
- **Idle relog of Hooga on Alberto's side**: Alberto *31 of 31 unchanged*, and the answer to Serena
  *31 offered, 0 sent, 31 they already had*. Serena *5 of 5 unchanged*, after sending Malachia once
  more. **Hooga's age on Serena's panel moved forward with nothing resent** - `offeringSeen` doing
  what point 2 is for.
- **Reading the saved data** (`/family status`): Serena 34 ms on 5 members; Alberto 74 ms on 31,
  against 53 ms read after 74 (backlog 74). **Not explained**; to be read again at two logins at
  another time before anything is concluded. Step 6 added `partMarks` to every record written since,
  which is one candidate and is not measured.

---

## 73. A link to a family on a realm this character cannot reach says *nobody is online* — DONE 2026-09-13

**Built 2026-09-13, sentence only.** Where every character a link could whisper carries a realm outside
this character's group (`Guild:SameRealmGroup`), both the exchange's answer and the end of a walk say
*none of their characters is on a realm this character can reach* instead of *offline*; the walk's
line is said whatever the reports switch says. The whispers still go, so a wrong answer from
`GetAutoCompleteRealms` costs a sentence and never a link. A name with no realm counts as reachable.

**Found from play 2026-09-13.** Alberto logged in on Uga (Soulseeker, Alliance) with Serena online
on Malachia (Pyrewood Village, Alliance). The login walk probed all five of Serena's characters,
the client refused each as *not playing*, and Family said *None of Serena's 5 characters are
online. Nothing was sent.* A whisper typed by hand to Malachia was refused too. Specification §11.1
had said a realm is not a boundary; it is (corrected there the same day).

**Two faults, one cause.** The sentence is about the other person - *not online* - when the truth is
about where this character stands. And five whispers go to realms the client could have said in
advance it will not deliver to.

**What the client already knows.** `GetAutoCompleteRealms` answers this character's connected group
(measured on Era from Pyrewood Village: Pyrewood Village, Nethergarde Keep, Mirage Raceway; an empty
table on a realm with no partners). `Guild:SameRealmGroup` already asks it that way, with an empty
or absent answer narrowed to the exact realm.

**The shape it would take.** Candidates for a whisper are only characters in this character's group;
the others are not tried. Where that leaves none, the sentence says so: *none of Serena's characters
is on a realm this character can reach*, not that they are offline. The link and the panel stay as
they are - a family is still linked, and the next login on a reachable realm exchanges as usual.

**Before building, one reading** to confirm the call answers what the group actually delivers to, on
the client where it was found: on Uga, `/family guild names`, which prints `GetAutoCompleteRealms`.
Soulseeker's group should not contain Pyrewood Village.

**Read the same hour**: `GetAutoCompleteRealms() -> 1:{}(table)` on Uga - no connected realms at all,
which agrees with the refusal. Not built yet: two *script ran too long* reports arrived in the same
session and came first.

---

## 74. Whole-family questions decode every record, and some families have two hundred alts — DONE 2026-09-13

**Way 1 chosen by Alberto, 2026-09-13**: *l'unica strada logica che vedo è la 1. Capisco il costo in
disco (non è un problema) e potenzialmente di RAM - tuttavia anche se tenessimo compresso e
decomprimessimo a runtime, dopo la decompressione avremmo lo stesso uso di RAM, quindi il problema
per un utente con molti personaggi resta invariato.* Not built yet; the plan is agreed before the
migration, because it rewrites every record on every player's disk.

**Raised by Alberto 2026-09-13**, after `/family decodecost` read 31 records at 524 ms: *perché
comprimiamo i dati? Ricordati che abbiamo utenti con 200++ alt. Non è accettabile un crash perché
facciamo una ricerca prima di aver finito di decomprimere.*

**Why records are compressed.** `HANDOFF.md`, *Lazy, compressed storage*: the client parses every
saved variable at login, and on forty alts parsing every record was the largest single cost -
spent on characters nobody was about to look at. A compressed string loads almost for free and
is decoded only for the character being looked at.

**Why that premise no longer holds.** Many readers ask about everybody at once and decode every
record to answer: the recipe search, *who can make it* and *Can make it* (`Recipes.lua`), the
possessions index behind item tooltips (`Index.lua`), the whole-family gear, reputation and quest
views (`Character.lua`), the summary's sets, the guild share. At the measured rate, two hundred
alts is about three and a half seconds in the first such question of a session. The step-at-a-time
decode added the same day (`Database:WarmPayloads`) spreads it but needs about a minute at that
size, and the crash stays possible inside that minute. It is a stopgap, not the answer.

**Three ways, not chosen.**

1. **Stop compressing.** Records stored as tables, as borrowed members already are. No decode ever.
   The cost moves to the loading screen - a larger file to parse - where it cannot trip *script ran
   too long*; memory is what whole-family questions already fill. Existing records would be decoded
   once and rewritten, a step at a time.
2. **Keep compressing; add small uncompressed summaries** per member (recipe ids, item counts, and so
   on) written when the record is written, and read by every whole-family question. Every reader
   above changes, and each summary is a second place the same fact lives.
3. **Spread decoding across frames** and answer partially while it runs (*still reading 40
   characters*). No crash; an incomplete tooltip at exactly the moment it is looked at.

**The number that decides between 1 and 2**: what the records weigh uncompressed.
`/family decodecost` now prints it beside what they weigh stored.

**Read by Alberto 2026-09-13**, Era client in English, after the probe was corrected
(`/family decodecost`): *31 records, 521 ms*; *Stored: 163.7 KB. Uncompressed they would be about
267.2 KB*; slowest Deiana 53.4 ms (11.7 KB stored), Verysolid 41.4 ms (10.9 KB), Nervina 32.4 ms
(11.5 KB); *Of 49 recipe lists, 31 were read in a language other than this client's (enUS) and 0
carry no language at all* - every one of the 31 `frFR`, spread over twelve characters. Compression as stored saves about 1.6 times. The build is paused for a
second opinion (`docs/REVIEW-DATA-BRIEF.md`), which also asks whether decoding is the cause of the
crashes at all: 31 French lists mean most recipe names on that client are asked of the client
during a first whole-family pass.

**The review came back, and three readings answer that question** (`docs/REVIEW-DATA-HANDOFF.md`).
Taken by Alberto 2026-09-13 on the same client once everything was decoded:
`Family.Database:WarmPayloads()` printed `false`; `Family.Recipes:KnowersOf(nil, 0, "Lesser Magic
Wand")` answered 3 in 1 ms, then 2 ms; `Family.Recipes:Search("ar")` answered 149 in 15 ms, then
10 ms. Warm, the walk and the names cost milliseconds; decoding the 31 records costs over half a
second in one frame. **So way 1 is the fix for the crash**, and it stays chosen. The plan is
amended by the review's step 4: a per-session nonce in the write stamp, the migration folding the
old string before replacing it and writing `entry.mark` without going through `SetPayload`,
`WarmPayloads` visiting only records still stored as strings, and no per-part marks in this slice.
Before it, the review's step 3: the harness covers the `plain` codec, which it has never run, and
`/family status` prints Family's load time for a reading before and after. Step 4 waits for
Alberto's *procedi con il 4*. Not measured: names not yet known at the first question of a session.

**Baseline for the loading screen, read by Alberto 2026-09-13** on Classic Era, 31 characters,
records stored compressed (163.7 KB): `/family status` after two full logins said *saved data read
at login in 34 ms* and *28 ms*. The same line is read again after 74 is deployed, on the same
account.

**Built 2026-09-13, on Alberto's *procedi con il 4*.** The checks that close the slice, written
before the code:

1. A write stores the table itself (`codec = "plain"`) and stamps `entry.mark`; two writes give two
   marks; two sessions writing in the same second with the same count give two marks (the nonce).
2. A record forgotten and written again in the same second has a different mark.
3. A record still stored as a string, read once, is stored as the same table afterwards, with
   `entry.mark` equal to the fold of the string taken before it was replaced; the read calls no
   `SetPayload`, announces no change and invalidates nothing in the index.
4. **`sendingMark` of a member is identical before and after its record is migrated**: a link that
   had sent the member holds it back afterwards (`Wide:MarkCost`, `Wide:MarkGaps`).
5. **The recipe-name walk steps past a migrated member it had already read.**
6. A plain record with no mark is stamped at the first `PayloadMark`, and answers the same mark
   after that; the mark survives a round trip through the saved shape.
7. `WarmPayloads` visits only records still stored as strings, and finds nothing once none are left.
8. `/family status` says how many records are still stored compressed.
9. The eleven checks in `RUN.plainUntil74` pass on the plain pass, and the list is gone.

All nine are in `tests/Harness.lua` (the blocks *records are unpacked a little at a time after
logging in* and *a record from before backlog 74 keeps its mark when it is rewritten plain*); the
gate and the mutation run are in DECISIONS. Spec §10 item 12 was aligned afterwards (`17086f6`).

**Read after the deploy of `1f55abc`, by Alberto 2026-09-13**, same Classic Era account, 31
characters, `/family status`, the saved file backed up first:

| When | Still compressed | Saved data read at login |
|---|---|---|
| Baseline, before 74, two logins | all | 34 ms, 28 ms |
| First login after the deploy, just after arriving | 19 | 28 ms |
| Same login, about ten seconds later | **0** | 28 ms (the same login's figure) |
| Second login | **0** | **53 ms** |

Straight after the second login, without waiting: a search for *ar* on the Professions panel and
the tooltip on an enchanter's wand or rod row - **no error**. So the conditions for closing are met.

**What it cost.** The first login still read the compressed file (28 ms, within the baseline). The
second read the same family stored plain: **53 ms, 19 to 25 ms more than the baseline's 34 and 28,
about 1.6 to 1.9 times** - one reading, at the loading screen, where no script limit applies,
against 521-524 ms that the first whole-family question used to spend in one frame. Carried
straight to two hundred characters that is about 340 ms; arithmetic on one reading, not a
measurement. **19 still compressed rather than 31** at the first look is not explained by a reading:
the warm-up starts three seconds after arrival and takes one record every 0.3 s, which would have
rewritten twelve about seven seconds in - consistent, not checked.

## 75. After the first release with the recipe index, take out the walks it replaced — DONE 2026-09-18

**Asked by Alberto 2026-09-13.** `Recipes:ScanSearch`, `Recipes:ScanKnowersOf` and
`Recipes:ScanCrafters` stay in `addons/Family/Recipes.lua` only so that the harness can hold the
indexed `Search`, `KnowersOf` and `Crafters` to them row for row (`RUN.compareRecipeReaders` in
`tests/Harness.lua`, called at three points). Once a release carrying `RecipeIndex.lua` has been
played without a difference reported, the three walks and the comparison go, together: the
comparison asks nothing without them, and they are read by nothing else. Removing code from the
tree is Alberto's to authorise when the time comes.

**Done 2026-09-18, on Alberto's *lets proceed to removing*,** with 4.2.0 published and played and no
difference reported. The three walks went from `Recipes.lua` with `everybody()`, which only they
called, and the comparison went from the harness with `RUN.dumpAnswer`, which only it called: three
checks fewer, every other check line the same. The walks carried the reasons - the reports from play
behind the one-line-per-member rule, the once-each rule, the timer merge, the sort orders - and the
indexed readers had been written bare beside them, so those comments were moved onto `KnowersOf`,
`Search`, `Crafters` and `cooldownOf` rather than lost. Two mutation anchors split by the moved
comments were re-anchored on the same code.

---

## 76. `/family widetime` names what moved for a member it counts as changed — DONE 2026-09-23, not yet seen in game

**Built 2026-09-23** as written below, with one field fold per field (so *zone*, not *character*).
`Database:PartMarks` hands over a copy of the part marks. The pieces are kept when the mark they
belong to is written, at the client-took-it callback and at `onGot`, and pruned with `link.sent`.
Saved-data size and load time were not measured; `/family status` before and after is still the
way to read them.


**Asked by Alberto 2026-09-13**, off Serena's reading *4 of 5 unchanged, changed since sent:
Malachia* (backlog 72, *Points 1 and 2 read in the game*). Malachia was the character in play, so the
change was taken as legitimate - but that was inferred from who was playing, not read. The line
should say what moved - `bags`, `zone`, the grants - so that a *changed* is read rather than guessed.
Not built; what follows is the cost, read from `addons/Family/Wide.lua` and
`addons/Family/Database.lua` on the day.

**Why it cannot be worked out from what is kept today.** `link.sent[memberKey]` is one opaque string,
the sending mark as it went out. Nothing of what was folded into it is kept, so the command can say
*different* and nothing more. What was folded (`sendingMark`) is three things, and the answer can
be any of them:

1. **The record mark**, a fold of `entry.partMarks` - **every part of the record, granted or not**,
   including the four parts in no category (`questObjectives`, `crafts`, `pets`, `achievements`).
   So a *changed* can come from a part the link is never sent; naming it would show that plainly.
2. **The identity fields and the granted meta fields without the clocks**: 7 identity fields and 31
   more across the categories, counted from `IDENTITY` and `CATEGORIES` - `zone`, `money`, `level`,
   `skills` and the rest. A character in play most likely moves one of these, not a part.
3. **The granted category ids**: a grant changed on this side.

**What it would take.**

- **Kept at build time, on this side only**: beside `job.marks[memberKey]` in `worthSending`, a copy
  of the member's part marks as they were folded, a small fold per meta field (or per category's
  meta fields), and the granted ids - saved in the link as, for instance,
  `link.sentParts[memberKey] = { mark = ..., parts = {...}, meta = {...}, ids = {...} }`.
- **Not inside `link.sent`**: that table is replaced outright by the far side's `have` (`onWant`)
  and written from their `got` (`onGot`), and the far side holds only the opaque string. Putting the
  parts inside the mark would change what leaves the machine, and is not what is asked. So the
  shadow table is trusted only while its `mark` equals `link.sent[memberKey]`; where they differ
  (a repair from `have`, a `got` for a batch built in an earlier session) the command says *part not
  known* rather than guessing.
- **Kept in step with `link.sent`**: dropped where `forgetWhatTheyHold` drops it, and pruned where
  the two forget loops over `link.sent` prune members no longer offered.
- `Wide:MarkGaps` compares the shadow against a fresh `sendingMark` broken into the same pieces and
  returns the names; `/family widetime` prints them after each name on *Changed since sent*, which
  is one more string in four locales.

**Cost.**

- **Saved data**: at most 14 part marks, 38 meta folds and the ids per member per link; each a
  number of up to ten digits and a key. About 1.5 KB a member at worst, so about 45 KB for Alberto's
  31 on one link - estimated from those counts, not measured. One fold per category's meta fields
  instead of per field brings it to about 28 entries a member, and names *character* rather than
  *zone*.
- **Load time**: that is more saved data read at every login, on the reading that 74 ms against
  53 ms is not yet explained (backlog 72). It should be read with `/family status` before and after.
- **At an exchange**: the part marks are already computed and are copied; the meta folds are small
  and made only for members actually built, never for a member held back. Not measured.
- **Checks**: a loot names `bags`; a zone change names the zone field (or *character*); a grant
  change names the grants; a record part in no category is named; a shadow whose mark no longer
  equals `link.sent` says *not known*; the shadow is dropped with `link.sent`. Each with a mutation.
- **Files it would touch**: `addons/Family/Wide.lua`, `addons/Family_UI/Slash.lua`, four locales,
  `tests/Harness.lua`, new `tools/mutations/*.mut`, `docs/WIDE-TRANSFER.md` §4.
- **Nothing on the wire changes**: no field added to a message, no limit, no cadence.

---

## 77. A family of two hundred, read in the game — DONE 2026-09-13

**Asked by Alberto 2026-09-13.** Every number about a large family so far is arithmetic from 31
characters: the loading screen's *about 340 ms at two hundred* (backlog 74), and the six minutes of
wire for 210 members in `docs/WIDE-TRANSFER.md` §2. This entry is the readings that replace them,
taken on a family built with `tools/grow-family.lua` (`docs/DATASOURCES.md` §4 says how to run it).

**What the family is: six full characters, five medium and seven bank alts are real, the rest
copies.** Each copy is one of those eighteen records, faithful, under a new name on Pyrewood
Village, Nethergarde Keep or Mirage Raceway. Alberto's account goes from 31 members to 210 (179
copies), Serena's from 5 to 55 (50 copies). Copies carry no mark, so the first question that needs
one pays for making it, and no Wide grant, so nothing is shared until granted in the grid.

**Putting the files in place is Alberto's**: each account's `Family.lua` backed up, then replaced by
`Family-grown.lua` from `tools/live/<account>/`, renamed; the backups are what puts both accounts
back afterwards.

### Readings to take

**1. Two hundred, with Wide Family switched off.** On Alberto's account.

- `/family status` at two logins in a row: the time to read the saved data, and *still
  compressed* (expected 0: the copies are stored plain).
- `/run UpdateAddOnMemoryUsage() print(GetAddOnMemoryUsage("Family").." KB")` on the original
  file before the swap and on the grown one after.
- **Twenty seconds after logging in**, before the recipe index has finished its steps (one member
  every 0.3 s from five seconds in, so about 60 s for 210): a two-letter search, and the tooltip
  of an enchanting product, timed with the commands of 2026-09-13
  (`docs/REVIEW-DATA-HANDOFF.md` §2):
  `/run local c=debugprofilestop local t=c() local r=Family.Recipes:Search("ar") print(#r, math.floor(c()-t).." ms")`
  `/run local c=debugprofilestop local t=c() local r=Family.Recipes:KnowersOf(nil, 0, "Lesser Magic Wand") print(#r, math.floor(c()-t).." ms")`
- **The same two once the warm-up has finished**, each twice in a row.
- Any error, freeze or crash, with when it happened.

**2. Wide Family, fifty against fifty.** Alberto grants Serena's side 50 of his copies, Serena
grants all 50 of hers.

- `/family widetime` on both sides before the exchange.
- The transfer line on both sides (*N offered, N sent, ...*), and how long from start to the last
  member arriving.
- `/family widetime` on both sides after it.

**3. Wide Family, two hundred against fifty.** Alberto grants all 210 members.

- The same readings as block 2. The transfer time is the *210 members, one link, about 6
  minutes* row of `docs/WIDE-TRANSFER.md` §2, measured for the first time.

What crosses the wire is Alberto's to choose in the grid, after block 1 has been read with the
family standing still.

### The readings, all taken in the game, 2026-09-13

**DONE 2026-09-13.** Six full characters, five medium and seven bank alts real, the rest copies.

**1. Two hundred, Wide Family off.** Alberto, 210 members, 7.29 MB of saved data: two logins, *0
still compressed*, *saved data read at login* **255 ms and 258 ms**, against 74 ms at 31;
`GetAddOnMemoryUsage` **37,704 KB**. Twenty seconds after logging in, the search and the tooltip
gave no error; with the warm-up finished, `Search("ar")` **145 rows in 30 ms** and `KnowersOf` for
the wand **19 in 7 ms**. Serena, 55 members: **82 ms**. No Lua error and no lag at login on either.
The *about 340 ms at two hundred* of backlog 74 was straight-line arithmetic and came in high.

**2. Wide Family, 73 against 55** (members granted on Alberto's side and on Serena's). `/family widetime`: Alberto *73 of 73 unchanged, marking 72 ms*, the old road's fingerprinting
1232 ms; Serena *55 of 55 unchanged, 43 ms*, old road 789 ms.

**3. Wide Family, 210 against 55**, read on Alberto's side only: *210 offered, 210 sent*, then
*210 of 210 unchanged, marking 169 ms*, old road 2897 ms. Searches, folds and tooltips across the
whole enlarged family were instant, runed rods included. `/family widecost`: *55 marks held, 1.1 KB
on the wire*. The transfer itself, timed with `Comm:Pending` - **6 min 34 s** from *Update now*,
9.3 messages a second throughout, *8142 x number 0* - is written in `docs/WIDE-TRANSFER.md` §2 with
what that answer does and does not say, and why a first reading by eye of 15-20 minutes was the
reason to time it.

**The offering's weight**, worked out off the game with the real libraries on the files in
`tools/live/`, batches of twelve at level 1: 31 members 128 KB (4.1 KB a member), 210 members
771 KB (3.7 KB), 55 members 161 KB (2.9 KB).

**Found at that size**, each its own entry: the Wide panel open during the 210 transfer makes the
game stutter (78); grants ticked with Wide Family off do not start an exchange when it is switched
on (79); the broker's bar text wraps and its tooltip runs off the screen (80).

---

## 78. The Wide Family panel stutters the game while a large transfer is going out — DONE 2026-09-13

**Reported by Alberto 2026-09-13**, reading backlog 77: with 210 members going to Serena, the game
stuttered while the Wide Family panel was open; with it closed, everything was normal.

**Why, from the code.** While anything is queued and the panel is shown, `frame:Refresh()` re-arms
itself once a second (`Family_UI/Wide.lua`, the block under *A count that stands still is worse
than no count*, from `3c4275a`, 2026-09-08). It exists to keep the queue's count moving, and it
redraws the whole panel to do it: every member row of the open link and a tick box per category -
210 rows and twelve categories, about 2,500 cells, laid out, resized and set once a second for the
six and a half minutes of the transfer. At 31 members that was invisible.

**What it would take.** Redraw only what a draining queue changes - the link's status line with the
count of what is still going out and the confirmed count - on the one-second timer, and leave the grid to the
repaints caused by a record or a grant changing. The count and the lines it sits in are already
worked out in one place (`Wide:InFlight`, `Wide:Confirmed`), so the change is to split that line's
drawing out of `Refresh` into something the timer can call alone.

**Cost.** One file, `addons/Family_UI/Wide.lua`, plus a check in `tests/Harness.lua` that the
one-second tick touches no grid cell while a transfer is in flight and the status line still moves,
with its mutation. Reading after: the same 210 transfer with the panel open, stutter or none.
Not measured: how long one `Refresh` takes at 210; a `debugprofilestop` around it would say before
anything is changed.

**Built 2026-09-13, as written.** The transfer line's words are one function, `transferText`, drawn
by `Refresh` and rewritten by the one-second tick, which lays nothing out: it sets the text of the
lines the last `Refresh` drew, and calls `Refresh` only where a link gains or loses a line, which
moves the rows under it. Records arriving and confirmations still repaint through
`Database:Changed`. **Not measured before building**, against what this entry proposed: no
`debugprofilestop` reading of one `Refresh` at 210 was taken, so that the stutter is this timer is
still the reading from play (open, stutter; closed, none) and the code. **Checked**: with a transfer
in flight the tick, run from the timer it was armed on, moves the count from 42 to 41 to 40 with no
layout (`UI:ListWidth`, which `Refresh` asks first, never called); mutation
`wide-panel-tick-redraws-everything`. Not checked: the fallback to `Refresh` when a line appears or
goes. **Reading to take**: the 210 transfer with the panel open - stutter or none.

---

## 79. Grants ticked with Wide Family off do not go when it is switched on — DONE 2026-09-15, seen working in game

**Reported by Alberto 2026-09-13**, reading backlog 77: ticking grants in the grid while Wide
Family was switched off, then switching it on, started no exchange; *Update now* was needed.

**Why, from the code.** A grant ticked asks for an exchange three seconds after the last click
(`docs/WIDE-TRANSFER.md` §3), and `Wide:ExchangeWith` refuses while the feature is off
(`Wide.lua`, *Wide Family is not switched on*), so those requests go nowhere. Switching the feature
on (`Wide:SetEnabled`) only stores the flag. What announces on being switched on is the other
switch, *Exchange automatically* (§5, *The switch governs what begins*, backlog 47). So the
behaviour is consistent with what is written; it is not what somebody who has just ticked the grid
expects.

**Two ways out, Alberto's to choose.**

1. **Say it**: with the feature off, a line under the grid that grants ticked now go when it is
   switched on and *Update now* is pressed. One locale string in four languages, one check that the
   line shows only while off. Nothing leaves the machine differently.
2. **Change it**: switching the feature from off to on sends a `hello` per link, as switching
   automation on already does, so the other side answers and the grants go. A change to what leaves
   the machine at that moment - one short message per link - and one check with its mutation that
   the switch sends once per link and never when it was already on.

**Cost.** Either is small: `addons/Family_UI/Wide.lua` (1) or `addons/Family/Wide.lua` (2), the
locales, `tests/Harness.lua`, a mutation, and `docs/WIDE-TRANSFER.md` §5 for (2).

**Chosen by Alberto 2026-09-13: the first way**, the line in the panel, when this is built. No
`hello` on switching the feature on.

**Built 2026-09-15, the first way, confirmed again that day.** While the feature is off,
`addons/Family_UI/Wide.lua` draws one line in the open family's section of what they may see: what
is ticked is kept and not sent, and goes once the feature is switched on and *Update now* is
pressed. Switching the feature on still sends nothing. The string is in the four locales.

**Moved above the grid the same day**, on Alberto's screenshot of it drawn under the grid: under it,
the line is read after the ticking it is about. It now sits between *Nothing is ticked to begin
with* and the column labels. Four checks in `tests/Harness.lua` beside *and does not claim to be a
lock*: absent while on, present when switched off, above the labels row, gone when switched back
on. Three mutations, all caught: `ticks-while-off-are-never-explained`,
`ticks-while-off-explained-while-on` and `ticks-while-off-explained-under-the-labels`.

---

## 80. The broker wraps in the bar and its tooltip runs off the screen at two hundred — DONE 2026-09-13 for the tooltip; the bar stays a note

**Reported by Alberto 2026-09-13**, reading backlog 77, on his side only, at 210 members.

1. **The bar text wraps** onto two lines in the top bar: *210 62482g 83s / 21c*.
2. **The tooltip grows wider than the screen.** `Family_UI/Broker.lua:407-408` puts the names of
   every member with a crafting cooldown ready into one right-hand cell, joined with commas - 44
   names in this family. The trimming that keeps the tooltip on screen (`budget` at `:288`) counts
   rows, not width, so it does not see it. The money column ends at the right edge and the names
   are off the screen.

**Proposed cure, from Alberto**: the count on that line, with the list left to the Cooldowns
panel; or `UI:ShowAtMost` (`Family_UI/Window.lua`) on the names, *and N more*.

**Cost.** A small slice: `addons/Family_UI/Broker.lua`, a locale string for *N members* or *and N
more* if the existing ones do not fit, `tests/Harness.lua` and a mutation. **Its check: the width of
that line does not grow with the number of members** - the same tooltip drawn at 5 and at 50 members
with cooldowns ready gives a line of the same length. The bar text's wrap is a separate question
- what the broker display does with a long text is the display addon's - and needs a reading of
which display it was before anything is changed.

**Built 2026-09-13, point 2 of the entry: the count.** The *Crafting cooldowns ready* line says
*44 members*, with the same singular and plural strings as the mail line under it, and the list is
left to the Cooldowns panel. Checked in `tests/Harness.lua`: with 12 and with 44 members ready the
line and the widest line of the tooltip are the same number of visible characters, and no name is on
it; mutation `broker-cooldowns-lists-every-name`. Chosen over `UI:ShowAtMost` on the names because
ten names are still ten widths of whatever those names are, so the tooltip would still widen with
long names; a count does not.

**Point 1, the bar text wrapping, stays a note.** The broker display is **Arkana** (formerly
ChocolateBar), Alberto 2026-09-13. The text is `%d  %s` - members, two spaces, `UI:Money`
(`Family_UI/Broker.lua`, `UI:UpdateBroker`) - and it did not wrap at 31 members; 210 is one character
more. Moving the count out, or dropping silver and copper above 10,000 gold, gains about as much.
How Arkana sizes a plugin's text is not read here, so no cure is written for it; if it wraps again
at a width Family controls, that is the reading that reopens this.


## 81. An audit of the auction prices Family has collected: list, sort, delete, and keep an item out — DONE 2026-09-15, seen in game on TBC and Mists

Asked by Alberto 2026-09-15, from play on Mists. Two members' Worth came to 921,865g and
1,150,577g. It was not arithmetic: a couple of items had been recorded at a *huge* price of one,
from listings somebody - a player or a bot - had put up far above the market. Once the auction house
was looked at again and showed normal listings, the recalculated Worth was reasonable. *There is I
guess no way to prevent this*; what is wanted is a place to see it and correct it.

**What is asked for.** A panel listing every auction price collected; filtered by item; sorted by
price, up and down; an entry that looks false can be **deleted**; and an item can be **banned from
acquisition** - no price taken for it from the auction house - until it is lifted by hand, once the
misleading listings are seen to be gone.

**What exists today, read 2026-09-15.**
- The store is `FamilyDB.auctionPrices[market][variant] = { p = <copper for one>, at = <time> }`
  (`Auctions:Prices`, `addons/Family/Scanners/Auctions.lua`). A market is realm and faction, and a
  goblin house is a market of its own that both sides of the realm are valued from, their own side
  first (`priceIn`, `addons/Family/Index.lua`). A variant is an item id, or `"id:suffix"` for a
  random enchantment.
- Filled by two routes: the browse list on the modern client, taking `minPrice` as the price of one,
  and the list reader, dividing a stack's buyout by its quantity. Both keep the lowest price seen in
  one visit and replace the old reading on the next (`Auctions:KeepEach`; the specification's
  vendor-and-auction-prices paragraph). So a lone inflated listing wins whenever nothing undercuts it
  in that visit, and stays until the next visit that sees the item.
- Nothing lists the store, nothing deletes from it, and nothing refuses an item. The only control is
  the Extras switch `auctionPrices`, which is all or nothing. Worth already falls back to what a vendor
  pays for a copy with no auction price, so a deleted or banned price has somewhere honest to go.
- The auction window already has a Family tab (3.0.0), with *Read it all* and the read's progress on
  it.

**Open questions before anything is built.**
1. Where the panel lives: the Family tab on the auction window, a tab in the Family window, or an
   Extras page.
2. Which markets it shows: the one you are standing in, or every market with a selector.
3. Whether a ban also clears the price already held, or only stops new ones.
4. Whether a ban is per market or for the item everywhere.
5. Whether the list should point at likely false positives on its own - a price of one many times
   what a vendor pays, or many times the reading it replaced - or stay a plain list sorted by price.

**Cost, roughly.** One domain end to end: the ban list and a delete in `Auctions.lua` and the store,
the filing routes refusing a banned item, the panel in `Family_UI`, locale strings in five languages,
`tests/Harness.lua` and mutations. The specification's paragraph on auction prices gains the ban.

**Answered by Alberto 2026-09-15.**
1. **An Extras page.**
2. **One list of every market's prices**, with a filter to show one market at a time.
3. **A ban clears the price already held** - *required to fix existing rogued totals*.
4. **A ban is per market.** The store is already keyed that way (`FamilyDB.auctionPrices[market][variant]`),
   so a ban sits beside the price it refuses. Worth knowing when it is built: a member is valued from
   their own side's market first and the goblin house's second (`priceIn`), so banning an item in one
   leaves the other's price for it in play until that one is banned too.
5. **Sorted by price by default, with likely troll prices highlighted.** Not *many times what a vendor
   pays*. A start: **ten times or more the price it replaced**, or **many times the average of the
   other listings**.

**What the store can and cannot say about point 5, read 2026-09-15.** `KeepEach` keeps `{ p, at }` and
nothing else: the price a reading replaced is overwritten, so *ten times the price it replaced* needs
the previous price kept beside the new one from now on - nothing already collected can be judged that
way. And within one visit the lowest listing wins, so an inflated price is only ever filed when nothing
cheaper was listed in that visit: in exactly the case that matters there are no other listings in that
reading to average. Two signals the store does hold without new data: the same item's price in the
**other markets** Family has read (the other side, the goblin house, other realms), and how old the
reading is. How many listings a reading was taken from would need counting as it is filed.

**Built 2026-09-15.** Extras gains an *Auction prices* view (`Family_UI/PriceAudit.lua`) over
`Auctions:Audit` (`Family/Scanners/Auctions.lua`). Suspect: ten times the price replaced, or ten times
the median of the same item in the other markets. Delete, Ban (clears the price) and Lift, per market;
both filing routes refuse a banned item. Checked in `tests/Harness.lua` under *auditing the auction
prices Family collected*, with mutations `price-audit-*`. **Changed the same day**: a ban keeps
the price out of Worth and recipe costs and no longer stops readings (DECISIONS). **Owed: a look at it in the game** - the
page's widths in five languages, and a real store of thousands of prices paging and sorting without a
stall.

## 82. A switch to turn the folding of long lists off — DONE 2026-09-15, seen working in game

Asked 2026-09-14 by a user, relayed by Alberto: *the system works very well*, but the user wants to
be able to turn it off when they feel like it.

**What exists today, read 2026-09-15.** Folding is entry 64's rule: `UI:FoldDepth`
(`addons/Family_UI/Window.lua`) folds nothing where a page fits, and otherwise folds every block on
the page to the deepest depth from ten down to three (`UI.FOLD_LEAST`) that brings it back under the
rows `UI:RowsThatFit` measures. Four lists call it: the possessions search
(`Family_UI/Contents.lua`), the whole-family reputations and quests (`Family_UI/Character.lua`, two
calls), and the Crafting set (`Family_UI/Summary.lua`, `UI.CRAFTING_PEOPLE`). A folded block ends in
*and N more* through `UI:ShowAtMost`. There is no setting for it: nothing in Options or Extras reaches
`FoldDepth`.

**The natural shape**, not yet decided: one option read inside `UI:FoldDepth`, answering *nothing
folds* when off, so the four callers change together and none is missed. Open: whether it lives in
Options or Extras, whether it is one switch or per list, and whether it is remembered - Family's
rule elsewhere is that a preference is remembered and a question asked once is not.

**Built 2026-09-15.** One switch under Options, *Fold long lists to fit the page*, ticked unless
unticked and remembered as `FamilyDB.foldLists` (`false` is off, unset folds as before). `UI:FoldDepth`
answers *nothing folds* when it is off, measured page or not, so the four lists follow it together.
Checks under backlog 64's section, the quests page and backlog 85's Options check; mutations
`fold-switch-*`. Seen working in the game 2026-09-15 (Alberto: *deployed and tested 82, it works*).

## 83. The audit page: pick an auction house category and subcategory — DONE 2026-09-15, seen in game on Mists

Asked by Alberto 2026-09-15, from the first look at backlog 81's page: a picker for the auction
house's categories and subcategories, **listed in the same order the auction house lists them**.

**What exists today, read 2026-09-15.** The price store keeps `{ p, at, was }` per market and variant
and nothing about what kind of item it is (`Auctions:KeepEach`, `addons/Family/Scanners/Auctions.lua`).
The page narrows by market and by a name already written down, nothing else
(`addons/Family_UI/PriceAudit.lua`). The one place Family asks an item's class is
`addons/Family/Recipes.lua`, from `GetItemInfo`, falling back to `GetItemInfoInstant` where the client
has it.

**Not read yet, and the first thing to read:** where each client keeps the auction house's own list of
categories and their order - the older house's browse filters on Era and TBC and the newer house's on
Mists are different interfaces - and whether an item's class and subclass can be had for thousands of
items without asking the client in the way backlog 22 measured as a ten-second freeze.
`GetItemInfoInstant` is the candidate, to be probed on all three clients before anything is built on
it.

**The probe, 2026-09-15: `/family ah categories`** (`addons/Family_UI/Slash.lua`). It prints whether
`Blizzard_AuctionUI` and `Blizzard_AuctionHouseUI` are loaded; `AuctionCategories`, and for each
category in its order its name, the first filter as `classID/subClassID/inventoryType (count)` and
its subcategories the same way; whether `GetItemInfoInstant` exists; and, over every item in the price
store, how many it classed, how long that took in milliseconds, and five samples as
`id=classID/subClassID`. **To be run on all three clients, once with the auction window closed and
once with it open**, since the categories may belong to the window's own addon.

## 84. Mail returned to a family member is not counted as in post — DONE 2026-09-15, seen working on TBC

Reported by Alberto 2026-09-15: when a character **returns** a letter it received from another
character, the returned letter is not counted under *In post* for the character it goes back to.

**What exists today, read 2026-09-15.** *In post* is `Family.Mail:InPost` over letters marked `inPost`
(`addons/Family/Scanners/Mail.lua`, and `CELL.inpost` in `addons/Family_UI/Summary.lua`). Two things
write such a letter: a letter this client sends, recorded against the recipient on
`MAIL_SEND_SUCCESS` after the `SendMail` hook, and an auction won (`Mail:CommitWon`). Nothing in
`Mail.lua` refers to `ReturnInboxItem`, so a letter sent back is recorded nowhere until its sender
opens their own mailbox.

**To find out before building:** what the client says when a letter is returned - whether
`ReturnInboxItem` can be hooked on all three clients, which event confirms it, and what is still
readable about the letter (sender, money, attachments) at that moment, since the letter leaves the
inbox. And whether the sender is a family member, which decides whether there is anyone to record it
against.

**83, the probe read on Mists, 2026-09-15** (two runs, pasted by Alberto):
- `Blizzard_AuctionUI` false, `Blizzard_AuctionHouseUI` true; `AuctionCategories` a table of **12**, in
  the house's order: Weapons, Armor, Container, Consumable, Glyphs, Trade Goods, Recipe, Gems,
  Miscellaneous, Quest Items, Battle Pets, WoW Token.
- Each category and subcategory carries `filters` of `classID/subClassID/inventoryType`. A category's
  filters are its subcategories' together (Weapons 17, seventeen subcategories). Armor's subcategories
  carry several each - Cloth 11, Leather 10, Mail 10, Plate 10, Miscellaneous 6 with inventory type 1 -
  which reads as a third level of slots; the probe now prints a third level's count in brackets.
  WoW Token has no filters. Companion Pets sits under Battle Pets with the filter `15/2`, a
  Miscellaneous class, so a category is not always one class.
- `GetItemInfoInstant` classed **11,050 of 11,050** stored items, in **47.5 ms** and **56.3 ms**.
- **Still to read:** Era and TBC; a Mists run straight after logging in, before the auction window has
  been opened, to see whether the list exists without it; the third level now printed; and how an
  item's slot (`GetItemInfoInstant` answers `INVTYPE_*` words) is compared with a filter's numeric
  `inventoryType`.

**83, the probe read on Era and TBC, 2026-09-15** (each once with the auction window closed and once
open):
- **Closed, there is no list.** `Blizzard_AuctionUI` false and `AuctionCategories` nil on both; opened,
  `Blizzard_AuctionUI` true and the table is there - 11 categories on Era, 12 on TBC. So the list exists
  only once the auction window's own addon has loaded. (Mists's two runs both had it loaded.)
- **Era**: Weapons, Armor, Container, Consumable, Trade Goods, Projectile, Quiver, Recipe, Reagent,
  Miscellaneous, WoW Token (China Only). Consumable, Trade Goods, Reagent and Miscellaneous have **no
  subcategories** on Era.
- **TBC**: Weapons, Armor, Container, Consumable, Trade Goods, Projectile, Quiver, Recipe, Gems,
  Miscellaneous, Quest Items, WoW Token (China Only), all but the last four with subcategories.
- The order and the names differ by client (Mists has Glyphs and Battle Pets and no Projectile or
  Quiver), which is the case for asking rather than shipping a table.
- `GetItemInfoInstant` classed every stored item on both: 4,883 in 35.8 and 30.3 ms on Era, 7,143 in
  44.2 and 50.6 ms on TBC.
- **Still to read, with the probe as of this commit:** every slot number Armor's subcategories filter
  on, and whether the client offers `C_Item.GetItemInventoryTypeByID` or `Enum.InventoryType` to turn
  an item's `INVTYPE_*` word into that number. The third-level count is no longer needed for a
  two-level picker.

**83, the slots, read on all three clients 2026-09-15:** Armor's subcategories filter on the same slot
numbers everywhere (Miscellaneous 1 2 4 11 12 23; Cloth 1 3 5 6 7 8 9 10 16 20; Leather, Mail and
Plate the same without 16), and all three offer `C_Item.GetItemInventoryTypeByID`, whose answers
matched the `INVTYPE_*` words (feet 8, wrist 9, chest 5, hand 10, neck 2, head 1, shoulder 3, waist 6).

**Built 2026-09-15.** `Auctions:RememberCategories` writes the two levels of `AuctionCategories` into
`FamilyDB.auctionCategories[interface/locale]` a second after the auction window opens and whenever
the page is drawn with the list loaded; `Auctions:Categories` reads it back. `Auctions:ClassOf` asks
`GetItemInfoInstant` and `C_Item.GetItemInventoryTypeByID` once a session per item, and
`Auctions:InCategory` matches any one filter. The page has a category and a subcategory button on a
line of their own, each opening a list in the house's order; the page is 18 rows since. Checks under
*auditing the auction prices Family collected*, mutations `price-audit-category-*`. **Owed: a look in
the game** on each client, and the lists' length on Mists (Weapons has seventeen subcategories).

## 85. An Options switch: Possessions draws the bags as one block, and the bank as one block — DONE 2026-09-15, seen working in game

Asked by Alberto 2026-09-15. A switch under Options, *consolidate Possessions bags*. When ticked, the
Possessions panel shows:
- **Equipped**: unchanged.
- **Carried**: the backpack and every bag the character carries as **one continuous block of item
  slots**, with the backpack's picture.
- **Bank**: the same consolidation, the bank's window and every bank bag as one block, with the bank's
  picture.
- **Mail**: unchanged.
- **Guild bank**: unchanged - one block per tab.

**What exists today, read 2026-09-15.** `addons/Family_UI/Contents.lua` draws one block per container,
each with its own picture and name: `containerIcon` gives the backpack button, the keyring's picture,
`Interface\MINIMAP\TRACKING\Banker` for the bank's own window (looked at on all three clients), and a
bought bag its own item icon; `containerName` names the backpack, keyring, bank and each bag. Both
pictures the consolidated blocks want are already in `CONTAINER_ICON`, so no new texture needs the icon
sheet. Open before building: whether the keyring joins the carried block or stays its own, what the
consolidated block's title says (it is no longer one bag's name), and whether a bag's own boundary is
still marked in the run of slots.

## 86. A guild bank tab's own name is not read — DONE 2026-09-15, seen working on TBC and Mists

Reported by Alberto 2026-09-15: Family fails to read the name of a guild bank tab.

**What exists today, read 2026-09-15.** `Bank:ScanGuildBank` (`addons/Family/Scanners/Bank.lua`) records
each tab's slots under `FamilyDB.guilds[guild-realm].tabs[tab]` and never asks the tab's name: nothing
in the tree calls `GetGuildBankTabInfo`. `Contents.lua` titles a guild block `%s tab %d`, the tab's
number. To read first, on the clients that have guild banks: what `GetGuildBankTabInfo` answers and
when - whether a tab's name is there before that tab has been clicked - before it is written into the
record.

**85, answered by Alberto 2026-09-15:**
1. **The keyring stays its own block**; it does not join the carried one.
2. **The merged blocks are titled *Bags* and *Bank*.**
3. **No boundary between bags** inside the run of slots: one continuous block.

**86, built 2026-09-15 without a separate probe:** `Bank:ScanGuildBank` asks `GetGuildBankTabInfo(tab)`
for every tab whose slots it reads and keeps the first answer as `tabs[tab].name` only when it is a
non-empty string, so a client that answers nothing leaves the tab titled by its number as before.
What the client gave is narrated under *Narrate what the scanners are doing*, which is the reading to
take on TBC and Mists: whether the name is there when the tab is read, and for tabs other than the one
open. Checks under the guild bank scanner and under backlog 85's section; mutations `guild-tab-*`.

**84, built 2026-09-15:** `hooksecurefunc("ReturnInboxItem")` (where the client has it) reads the letter
at that index - sender, subject, money, every attachment slot - and holds it when the sender is a member
other than the one playing. The first `MAIL_INBOX_UPDATE` with fewer letters writes it against the
sender as in the post, `returned = true`, cash on delivery nought, expiring thirty days on; closing the
mailbox, or ten seconds with the letter still there, lets it go. There is no event saying a return
worked, so the letter leaving the inbox is taken as that. Narrated in the debug stream. Checks under
*mail posted to another member*; mutations `mail-return-*`. **Owed:** a return on a live client, with
debug on - the hook firing, the count dropping, and the row reading *In post* for the sender.

---

## 87. The broker bar: this character's money and bags by default — DONE 2026-09-15, seen working in game

**Asked by Alberto 2026-09-15**, as the last thing before 3.1: *in the broker bar I want to add bag
free/total slots (for current char only), and change the default of money to current character.*
Clicking goes on to the whole family and then to this realm and faction, neither with bags.

**What existed, read 2026-09-15.** `addons/Family_UI/Broker.lua` had three scopes, `all`, `realm`,
`character`, in that order, `all` the default and anything unrecognised read as it. The bar said
`members  money` in every scope. Shift-left and the middle button cycle; plain left opens Family
and right opens Options. The bags scanner writes `meta.bagFree` and `meta.bagSlots`, the general
slots only, which the summary's bag column reads.

**The click stays Shift-left**, Alberto's answer when asked: the request said *left-click*, and a
plain left-click is what opens Family from the bar and from the minimap button.

**Built.** The order is now `character`, `all`, `realm`; `character` is the default and what an
unrecognised value reads as, and a scope already saved is kept. On one character the bar says
`free/total  money`, and the money alone until the bags have been read once, rather than a `0/0`
that reads as full bags. The tooltip says *the bar shows money and bags on* in that scope. Checks
in `tests/Harness.lua` beside *the bar counts this character until asked otherwise*; four new
mutations `broker-defaults-to-the-whole-family`, `broker-character-shows-no-bags`,
`broker-character-shows-unread-bags-as-empty`, `broker-tooltip-says-money-only-on-a-character`,
and `broker-line-hidden-in-the-default-mode` re-anchored on the tooltip's new line.

**An icon before the first figure, the same day**, Alberto off the build: a bare number meaning bag
slots in one scope and characters in the other two is misleading. `INV_Misc_Bag_08` before the bags,
`INV_Misc_GroupNeedMore` before the count in both other scopes, each sized to the text. Both paths
were chosen by Alberto off `tools/FamilyIconSheet/`, which is where a texture is seen rather than
assumed; the group is also the Wide Family tab's icon. The checks match the icon in front of each
figure; mutations `broker-bags-drawn-with-the-group-icon` and `broker-count-without-an-icon`, both
caught.

---

## 88. Money figures line up by gold, silver and copper, wherever money is shown — DONE 2026-09-18, seen working on Era

**Reported by Alberto 2026-09-15**, off a Summary screenshot: Milionario's *4151g 91s 23c* sits out of
line with the rows around it. Then: *work on a per level basis, and right align golds with golds,
silvers with silvers and coppers with coppers (like the game actually does), without changing the
width each column has*, and *it should also show up on the tooltips, and in general wherever there is
a money display*.

**Why, read from the code 2026-09-15, not measured in the game.** `UI:Money`
(`addons/Family_UI/Window.lua`) returns one string, and every money cell is one right-justified font
string. The game font's digits are not all one width - a *1* is narrow - so a narrow figure in the
copper or silver place moves every coin to the left of it.

**Two mechanisms, because there are two kinds of place money is drawn.** A table cell
(Summary's Money, Worth, Bid value, Buyout; the price audit) can be three font strings: silver and
copper each a fixed place measured as their widest two digits and coin, gold right-justified in what
is left of the same width. A tooltip line, the broker text and a chat line are one font string each,
so there the places can only be held by padding a figure with an empty picture of a measured width,
measured in the font it is drawn in. That picture is a texture and goes through
`tools/FamilyIconSheet/` on Era, TBC and Mists before anything is built on it.

**Deferred to 3.2, as its first slice** - Alberto's choice 2026-09-15, of three ways put to him: 3.1
ships with 79 and 87, and this is built whole rather than cells now and tooltips later.

**The cells built 2026-09-16** (`a2a5af0`). `UI:MoneyCell` (`addons/Family_UI/Window.lua`) splits a
figure into its pieces, draws silver and copper in font strings of their own pinned to the right-hand
end of the cell, and right-justifies the head of the figure - the gold, or a millions figure with no
other places - into what is left. A place is as wide as the **widest** two digits of that unit in the
cell's own font plus the gap before it, measured once per cell and remembered; that is what makes two
rows land in the same three places. The cell gives back what it took the moment it holds something
that is not money, so a word column reusing a pooled row loses nothing. Used by the summary's Money,
Worth, Bid value and Buyout (`Summary.lua`, in `setCell`, with the width said in `layOut`) and by the
price audit's two price columns.

**The harness font stub now draws a narrow `1`**, at seven tenths of a character: with every
character one width, a place held at the widest pair and a place measured on the digits in hand
measure the same, and the mutation restoring the fault would have passed. Nine checks under *money
lines up by gold, silver and copper*; five mutations, `money-places-measured-on-the-digits-in-hand`,
`money-places-widen-the-column`, `money-cell-keeps-the-last-rows-places`,
`money-cell-never-gives-the-width-back`, `money-cell-keeps-a-spare-place-showing`, all caught.

**The single strings built the same day.** `UI:MoneyPadded` puts a picture of nothing in front of
each place - `|T...:1:9|t` is nine pixels wide and one pixel tall, so it cannot make a line taller -
and `UI:MoneyLine(copper, total)` is the figure a line drawn as one string should carry. The widths
are measured in a ruler of the **tooltip's** own font, since a tooltip is not drawn in a panel's
font. Used by the broker tooltip (member, side, realm and *All realms*) and by the item tooltip's
figures: a material's price, *Total*, *Sell price*, *Vendor price*, the auction reading and *Worth*.

**The picture is Family's own file**, `addons/Family_UI/Textures/Spacer.tga`, four pixels square and
wholly transparent, written by `tools/GenerateIcon.py` beside the icon. A Blizzard path cannot be
used here: a path this client does not have draws the green missing-texture marker in the middle of
every money line, and no client can be asked which paths it has.

**To the pixel and no closer.** A picture's width in that markup is a whole number of pixels, so a
place inside a string is held to within one; a table cell, which owns its width outright, is exact.

**The broker bar itself is deliberately left alone.** Its text is drawn by whichever display addon
the player runs, in that addon's font, which Family cannot measure - and nothing is stacked under it
to line up with. One figure on a bar has no column.

**Checks for the strings**, in the same section: the padded figure carries the picture, two figures
take the same room from the silver onwards while the plain ones do not, a figure already at the
widest digits carries no picture at all, the path is Family's own and a pixel tall, and anything that
is not money comes back unchanged. `coinsAsLetters` in the harness drops the spacer, so every other
check reads a figure's shape as before. Mutations `money-string-places-never-padded`,
`money-string-padded-to-one-pair`, `money-spacer-is-a-blizzard-path`,
`money-spacer-as-tall-as-the-text`, all caught; five older `tooltip-*` and `coins-tooltip-*` cases
re-anchored on the new call.

**The padding is calibrated against the client, 2026-09-16.** The first build asked for exactly the
width a place was short by, and Alberto read the sheet on Era: *the padded column is NOT well ligned
up*. The sheet, rewritten to measure instead of to show, gave the reason - **a picture asked for 20
pixels draws 18.9**, 0.945 on every shape of the markup that works - and also ruled out the
text-height form, where 20 came back as 236.6. So `spacerRatio` reads a hundred pixels of picture
back once per session and the padding asks for what it wants divided by that, rounded to the nearest
pixel rather than down. `UI.__SpacerRatioFrom` turns a reading into that number on its own so the
answers the game cannot be made to give - nought, ten times what was asked - can be checked; both are
left at 1, which writes money exactly as it was written before. The harness stub now draws 0.945 of
any width it is named, measured on Era, so a padding that trusts its own number is caught. L-103.

**Seen working in the game 2026-09-16, on Era**, after the anchoring fix: the summary's Money and
Worth, the Activity set's Bid value and Buyout, the Extras auction prices page, and an item tooltip's
*Made with*, *Total*, *Sell price* and *Auction*. (*Sell price* had looked missing; the prices switch
was off.)

**Read place by place on Era, 2026-09-16, and the padding lands.** Every place within a third of a
pixel of what it is held at: silver 25.8 into a place of 29.0, short 3.2, asked 3, drawn 28.7, out by
-0.3; a copper already at 29.0 asks for nothing and is out by 0.0; the widest case, 25.0 short by
4.0, asked 4, drawn 28.9, out by -0.2. The ratio this client answered was 0.969. So in a
right-justified line the coins stand in one column, which is what the padded block on the sheet
shows against the plain one above it.

**The tails still read about a pixel apart** - 62.8, 61.6, 62.6, 61.5 - while the places they are
made of are right to a third of a pixel. A tail is measured as one string and the places were
measured one at a time, so the two need not agree to the pixel: what the client charges for a space
next to a picture is its own business. Left as it is, and written down rather than chased: the thing
the reader sees is the column, and the column is straight.

**The broker tooltip seen working 2026-09-16, on Era**, after the calibration: its coins line up down
the column. Alberto had read the build before it as *slight misalignment of silver and gold coin
icons*, which was the padding asking for widths the client drew short of.

**The old note, kept for the record:**

**Still out by about two pixels between rows, 2026-09-16.** Alberto's reading after the calibration
landed: padded tails 66.7, 64.7, 66.9, 64.7 where they should be one number, and the figures with no
`1` in them gain 2.0 pixels of padding all the same. A tail is a sum and cannot say which step is
wrong, so the sheet now prints the steps for each place - what the piece measures, what its place is
held at, what it is short by, what the markup was asked for, what it drew, and how far out that
leaves it. **Not yet read.**

**Owed, and the one thing no check can answer: a screenshot.** `/iconsheet` on Era, TBC and Mists, at
*The spacer: do the padded coins line up, and is it invisible?* - four figures drawn padded and then
plain. What it has to show: nothing visible where the spacer is, no green marker, and the padded
coins standing in a column where the plain ones wander. **Until that is seen, that half is built and
unproven.**

**The money columns widened 2026-09-16**, after Alberto read the deployed build on Era: *worse than
before* - the gold cut to *1126...* and the total to *206...*. A place reserves the **widest** two
digits of its unit on every row where the old single string took the digits in hand, so a cell needs
a few pixels more than it did and the head is what gives. Alberto's choice of three ways: widen the
columns rather than let the places give way on a wide row. Money 122 to 130 and Worth 104 to 110 on
the Overview, the four pixels over the set's slack taken from Rest XP.

**The Activity set's Bid value and Buyout stay at 114**, and that is a decision: the set adds up to
`ROW_BUDGET` exactly and every column beside them is already at its own contents - the fit check went
red on *maintenant* and *только что* the moment pixels were taken from the two *seen* columns. Paying
for it there means widening the window, as 2026-09-15 did for those same two columns.

**And they were being cut, measured on Era the same day.** Alberto's icon sheet reading: *Bid value,
coins* draws **108 pixels into 106** and says CLIPS, at four figures of gold and at 9999g 99s 99c.
Not the places' doing - the sheet draws those figures the old way, so it has been so since the coins
landed on 2026-09-15. Of three ways put to Alberto - a wider window, leaving it, or dropping the
copper as Worth already does - he took the third. Both cells and both totals are `UI:GoldAndSilver`
now, which the sheet measures at 77 of the 106. **The copper of those two figures is then shown
nowhere**, which is the price of it; an auction total read to the gold is the argument Worth was
built on. Two checks that the cells carry silver and no copper - read across the places, since a cell
holds only the head of a figure now - and mutations `bid-value-written-with-copper` and
`buyout-written-with-copper`. `coins-bid-value-too-narrow` was re-pointed: the width it guarded
against, the one from before the coins, is wide enough for a figure with no copper in it.

**The harness cannot see this class of fault** (L-104): its stub gives every character one width, so
the head always fits there. A look in the client is part of the work, not a courtesy.

**Also owed: a look in the game** at the Summary's Money and Worth columns and at the price audit.

---

## 89. Switching folding off should reach the tooltips too — DONE 2026-09-16, seen working in game

**Asked by a user through Alberto 2026-09-16**, off backlog 82: the Options switch turns the folding
of long lists off on Family's own pages, and they would like it to turn it off on the tooltips too.

**And the question underneath it, asked by Alberto and answered from the code that day:** the
adaptive depth - fewer rows shown as a list grows - **has never applied to a tooltip**. There are
three foldings in Family, and they are different mechanisms. `UI:FoldDepth` is the adaptive one and
its callers are three panels: Possessions, the summary and Character. An item tooltip folds at
**fixed caps** - `OWNER_CAP = 10`, `GUILD_CAP = 5` in `addons/Family_UI/Tooltip.lua`, through
`UI:ShowAtMost` at four places. The broker tooltip does neither: it trims by the rows the screen
holds (backlog 80). So the switch of backlog 82, read inside `UI:FoldDepth` and nowhere else, did
nothing whatever to any tooltip.

**Built, on Alberto's choice of four ways: one switch, with a cap.** `UI:TooltipCap(cap, used)` in
`Window.lua` returns the block's own cap while folding is on, and what the screen has left when it is
off. Off does not mean unbounded: a tooltip has no scrollbar, so an uncapped list on a family of two
hundred takes the item's own text off the screen with it - the fault backlog 80 fixed for the other
tooltip.

**What is already on the tooltip is counted, not guessed.** Alberto asked the question that shaped
this - *did you consider other addons may also add stuff to the tooltip?* - so the caller hands over
`NumLines`, which is the item's own text plus whatever every other addon wrote before Family was
called. And then: *IF Family is the last one building something. Otherwise how can you know it?* It
cannot. An addon whose hook runs after ours writes lines nothing can count and no call reports. So
the count is treated as a floor and a block may take **two thirds** of what is left, leaving a third
standing for whoever draws next; `RESERVED_LINES` covers Family's own heading and contraction line.

`UI:TooltipRows` moved out of `Broker.lua` into `Window.lua` so that the two tooltips work from one
screen height rather than two.

**Checks**: with folding on a block lists what it always did; off it lists more, the same for every
block, never fewer than folding on would however short the screen, less when lines are already on
the tooltip, and only part of what is left. End to end on the owners block at two hundred and ten
owners: switched off it names far more than ten and still stops short. The harness stub's `UIParent`
now answers a screen height a check can set - it always said 500, so *what happens on a short
screen* could not be asked and one mutation survived on that. Mutations `tooltip-cap-*`, all caught.

**Seen working in the game 2026-09-16, on Era**, with the switch off, on an item a large family owns.

---

## 90. The CTRL hint is offered where the key cannot reach Family — DONE 2026-09-16, seen working in game

**Asked by Alberto 2026-09-16**, from play on Era, after establishing the limitation in entry 89's
wake: *would it be possible to avoid printing the dim CTRL hint when hovering over unsupported
slots?* The hint is drawn for a reader, and a reader who takes it up on an action bar slot is told
nothing at all.

**What he read in the game that day, on Era**: CTRL works on Family's own panels and on a bag slot,
Bagnon included; it does nothing on a Dominos bar; and held **before** the pointer arrives it answers
there like anywhere else. That is the whole shape of it - the key works wherever the frame's owner
re-shows the tooltip on a modifier, and an action bar takes the modifiers for a slot's second and
third binding instead.

**Built.** `ownerKeepsModifiers` reads the tooltip's owner and asks the frame what it is: a slot on
any bar - Dominos, Bartender, the game's own - is a secure action button and carries the `action`
attribute the client casts from. No addon is named and none is guessed at. The offer is dropped
there; everything else is untouched, and the key held first draws exactly what it draws elsewhere.

Three checks beside the stack hint: a bar slot is offered no key, the key held first still answers
there, and the bag slot beside it is offered the key as before. **The bag fixture was given a
`GetAttribute`** that answers nothing for `action`, because every frame in the game answers that call
- without it, *has no attributes* and *is not an action button* could not be told apart, and the
mutation that takes any frame for a bar slot survived on exactly that. Mutations `ctrl-hint-*`.

---

## 91. Realms of one connected group may share one auction house, and Worth should read it as one — DONE 2026-09-18, read on Era and Mists

**Asked by Alberto 2026-09-18**: *realms of the same realm group share AH markets. I think this is
true but let's verify it is. If it is, Family needs to take this into consideration: if I have 2
alts on 2 realms, and they are in the same group, then AH values stored from realm1 also apply to
items on realm2 for the purpose of Worth.*

**What is known, read 2026-09-18.** `DATASOURCES.md` has measured the connected groups on two
clients through `GetAutoCompleteRealms`: on Era *Pyrewood Village, Nethergarde Keep, Mirage Raceway*,
on Mists *Mirage Raceway, Shek'zeer, Garalon, Norushen, Hoptallus*; Burning Crusade's Thunderstrike
answers an empty list. It has measured that a guild spans a group and that whispers cross one and do
not leave it (specification §11.1, backlog 73). **It records nothing about the auction house.** So
the claim is Alberto's belief and nobody's measurement, and Family may not value anything by it yet.

**What Family does today.** A market is *realm and faction* - `market()` in
`Scanners/Auctions.lua` files readings under the reader's own realm, `marketOf` in `Index.lua` values
a member at their own realm's house, and the realm's neutral house is the fallback (backlog 66). An
alt on the second realm of a group is priced only from scans taken on that second realm; with none,
everything it holds falls to what a vendor pays.

**The reading, built 2026-09-18: `/family ahsellers`.** The older house names the seller of every
listing, and a seller from another realm of the group appearing in this realm's house settles it.
With the browse list showing anything, the command counts the listings by the realm written after
the seller's name - a seller on this realm is written without one - says which of those realms the
client calls connected, and says whether any listing came from another realm of the group. It prints
the first row whole, because **which return carries the seller was never recorded here**: the reader
takes the full name at fifteen and the short one at fourteen, and the printout confirms or corrects
that. Finding nobody from elsewhere is said to prove nothing, which it does not.

**Read on Era 2026-09-18, and the probe's own assumption was wrong.** Two browse rows printed
whole: the seller is at **14** and is a **short name with no realm**, and **15 is nil** on both
(`DATASOURCES.md`, *A browse row on Era names its seller in short and not in full*). A short name
can never carry a realm, so on a list like that every seller is filed under the reader's own realm
and *nobody from elsewhere* would be printed just as readily by a shared house as by a separate
one. The command now counts those named in full apart from those named at all, and where none was
named in full it says the reading **cannot settle it** instead. What is still unread is whether 15
is nil on Era for every row or only for a local seller - two rows cannot tell those apart.

**On Mists the reading may not be possible.** The newer house does not name sellers in its browse
results as far as anything here has read; if the command finds none there, another reading is needed
- two characters on two realms of the group searching the same item at the same moment.

**That second reading is now the road on Era as well**, unless a list turns up with sellers named in
full: post something distinctive on one realm of the group and search for it at another realm's
house. It settles the question whatever the client's returns carry, and Alberto has characters on
all three of the Era group's realms.

**If the house is shared, the change is small and its shape is already in the code.** A market's key
would widen from *this realm* to *this realm's group*, asked of the client as `Guild:SameRealmGroup`
already asks it, and falling back to the realm alone where the client answers nothing or an empty
list - exactly as guild share does, and for the reason recorded there: an empty list read as
*everything is connected* would pool prices across realms that share nothing. Existing readings are
filed under the realm they were taken on, so Worth would read across the group's realms rather than
the stored data being moved. **Not built until the reading says so.**

Checks under *whether an auction house is shared across the connected realm group*; mutations
`ahsellers-*`.

**And a list of clusters would not have answered it.** Asked 2026-09-18 whether wago offers one: it
does not - no realm table at all at Era's build, see DATASOURCES §3 - and Family has the groups from
the client already. What is not known is not *which realms are connected* but **whether the auction
house follows the connection**, and no list of realms can say that. The reading above can.

**Read on Era 2026-09-18: the house is shared.** Alberto, on a Nethergarde Keep character: of fifty
listings in the Alliance house, 33 were put up on Pyrewood Village and 12 on Mirage Raceway, five
locally (`DATASOURCES.md`, *A connected group's realms share one auction house*). Return 15 is the
full name for a seller on another realm and nil for a local one, which is why the first two rows,
read on Pyrewood Village, had nothing there. On Mists the probe finds the browse list empty, as
foreseen: the newer house does not fill it.

**Built the same day.** `Guild:RealmGroup` writes down what the client says under every realm it
names (`FamilyDB.realmGroups`), so a member on a realm that is not being played is valued by its
group too; an empty list takes a realm's entry away and a list without this realm is not written.
`Auctions:Lookup` gathers, for one market, every stored market of the same side on a realm of the
group and the group's neutral houses; `Auctions.Pick` takes the freshest reading of the side's own
house, then the neutral one's. **A ban on one realm holds for the group.** Worth, the tooltip's
auction line and what a recipe costs all read through it. The store does not move. Mists is treated
by the same rule without a reading of its own; see the decisions log.

**Mists read by hand the same day, and shared as well.** Alberto posted an item at an odd price on
Garalon and found it from Mirage Raceway. The rule the code applies there is now a measurement,
not an extension of Era's. **The neutral house is shared across the group too**, read by hand at
the goblin auctioneers the same day; nothing about backlog 91 is left unread.

Checks under *the realms of one connected group are valued from one auction house*; mutations
`realm-group-*`, and three older ones re-pinned to the new code.

---

## 92. The quests a character has already finished — DONE 2026-09-23, seen in game on TBC

**Asked 2026-09-20.** Family knows what is in a quest log and nothing about what was handed in
years ago. The question is *which of my characters has already done this*, which is what decides
who to send when a chain, an attunement or a reputation grind comes up.

**Today:** the log, and only the log. `Family/Scanners/Quests.lua` reads what is in it now, keeps
it current, and forgets nothing on purpose - it is rewritten whole on every scan. It already
listens for **`QUEST_TURNED_IN`** alongside `QUEST_ACCEPTED` and `QUEST_REMOVED`
(`Quests.lua:407`), and it already speaks through `C_QuestLog` where the client carries it
(`Quests.lua:111` and `:203`, `Names.lua:590`). So the event that would record a completion is
already firing and is already wired to a scan; what is missing is somewhere to write it.

**The specification already promises it**, twice, in the *Knowledge* table: *Quest completion
history*, and *Daily quests completed - Burning Crusade onwards*. This entry is a debt, not a new
idea.

**Shape.** Two halves, and only the second is interesting. The first is the running one: a
turn-in is one id, written where the log already is. The second is the history a character
brings with it the first time Family meets it - thousands of ids at once, on a client that must
not stutter. The addon already spreads work of that size a member at a time
(`RecipeIndex:WarmStep`, `Database:WarmPayloads`), so the pattern exists and is not to be
invented.

**What it weighs is the open question, and Alberto has the observation that decides it**
(2026-09-20): *le quest esistenti sono un numero finito, e due personaggi di livello X avranno
completato moltissime delle stesse*. A family here reaches two hundred characters (entry 74), so
two hundred private lists of the same few thousand ids is the shape to avoid. What to measure,
with `tools/wire-size.lua`, which already does this for recipe lists:

- how many ids a real character carries, per build and at a few levels;
- how much two characters of a level overlap, which is the number that says whether one pool per
  family with a small set per member beats a list each;
- what each candidate shape costs stored and across a Wide Family link - loose ids, runs of
  consecutive ids, or a map of bits against a pool.

**The probes this needs, none run yet** (`tools/FamilyProbe`, PROBE set *quests*, added
2026-09-20). Per build, Era first because the brief and this repository disagree about it:

- whether `GetQuestsCompleted` answers at all, and whether `C_QuestLog.IsQuestFlaggedCompleted`
  and `C_QuestLog.GetAllCompletedQuestIDs` do - the namespace is already answering on Era for
  other things, so *which* calls it carries is a question and not an assumption;
- whether anything has to be asked of the server first, and which event says the answer arrived:
  a count read at login that is smaller than the same count a minute later is the fault this
  catches;
- **how long the call takes**, in milliseconds, since *it will lag* is the reason given for not
  doing it and is a number nobody has;
- whether a daily quest reads as completed, and for how long, which is the second row the
  specification promises.

**Era answered 2026-09-20**, on a level 60 with the quest history of a played character:

- **`GetQuestsCompleted` is there and answered `1099` ids in `4.0` ms.** The account that said
  Era has no native way to ask for this is wrong about this client, and *it will lag* is now a
  number: four milliseconds, once, for a whole history. What that leaves is the weight, which is
  the question this entry already says to measure.
- `C_QuestLog.IsQuestFlaggedCompleted` is there too and behaves: a quest this character really
  finished reads true, and 999999 reads false. So there are two routes on Era, and the cheap one
  for *has this one been done* needs no history in memory at all.
- `C_QuestLog.GetAllCompletedQuestIDs` and `QueryQuestsCompleted` are both absent, so on this
  build there is nothing to ask the server for and no event to wait for - the answer is simply
  there.
- `GetDailyQuestsCompleted` answers `0`. Present, and Era is not a build with dailies to count:
  `Capabilities.lua`'s thesis again, and the reason that row in the specification says *Burning
  Crusade onwards*.

Still open on Era: whether the count grows if the same call is made again some minutes after
logging in, which is the one way a history that arrives late would show itself.

**Burning Crusade and Mists answered the same day, and identically in shape.** `GetQuestsCompleted`
on both - 11 ids in 5.2 ms on a level 5, 79 in 6.8 ms on a level 58 - with
`IsQuestFlaggedCompleted` beside it and `GetAllCompletedQuestIDs` and `QueryQuestsCompleted`
absent on all three. `GetDailyQuestsCompleted` answers 0 everywhere, including the two builds that
have dailies, which says it is not the call that counts them.

So **one route works on all three builds**, which is the answer this entry needed most: no
per-expansion table, no fallback, and the modern namespace's list call is not there to be
preferred. The times are of a small history on a young character and of a whole one on an old
character; both are milliseconds.

**And nothing arrives late.** Mists refuses a registration for `QUEST_QUERY_COMPLETE` and has no
`QueryQuestsCompleted`, so there is no server round trip to wait for: what the call answers at
login is what there is. `QUEST_TURNED_IN` is accepted, which is the event the running half would
hang on and the one `Scanners/Quests.lua` already listens to.

### Built 2026-09-23

**Recorded** by `Family/Scanners/QuestHistory.lua`: `GetQuestsCompleted` read whole at login and again
three seconds after every `QUEST_TURNED_IN`, rather than appended to, because the read costs
milliseconds.

**Stored the way Alberto described it the same afternoon**: *the quests in game are a finite number;
store the quests that anybody has done, plus the flags of who has completed each.* One family list,
`FamilyDB.questPool`, holds every id any character has handed in, once, in the order first seen. Each
character's payload holds `questsDone`, one bit per entry in that list, six to a character. The list
only grows at its end, so flags already written never change meaning. No names are stored: the id is
the quest. A family whose characters have handed in five thousand different quests costs each
character about 830 bytes and the family list about 20 KB once. Stored as a table of ids instead, the
same history would cost about 20 bytes an id per character in the saved variables.

**Shown** where a quest id is already on screen: a quest row's tooltip in Family's quest lists (a
character's log and the whole-family reading) now ends with *Already handed in by:* and the names,
ten and then *and N more*, or *Nobody in the family has handed this in yet*. Nothing is said while no
character's history has been read. **No list of the history is drawn anywhere.** A list of thousands
needs segmenting (Alberto, the same afternoon), and a quest the client is not holding in a log has no
name it will give on these builds without a measurement nobody has taken. So a browsable view is a
later entry, with that measurement first.

**Not shared, by decision.** No Wide Family category carries `questsDone` or the family list, and
none will: Alberto, 2026-09-23, *no wide family sharing for quest history*.

**No daily history, by decision.** Alberto, the same day: *no daily quests completion history; dailies
will be tracked under Quests while active*. A daily in a character's log is read like any other quest
by `Scanners/Quests.lua`, which is what that means today. The specification's two daily rows now say
so.

---

## 93. Instance lockouts, and when each resets — DONE 2026-09-23, not yet seen in game

**Asked 2026-09-20.** Which of my characters is saved to what, and until when.

**Today:** nothing, and the addon says so in three places - the Extras switch
(`Family_UI/Options.lua:109`), the `/family cooldowns` note (`Family_UI/Slash.lua:709`) and the
manual (`MANUAL.md:460`) - each translated in the four locales. That sentence is deliberate: the
crafting cooldowns are called *crafting* cooldowns everywhere precisely so that the absence of
lockouts reads as an absence rather than as a promise. Building this means unwriting those
sentences, which is eight strings and a manual section.

**The specification already promises it**, twice: *Instance lockouts and their expiry* among the
Activity rows, and *Instance lockouts - when each expires* on the calendar.

**Shape, and most of it is decided by a precedent.** A lockout is a **moment**, not a countdown:
the client answers with seconds left, and seconds left written down yesterday is a lie today.
That is the rule `Cooldowns.lua` sets out at length and this follows it. Two consequences that
are already known and cost nothing to honour:

- the moment has to join `DEADLINES` in `Codec.lua`, beside `readyAt` and `expiresBy`, or a
  figure that jitters by a second marks the record changed at every login and every linked family
  is sent the lot again;
- it wants a category of its own in `Wide.lua` rather than riding on another, so that somebody
  can share where their alts are saved without sharing anything else - §6's rule, and the reason
  Equipment is not inside Possessions.

**The probes this needs, none run yet** (`tools/FamilyProbe`, PROBE set *instances*):

- what `GetNumSavedInstances` and `GetSavedInstanceInfo` answer **by position**, per build, with
  the shape recorded rather than unpacked on faith - the trap `Scanners/Quests.lua` documents for
  the quest log and `Talents.lua` for the talent grid;
- whether `RequestRaidInfo` has to be asked first and which event says the answer is in;
- what a character with no lockout at all answers, which is the case every reader will hit;
- on Mists, whether world bosses are readable as saved instances or need `GetNumSavedWorldBosses`
  and `GetSavedWorldBossInfo`;
- whether the instance id a lockout carries is readable, since *who can I raid with* rests on it
  and a promise made from an id that is not there is worse than saying nothing.

**Era answered 2026-09-20**, on a character saved to nothing:

- `GetNumSavedInstances` says `0`, and `GetSavedInstanceInfo(1)` **still answers** - fourteen
  values, `nil 0 nil 0 false false 0 false 0 "" 0 0 false 0`. So a reader cannot tell "no lockout"
  by the call refusing; it has to read the count, or the name being nil. That is the case every
  player is in most of the time, and the one an addon gets wrong.
- **Fourteen values, not the eight** a careless reader would take: the probe was built to keep
  however many there are for exactly this reason, and the columns past the eighth are where the
  difficulty's name and the boss counts live on the builds that have them.
- `GetNumSavedWorldBosses` is present on Era and says `0` - present, meaningless, as above.
- `time()` and `GetServerTime()` differed by one second, so either can carry a reset moment, and
  neither is the other.

**And that reading came in 2026-09-21**, on a French Era character saved to three forty-man raids.
The column map is in DATASOURCES, *The fourteen columns of `GetSavedInstanceInfo`, filled at last*.
What it settles for this entry:

- **Column 14 is the instance's id** - 469, 531, 533 - and it is what a lockout is keyed by.
  Checked against the client's own `Map` table for this build, not recognised: 469 is
  `BlackwingLair`, 533 is `Stratholme Raid` named *Naxxramas*, and all three French names match the
  probe's output character for character.
- **Columns 11 and 12 looked like bosses and bosses down** - 8 of 8, 8 of 9, 12 of 15 - against
  `DungeonEncounter` keyed by the same `MapID`, which holds exactly 8, 9 and 15 rows for them.
  **Column 11 did not survive the Mists reading of 2026-09-21** and the retraction is below.
- **Column 3 is a countdown in seconds**, as this entry predicted: 189500 on the first answer and
  189351 on the `UPDATE_INSTANCE_INFO` one. So the moment is made on the way in and `DEADLINES` is
  the right home for it, exactly as written above.
- **Columns 1 and 10 are language** - *Repaire de l'Aile noire*, *40 joueurs* - so they are labels
  and never keys, and this is a lockout stored the way a currency is.
- **`Names:Map` must not be used to name column 14.** It calls `C_Map.GetMapInfo`, which takes a
  UiMapID; Era's `UiMap` table has 54 rows and none of 469, 531 or 533 is among them. Nothing on
  these builds turns the id back into a name for the reader, which is why the label travels.
- Column 7 is `524615680` on all three rows, so whatever it is, it is not per-instance here.

**The Mists reading came in 2026-09-21** - Molten Core, one lockout, a character standing in it -
and the full column map is in DATASOURCES, *And Mists answers the same fourteen columns, with one
of them contradicting Era*. Three things change for this entry:

- **Columns 11 and 12 are both retracted**, the first on the reading that arrived and the second
  on the one half an hour behind it. Column 11 answers `1` for a place its own `DungeonEncounter`
  gives **ten** rows for; the Era reading was three rows of one kind on one client and they
  agreed, and the fourth row is of another kind and does not. Column 12 then stayed at nought
  across a second read taken *after more bosses*, on the same lock id, in which **the countdown
  was the only column in the whole row that moved**. So on Mists this row carries no boss
  progress at all, and neither *N of M* nor *N bosses down* is sayable from it there.
- **What a denominator could come from, if one is wanted**: `DungeonEncounter` is fetchable per
  build from wago and a generated `instance id -> boss count` table would give *M*. That answers
  half the question and the retraction above takes away the other half, so it is not worth
  building until *N* has a source. Not decided here.
- **And the game's own Raid Information window settles whose fault that is.** Opened on the same
  character while the lock was live, it draws the name, `40 Player`, `1 Day 10 Hr 37 Min` and
  `239723021` - columns 1, 10, 3 and 2 - and **no boss progress anywhere on it**. So the call was
  never lying: the row carries none because the client has none for this lock. The open question
  is no longer *does this call report progress* but whether a **Mists legacy forty-man lock has
  encounter state at all**, which Era's three raids cannot answer for a different client.
- **Two columns confirmed for free by that picture.** Column 3 is what the window prints as *Lock
  Expire* - 124,620 seconds against the probe's 125,019 a few minutes earlier - which is its
  fourth confirmation and its first against the client's own rendering. And column 2 is a number
  **the game shows the player**, in grey under the name, so it is the id somebody would quote and
  is worth both carrying and showing.
- **Where *N* might live: `GetSavedInstanceEncounterInfo`**, which the probe now asks for eight
  slots by position. Bounding a walk by column 11 would read one boss and stop, which is why the
  count is not taken from the row. Unread on every build, and now asked to find out whether
  anything on this client holds what the window does not.
- **Column 5 is sometimes wrong before `UPDATE_INSTANCE_INFO`, not merely missing.** It read
  `false` beside `RequestRaidInfo` and `true` when the event arrived, on a row already present
  with its other thirteen columns filled. Every earlier finding about that event was about an
  empty list; a reader that took the list early would have had a lockout and called it unlocked.
  **Weakened the same day by the second read**, where it answered `true` at both moments: so that
  `false` was a lock the client had not yet heard about rather than a standing property of the
  early answer. The rule is unchanged - read the list when the event says so - and only the
  strength of the claim is.
- **Column 7 is a constant across expansions**, `524615680` on Era's three raids and on Mists, and
  it is `8005 x 65536` exactly. Nothing may be read off it.

**What is still owed:** a **heroic** lockout rather than a raid one, which is where the difficulty
columns (4 and 10) do something other than say 40 - four rows across two clients have now all said
40 - and the Mists reading for world bosses, where `GetNumSavedWorldBosses` is present on all three
builds and has answered `0` every time it has been asked, Mists included.

**A boss killed in a normal low-level dungeon put nothing in the list**, read on Burning Crusade
2026-09-20 minutes afterwards: `GetNumSavedInstances` still 0. That fits what the game is
understood to do - a normal dungeon holds an *instance id* for a while, which is what lets a group
go back to the same one, and that is not a lockout and is not what this call reports. Heroics and
raids are.

**But the reading is not yet evidence, and that is the probe's fault.** It called
`RequestRaidInfo` and read the list in the same instant, where the server's answer arrives with
`UPDATE_INSTANCE_INFO` - so a list that fills a moment later would have read as empty every time.
The probe now waits for that event and prints a line of its own when it comes.

**Taken again through the event, it holds**: *after UPDATE_INSTANCE_INFO, 0 saved*, on the same
character, minutes after the boss. So a normal dungeon really does put nothing in this list on
Burning Crusade, and the hour or so a normal instance keeps its id is a different mechanism that
this call does not report. What is still unread is a **heroic or a raid**, which is the only
thing that fills those fourteen columns.

**Burning Crusade and Mists answer exactly as Era does**, read the same day: nothing saved,
fourteen values of blanks from index 1, `GetNumSavedWorldBosses` present and zero on all three.
The clocks agreed to within a second on every build, and on Burning Crusade they matched exactly.

So the shape is one shape across the three, and what is still unread is the only part that
matters: what those columns carry when a character really is saved. Alberto, 2026-09-20: no
character is in that state at the moment.

### Built 2026-09-23

**Recorded** by `Family/Scanners/Instances.lua`: `RequestRaidInfo` at login and after `BOSS_KILL`,
the list read when `UPDATE_INSTANCE_INFO` arrives and never beside the request. Into meta as
`lockouts`, one entry per lock keyed by column 14 and the difficulty (`i469:9`), with the moment it
resets (`resetAt`, joined to `DEADLINES`), the lock's own number, the two labels in the client's
words, and whether it was extended. Column 14 is read only on a row exactly fourteen wide; any other
width files the lock under its name. A row neither locked nor extended is not recorded. An empty
answer empties the list and keeps `lockoutsSeen`. No boss progress, for the reasons above.

**Shared** in a category of its own, *Lockouts*, and nothing without it. The grant grid's thirteen
columns did not fit at 51 pixels each, so `CELL_MIN` went to 50.

**Shown** on the Summary, where Alberto chose the layout the same day: an eighth set button would have
left each of them too narrow for *Miscellaneous*, so the Crafting set became **Cooldowns**, with one
section headed *Crafting cooldowns* (as before) and one headed *Instance lockouts* drawn the same way:
the place written once, whoever is saved to it underneath, then the lock number, *extended* where it
was, and the time left. **Only characters with a lock still running are listed**: a lock whose moment
has passed is dropped at drawing time whether or not anybody has logged in since. When nobody is
locked anywhere the section stays, with a grey line saying so (Alberto, the same evening), except
while the picker has a crafting timer chosen. One place read in two
languages is one block. The set's picker offers the places as well as the timers.

**Unwritten**: the Options note and the `/family ready` note, which said lockouts were not recorded, and
MANUAL §10.

**Not built:** world bosses (`GetNumSavedWorldBosses` has answered 0 on every build, so there is nothing
to read the shape of); the calendar and its warnings (§4.7), which do not exist for any kind yet; a login
line about lockouts. **Still unread:** a heroic lock, so whatever difficulty label a heroic carries is
drawn as the client gives it and has never been seen.

---

## 94. What a character's rested experience has grown to since they were put away — DONE 2026-09-23, not yet seen in game

**Built 2026-09-23.** Every scan that reads `rested` now also records `restedAt` and `resting`
(`IsResting`), and `Identity:RestedNow` works the figure forward with the four measured cases
below, from the reading to `lastSeen` (logged in) and from `lastSeen` to now (logged out), capped
at a level and a half. Pandaren get twice the rate and twice the ceiling, by Alberto's rule
(*10%/8 h in rest zones, 10%/32 h outside, cap 300%*), not by a reading. The Summary column is
*Rest XP est.* and the Overview's note says how it is worked out. **Still unmeasured, and the
build does not depend on it:** whether `GetXPExhaustion` answers during `PLAYER_LOGOUT`. A last
reading is taken there if it is a number not below the one held; otherwise the last scan stands,
and a character logged in resting until logout is still counted at the full rate for that time.
A record from before this has no `restedAt` and shows its figure as read until the next login.


**Asked 2026-09-20.** Family photographs rested experience at logout; a week later the Summary
still shows the figure from that day, while the character has been filling up all along.

**Today:** the photograph exists and is already shared. `Scanners/Identity.lua:77` records
`GetXPExhaustion` into `meta.rested`, clears it at the level cap (`:84`), the Summary draws it as
a percentage of a level (`Summary.lua:1178-1180`), and it crosses a Wide Family link in the
*Character* category beside `xpMax` (`Wide.lua:83`). `Wide.lua:707` already names `rested` as a
field that moves with time and keeps it out of the stable fingerprint, which is the problem this
entry is about, written down from the other side.

**Shape.** The figure Family would draw is **computed, not read**, and §2.2 governs that: it is a
number nobody has seen. Alberto, 2026-09-20: *certamente, ma è semplice farlo, basta dare il nome
giusto alla colonna e aggiungere una nota nella pagina*. So the column says it is an estimate and
the page says how it is worked out, and the recorded figure stays exactly what it was.

Two fields more than today are needed at the moment of the photograph: whether the character was
resting, and the moment the reading was taken. The arithmetic is per level, so it is the level and
`xpMax` **of that moment** that the sum runs against, not today's - a character that dinged on
the way out would otherwise be measured against the wrong level.

**The rules to write down before the code**, in `DATASOURCES.md` and in the shape of the honor
section - what the game does, cited, and then what the client is asked:

- the two rates the brief gives, 5% of a level every 8 hours resting and every 32 hours not, and
  whether the second is still true on these builds at all;
- the ceiling, which is a level and a half and is what makes a long absence stop counting;
- whether a character logged out in the world accumulates anything, since that is the half the
  estimate would be wrong about for a week at a time.

**The probes this needs** (`tools/FamilyProbe`, PROBE set *rested*): what `IsResting` and
`GetXPExhaustion` answer where the character is standing, with level, `xpMax` and the moment
beside them, so that two readings taken a few hours apart on one character measure the rate
rather than assuming it.

**The first Era reading, 2026-09-20, measured nothing and said why.** The character was level 60
on a build whose cap is 60, so `GetXPExhaustion` answered `0` and experience answered `0` out of
`217400` - which is the state Family already clears the fields in (`Identity.lua:84`). Rested is
a thing only a character below the cap has, so the sample has to be taken on one: **that is the
first condition of this entry's measurement**, and it was missed in the asking rather than in the
answering.

**The ceiling is measured, on two builds, the same day.** Burning Crusade: level 5, `xpMax` 2800,
rested **4200**. Mists: level 58, `xpMax` 165800, rested **248700**. Both are exactly **one and a
half times that level's `xpMax`**, which is the ceiling the rules describe, read off two clients
rather than taken from a page - and it is the half of this entry that keeps an estimate honest,
since a character left alone for a month stops at it.

It also means the ceiling **moves with the level**: it is a multiple of `xpMax`, so the same
number of points is a different fraction of a level after a ding, and an estimate that does not
re-read `xpMax` drifts.

**A sixth, on a level 62 standing in a dungeon**: 921600 against an `xpMax` of 614400. One and a
half again, and taken where the character was not resting at all - so the ceiling is the ceiling
wherever they are put away, and only the filling depends on that.

**Five readings by the end of the day, across the three builds**: Era level 1, 600 against 400;
Burning Crusade level 5, 4200 against 2800, and level 63, **975450 against 650300**; Mists level
58, 248700 against 165800. Every one of them one and a half exactly, from four hundred experience
to six hundred and fifty thousand.

**And a third reading, on Era the same day**: a level 1 with `xpMax` 400 and rested **600**. One
and a half again, so the rule holds on all three builds and at both ends of a character's life -
the ceiling is a multiple of the level's own `xpMax`, not a number.

**The first character below the ceiling turned up the same day**, on Burning Crusade: a level 1
in the Valley of Trials, **not** resting, with `xpMax` 400 and rested **104** - 26% of a level,
a quarter of the way to the ceiling. That is the shape the rate can be measured from, and it
wants only a second reading of the same character some hours later.

**It also found a fault in the probe rather than in the game.** The sample printed
`resting=absent` for a character who was simply not resting: `IsResting` answered **false**, and
the line asked `call and try(call) or "absent"`, which takes the false branch on a false answer.
A reading that cannot tell *no* from *no such call* is the fault §2.2 is about, in the tool
rather than in the addon. Fixed the same day; the test is on the function now.

**The first pair of readings, and it does not separate the two rules.** The same level 1, in the
same spot, read **4587 seconds apart** - an hour and sixteen minutes - and not resting either
time: rested **104** at both readings, against an `xpMax` of 400.

What each rule predicts over that gap, for a level whose `xpMax` is 400:

| rule | per hour | over 76 minutes |
|---|---|---|
| 5% of a level every 8 hours, resting | 2.5 | about 3.2 |
| 5% of a level every 32 hours, away from an inn | 0.625 | about 0.8 |
| nothing at all away from an inn | 0 | 0 |

A reading of **0** rules out the first and cannot tell the second from the third: eight tenths of
a point is a number this figure may simply not carry. **So the gap has to be a long one** - an
overnight would show five to eight points at the slow rate and nothing at all if there is no such
rate, which are answers that cannot be confused. The same again for a character left in an inn
settles the other half.

**And the other half has its subject**: a level 11 sitting in the Stoutlager Inn, resting, with
`xpMax` 8700 and rested **9136** - a little over one level, and well under the ceiling of 13050.
So this one is filling, where every earlier reading was either full or in the field.

What a second reading of it says, at the inn rate of 5% of a level every 8 hours: 435 points in
those eight hours, **54 an hour**. An hour's gap therefore shows about fifty points, which no
rounding can hide, and an hour of nothing would refute the rule outright.

**The rate is still unmeasured**, then, but both halves now have a character to measure them on
and a number to expect: about 54 an hour in the inn, about five to eight over a night in the
field.

**A first, short reading of the inn half, 2026-09-20**: the same level 11 walked from Thelsamar
into the Stoutlager Inn, read **214 seconds** apart, earning nothing in between. Rested **8506 ->
8510**, up **4**.

Four points in 214 seconds is about 67 an hour if the whole interval counted, against the 54 the
rule predicts - and part of that interval was spent walking to the inn, where nothing accrues, so
the true rate is higher still than a straight division says. On a delta of four, a figure that
only carries whole points is uncertain by a quarter of itself. What it settles is the sign: **it
fills while the character is logged in and resting**, which is neither nothing nor a thing that
only happens while logged out.

**The hour's reading is a prediction, not a look**: from 8510, the rule says about **8564** an
hour later, with the ceiling at 13050 and nothing in the way. A reading near 8510 refutes it, one
near 8564 carries it, and anything else is a rate of its own to write down.

**A Mists character below the ceiling, 2026-09-20**: level 85, `xpMax` 13,000,000, rested
**44,416**, not resting, standing in The Masonary. The ceiling there is 19,500,000, so this is
about a third of a percent of a level - a figure that has been spent down rather than one that
has been filling. It makes the third build one where a rate could be measured, and it is the
first Mists reading that is not at the ceiling.

**It is also about to move for the other reason.** Alberto took it into a battleground, which
earns experience on this build, so the next reading of this character measures **spending** and
not filling. That is worth having - the pair on Burning Crusade fell by exactly what was earned,
and a second pair on another build says whether that is the rule or was that fight - but it is
not the rate, and a reading taken after a battleground must not be counted as one.

**A logged-in character in the open gains nothing on Mists, measured.** The same level 85 was
read twice, **444 seconds apart**, standing in the same spot, not resting either time, having
earned nothing: rested **44,416** both times, `xp` 62 both times. Exactly the same number, not a
number that moved a little.

What makes this settle what the Burning Crusade pair could not is the size of a level here. At
5% of a level every 32 hours away from an inn, a level worth 13,000,000 fills at **20,312 an
hour** - so those 444 seconds should have added about **2,505**, which is 5.6% of the figure
being read. A point or two can hide in a whole number. Two and a half thousand cannot.

| | per hour | over 444 seconds |
|---|---|---|
| 5% of a level every 8 hours, resting | 81,250 | about 10,021 |
| 5% of a level every 32 hours, away from an inn | 20,312 | about 2,505 |
| observed, away from an inn | - | **0** |

So a character **logged in** and standing outside an inn gains nothing on this build, over seven
minutes where the quarter rate would owe 2,505.

**This was first written as *nothing accrues away from an inn*, and that was wrong** - see the
correction further down. The reading was taken on a connected character, and the quarter rate the
sources describe is about time spent **logged out** in the world. The zero refutes a claim nobody
makes; it leaves the real one untouched.

**The inn rate is measured, and the rule is carried, 2026-09-20.** The prediction above was
written down before the reading was taken, which is the only way this counts for anything. The
level 11 was left in the Stoutlager Inn and read again **6,842 seconds** - one hour and 54 minutes
- after the reading of 8,510, most of that time logged out, and it had earned nothing in between:
`xp` 5,337 at both readings.

| | |
|---|---|
| rested at the first reading | 8,510 |
| the rule's rate, 5% of 8,700 every 8 hours | 54.375 an hour |
| what the rule owes over 6,842 seconds | 103.3 |
| **what the rule predicts** | **8,613.3** |
| **what the client answered** | **8,612** |

Out by **1.3 points on a gain of 102**, which is a whole-number figure landing where a rule with
no rounding in it said it would. **5% of a level every 8 hours in an inn is the rate**, on this
build, measured rather than quoted.

Three things come with it, and two were not what the reading was for:

- **Logged out counts the same as logged in.** Most of those 6,842 seconds were spent with the
  character away, and the total matches the continuous rate. Had the away time counted for
  nothing, the gain would have been a fraction of 102 - so an estimate may run the clock from
  the moment of the photograph and need not know whether anybody was playing.
- **The accrual is fine-grained, not chunked.** 102 points in 6,842 seconds, and 4 points in the
  214-second walk before it, are both what a near-continuous trickle looks like. A game crediting
  rest in quarter-hours would answer in multiples of 13.6 and would have answered 0 to the walk.
- **And it says nothing about the field**, which is where the paragraph above went wrong. See the
  correction below.

**Correction, the same day: the field is not measured and the zeros do not refute anything.**
Alberto, reading the paragraph above: *lo zero in campo aperto secondo me non e vero ... la
regola generale secondo tutti i siti di informazioni e che in campo aperto si accumula 4 volte
piu lentamente che in una inn*. He is right, and the fault is in what the readings were taken to
mean rather than in the readings.

**Both zeros were read on a character that was logged in.** The Mists 85 stood in The Masonary
for 444 seconds of one session; the Burning Crusade level 1 sat in the Valley of Trials across
4,587 seconds, also connected. The rule the sources state is not *a character in the field fills
at a quarter rate* - it is that **time spent logged out** fills at a quarter rate out in the
world and at the full rate in an inn, while a character who is logged in and standing in the
wilderness fills at **nothing**. Under that rule both zeros are exactly what should have been
read, and neither one bears on the quarter rate at all. The arithmetic was right; it was aimed
at a claim nobody makes.

**The four cases, and which have been read:**

| | rate the sources give | measured here |
|---|---|---|
| logged in, resting in an inn | 5% of a level per 8 hours | **yes** - 4 points in 214 seconds, in the Stoutlager Inn |
| logged out in an inn | 5% per 8 hours | **yes** - 102 points over 6,842 seconds, carrying the rule to 1.3 points |
| logged in, standing in the field | nothing | **yes**, twice, on two builds - 0 over 444 and over 4,587 seconds |
| **logged out in the field** | **5% per 32 hours** | **yes, 2026-09-21** - 226 points over 60,406 seconds, against 228 predicted |

So the one case an estimate would be wrong about for a week at a time - a character parked
outdoors and left there - is the one case that has never been sampled, and that is the same
sentence this entry opened with. **The overnight reading of Tontazzo is load-bearing again**, and
it is the only thing that settles it: left logged out in the Valley of Trials, a level 1 whose
`xpMax` is 400 should gain about **5 points over eight hours** at the quarter rate and **0** if
there is no such rate for a logged-out character either. Those two cannot be confused.

**The reading that settles it is set up, and the prediction goes here first.** Alberto,
2026-09-20: *ora loggo Ziofurgone, gli faccio ammazzare due maiali, poi lo sloggo fuori di una
inn*. The level 11 from the inn measurement is the right subject - its rate in an inn is known
to 1.3 points, so the same character out of doors is the same instrument pointed at the other
case. The pigs are there to put it below the ceiling by a margin, and the pair on this very
character says the pool falls by what is earned, so the figure to start from is whatever the
probe reads **after** the killing and **outside** the rest zone, not 8,612.

The three rates, for a level whose `xpMax` is 8,700, fixed before the reading is taken:

| | per hour | over 8 hours | over 10 | over 12 |
|---|---|---|---|---|
| the inn rate, if being logged out is all that matters | 54.375 | 435 | 544 | 653 |
| **the quarter rate, logged out in the world** | **13.594** | **109** | **136** | **163** |
| nothing at all | 0 | 0 | 0 | 0 |

Three answers that cannot be confused with each other over a night, on a figure that carries
whole points. The ceiling is 13,050, so a gain of a few hundred has room and will not be clipped
- and if the reading comes back *at* 13,050 the night was long enough to fill it and the rate is
not readable from that pair, which is the one way this can waste the night.

What it needs to be worth anything: the probe run **immediately before logging out**, standing
where `resting=false`, and run again **first thing on logging back in**, before moving a step.
Thelsamar itself reads `resting=false`, so the spot is next door to the inn.

**The night's starting point, read 2026-09-20 in Thelsamar with `resting=false`**: rested
**8,086**, `xp` 5,909, at 1789907222. From here the three rates give:

| | over 8 hours | over 10 | over 12 |
|---|---|---|---|
| the inn rate, if being logged out is all that matters | 8,521 | 8,630 | 8,738 |
| **the quarter rate, logged out in the world** | **8,195** | **8,222** | **8,249** |
| nothing at all | 8,086 | 8,086 | 8,086 |

The ceiling is 13,050, so nothing is clipped even at the fastest rate over twelve hours, and the
three columns stay hundreds of points apart. A morning reading picks one of them.

**And the walk out confirmed the spending rule a second time, unasked.** Between the inn reading
and this one - 3,310 seconds - the character killed pigs and walked to Thelsamar: `xp` 5,337 to
5,909, **572 earned**, and rested 8,612 to 8,086, **526 lost**. Those two do not match until the
inn time in between is put back: resting for the whole gap would have added 50, which makes the
loss 576 against 572 earned, and since part of that gap was spent walking where nothing accrues
the true accrual is a few points under 50 and the loss lands on 572 exactly.

So the pool falls by **what the character earns**, measured twice now on this character, the
first time on a pair with no accrual in it at all (630 for 630). A projection that only ever adds
is wrong for anybody who is played, and this is the arithmetic that says by how much.

### The morning reading, 2026-09-21: it is the quarter rate

Ziofurgone, read on logging back in before moving: rested **8,312**, `xp` **5,909**, level 11,
`xpMax` 8,700, `resting=false`, in Thelsamar, at 1789967628.

**`xp` is unchanged from 5,909**, so nobody played the character and nothing was spent. That is
what makes this a reading of the rate and not of the rate less the spending, and it is the one
thing that could have spoilt the night.

The interval was **60,406 seconds - 16.78 hours**, longer than any column in the table above, so
it is scored against the rates rather than against the columns:

| | over 60,406 seconds | would have read |
|---|---|---|
| the inn rate, if being logged out is all that matters | +912 | 8,998 |
| **the quarter rate, logged out in the world** | **+228** | **8,314** |
| nothing at all | +0 | 8,086 |

**Read: 8,312. The quarter rate predicted 8,314**, and the other two are 686 and 226 away. There
is no reading of this that is ambiguous.

**The two points of residue are the right shape too.** 226 points is 59,851 seconds at that rate,
which is **555 seconds - nine minutes - short of the interval**. The pool starts filling when the
character is logged out, not when the probe is run, and nine minutes between running it and
reaching the character select screen is an ordinary amount of nine minutes. The residue being
*less* than predicted, by about the time a person takes to log out, is a better fit than an exact
hit would have been.

**So Alberto's correction was right and the rule is now measured on all four cases.** The
paragraph this entry used to carry - that the field rate was refuted by two zeros - was aimed at a
claim nobody makes, and the case those zeros could never have spoken about is the one this reading
covers. The full four:

| | rate | measured |
|---|---|---|
| logged in, `IsResting()` true | 5% of a level per 8 hours | 4 points in 214 seconds |
| logged out where `IsResting()` was true | 5% per 8 hours | 102 over 6,842 seconds, to 1.3 points |
| logged in, standing in the field | nothing | 0 over 444 and over 4,587 seconds, two builds |
| logged out in the field | 5% per 32 hours | **226 over 60,406 seconds against 228** |

### And Tontazzo, whose numbers I got wrong before the file arrived

Read 2026-09-21 on logging in: rested **114**, `xp` 40, level 1, `xpMax` 400, `resting=false`, in
the Valley of Trials, at 1789968200. The last reading before the night, out of that client's saved
variables: rested **104** at **1789896416**, same spot, `xp` 40.

**The half that needs no arithmetic still stands, and it is the important half.** The figure
**grew** while the character was logged out in the open world. *Nothing accrues in the field* is
refuted by that alone, and so is the particular worry Alberto raised when he made the correction -
that the orc and troll starting valley might be one of the *zone particolari di campo aperto*
where nothing accrues. It accrues there.

**The arithmetic does not come out, and this entry said it did.** Before the saved variables
arrived, this section scored the gain against *Ziofurgone's* interval, because Tontazzo's own
moments had not been written down - and got 104 + 10.49 = 114.49, shown as **114**, which is the
reading. An exact fit, and an accident of the wrong interval:

| | Tontazzo | Ziofurgone |
|---|---|---|
| interval between readings | 71,784 s, **19.94 h** | 60,406 s, 16.78 h |
| gain | 10 | 226 |
| the quarter rate over that interval | +12.46 → **116.46** | +228 → 8,314 |
| read | **114** | 8,312 |
| hours the gain implies | **16.00** | 16.63 |
| short of the interval by | **3.94 h** | 9.2 min |
| implied rate, % of a level per 32 h | **4.01%** | **4.95%** |

**The likeliest explanation is one this entry has already measured, and it cannot be checked from
what was recorded.** The pool fills while a character is **logged out**, and the gap between two
readings is not that interval: a character can be read, stay logged in for hours accruing nothing
in the field - which is the third row of the four-case table, measured twice on two builds - and
only then be put away. Tontazzo's gain is exactly 16.00 hours of the quarter rate, so 3.94 hours
of that window bought nothing; Ziofurgone was parked and logged out nine minutes after his
reading, and his fit is to within 1%. Nothing in the file says when either character actually
left, because the probe recorded readings and not logouts. **So one of 4.01% and 4.95% is an
artefact of the wrong interval and the data cannot say which.** L-117.

**Fixed for the next pair rather than argued about:** the probe now takes `PLAYER_LOGOUT` and
`PLAYER_LOGIN`, works the absence out at login and stores it before a later logout can overwrite
either end, and prints it beside the rested sample as `awayFor=`. A character it has not yet seen
go away says so rather than offering a number.

### The discriminator is `IsResting()`, and the client has been showing it all along

Alberto, 2026-09-21: *the client knows, it prints "zzz" on the character frame when it is in a
resting zone.* Which is the third thing this projection needs and the one this entry had not
named - the rested figure and the moment say how much and from when, and **this says which of the
two rates applies to the absence**.

**It is not geography and Family never has to know what an inn is.** The samples in the saved
file corroborate it across six characters, and two pairs make the point on their own:

| `resting` | where | |
|---|---|---|
| `true` | Stoutlager Inn | the inn |
| `false` | **Thelsamar** | the village the inn stands in |
| `true` | Stormwind City | the city |
| `false` | **Stormwind Stockade** | a dungeon inside that city |
| `true` | Ironforge, Honor Hold | a city and a town |
| `false` | Valley of Trials | open world |

A shipped list of rest zones would have to get Thelsamar and the Stoutlager Inn the right way
round in five languages; `IsResting()` gets it right for nothing, in any language, on any build,
including places nobody thought of. So the rule this entry states per case is **keyed on that flag
and never on the name of the place** - which also means the four-case table's *inn* should be read
as *`IsResting()` was true*, and has been corrected to say so.

The catch is the same one as everything else above: the flag has to be read **at the moment the
character leaves**, because it is the logout location that sets the rate for the absence. Which is
the question below.

**A claim about the feature, made here and then retracted the same day.** This entry said Family
has the same problem - that it can record when it last *saw* a character and never when they
logged out, so every projection would over-estimate. **That is wrong, and Alberto asked the
question that found it:** *when do we take the last reading of a char xp before it logs out?*

Family already takes a reading at `PLAYER_LOGOUT`. `Scanners/Identity.lua:306` registers it and
writes the logout zone there, and the comment above it records that this was measured rather than
assumed: `GetZoneText` and `GetSubZoneText` still answer at that moment, and what is written then
reaches the saved variables. So the start of the absence is a moment Family can have exactly,
and the over-estimate above is not a property of the feature.

**What is genuinely open is narrower, and the same file is why it is worth asking.** Not every
call answers during `PLAYER_LOGOUT`: `GetBestMapForUnit` does **not**, because the map system is
already gone by then, which was found by writing it and reading the record back - *`Cité
d'Ironforge  map nil`*. Whether `GetXPExhaustion`, `UnitXP`, `UnitXPMax` and `IsResting` answer
there has never been asked. If they do, a rested reading taken at logout is the exact start of the
absence and the projection has no guesswork in it at all. If they do not, the last reading is
whenever the scanner last ran and the shortfall is real, and the panel has to say so.

**That question cannot be settled from a `/run`**, for the same reason the map one could not - the
moment only exists on the way out. So the probe now asks the rested calls during `PLAYER_LOGOUT`
and writes the answer into the saved file marked `AT LOGOUT:`, to be read back off the file
exactly as the map answer was. One logout settles it.

**What is still unmeasured**, and is written here so the estimate is not built as though it were
not: the Pandaren exception on Mists, and what a character who crosses between the two cases in
one absence accrues - all the readings above are of a character that stayed where it was put.

**And a second exception to write down before it bites.** Alberto: Pandaren fill faster than
everybody else. Whatever Family computes has to know the race of the character it is computing
for, or it is wrong for one race on the build that has them - and Mists is that build. Nothing
has been measured; it is written here so the estimate is not built on a single rate.

**Killing things spends it**, which is worth saying because a reading taken after a fight is a
reading of a figure that has gone *down*: rested experience is drawn on as a bonus while the
character earns. A measurement of the rate wants a character nobody is playing.

**And that half is measured, 2026-09-20, on the level 11 above.** Two readings 168 seconds apart,
the first in the inn and the second out in Thelsamar with a few boars killed in between:

| | rested | xp |
|---|---|---|
| in the inn | 9136 | 4707 |
| after the boars | 8506 | 5337 |

**Down 630 against up 630**: over this pair the pool fell by exactly what the character earned.
Whether it falls by the *bonus* and the bonus happened to equal the base - which doubled
experience would do - or by the whole amount earned, these two readings cannot say, because
nothing here knows what those boars were worth unrested. Either way the direction is settled and
it is the half an estimate would get wrong: **a character that is played spends this figure**, so
a projection that only ever adds is wrong for everybody except the ones nobody touches. It wants a character below it, which is what any
character becomes as soon as it is played for a while - then two readings a few hours apart, one
pair logged out in an inn and one pair logged out in the field.

**But *played* is not *earned*, and a Mists reading says so.** Two samples half an hour apart on a
level 85 in Molten Core, 2026-09-21: `xp` went **62 to 1,629** and `rested` did not move from
**631,648**, with `resting=false` throughout.

| | rested | xp |
|---|---|---|
| first | 631648 | 62 |
| half an hour later | 631648 | 1629 |

1,567 experience earned and nothing spent. That does not contradict the level 11 above so much as
bound it: the pool is drawn on by *some* kinds of earning and not by all of them, and the boars
measurement cannot tell which because everything it measured was a kill. Two explanations fit and
neither is measured here - a level 60 raid's occupants are grey to a level 85 and grey things are
worth nothing, so the 1,567 came from elsewhere; and experience that is not a kill may not draw on
the pool at all. **What it settles is the shape of the rule**: *a character that is played spends
this figure* is too strong, and a projection built on it would subtract from a questing alt that
never spent a point. The reading a rule wants is a pair taken around a session of ordinary killing
with the character's own level above the mobs'.

**And the place can come back empty while the character is standing in it.** The same sample wrote
`where=` with nothing after it, where the earlier one said `Magmadar Cavern`. That is `GetZoneText`
answering a blank string in an instance, from a character who was logged in and playing - so the
blank is not the logout case this entry is otherwise about, and a reader that treats *no place* as
*not read* would be wrong both times. It matters here because `Scanners/Identity.lua:306` writes
the zone at `PLAYER_LOGOUT` and the question open below is what else answers at that moment.

---

## 95. A currency read from the older list is filed under its name, not its id — DONE 2026-09-20

**Found by the probe 2026-09-20**, while answering something else. Not asked for by anybody, and
live on Burning Crusade today.

**Today:** `Scanners/Currencies.lua` reads the currency list in whichever of two shapes the client
answers in. The older shape - the one Burning Crusade uses - takes the id from
`GetCurrencyListLink` alone (`readGlobalList`), and on `2.5.6` that link gave nothing at all for
Honor Points. `entryFrom` then falls back through its own ladder and keys the entry `n:Honor
Points`.

**Why that matters, in this addon's own terms.** A name is one language. A character scanned on a
French client files honor as `n:Points d'honneur` and one scanned here files `n:Honor Points`, and
the two never line up in a column - which is §2.1, and is the same fault that once listed five
French professions as never opened (L-015).

**And the id was in the answer the whole time.** The row the probe printed ends with **1901**,
which is what this build calls Honor Points. `readGlobalList` unpacks six of the twelve values and
that one is past where it stops.

**Shape.** Read the id from the row as well as from the link, preferring whichever answers, and
keep the name fallback for a client that gives neither. The care needed is the one this file
already documents at length: **the position is not a promise**. Twelve values on one build is not
twelve on the next, and a value that is a number is not thereby an id - so it wants the second
currency the probe is now asking for before anything is unpacked by position, and a check that a
row whose last value is not an id is still filed rather than dropped.

**What it would fix for a player**: honor scanned on two clients of different languages becoming
one row on the Currencies panel rather than two. Nothing about it is visible until somebody plays
in two languages, which is why nothing reported it.

**Done 2026-09-20.** The id is read from the row as well, after the link and never instead of it,
and the care this entry asked for is in the gate rather than in the comment: it is read only where
the row is **exactly the twelve values that were measured**, and only where the twelfth is a whole
number above nought. A shorter row, a longer row, or a twelve-value row with a false, a nought or a
decimal in that place all keep the name they keep today. The second currency this entry wanted
before anything was unpacked never arrived - that build holds honor and a header and nothing else -
so the shape check stands in for it: a build that answers differently is not read by position at
all, which is the same answer as waiting, and it stops being wrong about honor in the meantime.

Nine checks, four mutations. The one that survived first is worth naming: removing the length gate
was caught by nothing, because the eleven-value row in the check has a nil in the twelfth place and
fails the number test anyway. It wanted a **longer** row, with a real number sitting in that place
— the icon file id, which is exactly what a client could put there. That check is in now, and the
mutation is caught.

**And the position turned out not to be the only way in.** Asking which members
`C_CurrencyInfo` keeps - on a build that has no list calls in it at all - found that it keeps
`GetCurrencyListLink`, and on the Burning Crusade character holding honor that call answers a
proper link for the row the older list handed over: **1901**, the same id as the twelfth value.
The global link call is **absent** from 2.5.6 altogether, which is why this ever went wrong.

So the id is now asked for in the order of what each place promises: the global link, then the
link on `C_CurrencyInfo`, then the position. Two links and a fallback, where this entry began with
one route that does not exist on that build. The position stays, because it is measured and
because it agreeing with the link is what makes it worth keeping, but nothing rests on it alone
any more. Five checks and three mutations for the order itself.

**A second build needs it, found the day it shipped.** Mists 5.5.4 has `C_CurrencyInfo` without
`GetCurrencyListSize`, so it reads currencies by the older list as well - the route this entry is
about, on a build that was filed under the modern one. Its row has still never been seen, because
the only Mists character asked so far has earned no currency. If that row is twelve values with
the id last, this fix covers it; if it is any other length, honor there keeps its name and this
entry has a second half.

**Two of that second half's questions were separable, and one is now answered - 2026-09-21.**
Alberto reported the blocker: nobody queues low-level battlegrounds on that realm and he has no
character at the top of it. That stops the *row shape* question and does not stop the other one.

**Honor's id on Mists is 1901**, the same number Burning Crusade 2.5.6 was measured to use, read
from `CurrencyTypes` for that build - no battleground and no character needed. And the probe had
been asking **392**, which is honor on Cataclysm and on retail and on 5.5.4 answers a full,
plausible table named *Honor Deprecated 3* with `currencyID = 0`. So the reading that looked like
*this build has retired honor* was the probe asking a retired number and being answered politely.
Written up in DATASOURCES, *Honor on Mists is 1901*.

**What is still blocked is only the row's shape**, and it needs neither honor nor PvP: any currency
at all puts a row in that list. Archaeology fragments are the cheapest - one survey on one dig
site, nobody else online - and a Darkmoon Prize Ticket at any level is the next. Then
`/familyprobe apis` on that character, for the *the currency list* line. Either way nothing is guessed, which is what the shape check buys.

---

## 96. Family's possessions on a herb node's or a mining vein's tooltip — DONE 2026-09-21

**Both halves are built.** The mining half followed the herb half by a few hours, once Alberto
put the vein names for four languages outside the tree and the join could be measured on 534
nodes instead of eight - 422 named correctly, none wrong. The rule and its three numbers are in
`Family_UI/Tooltip.lua` with the reading that fixed each one, and the full measurement is in
DATASOURCES under *The join measured on every mining node of three builds in five languages*.
**What a node can be about ships as ids**, generated by `tools/gathered.py` into `Gathered.lua`:
not one word of any language, which was Alberto's condition for the entry.

**Still open**: the low-skill shape - a miner at 50 over a vein wanting 275 - which nobody here
has read, and which may replace the profession line as a non-gatherer's does or may sit under it.
Both are covered and neither is established; and the in-game confirmation of the mining half, which should be taken on the rows the
measurement marks as narrow rather than at random.

What follows is the entry as it was worked out, kept because the retractions in it are the
point. The herb half was built first for a reason that was about evidence and not about effort: the herb half rests on a measurement - a herb node is named exactly what the
herb is named, read four ways across two builds - and the mining half rests on an assumption
about what a vein is called in four of the five languages, which nobody has read. Building the
first and probing the second is what the rest of this entry is for.

**What went in** (`Family_UI/Tooltip.lua`): a third tooltip route beside the item and spell ones,
hooked to `GameTooltip`'s `OnShow` because no setter runs for a world object, deferred by a frame
because at `OnShow` the text is not all on the tooltip yet. A node is recognised by line count,
then by `Family:SkillLineFor` on the second line - which carries every profession name in every
locale - and only then by the three calls that would name an item, a spell or a unit. That order
is deliberate: the test runs on every tooltip the game draws, so its cost is set by how often a
pointer moves rather than by what it answers, which is L-119 in miniature. The name is matched
**exactly** against what the family owns through `Index:Search`, memoised per name and emptied
when the records change, and the answer is an item id. **Nothing is shipped and nothing is
translated**: the word on the tooltip is the client's, the word it is matched against is the
client's. Thirteen checks, nine mutations, all caught.

**What it does not do yet**: veins, and the minimap. A blip is one line and this wants two, so a
blip is not recognised at all - correct today, and the thing to revisit when the mining half lands
without a profession line to lean on.



**Asked 2026-09-20, by Alberto.** Hovering a Silverleaf in the world, or its dot on the minimap,
should add Family's possessions block for Silverleaf. Hovering an Iron Deposit or a Large Thorium
Vein should show who holds **Iron Ore and Iron Bars** - the ore and what it smelts into, not the
ore alone.

**Today, measured.** Family puts its block on a tooltip through two routes and both of them are
about an item or a spell: `Family_UI/Tooltip.lua` hooks `OnTooltipSetItem` and `OnTooltipSetSpell`
(`hookSetItem`, `hookSetSpell`, installed at `Tooltip.lua:1344`), and on a client that has the
modern tooltip system it registers `TooltipDataProcessor` post-calls for
`Enum.TooltipDataType.Item` and `Enum.TooltipDataType.Spell` and nothing else. A herb node in the
world is neither. **So nothing Family has today fires on one**, and there is no partial version of
this to extend.

The minimap is the same answer twice over: the only minimap code in either addon is Family's own
button (`Family_UI/Broker.lua:566`). Whether a tracking blip can be hovered at all on these
clients, and whether it says anything when it is, has never been asked here.

**The ore-and-bar half needs no table and no new data**, and it needs even less than this entry
first said. `Family.RecipeReagents` is spell -> the item ids it consumes, generated and with no
language in it: `[3307]={2772,1}` is Smelt Iron taking Iron Ore. `Family.RecipeProducts` is the
same spell -> the one item it makes, generated for all three builds from `SpellEffect`'s
CREATE_ITEM (DATASOURCES, *The one item a recipe spell makes*), and `Recipes:MadeBy(item)` already
reads it backwards. So **Iron Ore is a reagent of Smelt Iron, which makes Iron Bar** is two shipped
tables and no client involved at all - where this entry first said the product id came off a
recorded recipe, which is a route that needs somebody to have opened a forge. And `Family/Index.lua`
answers *who holds this item id* without walking anybody. Given the node's items, the rest of this
entry is drawing.

**The unmeasured half is the node itself, and it is the whole entry.** A world object hands over a
name and, as far as anything here knows, no id at all. §2.1 is ids and not names, and a name is
one language - so the question is not *which table* but *whether this can be asked rather than
assumed*. Four routes, in the order of how much each promises:

1. **Ask the client.** Unknown, and cheap to find out. Mists 5.5.4 runs the modern tooltip system
   (`Family.tooltipRoute` reports `both` there), so it may carry a `TooltipDataType` for a world
   object with an id in its data. Era and Burning Crusade almost certainly carry nothing. This is
   a probe, exactly as honor and the currency row were, and it is the first thing to do.
2. **Learn it from play.** Gathering a node opens a loot window, and a loot window hands over item
   links, which carry ids. Recording *this object name yielded these item ids* is the method this
   project already uses twice - the areas store and the quest-title store (`Family/Names.lua`) -
   and it is by id, in the player's own language, with nothing shipped. It knows only the nodes
   somebody has actually gathered, which is a real limit and a growing one.
3. **Match the name against what the client has already named.** Most herb nodes are called
   exactly what the herb is called, so the tooltip's first line could be looked up in
   `Names:ItemStore`. It is a name match, it works for no ore at all, and it works only for items
   already in that store - so it is a shortcut for case 2 rather than a route of its own.
4. **A third-party data source.** Alberto's own question: *I dont know if WAGO is a source to take
   herb and metal node names, and their associated herbs/ores. Or we have to create a table by
   hand?* **Adopting a new data source is reserved** (`CLAUDE.md`, item 2), so it is not decided
   here. Put to Alberto 2026-09-20 with a recommendation against, on the grounds that routes 1 and
   2 have not been tried and that a shipped name table is five languages to keep and one more
   thing to be wrong at the next expansion.

**Shape.** A probe first - hover a herb node, a vein and a minimap dot on each client, and print
what arrives. Nothing else is worth writing until that reading exists.

### Route 1, answered on Era 2026-09-20

Alberto chose route 1 - *lets start with 1 then we decide* - and it was read the same day on
`1.15.9`. The reading is in DATASOURCES, *What a herb node and a mining vein actually say*; what
it does to this entry is below.

**There is no id and on Era there is no way to one.** `TooltipDataProcessor` is `nil` and
`C_TooltipInfo` absent, so nothing can be registered against the modern tooltip system - and
`Enum.TooltipDataType` is there anyway with 28 members, `Object` and `MinimapMouseover` among them.
Present is not meaningful: the probe registered a post-call for all 28 and not one fired. So the
mapping from node to item has to be learned or written, and this entry's open question is now
**which of those**, not whether.

**Route 4 is narrower than the question that was asked, and the narrow part is already answered.**
`wago.tools` is the source Family already uses (DATASOURCES §3), so *is WAGO a source for this* is
not a question about adopting anything - it is a question about what the client's own tables hold,
and it was answered by fetching. `GameObjects` for Era is 864 rows of signposts and region markers
with no node in it, `GameObjectLabel` 404s for that build, and `Lock` carries no names and no items.
A node is a server-spawned object and what it drops is a server loot template, so **neither the
mapping nor even the node names in five languages can be generated** - the disenchant answer of
2026-09-12 over again, for the same reason. What remains of route 4 is a third-party *database*
rather than a mirror of the client's files, which is a heavier proposition than the one asked about
and stays reserved.

**Route 3 grew a reason to be taken seriously.** The measured tooltip is **two** lines, and the
second is the gathering profession in the client's own word - *Herbalism* under Liferoot, *Mining*
under Copper Vein. `SkillLines.lua` already carries 182 and 186 with their names in five locales,
so which profession a node belongs to is answerable **by id, in any language, with nothing new**.
That does not name the item, but it says which half of the problem a given node is in before line 1
is read at all. And the name lookup has a property worth noticing: **it only has to succeed where
somebody holds the item.** If nobody in the family holds Liferoot the honest answer is *nobody has
any*, which needs no mapping - and if somebody does, Family has already resolved that item's name
in the reader's own language into `Names:ItemStore` in order to draw it. Measured on two herbs only,
and *the node is named exactly what the herb is named* is a claim about Classic herbs that has not
been checked across the set. It is false for every ore: *Copper Vein* is not *Copper Ore*.

**The minimap half is not measured.** That client was running GatherMate, whose pins are named
frames and which draws on the minimap, so the one `Minimap` reading cannot be told from a
GatherMate pin anchored there. It wants a reading with GatherMate off before anything is said about
the minimap at all.

**Mists, read the same day, settles it: one route and not two.** 5.5.4 **has** the modern tooltip
system - `TooltipDataProcessor` a table, `AddTooltipPostCall` a function - and the probe registered
a post-call against all 28 members of `Enum.TooltipDataType` and said so when it armed. A Dreamfoil
node fired **none of them**. So the machinery is present, every type was listening, and a world
object does not travel that way. Era could not have told us that on its own: with no processor
there, *nothing fired* was the only answer available and said nothing about world objects.

The rest of the shape held on the second build - two lines, the second `"Herbalism"`, and no frame
under the pointer. So **on every client Family runs on, a gathering node hands over a name and
nothing else**, and the line beneath it is the gathering profession, which `SkillLines.lua` already
resolves to an id in five locales.

**Reported from play 2026-09-21, and not yet explained: the probe reacts only to a node the
character can actually work.** Hovering a vein on a character who is **not a miner** draws the
game's own tooltip, red *Requires Mining* line and all, and the probe says nothing.

If that holds it matters twice over. It would mean Family's block appears on the nodes you can
take and not on the ones you cannot - which is arguably the right behaviour and is certainly a
behaviour somebody should have chosen rather than inherited. And *who in the family has Iron Ore*
is a question a non-miner has every reason to ask while looking at a vein they cannot touch, so
the blind spot would sit exactly where part of the value is.

**What cannot be said yet is why**, and the probe was unable to tell: *it declined the tooltip* and
*the tooltip never reached it* were the same silence. That is §2.2's fault in the tool rather than
in the addon, so the watcher now counts every tooltip it sees while armed and reports a refusal
**out in the world** with the gate that refused it and what the client had said - capped at three
lines, since a pointer crosses a great many tooltips. The next run separates the two worlds:
tooltips seen but declined means a test of ours, and none seen at all means the client does not
route that case through `GameTooltip`'s `OnShow` - in which case the eventual feature has the same
blind spot and inherits it from the client rather than from us.

**The minimap is measured after all, 2026-09-21.** Alberto turned GatherMate off on purpose for a
clean read and hovered a blip: `Minimap  |  "Silverleaf"`. So that is **the client's own tracking
blip**, it answers on a stock interface, and the minimap half of this entry is possible.

What it gives is less than the world node does: **one line, the name, and no profession line**,
where a world node answers two. So a blip says which node it is and not which profession it
belongs to - the discriminator the world route hands over for nothing. Whatever resolves a node
name has to work without it there.

### The route, chosen 2026-09-20: a table written by hand

Alberto, choosing it over learning the mapping from play, over a third-party database and over
building the resolvable half first. Recorded against my recommendation, which was to learn it, and
the reason for the recommendation is the thing the table now has to answer.

**Where the names come from is the open question, and it is not a detail.** The node names are not
in the client's files - that is what the wago fetch above settled - so a hand table's English column
has to be read off somewhere outside this project, and its other four columns doubly so. This
repository has a standing rule about exactly that: `SkillLines.lua` is generated rather than typed
because *Erste Hilfe* and *Erstehilfe* are indistinguishable from outside the game and a wrong one
fails silently for the players who cannot be asked to check it. A hand table of node names in five
languages is that risk once per node per locale.

**Half of it has a way out, and it costs nothing.** A herb node is named exactly what the herb is
named - measured on Liferoot, Plaguebloom and Dreamfoil, and not checked across the set - and the
client will name an item id in the player's own language. So for herbs the table can be
**`node -> item ids` with no names in it at all**: the localized node name is the localized item
name, which Family already resolves through `Names:Item`. An ore vein is not named after its ore in
English - *Copper Vein* against *Copper Ore* - so that trick does not reach the mining half.

### The fork settled, 2026-09-21, and it closes the route above for half the entry

Alberto: *96 needs localised names like anything else in game*, and *locale words must come from
official game vocabulary, not our translations.*

The second sentence is this repository's `SkillLines.lua` rule - generated rather than typed,
because *Erste Hilfe* and *Erstehilfe* are indistinguishable from outside the game - stated as a
requirement instead of as a precedent. It answers the fork, and it does more than answer it.

**The herb half is not merely possible under the rule, it is finished by it.** A herb node is named
exactly what the herb is named, and a herb is an **item**, and item names are client data. The
running client answers `GetItemInfo` for any id in its own language - that is `Names:Item`, with
the callback for an id the client has not cached yet, and the harness checks both paths. Offline,
`ItemSparse` is a table this project already fetches (`tools/GenerateCraftLevels.py:90`). So the
herb half ships **no strings at all**: a list of item ids, and every word that reaches the screen
came out of the client. Official vocabulary by construction, in five languages, with nothing for
anybody to check and nothing for anybody to get wrong.

**The mining half has no such source, and that is measured rather than feared.** A vein is a
*gameobject*; its name lives in `gameobject_template` on the server; and the wago fetch above found
neither the names nor the mapping in anything wago mirrors. So **there is no official vein
vocabulary anywhere outside a running client - in any language, English included**. A table written
by hand would be somebody's reading of the game rather than the game's own word, which is precisely
what the second sentence forbids, once per node per locale.

So the route chosen on 2026-09-20 survives for herbs, where it turns out to need no names, and
**is closed for veins by the rule that was meant to guide it**. What the mining half needs is a
route that ends in the game's own mouth. Three do, and only one of them is free:

1. **Learn it from play.** A miner mines a vein; the client knows both the node it was and the ore
   that came out; Family records `locale + node name -> ore item ids` and shares it like anything
   else. Every word official, no table, and it works in a language nobody here speaks. The cost is
   that it knows nothing until somebody mines one, and what the client offers at that moment -
   whether the node's name is reachable from the loot - **has never been asked** and is the probe
   this half now wants.
2. **Join the two official strings.** The vein name comes from the tooltip and the ore name from
   `GetItemInfo`, both the game's own words in the reader's own language, and only the *join* would
   be ours: the shared metal word. *Kupferader* against *Kupfererz*, *Filon de cuivre* against
   *Minerai de cuivre*. Ships nothing, needs no play, works on the first hover - and it is a
   heuristic, which this repository distrusts, and it cannot be checked offline because checking it
   needs the vein names that do not exist outside the game.
3. **A third-party database** - Wowhead and the like, which have the names in every locale because
   people playing in those locales submitted them. That is **reserved item 2** and is Alberto's
   alone.

**Recommendation: 1, with the probe first**, and build the herb half now rather than behind it. The
herb half is the whole of the Silverleaf example in the asking message, it satisfies both of
Alberto's sentences with nothing shipped, and it is the half that cannot go wrong.

### Route 2 chosen, and measured the same hour — it cannot be a plain shared run

Alberto took **2**, the join. Half of it can be checked without a hover and was, and the full
reading is in DATASOURCES under *What the ore names themselves say about joining a vein to its
ore*. What it settles:

- **The candidate ores need no new table.** `SkillLineAbility` for `1.15.9.69109` gives 23 spells
  on skill line 186; crossed with the shipped `Family.RecipeReagents` they consume ten ores -
  `2770 2771 2772 2775 2776 3858 7911 10620 11370 18562`. Out of the client's own files, both ends.
- ~~**The noise floor is higher than the signal in two languages.**~~ **Retracted the same hour**,
  by Alberto's *I did not understand the problem*. Two *unrelated* ores do share 11 characters in
  French (`Minerai de `) and Spanish (`Mineral de `) - but that run is scored only when **both**
  strings carry it, and the join compares a **vein** name with an **ore** name. No vein name has
  been read in any language but English, so nothing says a vein carries that boilerplate; if it
  does not, it cancels instead of counting. A measurement of the pair that was available was
  written up as a measurement of the pair in question (L-120).
- **And the containments are the interesting pairs.** `Iron Ore` ⊂ `Dark Iron Ore`, `Silbererz` ⊂
  `Echtsilbererz`, `Hierro` ⊂ `Hierro Negro`. On English, *Iron Deposit* shares `iron ` with both
  iron ores - five characters each, a dead tie - and **iron is the example in the asking message**.
- **Spanish ore names are not one family**: `Mineral de cobre` carries the word and `Hierro`,
  `Torio`, `Veraplata` and `Hierro Negro` do not. That matters for a rule that strips boilerplate
  before matching, and not for one that does not.
- **And there was never a names problem to solve here.** Alberto: *the client must have the
  localised names for all veins, otherwise how does it show the tooltips.* It does, on the tooltip,
  in the reader's language, measured four ways. What is missing is the name in a **file** - a
  gameobject's name comes from the server when the client first meets it, which is why the tooltip
  has it and why a mirror of the client's shipped data does not. So the name is always readable
  **for the node under the cursor** and never enumerable into a table, and route 2 wants only the
  first. The official-vocabulary objection was about shipping a table and never applied to it.

**So route 2 stands, with one amendment**, for the narrower reason that survived:

- score a node name against all ten ores and take the best, **but require it to beat the runner-up
  by a margin** - a tie or a near-tie shows nothing at all, which is §2.2 applied to a guess;
- which means four of the ten work everywhere and the two confusable pairs fall silent until a
  vein name is seen that separates them;
- and the part still unmeasured is the only part that decides it - **what a vein is actually
  called** - which needs a client, in a language, with a miner in it. That is the same probe route
  1 wanted, so it is owed either way and should be run before a line of the join is written.

### The first vein name in a second language, read 2026-09-21

`1="Filon de cuivre" 2="Minage"` on a French client. The full scoring is in DATASOURCES under
*The first vein name in a second language*. What it changes:

- **The join resolves both vein names that have ever been read.** `Copper Vein` picks
  `Copper Ore` at 7 against 3, and `Filon de cuivre` picks `Minerai de cuivre` at 10 against 4.
  Margins of 4 and 6, not hairs.
- **The stationery is different on the two sides** - the vein says *Filon de*, the ore says
  *Minerai de* - so the eleven-character floor never reaches this comparison, which is the
  retraction confirmed by a reading rather than by an argument.
- **`Minage` is already in `SkillLines.lua` under 186**, so the discriminator the herb half runs
  on needs nothing added for veins.
- **Both measured veins are copper**, which is the one metal with no near neighbour in any
  language. The containments are untouched by this reading and are still where a confident wrong
  answer lives: `Iron Ore` inside `Dark Iron Ore`, `Silver Ore` inside `Truesilver Ore`, `Hierro`
  inside `Hierro Negro`.

**And a design consequence found while scoring.** This entry promises the ore **and** the bar -
*who has Iron Ore and Iron Bars*. The bar's name carries the same metal word the ore's does in
every language, so the bar **ties** with the ore rather than losing to it. A rule of the form
*the winner must beat the runner-up* would fall silent on the ordinary case, which has two right
answers. The rule has to tell *two answers both wanted* from *two answers one of which is wrong*,
and what tells them apart is the ore-to-bar link, which is already known by id through
`RecipeReagents` and `RecipeProducts` - so it comes from there and never from the scoring.

**What is owed before this is built**, and it is small: one hover each on an **iron** vein and a
**dark iron** one, in any single language other than English. That is the pair that decides
whether the scoring needs a tie-break at all, and it is the only pair whose failure would show a
wrong name confidently rather than showing nothing.

### What was actually built, and the four corrections play made to it

Built 2026-09-21 and confirmed case by case in the game over the two days after. The shape that
shipped differs from the one above in four ways, each of them bought by a reading:

- **Ores only, no bars.** Alberto, having seen the scoring: the bar ties with the ore in every
  language, and dropping it removes the tie instead of tie-breaking it. The ore-to-bar link the
  section above designs is therefore not needed and was never written.
- **The score is a share of the candidate's own name**, not a count of characters, which turns
  the containments from ties into the discriminator. Fixed on 534 measured rows in five languages
  and three builds at floor 0.55, margin 0.27, minimum run 4, the margin waived where one ore's
  name sits inside another's.
- **A node is recognised by a line that *contains* a gathering profession**, not one that is it,
  so `Requires Mining` and `Requires Herbalism` are nodes too. The character who cannot take the
  node is the one most likely to be asking.
- **The maps are served as well as the world** - the minimap and the world map, including pins
  drawn by GatherMate, Gatherer and their like - and the zone labels that would misread as an ore
  are refused by **id**, so the exception holds in every language. 53 places on Era, 50 on Burning
  Crusade, 127 on Mists, and not one of 929 vein names is silenced by them.

And two faults Alberto read off the shipped tooltip on 2026-09-22, both fixed the same day: the
block named no ore, so *Family possessions 20* under a `Copper Vein` could be read as twenty
veins; and it offered *CTRL-ALT-click to open the family's list*, which needs an item to click and
cannot fire on a rock. Both were the same cause - a block written when every caller was an item -
and the lesson is L-122.

---

## 97. CTRL or ALT on a character's name jumps to that character's Possessions or Professions — DONE 2026-09-22

**Asked 2026-09-20, by Alberto.** CTRL-clicking a character's name on any Summary subpanel should
open the Possessions panel with that character selected; ALT-clicking should open Professions.

**Today, measured, and this one is nearly built.** Both doors exist and are already opened from
this very panel:

- `UI:ShowContentsFor(key)` - `Family_UI/Contents.lua:1447`, called from Summary's Bags set at
  `Summary.lua:3417`.
- `UI:ShowProfessionFor(key, profession)` - `Family_UI/Professions.lua:1969`, called from a
  profession cell at `Summary.lua:3229`.

And `ShowProfessionFor` already takes the key alone: `UI.__selectProfession` at
`Professions.lua:1049` guards the second argument - `if profession then chosen = profession end` -
so calling it with one argument selects the member and leaves the profession as it was. One edge:
that function finds the member by walking `membersWithSkills()`, so a character with no
professions recorded is not selected by it at all, and a click on such a name would open the panel
on whoever was there before. That is the one thing this entry has to decide rather than reuse.

The rows carry what is needed. `row.memberKey` is set at `Summary.lua:3316`, and the folded lines
and extra rows carry it too (3439, 3512, 3567, 3686). There is **one** `OnClick` for a summary row,
at `Summary.lua:2493`, and it already splits on the button: left runs `self.opens`, right offers to
forget the member. A modifier test goes at the top of the left branch, before `self.opens`, and the
whole feature is that test plus the two calls above.

Reading the modifiers is also already solved and already careful about it. `Family_UI/ItemClick.lua`
has `wanted()` at line 128 and, more to the point, `UI:ModifiedClickActions()` - which reads out of
the client *which modified clicks the game has already spoken for*, rather than picking a
combination and hoping. That list is what says whether plain CTRL and plain ALT are free on all
three clients; on Mists, CTRL and a click was measured to open the Dressing Room, which is what
moved the item-click gesture off CTRL-ALT in the first place.

**One thing known to bite, already paid for once.** CTRL does not reach Family at all while the
game window has lost focus - entry 90 and the measurement under entry 2350 - so a modifier-only
gesture fails silently in exactly the case where somebody has alt-tabbed and come back. Not a
blocker, but it belongs in the entry rather than in a surprise.

**And a second one that turned out not to exist.** This entry first said plain CTRL was already
doing something on these rows - swapping the tooltip to its worth block - and it is not. That
block lives in `onItem` (`Tooltip.lua:1072`), which is reached from `OnTooltipSetItem` and needs
an item id and a sell price. A Summary member row carries no item: it goes through
`UI:AttachTooltip` and `showFor` (`Tooltip.lua:1646`), whose resolver is handed the frame alone
and hands back plain lines, and `IsControlKeyDown` appears nowhere in `Summary.lua`. Holding CTRL
over one of those rows re-fires the resolver and it draws the same thing. Corrected by Alberto the
same day: *none of the rows on the various subpanels of Summary carry items*. Written down because
the claim was made from a grep hit in a file rather than from reading which path it was on, and
because an entry that invents an obstacle costs the same as one that hides a real one.

**What it would give a player:** the summary says *this character has 14 free slots* or *this one
is a 300 blacksmith*, and both are a reason to go and look. Today that is: find the tab, find the
member in the picker, forty-odd members deep.

### Built 2026-09-22, as the entry said it would be, and with the one decision it left open

A modifier test at the top of the row's left click, in front of `self.opens`, and the two doors
it already had. CTRL alone for Possessions, ALT alone for Professions; **both held is neither**,
so it is an ordinary click and the row does what it always did. No collision to read out of
`ModifiedClickActions`: those are the game's bindings for a click on an item, which reach
`HandleModifiedItemClick`, and a row Family drew never does.

**The decision: a member with no profession recorded is not opened on somebody else.** The door
now looks for them in the picker's own list before switching the tab, returns `false` when they
are not there, and the Summary prints *Nobody has no profession recorded yet* by name. Opening the
panel on whoever was already selected was the silent alternative, and a click that lands on the
wrong character is one more thing to fix by hand than a click that says why it did nothing.

Possessions needed no such check - its picker is every member, siblings included.

**Not built, and worth saying:** nothing on the Summary advertises the gesture. That is the
complaint Alberto made on 2026-09-17 about the item click, *advertised only where it was needed*,
and a hint in the row tooltip would answer it - but every Summary row would grow a tooltip line,
which is a change to twelve lists nobody asked about, so it is left for asking.

**Asked for the next day, and built** - *the tooltip on summary should hint ctrl and alt clicks in
grey*. Every member row on every set says `CTRL-click: Possessions` and `ALT-click: Professions`
at the foot of its tooltip, the page names taken from the tabs' own labels. Rows on sets that had
no tooltip at all get one for it, since offering the gesture only where a tooltip already existed
would repeat what the 2026-09-17 row describes. ALT is left off for a character with no profession
recorded, because that click goes nowhere and says so in chat - right for a click, wrong for a
promise.

*"Complaint"* in the paragraph above is wrong, and it is left standing so the correction reads
against it: on 2026-09-17 Alberto asked where the item gesture was active and wrote the line he
wanted (`DECISIONS.md`, that date). Nobody objected to anything.

---

## 98. A vein whose ore this build cannot smelt is named as the nearest metal it can — CLOSED 2026-09-23, not to be fixed

**Closed by Alberto, 2026-09-23:** *98 refers to SoD which is not a supported build. So we have
interest in fixing this only if the fix is useful for the supported builds.* It is not: every one
of the eight wrong rows below is a Season of Discovery node, and on Era, Burning Crusade and Mists
the measurement found no vein named with the wrong metal. Widening the candidate list would add
candidates, and so chances of a near miss, on the builds Family supports, to fix a build it does
not. The measurement stays below as the record of the hole.


**Found 2026-09-22**, while measuring the fix for the thorium veins Alberto reported. Not a
consequence of that fix: six rows were already wrong before it, and the fix takes it to eight.

**The state, measured over every mining node Wowhead lists for the three builds in five
languages** (970 rows, of which 534 have an ore this project has established):

| | right | wrong metal | ore node silent | correctly silent |
|---|---|---|---|---|
| before the word rule | 422 | **6** | 112 | 212 |
| with it | 446 | **8** | 88 | 210 |

**Every one of the eight is one of three nodes**, and all three are Season of Discovery:

- `Cold Iron Deposit` → named as `Iron Ore` (English and German and Spanish)
- `Fool's Gold Vein` → named as `Gold Ore`
- `Starsilver Vein` → named as `Silver Ore`

**The cause is not the scoring.** Those veins yield ores the client has items for - `Cold Iron
Ore` is 219401 and `Starsilver Ore` is 219486 on `1.15.9.69109`, read out of `ItemSparse` - and
**no mining spell on that build smelts either of them**. The candidate list is built from the
single-reagent smelts, so those ores can never be in it, and a vein whose right answer is absent
is scored against the metals that are present. `Cold Iron Deposit` shares `iron ` with `Iron Ore`
the way `Ooze Covered Iron Deposit` does, and no rule reading names alone can tell the two apart:
one adjective is part of an ore's name and the other is not, and the ore is the thing we do not
have.

**So the fix is the candidate list, not the rule.** The list is ores because ores are what a
smelt names; the ores with no smelt need a second way in that ships no words - the trade goods
subclass the client files them under (`Metal & Stone`) is the obvious candidate and would have
to be measured, because it also admits bars, stones and gems and every new candidate is a new
chance for a near miss.

**Silence is the right answer until then**, and it is what a reader gets on most of these: 6 of
the 14 rows those three nodes have across the locales, before the word rule, and 8 after. The
trade was taken with the numbers in front of it - 24 more right answers on established rows
against 2 more wrong ones inside a family that was already wrong - and it is written here so
that the family is a known hole rather than a surprise.

**What this does not touch:** every ore the build can smelt, which is every node outside Season
of Discovery. The three names above are the whole of it on the rows that have been read.

---

## 99. A cursor holding several nodes could answer about each of them — DONE 2026-09-22, seen in game

**Asked by the fix for the cluster fault, 2026-09-22.** On a zoomed-out world map a cursor covers
several pins, the client puts every name on one tooltip line, and Family now says nothing at all
because it cannot tell which one the reader means.

**Silence is right and it is not the best answer available.** The block's heading already names
what it is counting - *Family possessions: Dark Iron Ore* - so a cursor over four different veins
could carry a line for each:

```
Family possessions
  Dark Iron Ore      42
  Truesilver Ore   none
  Thorium Ore         5
```

That is what somebody zoomed out over Searing Gorge actually wants: which of these is worth
flying to. What it costs is tooltip height, on the one tooltip that is already the longest in the
addon, and a shape the block does not have today - a header with items under it rather than
owners under it.

**What would have to be decided:** how many to draw before it contracts, whether the owners are
drawn at all under a cluster or only the totals, and what a cluster of eight looks like when six
of them are the same two ores. None of that is hard; all of it is a design decision rather than a
fix, which is why the honest silence shipped first.

### Built the same day, to Alberto's words

*Deduplicated titles and the full list for each below each*, on a reading of sixteen pin names
over Searing Gorge - four distinct veins among them. Each distinct thing the cursor holds gets
the block it would get on its own, headed by what the client calls it, deduplicated by **what
the name resolved to** rather than by the words.

**The room is shared rather than handed out.** A tooltip does not scroll and is not clipped
politely - what runs off the top is the answer, while the detail survives - so what is left of
the screen after the pin names is divided between the answers. An answer costs four lines
besides its holders: the heading, the count of the holders it did not name, the line saying
where the rest of them are, and the blank before the next one. Budgeting three rows each and
forgetting the furniture wrote fifteen lines into a screen with room for twelve, which is why
the check counts **lines against `TooltipRows`** and not holders against a cap.

One node on its own is the tooltip it always was: its share is the whole room, so the cap that
bites is backlog 82's switch and backlog 89's screen, exactly as before.

---

## 100. The scanners take the addon's own table, not the global one — DONE 2026-09-23

**Agreed 2026-09-22** with the session working on the Midnight branch, and not built. Three scanners
start with `local Family = _G.Family`: `Scanners/Currencies.lua`, `Scanners/Merchant.lua` and
`Scanners/Pets.lua`. Every other file takes the table the client hands each file of an addon,
`local _, Family = ...`. The two are the same table today only because `Core.lua` also puts it in the
global. A build or another addon that changes that global would split them silently.

**To do:** the three lines, and a mutation named `a-scanner-reaches-for-the-global-family.mut`, the name
the Midnight session used for its own, so the two trees stay comparable.


**Built 2026-09-23.** The three lines are `local _, Family = ...` now. A harness check reads every file
the recording addon loads and fails on `local Family = _G.Family`; the mutation under the agreed name
puts it back in `Currencies.lua` and is caught. Family_UI is a separate addon, so its files read the
global and are left alone.

---

## 101. FamilyProbe's `fields()` stops reading at a fixed count that is too low — DONE 2026-09-23

**Agreed 2026-09-22** with the same session, and not built. The recommendation is in DATASOURCES
(commits `3385176` and `ab76e2f`). `fields()` in `tools/FamilyProbe` stops at a count written in, so a
table with more fields than that is printed short and nothing says so.

**To do:** raise the limit to a number that is read and printed, around 30, and keep `WANTED` as the
note of the incident that found it.

**Built 2026-09-23.** `CUT = 30` in `tools/FamilyProbe/FamilyProbe.lua`, with `WANTED` still printed first
and the comment above it saying why it stays. Four harness checks run the probe's own `fields()`, cut out
of its file, on an eighteen-key talent record and on a forty-key table. The mutation puts the cut back to
twelve and is caught.

---

## 102. Read one currency row on Mists, from a character holding any currency — CLOSED 2026-09-23, nothing to change

**Opened 2026-09-23**, out of backlog 95. That entry closed with this reading still owed and wrote the
way to get it down (2026-09-21), but a question inside a DONE entry is not on anybody's list. Alberto
asked for it as an entry of its own, and will take the reading.

**Why it matters.** Mists reads currencies through the same older list as Burning Crusade, and a row
from it has never been seen on Mists: every character probed there had an empty list. The scanner
trusts the twelfth value as the currency's id only on a row exactly twelve answers long, which is the
Burning Crusade row. A Mists row of another length files the currency under its name, so a French and
an English character would get two columns for one currency. And `Family:TryCall`, which the scanner
reads the row through, can come back short if an answer in the middle is empty, which can lose the
amount as well.

**What to do in the game, on any Mists character:**

1. Get any currency at all. The cheapest is **one archaeology fragment**: learn Archaeology from a
   trainer, then do one survey at one dig site on the map. Nobody else needs to be online. A
   **Darkmoon Prize Ticket** from the faire's games works too, at any level.
2. Type `/familyprobe apis` in the chat.
3. Send the line headed *the currency list*.

**What follows from it:** if the row is twelve answers, none empty, with the id last, this closes with
nothing to change. If it is another length, or has an empty answer in it, the scanner reads the row
through `pcall` and `select("#")` the way `Scanners/Instances.lua` does, with a harness check on the row
as read.

**Read 2026-09-23, and the question changed.** Luga, holding eleven Dwarf fragments, answered
`GetCurrencyListSize` **0**, and the Summary's Currencies page has no column for any Mists character.
Alberto: the Mists Classic character window has **no Currency tab**. So the list may never be filled on
this build, which would mean Family's currency scanner records nothing on Mists at all, and the row's
shape is not the question any more. FamilyProbe now asks the fragment currencies by id (384, 385, 393)
and the archaeology calls (`GetNumArchaeologyRaces`, `GetArchaeologyRaceInfo`); one run on Luga says
which of them holds the eleven.

**Reopened within the hour - the paragraph below is wrong; see 103.** **Closed the same day, and not with the answer it asked for.** Luga answered the fragments by id and
the list with 0 rows (DATASOURCES, *On Mists the currency list is empty*). There is no Mists row to
read, so the short-row risk in the older route never reaches Mists; Burning Crusade's row was read again
the same day, twelve full values with the id last. What it found instead is backlog 103.

---

## 103. Family records no currency on Mists — WITHDRAWN 2026-09-23, the premise was wrong

**Found 2026-09-23** through backlog 102. `Scanners/Currencies.lua` walks the older currency list on
Mists, and on Mists Classic that list is empty - there is no Currency tab to fill it - so every Mists
character is recorded with no currency, and the Summary's Currencies set draws no column there.

**The route that works, measured:** `C_CurrencyInfo.GetCurrencyInfo(id)` answers a full table for an id
it is asked, with `quantity`, `maxQuantity` and `discovered`. What it needs is the ids: a generated table
per build from wago's `CurrencyTypes`, the source §3 already uses for the recipe tables, asked one by
one at login and on `CURRENCY_DISPLAY_UPDATE`, keeping those with `discovered` or a quantity above
nought. Honor (1901) and the fragments (384 and the other races) are among them.

**What has to be decided in building it:** which rows of `CurrencyTypes` are worth asking - it carries
retired ones such as *Honor Deprecated 3* - and whether the id route replaces the list on Mists only or
becomes the fallback wherever the list answers nothing.

**Withdrawn within the hour, and 102 reopened.** Alberto, after asking another player in the game: the
Currency tab appears once a character **owns** a currency, and archaeology fragments do not count.
So Luga's empty list means Luga has no listed currency, not that the list is never filled on Mists.
Nothing shows that Family misses a Mists currency, and the reading 102 asks for still needs a Mists
character **with a Currency tab**. Whether Family should show archaeology fragments at all is a
separate question nobody has asked.

**Parked 2026-09-23.** Alberto has no Mists character that owns a listed currency - no honor, nothing
behind a Currency tab. Nothing is wrong meanwhile: a character with no listed currency has nothing for
the list to miss. The reading is taken the first time any Mists character earns one.

**Closed the same evening.** Luga won a Darkmoon Prize Ticket, the Currency tab appeared, and the row
read as twelve values, none empty, id 515 last - the Burning Crusade shape. Family filed it by id and
drew it on the Currencies set. Nothing to change (DATASOURCES, *On Mists the currency list is empty*).


---

## 104. Archaeology's contents: fragments by race, the project in progress, artifacts solved — DONE 2026-09-27, seen working on Mists 2026-12-05

**Built 2026-09-27.** `Scanners/Archaeology.lua`, on the new `archaeology` capability (Mists): each
race with anything in it goes to meta `archaeology` (fragments, the project's cost, the cap, the
project and its icon, the number solved) with `archaeologySeen`, and the solved artifacts to the
payload's `archaeologySolved` (name, icon, first solved, count). Read at login and on the
currency and artifact events. **Shown on the Professions panel**, as an Archaeology button beside
the professions with recipes: per race a line, the project under it, then the artifacts solved.
Shared under *Professions*. **Placement changed twice the same afternoon, by Alberto**: first a
column on the Summary's Professions page (the set buttons being full), then *Summary / Professions
lists the Archaeology level only, as today; the details go under the Professions panel*, with
*a list of races, and under each race the ongoing project and the complete artifacts history*. The
column and a Character-panel section built in between were removed before commit.


**Asked by Alberto 2026-09-27**, relayed by the Midnight session (`family-retail-57`) at his word:
Family does not read Archaeology's contents at all. Mists has Archaeology and so does Midnight, so
under the branch rule `main` builds it first for Mists and the Midnight branch ports it and measures
its own side when it lands.

**Today:** Archaeology is a skill line with its rank and nothing more - `SkillLines.lua:611`, the
profession list in `Scanners/Professions.lua`, and the guild share's `[794]` (`Guild.lua:229`).
Nothing reads the races, their fragments, the project each race has in progress, or the artifacts
solved.

**What has been read, once, on Luga (`5.5.4`, 2026-09-23)** - DATASOURCES, *On Mists the currency
list is empty*: `GetNumArchaeologyRaces` answered 13, and `GetArchaeologyRaceInfo(13)` answered
`"Dwarf" 461831 52843 11 32 200`, the fourth value the fragments held and the sixth the cap.
`C_CurrencyInfo.GetCurrencyInfo(384)` agreed: 11 of 200. Fragments are **not** in the client's
currency list (the same entry), so the Currencies set will never show them and this is its own slice.

**Open, and Alberto's to settle before building:**

- **What is shown, and where.** Fragments per race are a figure per member per race: a Summary set,
  a section on the Character panel, or both. The entry that found them left open whether they
  should be shown at all.
- **Projects and solved artifacts.** Unmeasured. Whether `GetActiveArtifactByRace`,
  `GetArtifactInfoByRace` and `GetNumArtifactsByRace` answer without the Archaeology window having
  been opened in the session is the first thing to probe, in the same shape as the professions'
  window rule.
- **Shared or not** over Wide Family, and in which category.

**First step: a FamilyProbe entry** asking each of those calls on Luga, with the window closed and
then open, before any scanner is written.

**Read on Luga, 2026-09-27** (DATASOURCES, *Archaeology on Mists*): fragments, the project's cost, the
project and the listed artifacts all answer at login with the window never opened; only an
artifact's flavour text waits for it. `GetArtifactInfoByRace`'s ninth and tenth values read as first
solved and times solved. Buildable. The list holds the solved artifacts **and** the project in progress
(Alberto's screenshot of the book: one completed, two listed), so *solved* is times-solved above 0.

**Settled by Alberto, 2026-09-27:** fragments, the project in progress and the solved artifacts;
shown on a Summary set **and** on the Character panel; shared over Wide Family **under
professions**. The probe is `/familyprobe apis`, entry *archaeology projects* - run on a Mists
character with the Archaeology window not yet opened this session, then again after opening it.

**Seen in the game, Mists, 2026-12-05** (Alberto's screenshots, Luga, Archaeology 50/150): the
Professions panel's Archaeology button lists Troll, Fossil and Dwarf with fragments over the cap,
each project with fragments over its cost, and the solved artifacts under an opened race; Dwarf,
shut, shows its project only, and the heading's *5 artifacts solved* is the four drawn and the one
under Dwarf. Every artifact reads *first solved 69d ago*, which is 2026-09-27, the day this was
built; Alberto confirmed the artifacts were solved that day, so the ninth value is the date it was
read as.

---

## 105. The Reputations panel in the game's order, collapsed, with inactive per character — DONE 2026-09-27, seen on Mists 2026-12-05, heading order fault in 118

**Built 2026-09-27.** `Character:ReadReputations` now records, per faction, `category` and
`categoryID` (the top-level heading, id kept only when not 0), `group` and `groupID` (the nested
heading, from `isChild`), and `inactive` from `IsFactionInactive`; the list stays in the game's
order. A header with a standing is recorded as a faction of the level above before it becomes the
heading of what follows. In `Family_UI/Character.lua`: one character's page draws the game's tree,
headings shut until clicked (`UI.__repOpen`, cleared with the panel's fold), a filter opening
everything; the whole-family page merges every member's order (`mergeOrder`), files a faction by
whoever has it active and falls back to its inactive heading only when nobody does, and writes
*inactive* before the standing of whoever set it. Records written before this draw in their old
single-heading shape until the character logs in. **Not looked at:** whether the scan's expand and
put-back left Era's headings open after a relog; Burning Crusade and Mists kept them shut.


**Asked by Alberto 2026-09-27**, relayed by the Midnight session (`family-retail-57`) at his word,
designed from Eccebombo's Reputations page beside the game's window. For every client; `main` builds
it and the Midnight branch makes its `C_Reputation` reader fill the same shape (its
`docs/MIDNIGHT.md` §129).

**His design:**

1. Headings start collapsed.
2. The game's order, not alphabetical: Classic lists its own headings in its own order; Midnight
   lists expansions newest first.
3. **Inactive is per character** - his choice, option 2 of two. One character's page keeps the
   game's *Inactive* heading, as the game does. The whole-family view drops that heading and lists
   each faction once under its own category, with its members; those who set it inactive get
   *inactive* written before their progress. (Rejected, option 1: the tag everywhere and a
   show/hide switch.)

**Today:** `Character:ReadReputations` (`Scanners/Character.lua:135`) keeps only the nearest heading
without a standing, carried down the list (`:160-171`): no parent heading, no order. So an inactive
faction's category is recorded as *Inactive* and its own category is lost. It also opens every
collapsed heading in the game's own list to read under it (`ExpandFactionHeader`, `:151`), which the
redesign should look at: whether those headings are put back as they were.

**What the redesign needs recorded:** each faction's position in the list, its heading and the
heading above that where there is one, and whether it sits under *Inactive*. The game has no call
that names an inactive faction's own heading (the Midnight session read `C_Reputation` in full), so
the whole-family view takes it from another member who has that faction active, and falls back to
*Inactive* when nobody does. **Family must never call `SetFactionActive`.**

**Measured on Midnight live, every heading shut** (the Midnight session): 12 headings in order - The
War Within 2569, Dragonflight 2506, Battle for Azeroth 2104, Legion 1834, Warlords of Draenor 1444,
Mists of Pandaria 1245, Cataclysm 1162, Wrath of the Lich King 1097, The Burning Crusade 980, Classic
1118, Guild 1169, Inactive 0. None a child, none with a standing; *Inactive* is the heading with
faction id 0.

**First step: a FamilyProbe entry** on Era, Burning Crusade and Mists printing the headings in order
with their ids, child flags and standings, to see whether the Classic clients' *Inactive* heading
also answers 0 and how their nesting looks.

**Probe written 2026-09-27:** `/familyprobe apis`, entry *reputation headings* - every row of the
reputation list as it stands, and `C_Reputation`'s where present. Run with every heading shut in
the game's own Reputation window, on Era, Burning Crusade and Mists.

**Era read 2026-09-27** (Verysolid, level 60, `1.15.9`, every heading shut): `GetNumFactions` 4, all
headers, all collapsed, no `C_Reputation` list. In order: *Alliance* 469, *Alliance Forces* 891,
*Steamwheedle Cartel* 169, *Other* **0**. None a child. *Alliance* answers a standing (6, 11549 in
9000-21000) with `hasRep` false; *Other* answers 14 values, not 16, with 7, 8, 11, 12 and 13 nil.
**On Era the heading with id 0 is *Other*, an ordinary heading** (Alberto, with screenshots, after
first saying *Other* was the inactive one and then taking it back): a separate *Inactive* heading
appears only once a faction is moved there. So Midnight's rule that *Inactive* is the id-0 heading
does not carry over as a way of recognising it on Era. The probe asks `IsFactionInactive(index)` per
row, which says it of each faction whatever its heading. Still wanted: Era with a faction inactive
and every heading shut, then Burning Crusade and Mists.

**Era settled, 2026-09-27** (DATASOURCES, *The reputation list on Era*): *Other* and *Inactive* both
answer id 0, `IsFactionInactive` is true for the inactive faction and false everywhere else, and there
is one level of headings. So on Era a faction's inactive state is read with `IsFactionInactive`, and
its own heading, when inactive, has to come from another member, as the design already says. Still
wanted: Burning Crusade and Mists, every heading shut.

**Burning Crusade read 2026-09-27**: seven headings, *Alliance* 469, *Alliance Forces* 891, *Outland* 980,
*Shattrath City* 936, *Steamwheedle Cartel* 169, *Other* 0, *Inactive* 0 - Era's shape with two added.
*Outland* opened on its own lists five factions, none a child, and *Shattrath City* is a heading of its
own beside it: **one level on Burning Crusade, as on Era**.

**Mists read 2026-09-27**: *Guild* 1169, *Classic* 1118, *Inactive* 0, no *Other*. **Two levels**, from
Alberto's screenshot: *Classic* holds factions and a nested *Alliance* heading. Alberto: *we should
mimic them inside Family*. **Read with *Classic* open the same day:** `isChild` true marks a sub-heading
and the factions inside it; false marks a top-level heading and the factions directly under it
(DATASOURCES, *The reputation list on Mists*). One rule reads all three builds. **The reading 105
needs is complete**; what is left is the design of the stored shape and the panel. **Headings left open**: on Burning Crusade they stayed shut after Family's scan; the
all-open list on Era came after a relog, and Alberto will retry it there.

**Seen in the game, Mists, 2026-12-05** (Alberto's screenshots, Duecalzini, beside the game's own
Reputation window): Guild, Wrath of the Lich King, The Burning Crusade, Classic, in the game's
order, each shut with its count until clicked; under Classic, Argent Dawn and then *Alliance* nested
with Darnassus, Exodar, Gilneas, Gnomeregan, Ironforge, Stormwind as the game lists them, and
Tushui Pandaren after; *11 of 11 factions*. **The whole-family page, the same hour:** *23 of 23
factions, 7 with reputations recorded*; the four top headings in the same order, Classic (19) with
its factions and then *Alliance* (7) nested under it, each faction's holders beneath it, a holder on
another realm marked *(@Hydraxian Waterlords)*, and *and 4 more* past three holders. The two
Eccebombo rows with the same figures are one character and its Era copy, Alberto confirmed, so not
one record written over another. **Inactive,
seen the same hour:** Duecalzini set Honor Hold inactive; the whole-family page files it under The
Burning Crusade by Luga and Uga and writes *inactive* before Duecalzini's standing. It also moved
The Burning Crusade below Classic: backlog 118.

---

## 106. The Auction line on a bound copy's tooltip says it is the unbound price — DONE 2026-09-27, not yet seen in game

**Built 2026-09-27** as below: `copyIsBound` in `Tooltip.lua`, a bag or bank slot checked to hold the item and asked `Family:BoundIn`, or a `Character…Slot` button whose worn item is this one. The label reads *Auction (unbound)*, the mark in grey.

**Asked by Alberto 2026-09-27**, relayed by the Midnight session (`family-retail-57`) at his word.
All builds, so `main`'s; the Midnight branch takes it at the merge.

**The case**, on Midnight: Eccebombo's Soulbound *Contender's Revenant Shoulders* (82944, bind on
equip, now bound). The tooltip read *Auction (yesterday) 12311g* and he took it for what that copy
is worth. The valuation is right, by the 2026-09-11 rule: `Family:BoundIn` is true, so
`Index:WorthOfItem` values it at the vendor price and the CTRL line multiplies that. What misleads is
`priceLines`' Auction line (`Family_UI/Tooltip.lua:1060-1072`), which shows the item's market price
whatever the copy under the pointer is.

**His choice, option 1 of three:** where the copy under the pointer is known to be bound - own bags,
bank, worn gear - keep the Auction line and mark it *(unbound)* in grey, so the market price stays
visible without reading as this copy's worth. Rejected: hiding the line, and leaving it as it is.
On another member's copy the tooltip has only a link, so no mark there.

**The parts are already in the tree:** `ownerChain` and the bag/slot guess `bagCount` makes and
checks (`Tooltip.lua:704-730`), `Family:BoundIn(bag, slot, itemID)` and `Family:BindingWorn(slot)`
(`Core.lua:530`, `:563`). The guess must be checked against the item before it is used, as
`bagCount` does: a wrong slot has to cost a missing mark, never a wrong one.

---

## 107. The Professions window, for more than four professions with something to show — DONE 2026-09-29, seen fine on Mists and Midnight

**Seen in the game on Midnight, 2026-09-29** (Alberto: *seen in game, works ok (all professions get
a button)*). Nothing to do on either client.

**Seen in the game on Mists, 2026-09-27** (Alberto: *more than 4 professions with "lists" seen in
game, panel adjusts OK*): Luga's five - Enchanting, Leatherworking, Archaeology, Cooking, First Aid -
wrap to a second row of buttons and every one is reachable. Nothing to do on Mists. What stays open
is Midnight's side, for the Midnight branch to judge with its own professions.


**Asked by Alberto 2026-09-27.** A character now has more professions with something to show than
the window was laid out for. On Mists: two primary professions, possibly both with recipes (for
example Tailoring and Blacksmithing), plus Cooking, First Aid and Archaeology. On Midnight there
will be lines to show for Skinning, and maybe more. So the redesign is certain for the Midnight
branch and likely for Mists. Not designed yet; the first step is to read the current layout
(`Family_UI/Professions.lua`) against a Mists character with five and write down what does not fit.

## 108. Transmogrification on Mists — BUILT 2026-09-27, both halves seen working in the game

**For the Midnight port** (Alberto, 2026-09-27, passed to `family-retail-57`): on Midnight every class
wears one armour type only, as he remembers it, and there are more classes (Demon Hunter, Evoker). If
so, the per-class call may be exact for armour there and `meta.armour` unneeded; to be measured there.
**Measured on Midnight live 2026-09-27** (Alberto, relayed by `family-retail-57`, recorded in
`docs/MIDNIGHT.md` §134 on `midnight`): the class answer is exact there - Master's Leggings (cloth) are
valid for priest, mage and warlock only - but a plate character who wore the uncollected leggings then
collected the look. So on Midnight anyone who can *wear* an item learns its look (armour at or above the
item's, plus level), the opposite of the Mists rule measured here, and the skill list that `meta.armour`
comes from does not exist there. `main` is unchanged; the Midnight branch builds its own rule behind a
capability once Alberto chooses what its tooltip lists.

**Seen in the game 2026-09-27** (Alberto, *working*): *Traveler's Bracers* (leather, level 51, bind on
equip) held by Duecalzini, whose look the account lacks, reads *Look can be learnt by: Luga, Uga*.

**Built 2026-09-27: *can be learnt by*.** `Family:WhoCanLearn` (`Core.lua`) names this family's members
who could learn an uncollected look: the class the game says it is for (`GetValidAppearanceSourcesForClass`,
class ids from `GetClassInfo`), the member's own armour type for cloth to plate (`meta.armour`, the best
*Armor Proficiencies* line on its skill list, recorded by the professions scan by skill line id; the four
lines added to `SkillLines.lua` by `tools/skill-lines.py`), cloaks by class alone, and the item's level;
nothing for an item that binds on pickup. Shown as a block on the item tooltip. A member is counted only
once its armour has been read, so each needs one login with this version. Weapons go by the class answer,
which is not yet tried against the game the way armour was. Not yet seen in the game.


**Built 2026-09-27: the two Possessions filters (Alberto's 1, 2 and 3).** `Family:LookOf` in `Core.lua`
answers *need* or *have* for an item on the account being played; the bag, bank, guild bank and mail
scans record it per slot; `Index` keeps it per holder and per guild and `Index:Search` narrows to it with
nothing typed; the Possessions panel has *Looks to learn* and *Looks known* beside its search, on clients
with the `transmogrify` capability. Not yet seen in the game. The guild bank and mail recording is not
covered by a harness check. Still to build: *can be learnt by*, which needs each member's own armour type.

**Reshaped by Alberto the same evening** (DECISIONS): the game's own tooltip already says *You haven't
collected this appearance* whoever looks. What it cannot say is which of the family could learn it. So
the goal is a tooltip line - *appearance can be learnt by* and the members who can wear or wield it at
their level - leaving out bind-on-pickup items and respecting class restrictions. The holder-only
design below was dropped before it was committed. Probe *transmog who can learn* asks what that needs.

**Chosen with it (Alberto, *We need 1 2 and 3*)**: on the Possessions panel, (1) a filter for items whose
look the account already has - safe to sell or disenchant; (2) a filter for unbound items whose look it
has not, with who can learn each; (3) both covering the guild bank and mail as well as bags and banks.

**Read 2026-09-27 (DATASOURCES, *Who can learn a look*)**: the per-class call answers for all eleven
classes from one character, so class and armour type are settled; level is not, and the skill-list probe
asks for it on a character under 40.

**Open, asked by Alberto the same evening:** does *valid for the class* mean *that class learns the look
by equipping it*? Only a mail item was read, and the call counted the plate classes valid for it. Whether
a Paladin or Warrior collects a **cloth** look by wearing it is unmeasured. Two readings settle it, both on
Eccebombo (Paladin): the probe with the Journeyman's Robe as the first uncollected look in the backpack
(which classes the call names), then the robe equipped and taken off - whether *You haven't collected
this appearance* leaves its tooltip. If the call is looser than the game, the list counts each class's
own armour type only, and that needs the skill list or a rule, not this call.

**Answered for armour the same evening:** Eccebombo wore a cloth robe and did not learn its look. So
the list counts each member's own armour type at its level, from the skill list if it says so; the
per-class call stays for weapons and class restrictions until a weapon is tried the same way.
**The skill list answers it (Eccebombo, 2026-09-27)**: *[Armor Proficiencies]* lists Cloth, Leather,
Mail and Plate Mail on a Paladin of 49, so a member's own type is the best line there, and *[Weapon
Skills]* lists its weapons. The lines arrive in the character's language, so they are filed by skill line
id, which `SkillLines.lua` does not carry for armour yet (generated from wago.tools, already adopted).
**Seen in the game the same evening**: both switches work on one member and across the family, and a
guild tab's item is marked; the switches ran under *Whole family* and were moved to sit against it.

**And Death Knights** (Alberto): plate from the start, so the level-40 change of armour type that
Warriors, Paladins, Hunters and Shamans go through does not apply to them - which the skill list should
show on its own if it names each member's armour.

**Chosen by Alberto 2026-09-27, on the measured premise**: items anywhere in the family's possessions
whose look the account has not collected, marked on the Possessions panel, with who can learn them.

**Proposed design, not yet agreed:**
- **Checked by the item's own holder, at its scan.** Family does not know which game account a
  character is on, and the collection answers only for the account logged in. So each character, when
  its bags, bank and mail are scanned, asks `C_TransmogCollection.GetItemInfo(item)` for the source and
  `PlayerHasTransmogItemModifiedAppearance(source)` for the look, and records the items whose look is
  uncollected; and `PlayerCanCollectSource(source)` for whether that character itself can learn it. That
  is right for every account in the family; it is stale when another character of the same account
  collects the look, until the holder next logs in. The logged-in character's own items are re-asked live.
- **Who can learn it, first slice: the holder, and nobody else by name.** Naming other members needs each
  class's armour and weapon rules, which the client answers only for the character logged in; a
  table of them would be a new data source (reserved). So the mark says *can learn it* or *cannot
  learn it* for the holder.
- **Shown** as a mark on the Possessions slot and a line on its tooltip (*look not collected*, then
  whether the holder can learn it); a filter on the Possessions panel to show only such items.
- **Items not yet cached** (`GetItemInfo` answering nothing) are asked again on
  `TRANSMOG_SOURCE_COLLECTABILITY_UPDATE` or the next scan, never recorded as collected.

**Settled 2026-09-27 (DATASOURCES)**: the collection is account-wide - a Paladin and a Druid of one
account both answer *collected* to each other's worn looks. The per-character counts were the class
filter. So *which family members have collected a look* answers the same for every member of one
account, and the choice made on the per-character premise goes back to Alberto. What this makes cheap:
any character can ask, at any time and with nothing stored, whether the account has an item's look.

**Reopened the same afternoon.** The VARIE session sent a reference for both builds, read from
Blizzard's UI source and generated API documentation:
`/home/dietpi/dev/varie/wow-transmog-2026-09-27-tech/` - `README.md`, `mists-transmog.md` (for this
slice) and `midnight-transmog.md`, **which goes to the Midnight session (`family-retail-57`) with the
handoff once the Mists version lands**, not before. It says the collection is account-wide and the
category counts are class-filtered, so the second reading's "per character" is not established. A fifth
probe, *transmog collection: account or character*, asks each of Eccebombo and Luga about the other's
worn looks. **If the collection is account-wide, Alberto's choice below was made on a wrong premise** -
every member of one account would answer the same - and it goes back to him with the reading.

**Chosen by Alberto 2026-09-27**: Eccebombo and Luga share one game account, so the collection is per
character; what Family shows is **which family members have collected an item's look**, on the item's
tooltip. Collection progress and outfits were offered and not chosen.

**Second reading, Eccebombo and Luga 2026-09-27**: the collection counts differ between the two, so
the collection is per character if they share a game account (Alberto's to say). Outfits, the active
one and each slot's applied look all answer away from a Transmogrifier. A fourth probe, *transmog
collection by category*, reads what one category's list looks like and what it costs, which is what
storing each member's collected looks would take.

**First reading, Eccebombo 2026-09-27** (DATASOURCES, *Transmogrification on Mists Classic is the modern
system*): none of original Mists' calls is there; the wardrobe collection, sets and the outfit system
(`C_TransmogOutfitInfo`, outfits and situations) are, and the game's window matches. So Mists Classic's
transmog is the modern one - which may make the Midnight port far smaller than *very different* suggested,
to be seen when that branch reads its own. A third probe, *transmog outfits and looks*, asks the outfits,
the look each slot shows, and the collection's size, to be run on **two characters of one account** so
the counts say whether the collection is account-wide.

**Asked by Alberto 2026-09-27**, relayed by the Midnight session (`family-retail-57`) at his word:
*Transmog instead does exist in Mists, and that must be supported Family Mists. Then, its different
version must also be supported by Fam Midnight.* Midnight's system is *very different from Mists*
(Alberto), so under the branch rule `main` builds the Mists version first and the Midnight branch
ports it afterwards, as it did archaeology and reputations.

**Today:** Family records nothing about transmogrification on any client. The `transmogrify`
capability in `Capabilities.lua` (Mists true) is a fact no code reads.

**Not designed yet.** What *supported* means is open and is Alberto's to settle once the client has
answered: which looks (the one applied to each worn item, or a collection of appearances known),
per character or for the family, where it is shown, and whether it is shared on Wide Family.
Original Mists changed an item's look at a vendor and kept no collection; the wardrobe collection
(`C_TransmogCollection`) came with Legion, and a Classic build carries whichever Blizzard gave it,
so nothing about the design can be assumed before the probe says which.

**The probes, in `tools/FamilyProbe/FamilyProbe.lua`, area `transmog`**, run by `/familyprobe apis`:
- *transmog calls*: whether the original calls (`GetTransmogrifySlotInfo`, `GetTransmogrifyCost`,
  `CanTransmogrifyItemWithItem`, `GetItemTransmogrifyInfo`) and the void storage ones are present,
  and the members of `C_Transmog`, `C_TransmogCollection`, `C_TransmogSets`, `C_TransmogOutfitInfo`.
- *transmog of what is worn*: for each worn slot, the item, what `GetTransmogrifySlotInfo` says, what
  `C_TransmogCollection.GetItemInfo` says (appearance and source) and whether the character has that
  source and that item's look; then, where the collection exists, collected and total per category.

**To run on Mists**, on a character wearing at least one transmogrified item: once away from a
Transmogrifier, and once with its window open, since the original calls may answer only there. Then
log out to write the file. Nothing in the probes applies a look, buys anything or asks the server.

## 109. A daily quest is not marked as one on the Quests page — OPEN 2026-09-27, probe written

**Reported by Alberto 2026-09-27** with two screenshots of Luga on Mists: the game's quest log writes
*(Daily)* beside *The Humanoid Cannonball* and *(Daily Heroic)* beside *Wanted: Aeonus's Hourglass*,
and Family's Quests page shows both as plain rows, *normal* and *trivial*. Those two words are the
quest's level against the character's (`Family_UI/Quests.lua`), not its kind.

**Cause:** the scanner never records whether a quest is a daily. `Scanners/Quests.lua` keeps title,
level, id, heading and progress; the specification (§3) says a daily is followed like any other quest
while it is in the log, and it is - it is just not called one. Marking it is within that decision.

**Probe first**, because `GetQuestLogTitle` answers a different list on each client: *which quests are
daily* (area `quests`) prints each log row whole, beside `GetQuestTagInfo`, `C_QuestLog.GetQuestFrequency`
and `C_QuestLog.GetInfo` where the client has them. To be run on Mists with a daily in the log, and on
Burning Crusade with one if convenient; Era has none.

**Also seen in the same screenshots, not this entry:** *Test Your Strength* reads *0 of 1* on the page and
*Grisly Trophy: 0/250* in the game. The page counts objectives finished, not the count inside one; the
objective's own text is on the row's tooltip. Left as it is unless Alberto asks otherwise.

## 110. The lesson hook falls silent within the first sixty events of a session — DONE 2026-10-15, cap raised to sixty

**Measured 2026-10-15** by replaying the 25 Family transcripts on this machine through
`tools/lesson-hook.py` as it stands at `34986c2`, in process, with a fresh state for each: 18 of them
reach the session cap of 30 lessons and decisions, every one between its 23rd and its 88th event
(prompts, edits and commands); one of 19,909 events reaches it at the 33rd. After that a session is
told nothing, whatever it touches. What the cap buys is small: a session is handed 4,276 characters
in the median, 4,930 at most, lessons and decisions together.

**To decide with Alberto:** whether the cap stays, rises, or becomes a cap per stretch of work rather
than per session. The replay script is not in the tree; it reads each transcript's prompts and its
`Edit`, `Write`, `NotebookEdit` and `Bash` calls and hands them to `answer()` in file order.

**Decided by Alberto 2026-10-15:** sixty a session (`D-2026-10-15-31355b`). Replayed again at sixty: 8,500 characters in
the median, 9,520 at most, and 12 sessions still reach it.

## 111. The whole-family recipe search shows one transmute where two make the same essence — DONE 2026-10-24, seen on Era 2026-12-05

**Reported by Alberto 2026-10-24** with screenshots from a French Classic Era client. Searching
*transmutation* on one alchemist's page lists 12 transmutes; searching it with *Toute la famille* lists
10 and says *10 recettes*. Missing: *Transmutation de la Vie en Terre* and *Transmutation du Non-mort en
Eau*. Each makes the same item as one that is shown: *du Feu en Terre* (Essence of Earth) and *de la
Terre en Eau* (Essence of Water). Searching *transmutation de l* showed *de la Vie en Terre*, because
its twin was filtered out by the words first.

**Cause, read in the code:** `Recipes:Search` (`addons/Family/Recipes.lua`) keys a row by
`spell:<id>`, else `item:<id>`, else the name. On Era a recipe has an item id and no spell
(DATASOURCES, *Keyed by spell and by what the recipe makes*: 111 of 111 alchemy recipes), and within
one profession the item does not name the recipe. The first recipe met takes the row and its name;
the second's members are added to it. The per-member page does not pool, so it is right.

**What a fix has to settle:**
- The family's key for an item-only recipe has to tell two recipes making one item apart, and still be
  one row for the same recipe recorded on clients in two languages: check how `recipe.name` and
  `recipe.was` reach `Search` before choosing name, `was` or something else as the second half.
- `guildCrafters` (`Recipes.lua`, around line 537) keys guild rows the same way so they meet the
  family's. A guild row on Era carries an item and no spell, so it cannot say which of the two
  transmutes a guildmate knows; decide where it goes rather than let the key decide.
- The scanner's `seenRecipe` mark (`addons/Family/Scanners/Professions.lua`, around line 500) keys the
  same way, so it logs these two pairs as *listed twice*; its debug line is wrong for them.
- A fixture with two recipes of one profession making one item (L-054), the real Era item ids from the
  client's tables (L-037), and a mutation putting the item-only key back.

**Key chosen 2026-10-24** (Alberto, option 1 of three; `docs/DECISIONS.md`): item and profession, and
where two spells of that profession make the item, the spell the scanner matches on the row's own
word. Counted over Era's `RecipeProducts`: 6 products are made by more than one spell - 3577 and 6037
across Mining and Alchemy, 18258 across two professions, and within one profession 7076 (17560,
17565), 7080 (17561, 17563) and 10577 (12716, 13240).

**Waiting on an Era reading** before the scanner trusts the match: with the Alchemy window open,

    /run print(type(GetSpellInfo)) for _,s in ipairs({17560,17565,17561,17563}) do local n=GetSpellInfo(s) local f=0 for i=1,GetNumTradeSkills() do if GetTradeSkillInfo(i)==n then f=i end end print(s,n,f) end

Each line prints the spell, the client's name for it and the window row with exactly that name, 0 for
none. Four non-zero rows mean the word and the spell agree on that client; a 0 means the match needs
another route.

**Read 2026-10-24** on a French Era alchemist: all four spells named their row exactly (rows 102,
101, 99, 103; DATASOURCES, *Two recipes of one profession can make one item*).

**Built 2026-10-24**: the scanner records `matchedSpellID` for a row whose item has more than one
maker in the client's book, the search keys by it and keys an item-only recipe by item and
profession, and a guild row for a twin's item is a row of its own (`docs/DECISIONS.md`). Checks
in the section *a record that says the same thing twice is one answer*; five mutations, all
caught. An alchemist's twins come apart once their window has been opened again.

**Seen in the game, Era, 2026-12-05:** Alberto, after the checks listed for it (the alchemist's
window opened again, *transmutation* searched across the whole family): *OK*.

---

## 112. Two transmutes making one essence read the same to somebody in another language — DONE 2026-10-24, not yet seen in game

Found while building 111. A recipe recorded in another language than the reader's, with no
`spellID`, is named after the item it makes (`Names:Recipe`), so a French alchemist's two
transmutes to Essence of Earth are two rows that an English reader sees both called *Essence of
Earth*. `matchedSpellID` names them in the reader's language; whether `Names:Recipe` should read
it, and what else reads that name, is the question.

**Built 2026-10-24** (Alberto: *risolviamola*): `Names:Recipe` names a recipe by `matchedSpellID`
where the link gave no spell, as it does by `spellID`. Every caller passes a stored recipe or the
index's copy of one, so the whole-family search, a member's own page and its sort all read it.
Check *a French list's twin transmutes read in English by the spell each one is*; its mutation is
caught.

---

## 113. An Era player says the Horde's auction archive overwrites the Alliance's — CLOSED 2026-11-07, a misunderstanding, nothing was overwritten

**Reported by a player through Alberto 2026-11-07**, on Classic Era. What they saw, on which surface
and at which house is not known yet.

**Read in the code:** prices are stored under realm and side, so two sides can meet in only two keys:
`realm \30 *`, which is shared on purpose, and `realm \30 ?`, where `UnitFactionGroup` gave no string.
`readingMarket` picks `*` when `HouseIsNeutral` is true. That asks `npc`, then `target`, and takes
a unit with a name and no faction string for the neutral house. The two-house reading behind it was
taken on Burning Crusade; Era answers under `target` alone, and what `target` holds with the window
open is not read here. So a faction house read as neutral on Era is a candidate, not a finding.
Three other explanations stay open: both sides using the goblin house, which is one market by design;
a reading of something other than prices; and a fault not found.

**Readings wanted:** the player's own words, the market list with counts and newest reading, and
`/family ah` at a faction auctioneer on Era, on both sides.

**The first reading, 2026-11-07, Era, from the player, on the Alliance side.** Their characters are on
Pyrewood Village, Mirage Raceway and Nethergarde Keep, the group backlog 91 measured.

    Nethergarde Keep / Alliance  6135  07/11 00:46
    Mirage Raceway / Alliance      89  07/11 01:09
    Pyrewood Village / Alliance   145  06/11 21:30
    Pyrewood Village / Horde     1171  06/11 21:09
    Pyrewood Village / *            4  04/11 19:10
    Mirage Raceway / *, Mirage Raceway / Horde, Nethergarde Keep / *   0

**The shared key is not where the sides met on this account:** `*` holds four prices and there is no
`?` market, so at most those four went astray that way. Both sides are stored, and nothing in the code
empties a market: the only removal is `Forget`, one price at a time. Counts cannot show whether a Horde
price sits inside an Alliance market, and nothing here says what the player was looking at, so the
report is still unexplained. The empty markets are `Prices` creating the table when asked.

**The second reading, 2026-11-07, Era, one item from the player, which item not said:** each market
holds its own price and date.

    Nethergarde Keep / Alliance  15599  07/11 17:13
    Pyrewood Village / Alliance  14535  07/11 18:31
    Pyrewood Village / Horde     14217  06/11 21:09

The Horde's price is not inside an Alliance market for this item, so what was stored kept the sides
apart. What the player saw, and on which surface, is still not known.

**Closed by the player, 2026-11-07:** they expected the two sides' prices to be shown apart with
something saying which is which, saw them listed without it, and took that for an overwrite. After
reading the Alliance house they found their Horde price unchanged since 21:00. No fault, no change.

**Found on the way, separate:** backlog 114.

## 114. A long list read at the goblin house is filed under the reader's side — DONE 2026-11-20, seen on Era 2026-12-05

**Found in the code while reading for backlog 113, not seen in the game.** `ReadPrices` chooses
`readingMarket`, but `bigReadTick` files under `market()`, so a long list read at the goblin house goes
under the reader's side and not under `*`. The other side's characters then do not get those prices
from the neutral fallback (backlog 66).

**Built 2026-11-20:** `ReadPrices` keeps the market it settled on the read (`bigRead.where`), and
`bigReadTick` files under that, so the auctioneer is asked once, when the list is read for, and
never again by a tick. Checks *a loaded list read at the goblin house is filed under the realm, not
a side* and *and still there when the auctioneer stops answering partway through it*, both through
the dispatcher; both were red before the fix. Mutations `big-list-filed-under-the-readers-side` and
`big-list-asks-the-auctioneer-every-tick`.

**Seen on Era 2026-12-05** (Alberto), with backlog 120: after Auctionator's full scan by Hooga
(Alliance) at the Pyrewood Village goblin house, Billionaire (Horde) showed Heavy Leather's
*Auction* line at 22s 25c, *2m ago* - the 44,500 copper for 20 read off that list's rows - and
Medium Leather's priced in *Made with*. So the prices went under the realm, where the other side
reads them.


---

## 115. A letter still in the post is dropped when its recipient opens the mailbox first — DONE 2026-11-20, seen on Era 2026-12-05

**Reported by Alberto 2026-11-20, client not yet named:** *if I send mail from character A to
character B, but check B's mailbox before the one-hour delivery time has elapsed, the mail that is
supposed to arrive after that hour is no longer stored in either addon's memory.*

**What the code does, read 2026-11-20.** `Mail:Scan` (`addons/Family/Scanners/Mail.lua`) replaces
`payload.mail.letters` with what the inbox shows and sets `mailInPost` to `Family.CLEAR`, so a letter
`CommitSend` wrote with `inPost = true` and `sentAt` is gone at the recipient's first scan whether or
not it has arrived. That is what specification §5 says (*marked as in the post until that member
opens their own mailbox, at which point their own scan replaces the lot*); the specification assumed
that opening the mailbox means the letter is there.

**Not yet measured, and DATASOURCES says nothing about it:** which letters the client delays and by
how long - with attachments only, with money, between characters of one account, on which clients.
Before building: that reading, and a rule for telling a kept letter from the same letter arrived,
or it is counted twice.

**Decided 2026-11-20** (Alberto, option 1 of three): the recipient's scan keeps a letter still in
the post until its delivery time has passed, and drops it then if the inbox does not show it.
Alberto then named the client and the letter: Era, items, two characters of one account
(`docs/DATASOURCES.md`, *How long the post holds a letter*).

**Built 2026-11-20:** `Mail:Scan` keeps a letter recorded as in the post when it was sent under
`DELIVERY` (an hour) ago and no inbox letter has the same money and attachments; each inbox letter
answers for one kept letter. Which letters the post holds did not need measuring: one that arrived
at once is matched and dropped. Checks *a letter posted under an hour ago is still in the post when
its recipient looks first*, *and once the inbox shows it, it is the inbox's letter and is counted
once* (both through the events) and *the recipient's own mailbox replaces the guess when they open
it an hour later*. Five mutations, `a-letter-*.mut`, all caught. Specification §5 says so.

**Seen in the game, Era, 2026-12-05** (Alberto): a letter with one item attached, to an alt on the
same realm; the recipient opened the mailbox a minute after it was sent, the letter was not there
yet, and Family still listed it. Sending money alone, Family showed no letter coming for the
recipient - what that was is a question of its own, put to Alberto the same day.

---

## 116. A letter to one of the family on another realm is addressed with that realm — DONE 2026-12-03, seen on Era 2026-12-08

**Asked by Alberto 2026-11-20:** *when sending mail to a family member, typing its name at the
mailbox will automatically find the Name-Server of the characters from the same family, and
allows to send mail without having the boring 3 seconds timer "Maybe you don't know this person,
etc...*

Not started. Before building: on each client, what the send box accepts and completes already,
which dialog the wait belongs to and whether an addon may answer it, read from the client rather
than assumed (L-020, L-026).

**Read 2026-12-03 on Classic Era, on Alberto's machine with its addons:** something already
completes his characters' names in the send box, and he does not know what. `issecurevariable`
answers `true nil` for `AutoComplete_Update`, `GetAutoCompleteResults`, `SendMailFrame_Update`,
`SendMailNameEditBox` and `SendMail`, so nothing replaced those globals. Of the 55 addons loaded,
Postal is the one built around the mailbox; whether it, another addon or the client itself
completes the names is not settled, and the control is the same box with Postal switched off.
Alberto then switched Postal off, on Era: the names are still completed, so it is not Postal.
`SendMailNameEditBox.autoCompleteParams` on Era answers `{ 6, 8 }`, and the client's constants are
`IN_GROUP 1`, `IN_GUILD 2`, `FRIEND 4`, `BNET 8`, `INTERACTED_WITH 16`, `ONLINE 32`: the box
completes guildmates and friends (6) and leaves out Battle.net friends (8). Era has no flag for the
account's own characters. So the client completes one of Alberto's characters when it is a guildmate
or a friend of the one playing, and one in neither should not complete - the reading that would
show it is a character outside the guild and the friends list, typed in the box.

**The request restated by Alberto 2026-12-03, after looking again:** *The issue is not about name
autocomplete. The issue is about sending mail to a character on another Realm. Supposed you have a
character <otherrealm><pippo> (either your alt, or a wf member) whan you send mail, if you write just
<pippo> the system does NOT autocomplete <otherrealm>, and tries to send mail to <pippo> on YOUR
realm, but before doing it it posts a 3s warning asking are you sure? You might know know this
character. What we want is that whenever we send a mail to a char in family, the char name is
automatically completed with its realm name (and if you have more characters with the same name on
n different realms, the systems shows you them all and asks you to choose) This way the mail will be
sent with a full qualified name, and the dialog will not pop up*

So the readings above about guild and friends completion answer a question this entry no longer
asks. What it does need before building: the spelling of `Name-Realm` the Era send box accepts for
a realm whose name has a space (as the client spells it, or without the space as a member key
does), read from a letter that went through.

**The dialog itself is not read, and no longer needs to be.** Alberto ran the two `StaticPopup1..4`
lines while sending, on Era 2026-12-03, and they printed nothing. That is not a negative finding
about the dialog: it says either that no `StaticPopup1` to `4` was shown, or that the line never
ran while the dialog was up, and nothing here tells the two apart. The feature avoids the dialog
by addressing the letter in full, so which frame it is matters only if that turns out not to.

**It does turn out not to.** Alberto, Era 2026-12-03: *Even if I write the full name+realm the popup
comes up. I suspect blizzard shows the popup whenever the char is not one alt of yours on the same
server. The feat then is: can we autocomplete the realmnames for all family members AND avoid the 3
sec dialog.* So the entry is two things: the realm completed for every family member, and the
dialog not shown for one. The second needs two readings: which dialog it is (a hook on
`StaticPopup_Show`, armed before pressing Send), and whether `SendMail` called directly, as Postal
and Family's own send watcher see it, shows it at all.

**The spelling, read on Era 2026-12-03:** *Pippo-Mirage Raceway works* - the realm as the client
spells it, with its space, delivers. Whether the form without the space also does was not said.

**Both readings, Era 2026-12-03, from Alberto:**
1. With `hooksecurefunc("StaticPopup_Show", …)` armed, sending to a family character on another
   realm printed only `function` (the type check) and no `popup:` line. So the dialog is not shown
   through the global `StaticPopup_Show`; what it is remains unread, and nothing below needs it.
2. `/run SendMail("<name>-<realm with its space>","Family test","")` sent the letter **with no
   dialog**. So the wait belongs to the send window's button, not to the server or to `SendMail`.

Which makes the second half buildable: for a family recipient, Family sends the letter itself
through `SendMail`. What the button does besides calling it - money and cash on delivery typed in
the window - is the next reading, because a letter sent without the gold the player typed is worse
than a dialog.

**Read on Era 2026-12-03, one gold typed in the money box and Send not pressed:**
`MoneyInputFrame_GetCopper` function, `SendMailMoney` table, `SendMailSendMoneyButton` table,
`SendMailCODButton` table, `SendMailSubjectEditBox` table, `SendMailBodyEditBox` **nil**,
`GetSendMailMoney()` **0**, `GetSendMailCOD()` 0. So the typed gold is not set until the button sets
it, and a send of Family's own has to set it - by the radio the player chose - before calling
`SendMail`. The letter's text is in a box of another name on Era, not yet read.


**Built 2026-12-03** (`addons/Family_UI/MailAddress.lua`, decision row of that date). Leaving the
recipient box completes a bare name that is one family character - ours or a linked family's, on
the player's side - with its realm; several of one name are offered in a menu under the box. Send,
for a family recipient with a subject, sets the typed gold or cash on delivery and calls
`SendMail` itself; anything else goes to the window's own Send. Names are compared with
`Family.Fold`, lent from `Recipes.lua` (L-036). Fifteen checks in the section *a letter addressed to
one of the family*, nine mutations `family-mail-*.mut`, all caught. Specification §5 says so.

**To see in the game, on Era:** that the window clears after Family's send as after its own, and
that pressing Send twice quickly does not send two letters - neither of which the harness can say.

**Seen on Era 2026-12-05** (Alberto's screenshot): typing *Eccebombo* offered *Eccebombo*,
*Eccebombo-Soulseeker* and *Eccebombo-Wild Growth* - *works, but not satisfying to look at*: the
rows were text on nothing, over the subject box. **Redrawn the same day** like Family's other short
lists: a tooltip border round an opaque fill, a row lit under the pointer, as wide as the
recipient box or the longest address. Not yet seen in the game (L-104).

**Seen on Era 2026-12-05, not working** (Alberto's screenshot): the box completed to
*Eccebombo-Soulseeker*, the money box held 1 copper (which filled the subject *[1 Copper]* by
itself), Send in the window was clicked, and the dialog *This character might be someone you don't
know* came up all the same. So either Family's `Send` answered false and passed the letter to the
window's own, or Family's handler was not the one the button ran; which one is the next reading.

**Read the same day, Era, Milionario:** with the letter as above, `Candidates` answered 1, the
subject *[1 Copper]*, `MoneyInputFrame_GetCopper` 1 and `MailEditBox.GetInputText` a function;
with `MailAddress.Send` wrapped to print its answer, Send printed *true*, so Family set the money
and called `SendMail` itself - and the dialog still came, asking *Really send
Eccebombo-Soulseeker the following amount? 1c*. Accepted, the client then refused the letter: mail
cannot go to that realm. The direct `SendMail` read on 2026-12-03 that showed no dialog carried no
money. So the dialog may belong to money sent to somebody the client does not know, through
`SendMail` itself, rather than to the window's button; that is what the next reading separates.

**It does not, Era the same day:** `SetSendMailMoney(1) SendMail(<family character>-<realm>, ...)`
from a `/run` line sent the letter with **no dialog**; the same recipient through the window, no
money, a subject typed, Send clicked, **showed it**. So the dialog is neither the money's nor
`SendMail`'s, and with Family's `Send` answering true it still comes from something the click
runs besides Family's handler. Which frame it is, is the next reading.

**Read the same day, Era:** the Send button carries `OnClick`, `OnMouseDown` and `OnMouseUp`, no
`PreClick` or `PostClick`; and `MailAddress:Send()` called from a `/run` line, the window filled,
no money, answered true with **no dialog**. So the dialog comes with the click and not with
anything Family's `Send` does.

**And with the button's `OnMouseDown` and `OnMouseUp` set to nil** (until `/reload`), Send
clicked, the letter went **with no dialog**. So the dialog is put up by one of those two handlers,
not by `OnClick` - which is why replacing `OnClick` never reached it.
With `OnMouseDown` alone set to nil, the same: no dialog. So it is `OnMouseDown`.

**Fixed 2026-12-05:** Family also replaces the Send button's `OnMouseDown`, and skips the window's
own for a letter Family takes - one family character with a subject and money it can read, or a
name several share, where the choice is offered - and runs it for every other letter. The harness
presses the button as the client does, down, up and click; two checks, mutations
`family-mail-dialog-on-mouse-down` and `family-mail-takes-every-mouse-down`, both caught, and four
older ones re-anchored. **To see in the game, on Era:** Send to a family character on another
realm, with and without money, and no dialog; Send to a stranger, and the dialog.

**Also seen:** Family offered *Eccebombo-Soulseeker*, and the client refused the letter to that
realm; whether Soulseeker is a realm Era post cannot reach from Milionario's, and why, is not read.
**Answered 2026-12-08 from what was already measured:** Soulseeker is not in Pyrewood Village's
connected group (DATASOURCES §2), and Nethergarde Keep, whose letters went, is. Family now leaves
out a character on a realm `Guild:SameRealmGroup` does not join to the one played; three checks,
mutation `family-mail-offers-unreachable-realms`, caught. **To see in the game, on Era:** from
Milionario, *Eccebombo* typed and the box left: left as typed. **Seen on Era 2026-12-08**
(Alberto): left as typed, where the build before completed it to *Eccebombo-Soulseeker*.

**The fix, in the game 2026-12-07, Era: it does not work** - the dialog still comes, with money
and without. Readings the same day:
- `MailAddress.Takes` is loaded and, wrapped to print, answers *true* when Send is pressed: Family's
  `OnMouseDown` runs and skips the window's own.
- With `SetScript` and `HookScript` on the button watched from before the mailbox opened, the only
  call naming `OnMouseDown` is Family's own (`MailAddress.lua:298`, in `Install`).
- Held down on Send, no dialog; it comes when the button is released.
- With only `OnMouseUp` set to nil, the dialog still comes.
- Frames shown in the `DIALOG` and `FULLSCREEN_DIALOG` strata while it is up do not include it.

So the reading of 2026-12-05 that put it in `OnMouseDown` alone is in doubt: whether a `/reload`
came between the run with both handlers off and the run with only `OnMouseDown` off was not
asked, and without one `OnMouseUp` was still off in the second.
Asked on 2026-12-07, Alberto does not remember, so that reading counts for nothing. With the
dialog up, no shown frame enumerated by `EnumerateFrames` has a region whose text contains *t
know*: either the apostrophe is not the ASCII one, or the dialog is a frame the enumeration does
not reach.
With Family's `OnMouseDown` in place and `OnMouseUp` set to nil, after a `/reload`, the dialog
still comes. So the one run without it - both handlers set to nil, 2026-12-05, after a letter had
just gone to that recipient and with no `/reload` asked for - differs from these in its session as
well as in its handlers, and may say nothing about the handlers at all.

**Which it does not, Era 2026-12-07, each run after a `/reload`, the same family recipient on
another realm:** with both `OnMouseDown` and `OnMouseUp` set to nil, Send in the window showed
the dialog. `SendMail` from a `/run` line, no money, sent with no dialog; straight after, with no
`/reload`, a second letter from the window to the same recipient, text only, went with **no
dialog**. So the button's mouse handlers have nothing to do with it, and the fix of 2026-12-05
stands on a reading this refutes. What the readings hold together: from a fresh session, the
window's Send shows the dialog even with Family's `OnClick` calling `SendMail` itself, a `/run`
`SendMail` does not, and once a letter has gone to a recipient the window stops asking for them.

**Taken out 2026-12-07** (Alberto, option 1): Family no longer replaces the Send button's
`OnMouseDown`; its two checks and mutations went with it. The dialog half of this entry stays open.
Next readings: every `SetScript` and `HookScript` on the button, any script, watched from before
the mailbox opens; and `MailAddress:Send()` from a `/run` line in a fresh session.

**And a letter may go twice.** Asked whether accepting the dialog, after Family's `OnClick` had
already sent the letter, delivered two, Alberto, 2026-12-07: *it seems so*. That fits the dialog
belonging to something else the click runs, whose Accept sends the letter again.

**From the other side, Era 2026-12-07:** Alberto logged the recipient of those test letters, took
them from the mailbox, and sent 1 copper back to the character they came from: the box was
completed with that character's realm and the letter went with **no dialog**. So a recipient
who has written to you, or whose letters you have taken, is not asked about - in that session at
least; whether it lasts across a `/reload` was not read.
The test letters had gone from Milionario (Pyrewood Village) to Hooga (Nethergarde Keep), and
the letter back was Hooga's to Milionario. Then, the same session, Hooga sent 1 copper to Deiana
(Pyrewood Village), with whom nothing had been exchanged that session: **no dialog** either. So
the dialog is not about having exchanged letters; from Hooga to Pyrewood Village it does not
come, from Milionario to Hooga it does, and what tells the two directions apart is not read.
Every reading of 2026-12-07 ran the client on commit `87477e3`, with Family's `OnMouseDown`
in place, in both directions alike.
Hooga, read the same day: `C_FriendList` a table, `GetNumFriends` a function, no friend listed,
and no guild (Alberto). So a recipient being the sender's friend or guildmate is not what spares
Hooga's letters the dialog.
Levels, from Alberto: Hooga 8, Milionario 1, Deiana 60. The dialog came on every letter
Milionario sent through the window, to Hooga (8) and to Eccebombo-Soulseeker, and on none Hooga
sent, to Milionario (1) or to Deiana (60). So the recipient's level does not explain it - a
level-1 recipient was not asked about and a level-8 one was - and the sender's might: the one
sender who drew it is level 1. Not yet read: a letter from Deiana to Hooga.
**Read next, Era 2026-12-07, client still on `87477e3`:** Milionario, logged in again, sent to
Hooga with no dialog. Deiana (60) to Hooga through the window: text only, **no dialog**; 1 copper
alone, **the dialog**. So the sender's level does not explain it either, and money does, at least
from Deiana - while a `/run` `SetSendMailMoney(1)` and `SendMail` from Milionario on 2026-12-05
showed none. Milionario's letter was text only (Alberto).
**Counted an hour later, Era 2026-12-07:** Hooga received the two text-only letters and **no
letter with money**. For Deiana's 1 copper, Send in the window was pressed, the dialog came, and
its Accept was not pressed (Alberto). So with Family's `OnClick` calling `SendMail` (client on `87477e3`), a letter with
money did not go ahead of the dialog: it waits on the dialog, which makes it the client holding
that `SendMail` rather than a second send. A letter going twice is not seen; what the dialog
holds without money, from a fresh session, is still the open half.
**Then, Era 2026-12-07, client on `87477e3` (`MailAddress.Takes` a function), Deiana just logged
in, no `/reload`:** the recipient box completed by Family to *Hooga-Nethergarde Keep*, no money in
the window, Send not pressed, a `/run` line printed `SendMail` a function and that address, then
`SetSendMailMoney(1)` and `SendMail(<box text>, "t", "")`: **no dialog**. Whether the letter went
is not seen yet; if no 1 copper letter from Deiana reaches Hooga, the missing dialog says nothing.
Beside it, the window's Send from Deiana with 1 copper, the same day: the dialog.
**It did not go:** on 2026-12-08 Hooga's mailbox held the two text-only letters and no letter
*t* with 1 copper (Alberto). So that `/run` reading is void: the `SendMail` sent nothing, and with
`scriptErrors` not asked for, whether it raised an error is not known.
**Again, Era 2026-12-08, Deiana from a fresh session, client on `87477e3`, `scriptErrors` 1, a
frame watching `MAIL_SEND_SUCCESS`, `MAIL_FAILED`, `UI_ERROR_MESSAGE` and `UI_INFO_MESSAGE`:** the
same `/run` printed `SendMail` a function, *Hooga-Nethergarde Keep*, `GetSendMailMoney` 1, and
reached its last statement; **no error, none of the four events, no dialog**, and the send window
stayed filled. So a `SendMail` with money from a `/run` line does nothing anyone can see.
**With every event watched for 2 seconds around the same `/run`, the same session:** only
`SEND_MAIL_MONEY_CHANGED` and **`ADDON_ACTION_BLOCKED`**. So the client blocked the call; which
addon it names and which function was not printed yet.
Printed with its arguments, the same session: `ADDON_ACTION_BLOCKED`, *\*\*\* ForceTaint_Strong
\*\*\**, `UNKNOWN()`, and the line ran on to its end. So on Era a `/run` line is forced tainted
and a `SendMail` carrying money from it is blocked without a word; a text-only `SendMail` from a
`/run` line went on 2026-12-07. Whether Family's own `SendMail`, from its `OnClick`, is blocked
the same way when the letter carries money is the next reading.
**Read, the same session, with `ADDON_ACTION_BLOCKED` still watched:** 1 copper typed in the
window, Send pressed in the window: **no block, no dialog**, and the window emptied and stayed
open, as after a letter sent. Beside it, 2026-12-07: Deiana to Hooga, 1 copper through the
window, after a text-only letter to Hooga: the dialog. This session had
two blocked money `/run` calls to Hooga before the click. Whether the letter went, and once or
twice, is to be counted on Hooga an hour later.
**Counted, asked 2026-12-08:** **one** 1 copper letter from Deiana reached Hooga from that Send
(Alberto). So a letter with money sent through the window by Family goes, and goes once, with no
dialog that session. Still open: where the dialog that came on Milionario's text-only letters on
2026-12-05 comes from, and whether it is a client confirmation Family cannot step around.
**The dialog half closed 2026-12-08 as not reproduced after `87477e3`** (Alberto, option 1): since
that commit it came once, on 1 copper from Deiana on 2026-12-07, and held the letter rather than
sending it twice. Its cause is not measured. Reopen it if it is seen again, with the sender, the
recipient, whether the letter had money and whether the session was fresh.

---

## 117. Shift-click an item in Family to put its link in chat — DONE 2026-12-08, seen on Era, Burning Crusade and Mists 2026-12-08

**Asked by Alberto 2026-11-30:** *allow items to be automatically linked in chat directly from the
Family interface using Shift + click.*

**What exists, read 2026-11-30.** Family's own item buttons answer only CTRL-ALT, through
`UI:FamilyListFromClick` (`addons/Family_UI/Contents.lua`, the slot's `OnClick`); they never call
`HandleModifiedItemClick`, so the game's own Shift-click does nothing on them. `ChatEdit_InsertLink`
was seen present on Mists only (`ItemClick.lua`, 2026-09-12); Era and Burning Crusade are unread.
A slot can hold a bare `|Hitem:<id>|h[]|h` built from an id, which is not a link the chat would
send.

Before building: which panels draw an item (enumerated from the code, not from memory, L-204);
for each, whether it holds a full link or only an id; and on each client, whether
`ChatEdit_InsertLink` is there and accepts a link while the chat box is open.

**Read on Era 2026-12-08** (Alberto's screenshot), a `/run` line, the chat box opened by hand
before a 6-second timer ran out: `ChatEdit_InsertLink`, `ChatEdit_GetActiveWindow` and
`GetItemInfo` all functions; `select(2, GetItemInfo(2589))` a string;
`ChatEdit_GetActiveWindow()` not nil; `ChatEdit_InsertLink` answered `true` and the box read
*Say: [Linen Cloth]*. Burning Crusade and Mists are unread.

**Built 2026-12-08, not committed.** `UI:ChatLinkOf` and `UI:LinkToChat` in `Tooltip.lua` ask
the row's own tooltip resolver for the item (kinds `item`, `itemlink`, `bagslot`, `wornslot`) and
hand `ChatEdit_InsertLink` the client's link from `GetItemInfo`. `AttachTooltip` links on
`OnMouseUp` a row with no `OnClick`; the five item rows with a click of their own ask `LinkToChat`
first (Contents slot and search row, Character gear button, Professions recipe row and reagent).
The Character list row is left out: nothing writes `itemID` on it, so a guard there could never
fire (L-086). Harness section *Shift-click on a Family item...* draws each kind the way a player
reaches it - a Possessions search, one member's gear sheet, the current member's recipes - and
goes red if any kind offered nothing to try; each row must put in its own link, not merely a link.
Mutations `tools/mutations/chat-link-*.mut`: 10, all caught. Still open: the same `/run` reading on
Burning Crusade and Mists, then a real Shift-click on each panel.
**Seen on Era 2026-12-08** (Alberto, deployed from the working tree that day). A `/run` line
printed `type()` of `ChatEdit_InsertLink`, `ChatEdit_GetActiveWindow`, `GetItemInfo` and
`Family.UI.LinkToChat`: four times *function*, so the client had this code. Shift-click with the chat box open: a bag slot put its link in and did not open
the bag; a whole-family Possessions search row; a worn item on one member's gear sheet, without
opening the game's character window; a recipe row, its product; a material's picture, the
material and not the product. With the box shut, the bag slot's Shift-click opened the bag.
**Seen on Burning Crusade and Mists 2026-12-08** (Alberto): the same seven steps on each - a
`/reload` with `scriptErrors` 1, the same `/run` line, then the five Shift-clicks and the one with
the box shut - *all pass*.

---

## 118. One character's inactive faction moves its heading down the whole-family page — DONE 2026-12-05, not yet seen in game

**Seen on Mists 2026-12-05** (Alberto's screenshot): Duecalzini set Honor Hold inactive. The
whole-family Reputations page then drew the top headings as Guild, Wrath of the Lich King,
Classic, The Burning Crusade, where the game and the page before had The Burning Crusade before
Classic. Honor Hold itself was filed right, under The Burning Crusade by Luga and Uga, who hold it
active, with Duecalzini's line marked *inactive*.

**Cause, read in `addons/Family_UI/Character.lua`:** the merge builds each member's order of
headings from that member's list, but names each faction by the heading it is filed under
(`row.topKey`), not the one the member's game put it under. Duecalzini's list has Honor Hold
last, under *Inactive*, so her sequence reads Guild, Wrath, Classic, The Burning Crusade, and
`mergeOrder` keeps whichever order arrives first where two members disagree.

**The fix, as proposed:** a member's copy adds to the order only where it sits under the heading
the faction is filed under, so an inactive copy filed elsewhere says nothing about order. The
member who placed the faction always contributes, so every heading still gets a place. A check
with an inactive copy listed first, its mutation, and the changelog.

**Built 2026-12-05 as proposed:** in `Family_UI/Character.lua` a member's copy adds to the merged
order only where its own heading is the one the faction is filed under. Check *a member's inactive
copy does not move its heading below another on the family page*, with the inactive member read
first; mutation `reputation-order-taken-from-an-inactive-copy.mut`, caught. **To see in the game,
on Mists:** with Duecalzini's Honor Hold still inactive, The Burning Crusade above Classic on the
whole-family page.

---

## 119. A letter with money and nothing attached is not shown as in the post — CLOSED 2026-12-05, not reproduced

**Seen on Era 2026-12-05** (Alberto): money alone sent to an alt on the same realm; the recipient
opened the mailbox before it arrived, the letter was not there, and Family listed nothing in the
post for them. The same test with one item attached was listed (backlog 115). The code records a
posted letter from the `SendMail` hook and writes it on `MAIL_SEND_SUCCESS`, with no test on what
the letter holds, so where the money-only letter is lost is not known. **Reading asked for:** with
`/family debug` on, the chat line *posted to ...* when a money-only letter is sent, or its absence.

**Read the same day, Era, sender's side** (`/family debug`): *posted to Okkio-PyrewoodVillage: 0
attachment(s), 1 copper*. That line is written by `Mail:CommitSend` after `MAIL_SEND_SUCCESS`, so
the money-only letter is recorded for its recipient; what is not yet known is whether the
recipient's own mailbox scan keeps it or the panel leaves it out.

**Closed the same day, not reproduced.** The 1-copper letter to Okkio was on the Summary's
Activity page as Okkio's: *Mail 1, In post 1, 29d 23h*, from Milionario, with its money. Alberto:
*the earlier case was a mistake of mine; the bug does not exist.* Nothing built.

---

## 120. A whole-house scan at the goblin auctioneer on Era wrote no price at all — DONE 2026-12-05, seen on Era 2026-12-05

**Seen on Era 2026-12-05** (Alberto), checking backlog 114: Hooga (Alliance, Pyrewood Village)
ran Auctionator's full scan at the goblin house, whose list held Heavy Leather; a Horde character
of the realm then had no Auction line for it. **Read the same day** with `/run` lines on
Billionaire: the market `Pyrewood Village * ` holds 0 prices, `Pyrewood Village Alliance` holds
8567 and its newest is from 2026-09-19 (6,649,021 seconds old, none in the last day), Heavy
Leather's there read on 2026-09-19; *Auction prices* in Extras is on. So the scan wrote nothing
under either market, and nothing on Era has been written since 2026-09-19 - whether any scan was
run on Era between is not known. **Reading asked for:** the same scan with `/family debug` on,
and the loaded list's counts, the read's place and `HouseIsNeutral` at the auctioneer after it.

**The scan again, with `/family debug`, the same day:** *Auctionator: Starting a full scan* and
*Finished processing 4 items*; Family wrote no *auctions: ... price(s) taken* line, which it writes
whenever a read keeps one. Then at the auctioneer: 9 rows on the list, no loaded-list counts and
no read in progress (a list under a page is read whole, not in slices), and `HouseIsNeutral` true.
So the goblin house held a handful of auctions and Family kept no price from them. A row gives a
price only with a buyout (`readRows`: buyout over quantity), so the next reading is each row's
link, quantity, minimum bid and buyout.

**The rows, read at the auctioneer:** nine, all with a buyout - Deviate Fish, Green Power Crystal
twice, Medium Leather three times, Heavy Leather three times (20 for 44,500 copper). So the read
should have kept prices and did not. Alberto confirmed no auction house on Era was read between
2026-09-19 and this scan, so the empty Alliance side since then says nothing.

**And Family's own read, called by hand at the auctioneer with those nine rows on the list:**
`ReadPrices` answered 4 and the goblin house then held 4 prices - one per item, the rows of one
item at one price. So the read works on that list once it is there; what failed is the read at
the time the scan delivered it, or no read at all. Which of the two is the next reading: the
event's firings during the scan, with the list's length, the first row's link and its buyout at
each one.

**The event, watched through a frame of the probe's own** (not Family's key, L-068), Era, the same
day: set before Auctionator's full scan, it printed **nothing** for the whole scan, which ended
*Finished processing 4 items*; the same frame, the same session, printed six *ALU 9 [Deviate Fish]
50000* lines for one ordinary Search afterwards. So on that client, during that addon's full scan,
`AUCTION_ITEM_LIST_UPDATE` reaches no other frame, and the list is there to read once the scan is
over (nine rows, links and buyouts, read by hand above). Why the event does not arrive is not
known and not needed; on Burning Crusade 2026-09-12 another addon's whole-house scan fired it 5,745
times. **Proposed:** Family is told a whole-house query was sent (`QueryAuctionItems` hooked, its
getAll argument), and reads the list on its own clock after it, while the window is open, rather
than waiting for an event that may not come.

**Built 2026-12-05, as proposed but without the hook:** whether `QueryAuctionItems` is seen when
another addon calls it depends on whether that addon kept its own copy of the function before
Family hooked it, which was not read. So the clock does not wait to be told: from the auction
window opening to its closing, every two seconds, the list is read by `ReadPrices` when its
length or its first or last row's link differs from the last list read, so rows the client had
not described yet are read again once it has. Three checks in *a list that arrives with no event*;
three mutations, `auction-list-*.mut`, all caught. **To see in the game, on Era:** Auctionator's
full scan at the goblin house, then the Horde character's tooltip on Heavy Leather showing its
auction price - which is backlog 114's check as well.

**Seen on Era 2026-12-05** (Alberto): the same full scan by Hooga at the goblin house, then
Billionaire's tooltip on Heavy Leather: *Auction (2m ago) 22s 25c*, the price of the row read by
hand above, where before the scan there was none for the Horde side. See backlog 114.
Hooga (Alliance), hovering the same item at the goblin house just after the scan, was shown
the Alliance house's *(76d ago) 5s 39c*: the own side first and the neutral house only without
it, as decided for backlog 66. Offered a change to the freshest of the two, Alberto chose to leave
it as it is.

---

## 121. One letter arriving empties the rest of the post — DONE 2026-12-20, seen on Era 2026-12-20

**Reported 2026-12-20, on Era, passed on by Alberto:** *when there are several incoming mails and one has
arrived while the others are still in transit, the entire queue gets reset, and none of the mails
are shown as being in transit anymore.* The screenshot, on the French client: Postière, Mail 0,
In post none, mailbox seen 22 minutes before.

**Cause, read in `addons/Family/Scanners/Mail.lua` and reproduced in the harness:** the scan runs
on every `MAIL_INBOX_UPDATE`, and `stillInPost` matched the whole inbox against the post each time.
A letter that had arrived dropped its own kept copy at the first scan, then one more letter with
the same money and attachments at each scan after it. Three alike, one arrived: none left in the
post. A letter partly emptied did the same to one carrying what was left in it.

**The report fits it.** Asked the same day: the letters held the same item, a superior mana potion,
and the first was sent more than an hour before the second. So the second was still in its hour
when the first had arrived. Whether the counts were the same was not said.

**A second way to lose a letter, read in the code and not seen:** one is let go of an hour after it
was sent if the inbox does not show it (decided for backlog 115), so one that passes its hour
before the client refreshes its inbox is dropped until the next look. Not changed here.

**Built 2026-12-20:** only a letter that was not in the inbox at the last look answers for one in
the post. A letter is the one seen before when its subject and contents are the same, or when it
could be that one with something taken out. Five checks in *the mailbox*, through the events; four
mutations: `a-letter-arrived-answers-at-every-look`, `a-letter-partly-emptied-counts-as-arrived`,
`a-letter-seen-once-hides-the-next-alike`, `a-letter-in-the-post-is-taken-for-one-seen`.

**What is left of it:** if the scan made as the mailbox opens reads an inbox the client has not
filled yet, letters left there from before count as new, and one letter alike can be dropped at
that opening. Whether the client does that is not measured.

**Seen on Era 2026-12-20** (Alberto), in the live check for 5.4.0, which passed on all four clients. The
test put to him: two letters alike to one alt, the second half an hour after the first; the alt
takes the first once it has arrived, and the Activity page still says one in the post.
