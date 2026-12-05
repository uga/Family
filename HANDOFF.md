# HANDOFF — Family: 116, 118, 120 su main (non pubblicati), prove in gioco a metà — 2026-12-05

Origine: Claude Code (`/home/dietpi/dev/Family-public`, `main`) · Destinazione prevista: Claude Code, stessa cartella

## Obiettivo
Fare vedere in gioco ad Alberto le voci di `docs/BACKLOG.md` segnate «not yet seen in game» e chiudere quelle che risultano a posto. Correggere quelle che non lo sono, ciascuna con il suo check e la sua mutazione. Poi passare alla **voce 117** (Shift-click su un oggetto in Family per metterne il link in chat).

## Contesto indispensabile
**Commit di questa sessione, ancora da pushare** (`main` è 2 commit avanti a `origin/main`):
- `7ba049d`: voce 116, posta a un personaggio della famiglia. Il nome viene completato con `-Reame` e la lettera parte senza il dialogo dei 3 secondi. Codice in `addons/Family_UI/MailAddress.lua`, `Family.Fold` esposto da `addons/Family/Recipes.lua`. Nello stesso commit: la voce 117 (aperta) e la riga del `/doctor` in DECISIONS.
- `39e66fe`:
  - **120:** `Auctions:StartListPoll` / `StopListPoll` in `addons/Family/Scanners/Auctions.lua`. Finché l'asta è aperta, la lista viene riletta ogni 2 secondi con `ReadPrices` se cambiano la lunghezza o il link della prima o dell'ultima riga.
  - **118:** in `addons/Family_UI/Character.lua`, nella fusione dell'ordine delle intestazioni, una copia conta solo se sta sotto l'intestazione in cui la fazione è archiviata (`filedHere`).
  - **116:** il menu di scelta è ridisegnato come `ChoicePicker.lua`: bordo da tooltip, sfondo opaco, riga evidenziata al passaggio del mouse.
  - Le note delle prove in gioco di oggi.

**Gate al commit `39e66fe`:**
- pre-commit: 4326 check;
- `tools/mutate.py --changed`: 216 prese, 0 no;
- `tools/decisions.py --check`: exit 0.

**Prove in gioco del 2026-12-05** (registrate nelle voci):
- **104** (archeologia, Mists): vista e funzionante. «First solved 69d ago» è giusto, perché Alberto li ha risolti il 27/9.
- **105** (reputazioni, Mists): ordine e annidamento uguali al gioco su un personaggio e sulla vista Whole family; *inactive* visto. Il difetto d'ordine trovato è diventato la **118**.
- **111** (Era): «OK». **115** (Era): vista con un oggetto allegato. **119** (lettera con soli soldi) chiusa come non riprodotta: era un errore di Alberto.
- **114/120** (Era):
  - all'asta goblin di Pyrewood Village ci sono 9 aste;
  - la scansione completa di Auctionator **non fa scattare** `AUCTION_ITEM_LIST_UPDATE` per altri frame (verificato con un frame-sonda);
  - la lista però resta leggibile, e `ReadPrices` chiamata a mano ha preso 4 prezzi;
  - lettura in `docs/DATASOURCES.md`, *Another addon's full scan on Era sends no list event*.
- **76** (`/family widetime`): non verificabile. Su Mists non ci sono link; su Era risulta tutto *not known*, probabilmente perché con Serena non c'è stato nessuno scambio dopo il 23/9 (non confermato).
- **94** (riposo): sono tutti al tetto del 150%, quindi serve un personaggio sotto il tetto. **106**: serve un oggetto BoE con un prezzo d'asta noto e una copia legata.

## Decisioni prese (e perché)
- **120, niente hook su `QueryAuctionItems`** (era la proposta iniziale): un addon che si è tenuto una copia propria della funzione non verrebbe visto. Il controllo periodico non dipende né dall'evento né dall'hook. È una riga di DECISIONS del 2026-12-05.
- **120:** nessun segno che eviti la doppia lettura dopo l'evento. Rileggere la stessa lista nella stessa visita è idempotente, e un'ottimizzazione senza un check che la copra non vale (L-092).
- **118:** conta per l'ordine solo una copia sotto l'intestazione in cui la fazione è archiviata. Chi la archivia la tiene lì, quindi nessuna intestazione perde il posto. Riga in DECISIONS.
- **Uno stub dell'harness** (il quarto finto client, `midnight.After`): esegue i timer subito ma non dentro se stessi. Senza, il timer della 120 si richiamava all'infinito.
- **Mutazione `big-list-dropped-by-a-short-answer.mut` riancorata:** il nuovo codice si è messo tra la sua vecchia ancora e la sezione successiva.

## Strade scartate (e perché)
- Il campo `MarkListRead` (impronta lasciata dalla lettura su evento) è stato scritto e poi tolto: senza un check che possa coprirlo la sua mutazione sarebbe sopravvissuta.
- La 119 si è chiusa senza modifiche. Il debug ha mostrato *posted to Okkio…: 0 attachment(s), 1 copper*, e la seconda prova ha registrato la lettera.

## Stato
**FATTO**
- `7ba049d` e `39e66fe` su `main`, non pushati. Nessun tag.
- Voci di BACKLOG aggiornate (104, 105, 111, 115, 116, 118, 119, 120).

