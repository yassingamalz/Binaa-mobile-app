# 23 – Critica approfondita dell'app: cosa manca

Stato: v1, 2026-12-22. Richiesta dell'utente (testuale): "Fai che ChatGPT ti farebbe anche te una critica approfondita dell'app in modo tale che lo custodiamo quello che manca."

Questo documento conserva i punti deboli dell'app. Ogni punto aperto ha una voce in `docs/project/BACKLOG.md`. Quando una voce si chiude, si aggiorna la colonna "Stato" qui.

**Come è stata fatta.** Lettura del codice, dei contenuti e dei documenti, ascolto automatico delle clip (trascrizione) e le schermate generate dai test, guardate a campione. **Non** è stata fatta con bambini, genitori, specialisti o un telefono vero. I giudizi su cosa aiuta un bambino sono proposte [Suggestion] finché non li conferma il responsabile clinico (D6).

**La critica di ChatGPT non c'è ancora.** Questa sessione gira nel cloud: Codex CLI e l'abbonamento ChatGPT sono sul PC dell'utente, e le API a pagamento sono vietate (L34). La sezione 6 contiene il testo pronto da incollare, la sezione 7 lo spazio per la risposta.

## 1. Giudizio in breve

| Area | Prima del 22/12 | Ora | Perché non è ancora "forte" |
|---|---|---|---|
| Voci | Difettose | Discreta | Voci sintetiche; nessuna persona le ha ascoltate tutte |
| Quantità di giochi | Debole | Discreta | 48 giochi giocabili (la storia aspetta le voci), ma 33 in due mondi su nove |
| Varietà di gioco | Debole | Sufficiente | Quasi tutto è "guarda e tocca la carta giusta" |
| Continuità | Debole | Discreta | La difficoltà non segue il bambino |
| Premi e motivazione | Debole | Sufficiente | Sei adesivi in tutto, poi finisce |
| Suoni e animazioni | Debole | Debole | Nessun effetto sonoro, personaggio fermo |
| Genitori | Debole | Discreta | Nessun contatto con il Centro, poche idee |
| Prove reali | Assenti | Assenti | Nessun bambino, nessun dispositivo vero |

## 2. Trovato e corretto il 2026-12-22

| # | Problema | Correzione |
|---|---|---|
| C01 | Otto clip arabe ("bravo" e tre istruzioni, bambino e bambina) pronunciavano anche l'istruzione di stile data a Gemini | Sette rigenerate, una tagliata; un test blocca le clip troppo lunghe per il loro testo (BK-126) |
| C02 | La domanda successiva troncava la frase di incoraggiamento | L'app aspetta la fine della voce, al massimo 4 secondi (BK-126) |
| C03 | Sempre la stessa frase | Tre "bravo" e due "riprova" in arabo, due e due in inglese (BK-126) |
| C04 | 19 giochi già costruiti erano raggiungibili solo conoscendone il codice | Ora sono nell'app, più 15 varianti nuove (BK-127). Sono bozze |
| C05 | Cinque mondi su nove erano vuoti per un bambino che gioca da solo | Tutti e nove hanno giochi (BK-127) |
| C06 | Tre giochi al giorno, sempre gli stessi | Cinque giochi di cinque mondi, diversi ogni giorno (BK-127) |
| C07 | Tra un gioco e l'altro si tornava a un elenco | "Gioco successivo" con la sua immagine, un tocco solo (BK-127) |
| C08 | Uno spazio vuoto riservato al messaggio rimpiccioliva i giochi | Il messaggio sta al posto della domanda, il gioco usa tutta l'altezza (BK-127) |
| C09 | Nell'elenco di un mondo non si capiva che si poteva scorrere | La quarta carta spunta dal bordo (BK-127) |
| C10 | La pagina dei genitori non diceva cosa fare oggi | Scheda "Oggi con…", giorni e mondi della settimana, idea del giorno (BK-128) |
| C11 | Il genitore vedeva solo la settimana in corso | Otto settimane indietro (BK-128) |
| C12 | I consigli generali apparivano solo per le abilità del piano | Pagina "Idee per giocare insieme" con i consigli di tutti i mondi (BK-128) |

