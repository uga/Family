# HANDOFF — Family: il dialogo dei tre secondi della 116 e i possibili doppioni — 2026-12-07

Origine: Claude Code (`/home/dietpi/dev/Family-public`, `main`) · Destinazione prevista: Claude Code, stessa cartella

## Obiettivo
Chiudere la **voce 116** di `docs/BACKLOG.md` (posta a un personaggio della famiglia). Il completamento del reame funziona. Resta da capire la metà «niente dialogo dei tre secondi»: da dove viene il dialogo e se Family può evitarlo. Prima ancora va escluso che Family spedisca **due volte** una lettera con soldi. Poi riprendere le prove in gioco aperte e la **voce 117** (Shift-click → link in chat).

## Contesto indispensabile
**Tutte le letture sono nella voce 116 di `docs/BACKLOG.md`**, in ordine, dal paragrafo *Seen on Era 2026-12-05, not working* fino alla fine. **Leggile prima di proporre qualunque cosa.** Riassunto:
- `MailAddress:Send()` (`addons/Family_UI/MailAddress.lua`) gira davvero: risponde `true`, imposta i soldi e chiama `SendMail`. Il dialogo compare lo stesso.
- Il dialogo **non** dipende da `OnMouseDown` né da `OnMouseUp` del pulsante Send. Tolti entrambi dopo un `/reload`, compare ancora. Compare quando si **rilascia** il mouse.
- Non è stato trovato con `hooksecurefunc("StaticPopup_Show")`, né tra i frame visibili negli strati DIALOG e FULLSCREEN_DIALOG, né cercando nei frame il testo *t know*.
- **Lettura più forte, 2026-12-07, da Deiana (livello 60) a Hooga:** solo testo, niente dialogo; 1c, dialogo. Da Milionario (livello 1) a Hooga, solo testo: niente dialogo. Il testo del dialogo è *«This character might be someone you don't know. Really send <Name-Realm> the following amount?»*.
- **Contraddizione aperta:** il 5 dicembre un `/run SetSendMailMoney(1) SendMail(...)` da Milionario non mostrò il dialogo. Quella sessione non era controllata (niente `/reload`, lettere appena spedite allo stesso destinatario).
- Le ipotesi del livello del mittente o del destinatario, dell'amicizia o della gilda, e dello «scambio recente di posta» sono smentite dalle letture (vedi la voce).

**Personaggi** (Era): Milionario-Pyrewood Village (Alleanza, livello 1), Hooga-Nethergarde Keep (livello 8, niente amici né gilda), Deiana-Pyrewood Village (livello 60). Eccebombo-Soulseeker: il gioco rifiuta la posta verso quel reame, e Family lo propone comunque (non letto perché).

**Il client di Alberto ha `87477e3`** (con la sostituzione di `OnMouseDown`). `44b7922` non è ancora installato in gioco.

