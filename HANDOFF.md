# HANDOFF — Family: 5.3.0 pubblicata, 116 e 117 chiuse; scegliere il prossimo lavoro — 2026-12-08

Origine: Claude Code (`/home/dietpi/dev/Family-public`, `main`) · Destinazione prevista: Claude Code, stessa cartella

## Obiettivo
Ripartire dopo il rilascio 5.3.0 con un tavolo pulito. Nessun lavoro è a metà. La prossima sessione chiede ad Alberto quale voce del backlog affrontare, poi la porta fino in fondo: registrata, salvata, mostrata.

## Contesto indispensabile
- **5.3.0 è pubblicata**, da commit `71fa029` con il tag `v5.3.0`.
  - Run del workflow Release `48146975855`: verde.
  - Nel log: *"Uploading Family-v5.3.0.zip (…release) to https://wow.curseforge.com/projects/1646217 … Success!"*.
  - Sulla release GitHub `v5.3.0` ci sono `Family-v5.3.0.zip` e `release.json`.
  - Il gate di `release.sh`: harness verde e run completa delle mutazioni con 997 prese, 0 sopravvissute.
- **Righe di `docs/SMOKE.md` per v5.3.0**: Anniversary, Era, Mists e Midnight, tutte *Pass*, 8/12/26. Le ha scritte Alberto stesso.
- **Commit locale non pushato:** `82711b4`, che registra in `tools/mutations/caught-by.tsv` cosa ha preso ogni mutazione nella run completa. `origin/main` è a `71fa029`.
- **Voce 117 (Shift-click → link in chat): DONE**, vista in gioco su Era, Burning Crusade e Mists il 2026-12-08.
  - Codice: `UI:ChatLinkOf` e `UI:LinkToChat` in `addons/Family_UI/Tooltip.lua`. Le cinque righe con un click proprio chiamano `LinkToChat` per prima cosa (Contents, Character, Professions).
  - Check: la sezione dell'harness *Shift-click on a Family item puts its link in the chat box*.
  - Mutazioni: 10 `chat-link-*.mut`, tutte prese.
- **Voce 116 (posta): chiusa.**
  - Una lettera con soldi spedita dalla finestra parte una volta sola: Alberto ha contato una lettera da 1c arrivata a Hooga.
  - La metà del dialogo è chiusa come «non riprodotta dopo `87477e3`», da riaprire se ricompare.
  - La specifica §5 e la decisione del 2026-12-03 restano valide (riga in DECISIONS del 2026-12-08).
- **Voci DONE ma «not yet seen in game»** (titoli in `docs/BACKLOG.md`): 68, 76, 93, 94, 106, 112, 118. **Aperta:** 109 (quest giornaliere, probe scritto).

## Decisioni prese (e perché)
- **La riga elenco del Personaggio non fa link.** Porta solo missioni, imprese, valute o un testo, e nessun codice le scrive `itemID`. Una guardia lì non scatterebbe mai (L-086). Scelta di Alberto, opzione 1. Riga in DECISIONS del 2026-12-08.
- **Il link per la chat viene dal client** (`GetItemInfo`). Una stringa salvata può essere un `[]` vuoto, che la chat non spedisce.
- **Link e click non scattano mai insieme.** Le righe con un `OnClick` fanno il link dentro l'`OnClick`, le altre su `OnMouseUp`. L'ordine in cui il client esegue i due non è stato misurato.
- **Il check generico della 117 chiede il link della riga cliccata, non un link qualsiasi.** Altrimenti il reagente passava, perché girava il click alla riga e la riga inseriva il link della ricetta.
- **Il check rimette a posto lo stato del pannello:** ogni selettore di membri (`selected` e `chosen`) e i tre interruttori «Whole family», trovati per nome. Lasciati spostati, facevano diventare rossi quattro check delle sezioni successive (L-050).
- **Versione 5.3.0**, scelta da Alberto scrivendo le righe di SMOKE. Push e tag li ho fatti io, su sua richiesta esplicita (opzione 2).

