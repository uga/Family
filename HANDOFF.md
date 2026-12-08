# HANDOFF — Family: Shift-click → link in chat (voce 117) da finire; 116 in attesa di letture — 2026-12-08

Origine: Claude Code (`/home/dietpi/dev/Family-public`, `main`) · Destinazione prevista: Claude Code, stessa cartella

## Obiettivo
Chiudere la **voce 117** di `docs/BACKLOG.md`: con Shift-click su un oggetto in Family, il link dell'oggetto va nella casella della chat. Il codice è scritto ma **non committato**: 5 mutazioni sopravvivono. Poi riprendere la **voce 116** (posta), che aspetta un conteggio da Alberto.

## Contesto indispensabile
**Voce 117, stato nel working tree (non committato):**
- `addons/Family_UI/Tooltip.lua` aggiunge, prima di `UI:AttachTooltip`:
  - `UI:ChatLinkOf(frame)`: chiede l'oggetto al resolver del tooltip della riga. Accetta i tipi `item`, `itemlink`, `bagslot` e `wornslot`; per gli ultimi due usa `what.link or what.id`. Restituisce il secondo valore di `Family:ItemInfo`, cioè il link del client.
  - `UI:LinkToChat(frame)`: richiede `IsShiftKeyDown`, poi chiama `ChatEdit_InsertLink(link)` e restituisce la sua risposta.
  - In `AttachTooltip` aggiunge un `HookScript("OnMouseUp")`, con il marcatore `__familyChatLink`. Fa il link solo se la riga non ha un `OnClick`.
- Le sei righe di oggetti con un `OnClick` proprio cominciano con `if UI:LinkToChat(self) then return end`:
  - `Contents.lua`: la casella dei Possedimenti e la riga dei risultati di ricerca (`r`, quella con `expandBlock`);
  - `Character.lua`: il pulsante dell'equipaggiamento (`ToggleCharacter`) e la riga `r`. Su quest'ultima il controllo vale solo se il pulsante non è `RightButton`;
  - `Professions.lua`: la riga della ricetta `r` e il reagente `hit`, che chiama `LinkToChat(hit)`.
- `tests/Harness.lua` ha una nuova sezione, *Shift-click on a Family item puts its link in the chat box*, subito prima di *a currency filed under its name joins the column of its id*. Contiene 11 check, tutti verdi. Ha i suoi stub per `GetItemInfo`, con un link nella forma del client, e per `ChatEdit_InsertLink`: risponde true con la casella aperta e false con la casella chiusa.
- Ci sono 11 mutazioni `tools/mutations/chat-link-*.mut`, non tracciate.
  - **6 prese.**
  - **5 sopravvissute:** `chat-link-result-row-skips-the-link`, `chat-link-gear-skips-the-link`, `chat-link-character-row-skips-the-link`, `chat-link-recipe-row-skips-the-link`, `chat-link-reagent-skips-the-link`.
  - **Perché:** il check «every drawn item row with a click of its own» arriva solo alle caselle dei Possedimenti. Misurato: la scheda Personaggio gli ha offerto una sola riga con oggetto, le Professioni nessuna.
- **Misura su Era, 2026-12-08:**
  - `ChatEdit_InsertLink`, `ChatEdit_GetActiveWindow` e `GetItemInfo` esistono, e `GetItemInfo(2589)` restituisce un link (stringa);
  - con la casella aperta, `ChatEdit_InsertLink` restituisce true e scrive *[Linen Cloth]* nella casella.
  - **Burning Crusade e Mists non sono stati letti.**

**Voce 116, letture nuove (già committate in BACKLOG):**
- Una lettera con soldi aspetta il dialogo: senza Accept non parte, e non parte due volte. Non serve impedire a Family di spedire le lettere con soldi.
- Su Era una riga `/run` viene marcata come codice non fidato (`ADDON_ACTION_BLOCKED`, *ForceTaint_Strong*). Una `SendMail` con soldi lanciata da lì viene bloccata in silenzio: nessun errore, nessun evento della posta.
- Poi, stessa sessione, da Deiana: 1c dalla finestra con Send. Nessun blocco, nessun dialogo, la finestra si è svuotata. **Non ancora contato** quante lettere da 1c sono arrivate a Hooga.