## 3. Cosa manca al bambino

| # | Gravità | Problema | Cosa serve | Voce | Stato |
|---|---|---|---|---|---|
| C20 | Alta | **La difficoltà non segue il bambino.** Chi sbaglia sempre e chi indovina sempre ricevono gli stessi giochi | Regole semplici: più facile dopo più errori, più difficile dopo più successi. Soglie decise da D6 | BK-129 | Fatto, soglie da approvare (D6) |
| C21 | Alta | **Meccaniche troppo simili.** 25 tipi di gioco, ma quasi tutti sono scelta, coppie o trascinamento | Giochi con un gesto o uno scopo diverso: colorare, costruire, far scoppiare bolle, ritmo, travestire un personaggio, cucinare a passi | BK-130 | Fatto: bolle, colorare, costruire |
| C22 | Alta | **Mondi sbilanciati.** Pensiero 18 giochi, Forme 15, Linguaggio 3, Emozioni 3, Apprendimento 3, Attenzione 2, Movimento 2, Suoni 1, Autonomia 1 | Almeno 5 giochi per mondo, a partire da Suoni, Autonomia ed Emozioni | BK-131 | Fatto: almeno 5 per mondo |
| C23 | Alta | **Nessun suono di gioco.** Nessun effetto al tocco, all'abbinamento, alla vittoria | Pochi suoni morbidi, spenti in modalità calma, regolabili a parte | BK-132 | Fatto, da ascoltare |
| C24 | Media | **Personaggio quasi immobile.** Ha pose, non movimenti | Animazioni brevi: saluta, ascolta, festeggia; ferme in modalità calma | BK-132 | Fatto |
| C25 | Media | **Premi corti.** Sei adesivi, poi nulla. Non si usano | Album o stanza da decorare con ciò che si vince, senza monete né acquisti (D24) | BK-133 | Fatto: giardino degli adesivi |
| C26 | Media | **La storia non è offerta** al bambino da solo: le pagine non sono registrate | Registrare le pagine e farle leggere dal gioco | BK-134 | Aperto |
| C27 | Media | **Poco contenuto per gioco.** Dopo qualche giorno il bambino rivede le stesse immagini | Altri set: corpo, casa, scuola, cibo egiziano, mestieri, natura | BK-131 | In parte: 22 giochi nuovi; altre immagini con Codex |
| C28 | Media | **Voci sintetiche.** Manca una voce umana per la versione finale (D18); la terza frase inglese di "bravo" non è stata generata per il limite giornaliero; una clip è tagliata a mano | Voce umana egiziana e inglese prima del rilascio | BK-134 | Aperto |
| C29 | Bassa | La carta "Segui la linea" mostra cuori, non una linea | Un'immagine propria per i giochi di percorso | BK-131 | Fatto |

## 4. Cosa manca al genitore

| # | Gravità | Problema | Cosa serve | Voce | Stato |
|---|---|---|---|---|---|
| C40 | Alta | **Nessun contatto con il Centro.** Annunci, messaggi, appuntamenti e documenti sono "presto disponibili" | Il modulo di comunicazione. L'utente ha scelto di lasciarlo in costruzione (2026-12-22) | BK-030 | Fatto (D81) |
| C41 | Alta | **Solo 8 idee senza schermo.** Dopo otto giorni l'idea del giorno si ripete | Almeno 30, distribuite sui nove mondi, riviste dallo specialista | BK-135 | Fatto: 37 idee, bozze |
| C42 | Media | **Il genitore non può raccontare.** Può dire "fatto" o "oggi no", non com'è andata | Risposte pronte ("gli è piaciuto", "era stanco", "troppo difficile") visibili allo specialista; decisione dell'utente, perché aggiunge dati sul bambino | BK-136 | Fatto (D82) |
| C43 | Media | **Il genitore non vede cosa insegna un gioco prima di farlo.** Lo sa solo per le attività assegnate | Una scheda "a cosa serve" per ogni gioco | BK-136 | Fatto |
| C44 | Media | **Nessun promemoria** scelto dal genitore | Promemoria facoltativo, in un orario scelto, senza serie di giorni (D23) | BK-136 | Fatto, da provare su un telefono |
| C45 | Media | **Consigli solo scritti** | Brevi video o immagini a passi, girati dal Centro | BK-135 | Aperto |
| C46 | Bassa | Sul telefono la scheda "Oggi" sta sotto il menu | Da rivedere al test finale: prima il menu (scelta U15) o prima "Oggi" | BK-128 | Test finale |