## Strade scartate (e perché)
- **Cercare «thing» nei Possedimenti per la fixture:** `Index` tiene in cache i nomi delle sezioni precedenti (`variantNames` non si svuota mai), quindi non trovava niente. Si usa «Linen», come fa la sezione della porta di ricerca.
- **`Names:CachedItem` per ricavare il termine di ricerca:** restituiva nil.
- **`clickButton("Whole family")`:** l'etichetta è la stessa su tre pannelli (L-041). Si cercano i pulsanti per nome: `FamilyContentsEveryone`, `FamilyGearWholeFamily`, `FamilyProfessionsEveryone`.
- **Sostituzioni nell'harness con `str.replace` sulla prima occorrenza:** una volta ha colpito un'altra sezione, intorno alla riga 22342. Usare Edit con abbastanza contesto, poi `git diff` per vedere che c'è un solo blocco.

## Stato
**FATTO**
- `eb333dc`: la voce 117.
- `9859f56`: chiusura della 116.
- `d798535`: le letture della 117 in gioco.
- `217b05a`: SMOKE, manuale (§5: indirizzo della posta e Shift-click), ordine del changelog.
- `71fa029`: Release 5.3.0, pushato e pubblicato.
- `82711b4`: `caught-by.tsv` (non pushato).

**IN CORSO**
- Niente.

**BACKLOG** (da far scegliere ad Alberto)
1. Prove in gioco delle voci DONE non ancora viste: 118 (ordine delle intestazioni delle reputazioni), poi 93, 94, 106 su Mists, 76, 68, 112.
2. Voce 109 (quest giornaliere): ha un probe scritto, da leggere in gioco.
3. Push di `82711b4`, solo se Alberto lo chiede.

## Artefatti
| Artefatto | Dove | Stato | Leggibile? |
|---|---|---|---|
| Release 5.3.0 | tag `v5.3.0`, CurseForge 1646217, release GitHub | finale | sì |
| Voci 116, 117 | `docs/BACKLOG.md` | chiuse | sì |
| Decisioni del 2026-12-08 | `docs/DECISIONS.md` (ultime 3 righe) | finali | sì |
| `addons/Family.zip`, `docs/images/)à'.png` | non tracciati | **non nostri**: non toccarli, non committarli | — |

## Regole di lavoro concordate in questa chat
- **Lingua:** con Alberto in italiano. Codice, commit e documenti in inglese.
- **Risposte:** concise, con opzioni numerate e una raccomandazione. Ogni commit va chiesto, e Alberto risponde «commit».
- **Risposte ambigue:** «la precedente», o un numero da solo, si interpreta e lo si dice in una riga. Se l'interpretazione non è sicura, si chiede di nuovo.
- **Prove in gioco:**
  - istruzioni numerate, complete e passo per passo;
  - partire da `/reload` e `/console scriptErrors 1`;
  - prima una riga `/run` che stampa `type()` di ogni simbolo, compreso uno del codice nuovo, come prova della versione;
  - dire quando una riga non fa niente da sola;
  - scrivere nel backlog solo ciò che Alberto ha confermato. Se un passo non è stato confermato, non metterlo.
- **Righe `/run`:** mai in un blocco bash; sotto i 255 caratteri contando `/run `; compilate con `luac5.1 -p` nella scratchpad; senza `_,_` e senza `|`.
- **Prima di un gate lungo**, dire in una riga cosa parte. La run completa delle mutazioni (997) dura più di 20 minuti e supera il limite in primo piano: lanciarla in background e aspettare la notifica.
- **Prima di ogni commit:** harness e `python3 tools/mutate.py --changed`. Sui soli documenti, `--changed` non lancia niente e basta l'harness.
- **Riservati:** tag `v*`, push (solo su richiesta esplicita), cancellare file dall'albero.

## Problemi aperti / dubbi
- `IsModifiedClick("CHATLINK")` non è usato: Family usa `IsShiftKeyDown`. Se un giocatore ha rimappato il tasto per i link, Family non segue la sua scelta.
- Il dialogo della 116 non ha una causa misurata. Se ricompare, annotare mittente, destinatario, se la lettera aveva soldi e se la sessione era fresca.

## PROSSIMA AZIONE
Chiedere ad Alberto, con opzioni numerate, quale voce affrontare. Raccomandazione: la prova in gioco della 118 su Mists, la più recente tra quelle DONE non ancora viste.

## Verifica
1. Quali commit sono locali e non pushati?
2. Perché la riga elenco del Personaggio non fa link nella chat?
3. Come vanno trovati nell'harness i pulsanti «Whole family», e perché non per etichetta?
4. Cosa non va scritto nel backlog dopo una prova in gioco?
5. Come va lanciata la run completa delle mutazioni, e perché?