**Personaggi (Era):**
- Milionario-Pyrewood Village (livello 1);
- Deiana-Pyrewood Village (livello 60);
- Hooga-Nethergarde Keep (livello 8);
- Eccebombo-Soulseeker: Soulseeker non è collegato a Pyrewood Village.

## Decisioni prese (e perché)
- **Commit `7fc5646`:** Family propone come destinatario solo i personaggi della famiglia su reami collegati a quello in cui giochi, chiedendolo a `Guild:SameRealmGroup`. Un reame non noto viene tenuto. Motivo: il client rifiutava la posta verso Soulseeker. Riga in DECISIONS del 2026-12-08. Visto funzionare in gioco: `Eccebombo` resta com'è.
- **117, mai link e click insieme:** le righe con un `OnClick` fanno il link dentro l'`OnClick`. Le righe senza lo fanno su `OnMouseUp`. Motivo: non abbiamo misurato in che ordine il client esegue `OnMouseUp` e `OnClick`.
- **117, il link viene dal client** (`GetItemInfo`), non costruito da Family. Motivo: una casella può contenere un `|Hitem:id|h[]|h` vuoto, che la chat non spedisce.
- **117 tenuta fuori dal commit:** il gate prima di ogni commit è `mutate.py --changed`, che con le 5 sopravvissute è rosso.

## Strade scartate (e perché)
- **Osservare il «click proprio» della casella tramite CTRL-ALT:** con Shift premuto CTRL-ALT non scatta mai (`ItemClick.lua`, `wanted`), quindi il check passava senza provare niente. Si osserva invece l'apertura della borsa, registrando `OpenBag`, `ToggleBag` e simili.
- **Usare lo stub globale `GetItemInfo` dell'harness:** a quel punto dell'harness restituisce nil per 2589. La sezione ha il suo stub.
- **116, ipotesi già smentite:** amici o gilda, livello, «ha scritto di recente», `OnMouseDown`/`OnMouseUp`. Non riproporle.

## Stato
**FATTO**
- Commit locali **non pushati**: `44b7922`, `e9ebe66`, `7fc5646`. `origin/main` è a `87477e3`.
- Gate di `7fc5646`, girati sul solo lavoro Soulseeker:
  - harness: exit 0;
  - `mutate.py --changed`: 94 prese, 0 sopravvissute;
  - `decisions.py --check`: exit 0;
  - pre-commit: 4329 check.
- Il client di Alberto ha il codice con `MailAddress.Takes`, cioè `87477e3` o successivo. Il filtro Soulseeker è stato visto in gioco, quindi Alberto ha aggiornato dal working tree.

**IN CORSO**
- **Voce 117**, interrotta a questo punto: codice e 11 check verdi, 5 mutazioni sopravvissute. Lo stato è annotato anche nel paragrafo *Built 2026-12-08, not committed* della voce 117 (working tree).

**BACKLOG** (in ordine)
1. **117:** fixture che disegnino righe di oggetti con un click proprio. Servono:
   - una ricerca con risultati nei Possedimenti;
   - un membro con equipaggiamento nella scheda Personaggio;
   - una ricetta con i suoi reagenti nelle Professioni.

   Poi `python3 tools/mutate.py --all tools/mutations/chat-link-*.mut` fino a 11 prese.
2. **117:** voce Unreleased del CHANGELOG e riga in DECISIONS, poi commit.
3. **117 in gioco:** la stessa misura `/run` su Burning Crusade e su Mists, poi lo Shift-click vero su ogni pannello.
4. **116:** chiedere ad Alberto quante lettere da 1c di Deiana sono arrivate a Hooga dopo il Send dalla finestra del 2026-12-08: una, due o nessuna.
5. **116:** da dove viene il dialogo senza soldi in una sessione fresca, e se è una conferma del client che non si può aggirare. Va chiesto ad Alberto se chiudere quella metà.
6. **Push**, solo se Alberto lo chiede.
7. Prove in gioco ancora aperte: 116 (finestra che si svuota, aspetto del menu), 118, 93, 94 e 106 su Mists, 76.