**Doppioni:** Alberto controllerà verso le 2026-12-07 +1h (la posta su Era impiega un'ora) quante lettere da 1c di Deiana arrivano a Hooga dopo l'Accept. Con il codice installato, Family ha spedito la lettera prima che comparisse il dialogo.

## Decisioni prese (e perché)
- **D-2026-12-07-458bcd:** Family non sostituisce più `OnMouseDown`. La lettura del 5 dicembre che lo legava al dialogo era falsata, e quella sostituzione non faceva niente. Sostituisce `D-2026-12-05-f2dd10`; la coppia è in `docs/DECISIONS-SUPERSEDED.md`.
- **Voce 121 non aperta:** per Hooga (Alleanza) il prezzo del proprio lato, vecchio di 76 giorni, vince su quello della casa neutrale appena letto. Alberto: «lasciare com'è» (regola della voce 66).
- **CHANGELOG:** la voce Unreleased sulla posta non promette più «senza la domanda dei tre secondi».
- **La specifica §5** continua a dire «niente dialogo per la famiglia»: è l'obiettivo, ancora aperto, e non va toccata finché non si decide.

## Strade scartate (e perché)
- **Sostituire `OnMouseDown` (`87477e3`):** si appoggiava a una prova senza `/reload` ed è stato tolto in `44b7922`.
- **Ipotesi già smentite:** amici o gilda, livello del destinatario, livello del mittente, «ha scritto di recente». Non riproporle.
- **`FAM3` con `GetMouseFocus` sul pulsante Accept:** con il dialogo aperto non stampa niente.

## Stato
**FATTO**
- **Push:** `origin/main` è a `87477e3`, che comprende anche i commit della sessione precedente.
- **Commit locale `44b7922`, NON pushato:** toglie la sostituzione di `OnMouseDown`, i suoi 2 check e le sue 2 mutazioni; corregge DATASOURCES e CHANGELOG; aggiunge le letture alla 116.
- **Gate prima del commit:**
  - harness: exit 0;
  - `mutate.py --changed`: 93 prese, 0 sopravvissute;
  - `decisions.py --check`: exit 0;
  - pre-commit: 4326 check.
- **Voci 114 e 120:** viste su Era 2026-12-05/07 (Billionaire vede *Auction (2m ago) 22s 25c* sull'Heavy Leather).

**IN CORSO**
- **Ricerca della fonte del dialogo della 116.** Interrotta in attesa del conteggio dei doppioni da parte di Alberto.

**BACKLOG** (in ordine)
1. **Doppioni.** Se Hooga ha ricevuto due lettere da 1c: Family smette di spedire da sé le lettere con soldi, o tutte. Riga in DECISIONS, check e mutazione. Alberto aveva già visto la proposta di consigliare questa strada.
2. **Rifare la prova `/run SetSendMailMoney(1) SendMail(...)` dopo un `/reload`**, da un personaggio che dalla finestra ha appena fatto comparire il dialogo con 1c. Decide se il dialogo appartiene alla finestra o al client.
3. **Guardare ogni `SetScript` e `HookScript` del pulsante Send e di `SendMailMoney`**, per qualsiasi script, armati prima di aprire la posta.
4. **Eccebombo-Soulseeker:** perché la posta verso quel reame è rifiutata, e se Family deve smettere di proporlo.
5. **Push di `44b7922`**, solo se Alberto lo chiede.
6. **Prove in gioco ancora aperte:** 116 (finestra che si svuota, aspetto del menu), 118, 93, 94 e 106 su Mists, 76.
7. **Voce 117.**

## Artefatti
| Artefatto | Dove | Stato | Leggibile? |
|---|---|---|---|
| Letture del dialogo | `docs/BACKLOG.md`, voce 116 | aggiornate al 2026-12-07 | sì |
| Lettura della finestra di posta | `docs/DATASOURCES.md`, *The send window's Send…* | corretta | sì |
| Codice | `addons/Family_UI/MailAddress.lua` (`letterIn`, `Send`, `Install`) | a `44b7922` | sì |
| `addons/Family.zip`, `docs/images/)à'.png` | non tracciati | **non nostri**: non toccarli | — |

## Regole di lavoro concordate in questa chat
- **Lingua:** con Alberto in italiano. Codice, commit e documenti in inglese.
- **Risposte:** concise, con opzioni numerate e una raccomandazione.
- **Risposte ambigue:** un numero che può riferirsi a più domande va **richiesto di nuovo**. Oggi un «2» che rispondeva al punto 2 è stato preso per l'opzione 2, e una voce di BACKLOG e una riga di DECISIONS sono state scritte e poi tolte.
- **Prove in gioco:**
  - ogni prova parte da un `/reload`;
  - va chiesto se il client ha l'ultima versione;
  - una variabile alla volta;
  - per la posta, chiedere sempre se la lettera ha soldi.
- **Righe `/run`:**
  - mai in un blocco bash;
  - sotto i 255 caratteri contando `/run `;
  - compilate con `luac5.1 -p` nella scratchpad;
  - senza `_,_` e senza `|`;
  - si stampa `type()` prima di chiamare.
- **Prima di un gate lungo**, dire in una riga cosa parte.
- **Commit e push** solo su richiesta. Il tag `v*` è riservato. **Cancellare file dall'albero è riservato:** oggi Alberto l'ha autorizzato per le due mutazioni.
- **Non scrivere mai «l'ho annotato» prima di averlo fatto:** oggi è successo, ed è stato corretto.

## Problemi aperti / dubbi
- **Il dialogo potrebbe essere una conferma del client non aggirabile.** In quel caso la metà «niente dialogo» della 116 andrebbe chiusa, e la specifica §5 e la decisione del 2026-12-03 riviste. Va chiesto ad Alberto.
- **Costo della 120 su liste enormi** (TBC): non misurato.
- **`tools/FamilySurface`** è ancora installato nel client di Alberto e stampa a ogni mercante.

## PROSSIMA AZIONE
Chiedere ad Alberto quante lettere da 1c di Deiana sono arrivate a Hooga. Se sono due, proporre (consigliata) che Family smetta di spedire da sé le lettere con soldi.

## Verifica
1. Il dialogo dipende da `OnMouseDown` del pulsante Send? Come lo sappiamo?
2. Quale lettura del 2026-12-07 lega il dialogo ai soldi, e quale prova del 5 dicembre la contraddice?
3. Quale commit c'è nel client di Alberto, e quale è pushato?
4. Cosa fai se Alberto risponde con un numero che potrebbe riferirsi a due domande?
5. Perché non si apre la voce 121 sul prezzo della casa neutrale?