## 5. Cosa manca al prodotto

| # | Gravità | Problema | Voce |
|---|---|---|---|
| C60 | Alta | Nessuna prova con bambini, genitori e specialisti: tutto il resto è un'ipotesi | BK-082 |
| C61 | Alta | Tutti i giochi e le idee sono bozze: nessuno specialista li ha approvati | D6, `docs/review/specialist-review-list.md` |
| C62 | Alta | Suono, tocco e velocità mai misurati su un telefono economico vero | BK-081 |
| C63 | Alta | Testi legali e consenso provvisori: l'app non può accogliere famiglie vere | BK-079, D7 |
| C64 | Media | Dashboard: codici al posto dei nomi, testi tecnici | BK-124 |
| C65 | Media | Nessun esperto di arabo ha riletto i testi | BK-125 |

**Ordine consigliato [Suggestion]:** C60 e C62 subito, anche con 3 bambini e un telefono economico, perché cambiano le priorità. Poi C20 (difficoltà), C23 (suoni), C22 (mondi vuoti), C41 (idee), C21 (meccaniche nuove).

## 6. Testo pronto per ChatGPT

Allegare 10–15 schermate da `apps/binaa_app/test/goldens/`: `BK-127_*_ar_phone_small_landscape.png`, `BK-127_completed_*`, `BK-128_*`, `BK-075_home_*`. Poi incollare:

```
Sei un critico severo di app educative per bambini, con esperienza di design di giochi,
sviluppo infantile e app per genitori. Non essere gentile e non riassumere: trova i difetti.

L'app: "Binaa – بناء", del Binaa Center (Egitto), per bambini con difficoltà di sviluppo,
apprendimento e comunicazione. Arabo (da destra a sinistra) e inglese, telefono e tablet.
- Bambino: 9 mondi di abilità, 48 giochi brevi di 25 tipi (intruso, coppie, memoria,
  smistare, sequenze, puzzle, labirinto, tracciare, contare, emozioni, oggetti nascosti,
  differenze, ascolta e tocca, frasi). Ogni giorno una sessione di 5 giochi di 5 mondi.
  Voce per ogni domanda, incoraggiamento, stelle, 6 adesivi.
- Genitore: cosa fare oggi, attività a casa, settimane passate (fatto / non fatto),
  note dello specialista, idee per giocare senza schermo.
- Regole che non si possono cambiare: nessuna classifica, nessuna punizione, nessuna serie
  di giorni, nessuna pubblicità, nessun acquisto; mai percentuali o risultati di prove
  mostrati al genitore; mai una diagnosi; sempre una modalità calma.

Guarda le schermate allegate e rispondi in italiano, con una tabella per ogni parte
(problema · dove si vede · gravità alta/media/bassa · correzione concreta):
1. I 10 difetti più gravi per il bambino.
2. I 10 difetti più gravi per il genitore.
3. Perché un bambino smetterebbe dopo tre giorni, e cosa lo farebbe tornare senza usare
   meccaniche che creano dipendenza.
4. 10 giochi nuovi con meccaniche diverse da quelle elencate: gesto, abilità, livelli
   facile / medio / difficile.
5. Cosa toglieresti.
6. Difetti visivi schermata per schermata, anche in arabo da destra a sinistra.
Se una cosa non si vede dalle schermate, scrivi "non verificabile". Non inventare dati,
studi o confronti con altre app senza una fonte.
```

## 7. Risposta di ChatGPT

Ancora da ricevere. La risposta va incollata qui parola per parola, con la data. Poi ogni punto nuovo riceve un numero C… nelle tabelle sopra e una voce nel backlog; i punti che contraddicono una decisione (D…) vanno chiesti all'utente.