## Artefatti
| Artefatto | Dove | Stato | Leggibile? |
|---|---|---|---|
| Codice 117 | `addons/Family_UI/{Tooltip,Contents,Character,Professions}.lua` | bozza, non committata | sì |
| Check 117 | `tests/Harness.lua`, sezione *Shift-click on a Family item…* | verde, incompleto | sì |
| Mutazioni 117 | `tools/mutations/chat-link-*.mut` (11, non tracciate) | 5 sopravvissute | sì |
| Voce 116 e 117 | `docs/BACKLOG.md` | aggiornate | sì |
| Copia di sicurezza della 117 | `/tmp/claude-1000/s/070605752633/scratchpad/keep117/` | uguale al working tree al momento del commit | sì, ma è in tmpfs e può sparire |
| `addons/Family.zip`, `docs/images/)à'.png` | non tracciati | **non nostri**: non toccarli | — |

## Regole di lavoro concordate in questa chat
- **Lingua:** con Alberto in italiano. Codice, commit e documenti in inglese.
- **Risposte:** concise, con opzioni numerate e una raccomandazione.
- **Risposte ambigue:** un numero o un «quella» che può riferirsi a più cose va chiesto di nuovo. Oggi «una sola riga, quella» si riferiva alla prova precedente, non a quella appena chiesta.
- **Prove in gioco:**
  - partire da una sessione fresca: `/reload`, oppure personaggio appena loggato;
  - attivare prima `/console scriptErrors 1`;
  - una variabile alla volta;
  - per la posta, chiedere sempre se la lettera ha soldi.
  - Istruzioni passo per passo e complete: dire esplicitamente quando una riga `/run` fa già l'azione da sola, per esempio che non serve premere Send. Alberto oggi non aveva capito.
  - Per sapere che versione ha il client, usare un simbolo che distingue i commit: `/run print(type(Family.UI.MailAddress.Takes))`. Il numero di versione è 5.2.0 per tutti.
- **Righe `/run`:**
  - mai in un blocco bash;
  - sotto i 255 caratteri contando `/run `;
  - compilate con `luac5.1 -p` nella scratchpad;
  - senza `_,_` e senza `|`;
  - si stampa `type()` prima di chiamare.
- **Prima di un gate lungo**, dire in una riga cosa parte.
- **Commit e push** solo su richiesta. Il tag `v*` è riservato. Cancellare file dall'albero è riservato.
- **Un commit con lavoro misto:** mettere da parte il lavoro che non va nel commit (copia per percorso completo nella scratchpad), girare i gate sul resto, fare il commit, poi rimettere tutto e controllare con `git status` e `git diff --stat`.

## Problemi aperti / dubbi
- **Dialogo della 116:** forse è una conferma del client che non si può aggirare. In quel caso andrebbero riviste la specifica §5 («niente dialogo per la famiglia») e la decisione del 2026-12-03. Va chiesto ad Alberto.
- **Ordine `OnMouseUp`/`OnClick`:** non misurato. Il codice della 117 è scritto per non dipenderne.
- **`IsModifiedClick("CHATLINK")`:** non usato, Family usa `IsShiftKeyDown`. Se un giocatore ha rimappato il tasto per i link, Family non segue la sua scelta.

## PROSSIMA AZIONE
Lanciare `python3 tools/mutate.py --all tools/mutations/chat-link-*.mut` per confermare lo stato (6 prese, 5 sopravvissute). Poi scrivere la fixture per la prima sopravvissuta, `chat-link-result-row-skips-the-link`: una ricerca nei Possedimenti che produca una riga di risultati con un oggetto.

## Verifica
1. Perché la 117 non è nel commit `7fc5646`, e quale gate lo impedisce?
2. Perché le righe con un `OnClick` fanno il link nell'`OnClick` e non su `OnMouseUp`?
3. Perché per osservare il «click proprio» della casella non si può usare CTRL-ALT?
4. Su quali client è misurato `ChatEdit_InsertLink`, e con quale risultato?
5. Quali commit sono locali e non pushati?