**IN CORSO**
- Niente. Questo `HANDOFF.md` va committato.

**BACKLOG** (in ordine)
1. **Push di `main`**: Alberto non l'ha ancora chiesto. Il push di `main` non è riservato, ma lo si fa solo quando lo chiede lui.
2. **Prove in gioco ancora aperte:**
   - **Era:** 120 e 114 insieme (scansione completa di Auctionator al goblin, poi tooltip dell'Heavy Leather su un personaggio Orda). 116: completamento, nessun dialogo, finestra che si svuota, doppio clic su Invia che spedisce una sola lettera, aspetto del nuovo menu.
   - **Mists:** 118 (con Honor Hold di Duecalzini ancora inattiva, The Burning Crusade sopra Classic), 93, 94, 106.
   - **Ovunque:** 76 dopo uno scambio con Serena; 68 è solo una protezione; 112 richiede un client in un'altra lingua.
3. **Voce 117** (Shift-click → link in chat). Prima di costruire:
   - elencare dal codice i pannelli che disegnano oggetti (L-204);
   - per ognuno, capire se ha il link completo o solo l'id;
   - una riga `/run` per Alberto che verifichi se `ChatEdit_InsertLink` esiste su Era e TBC.
   - Clean-room: non leggere il codice dell'alt manager che Alberto ha citato come esempio.
4. Pagina *Files* di CurseForge della 5.2.0: nessuno l'ha controllata.

## Artefatti
| Artefatto | Dove | Stato | Leggibile? |
|---|---|---|---|
| Voci 104–120 | `docs/BACKLOG.md` | 117 OPEN; 116, 118 e 120 DONE ma non ancora viste in gioco | sì |
| Lettura dell'evento mancante su Era | `docs/DATASOURCES.md` | finale | sì |
| `addons/Family.zip`, `docs/images/)à'.png` | non tracciati | **non nostri**: non toccarli | sì |

## Regole di lavoro concordate in questa chat
- **Lingua:** con Alberto si parla in italiano. Repository, codice, commit e documenti sono in inglese.
- **Stile delle risposte:** concise, con opzioni numerate e una raccomandazione. Se Alberto risponde con un numero che non corrisponde a nessuna domanda, o in modo ambiguo (oggi «114 pass»), chiedi di nuovo: non indovinare.
- **Spiegare cosa si sta facendo:** Alberto si è spazientito («che stai aspettando????») durante un run lungo di `mutate.py --changed`. Prima di lanciare un gate lungo, digli in una riga cosa parte e quanto dura.
- **Commit e push** solo quando li chiede lui. Il tag `v*` è riservato.
- **Lista dei riservati:** licenza; librerie di terzi o nuove fonti dati; riscrittura della storia; rendere pubblico il repository; condivisione accesa di default; tag `v*`; cancellazioni dall'albero; righe `allow` in `~/.config/family/words`.
- **Prima di ogni commit:** l'harness del pre-commit e `tools/mutate.py --changed`, lanciati in primo piano e mai attraverso una pipe.
- **Ogni check nuovo** va visto fallire (con la sua mutazione registrata, L-088). Una sezione dell'harness muove l'orologio a minuti interi (L-125).
- **Righe `/run` per il gioco:**
  - mai dentro un blocco bash;
  - contate, sotto i 255 caratteri compreso `/run `;
  - compilate con `luac5.1 -p` (file nella scratchpad);
  - senza `_,_`;
  - niente `|` letterale (L-035);
  - una sonda su un evento usa un frame suo, mai la chiave di Family (L-068).
- **Segnalazioni:** prima chiedi su quale client (L-059), poi fai una lettura, poi cerca la causa.
- **Mai** scrivere in `/mnt/RemoteBU1`. I file temporanei vanno nella scratchpad.

## Problemi aperti / dubbi
- **«None of Serena's 5 characters are online. Nothing was sent.»** compare al login senza un comando (visto due volte su Era). Non è stato chiesto ad Alberto se sia voluto. Va guardato chi lo stampa al login.
- **Lettura della 120 ogni 2 secondi su una lista enorme** (TBC, 180.000 righe): `ReadPrices` prosegue la lettura a fette già in corso, ma il costo in gioco non è misurato.
- **Riga *Family Surface …*:** lo strumento `tools/FamilySurface` è ancora installato nel client di Alberto e stampa ogni volta che si apre un mercante.

## PROSSIMA AZIONE
Chiedere ad Alberto se fare il push di `main` (2 commit più l'handoff) e quali prove in gioco vuole fare per prime. Consigliare la 120+114 su Era: scansione completa di Auctionator al goblin, poi tooltip dell'Heavy Leather su Billionaire (Orda).

## Verifica
1. Perché Family su Era non ha salvato nessun prezzo dalla scansione completa di Auctionator, e cosa fa ora?
2. Perché la 120 non usa l'hook su `QueryAuctionItems` che era stato proposto?
3. Cosa fai se Alberto risponde «pass» a una domanda con due letture possibili?
4. Prima di un commit quali gate servono, e come vanno lanciati?
5. Quali voci restano da vedere in gioco su Mists?
