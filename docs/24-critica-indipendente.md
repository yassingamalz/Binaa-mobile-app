# 24 – Critica indipendente dell'app Binaa (2026-12-23)

Chi scrive non ha costruito l'app. In questa sessione **non è stato corretto nulla**: qui c'è solo la critica.
Numerazione dopo C65 di [docs/23](23-critica-app.md). Schermate con il punto segnato in rosso: cartella [`24-critica-indipendente/`](24-critica-indipendente/).

## 1. Giudizio in 5 righe

1. La base è solida: tutti i 117 giochi si aprono, nessun file voce o immagine manca, nessuna voce sovrapposta nelle partite controllate, le aree genitore e dashboard sono quasi tutte collegate.
2. Il punto debole è il momento più importante, **l'inizio del gioco**: entrando come un bambino vero la prima voce non parte, e dopo una pausa non torna.
3. Alcuni giochi **danno torto a chi ha ragione** o hanno più risposte possibili: è il difetto più serio per bambini con difficoltà.
4. Il genitore trova quasi tutto, ma due promesse non sono mantenute: "gioca ora" non apre il gioco indicato, e le impostazioni di comodità del bambino non cambiano i suoi giochi (nelle versioni di prova).
5. Prima di mostrarla a famiglie vere correggerei i gruppi A e B del capitolo 8. Restano comunque aperti le prove con bambini, l'approvazione clinica e i testi legali (C60–C63).

## 2. I 10 problemi più gravi

| Posto | N. | Problema |
|---|---|---|
| 1 | C66 | Da "allenamento di oggi" il gioco parte senza voce: nei giochi d'ascolto il bambino non sa che parola cercare |
| 2 | C69 | "Costruisci la frase" rifiuta frasi arabe corrette |
| 3 | C67 | Nel labirinto trascinare il coniglio non fa nulla |
| 4 | C68 | Dopo la pausa la voce non ripete la domanda |
| 5 | C70 | "Guarda e ripeti": la sequenza parte mentre la voce spiega ancora |
| 6 | C72 | Calma, contrasto e suono scelti dal genitore per il bambino non arrivano ai giochi (versioni di prova) |
| 7 | C71 | Il genitore tocca "gioca ora" su un gioco e quel gioco non si apre |
| 8 | C79 | "Il cibo diverso": più risposte sensate, una sola accettata |
| 9 | C76 | Dopo la risposta giusta resta il "?" e il pezzo non completa la figura |
| 10 | C77 | Storia: testo e domande minuscoli, su telefono e tablet |

## 3. Tabella completa

Prova: nome del file nella cartella delle schermate, oppure i passaggi. Ogni riga è stata riprovata almeno due volte o confermata nei dati del gioco, salvo dove è scritto "visto solo nel codice". "Correzione proposta" è sempre un mio [Suggestion].

| N. | Dove | Cosa succede | Come ripeterlo | Gravità | Correzione proposta | Prova |
|---|---|---|---|---|---|---|
| C66 | Bambino · gioco aperto da "oggi" | La prima voce (istruzione e prima parola) non parte. Le voci successive sì. Muto 6 volte su 6 più 8 su 8 entrando dalla scelta bambino/bambina; con voce se si apre "oggi" direttamente dal link (12 su 12) o il gioco dai mondi | Scegli bambino o bambina → ابدأ → «اسمع الكلمة» → «هيا نبدأ» → aspetta | **Bloccante** per i giochi d'ascolto | La scheda del gioco non deve fermare la voce del gioco appena aperto. Causa probabile, vista nel codice: `ActivityDetailsScreen.dispose()` chiama `_voices.stop()` (`activity_details_screen.dart:57`). Provato sul web: da confermare sul telefono | C66.png |
| C67 | Gioco labirinto (0001, 0002) | Trascinare il coniglio non fa nulla. Funziona solo toccando le caselle una a una; toccare la carota non basta. L'istruzione dice solo "porta il coniglio alla carota" | Trascina il coniglio lungo la strada giusta | **Alta** | Accettare trascinamento e tocco insieme; oggi i due giochi hanno `"input": "tap"` | C67.png |
| C68 | Tutti i giochi · pausa | Dopo «متابعة» nessuna voce, anche se la pausa ha interrotto la domanda | Apri «اسمع الكلمة», pausa mentre parla, continua, aspetta 6 secondi | **Alta** | Ripetere la domanda corrente dopo la pausa | C68.png |
| C69 | Costruisci la frase (0001, 0002) | «تشرب البنت الحليب» e «يلبس الولد القبعة والجاكيت» (verbo prima, ordine corretto in arabo) ricevono "riprova" | Tocca le carte in quest'ordine | **Alta** | Accettare i due ordini; il campo `acceptedOrders` esiste ma è vuoto. Lista da confermare con l'esperto di arabo | C69.png |
| C70 | Guarda e ripeti (0001, 0002) | La prima figura si accende circa 1 secondo dopo l'inizio della voce; la voce finisce quando la sequenza è già passata | Apri il gioco e guarda | **Alta** | Prima la voce, poi una breve attesa, poi la sequenza | C70.png |
| C71 | Genitore · "Oggi con Sara" | «ابدأ اللعب الآن» sotto "gioco di memoria" chiede "chi gioca oggi?", poi porta alla home del bambino | Area genitore → tocca il pulsante sotto il gioco | **Alta** | Aprire direttamente quel gioco per quel bambino | C71a.png, C71b.png |
| C72 | Genitore · impostazioni del bambino | La pagina dice che valgono per tutti gli schermi e i giochi. Calma, contrasto e "suono spento" non cambiano i giochi. Lo stesso interruttore nelle impostazioni generali funziona | Impostazioni di Sara → contrasto alto → apri un gioco | **Alta** nelle versioni di prova; con il server vero **non verificato** (D7) | Applicarle anche al bambino di prova, oppure dirlo nella pagina. Da riprovare con account veri | C72a.png, C72b.png |
| C73 | Dashboard · biblioteca | La specialista può assegnare solo 5 attività; nell'app del bambino i giochi sono 117 | Piano di Nour → «إضافة نشاط» | Media. Sono dati di prova: pubblicazione vera **non verificata** (D7, D6) | Mettere tutti i giochi nei dati di prova; provare la pubblicazione quando c'è il server | C73.png |
| C74 | Bambino · home | Scelta la bambina, la home mostra il bambino, il suo avatar e «أهلًا يا بطل» al maschile. Nei giochi la voce passa invece al femminile | Scegli «بنت» | Media · **domanda D66** | Figura e saluto secondo la scelta | C74.png |
| C75 | Ingresso con account | Scelta Sara dall'elenco dei figli, l'app chiede ancora "bambino o bambina" | Genitore di prova → competenze → Sara | Media · **domanda D66** (la C prevede "più avanti dal profilo") | Prendere il dato dal profilo e saltare la domanda | Passaggi |
| C76 | Pezzo mancante, completa la sequenza | Risposta giusta: il "?" resta, il pezzo non entra nella figura | Rispondi giusto in MISSING_PART-0002 o SEQUENCE_COMPLETE-0002 | Media | Far volare il pezzo al suo posto | C76.png |
| C77 | Storia, "che cosa manca?" | Testo minuscolo in un riquadro vuoto (tablet); domanda e risposte piccole (telefono); «أنا جاهز» è più piccolo sul tablet che sul telefono | Apri STORY-0001 a 360×800 e 1280×800 | Media | Dimensione del testo legata allo spazio del gioco | C77a.png, C77b.png |
| C78 | Aiuto (lampadina) | Nella storia i primi 3 aiuti non mostrano nulla e il quarto salta la storia e dà la risposta. In "che cosa manca" non si vede nulla al 2 e al 3. In "segui la linea" il 3 non cambia nulla | Premi la lampadina 4 volte | Media | Ogni aiuto deve mostrare qualcosa in più del precedente | Passaggi |
| C79 | Il cibo diverso (0002), uccelli e animali (0101) | Pane, carota, pomodoro, fragola: diverso è il pane (non è un vegetale) o la fragola (è l'unico frutto dolce)? Il gioco non dice la regola | Apri ODD_OBJECT-0002 più volte: le figure cambiano | Media | Tre figure di un gruppo evidente e una lontana; rivedere con D6 | C79.png |
| C80 | Con che cosa ci laviamo le mani? | Accanto al sapone può uscire la vasca con acqua, contata come errore | OBJECT_FUNCTION-0201, più partite | Media | Non proporre la vasca in questa domanda | C80.png |
| C81 | Mi lavo le mani (ordine) | Accettato solo sapone → strofina → sciacqua → asciuga. Bagnarsi prima le mani è normale, ma non c'è una figura per farlo | ROUTINE_ORDER-0003 | Media · per lo specialista (D6) | Aggiungere "bagno le mani" o accettare i due inizi | Passaggi |
| C82 | 14 giochi con i cesti, 12 di abbinamento | Voce e testo dicono solo "metti ogni figura nel suo cesto" o "scegli ciò che va bene": mai la regola (nuota o non nuota, casa, cibo) | CATEGORY_SORT-0105, MATCH_RELATED-0103 | Media | Una frase propria per gioco: "Quali uccelli nuotano?" | C82.png |
| C83 | Mondo delle emozioni | Quattro giochi su cinque hanno la stessa immagine: chi non legge non li distingue | Mondi → emozioni | Media | Un'immagine diversa per gioco | C83.png |
| C84 | Completa il veicolo (0201) | I pezzi sono ritagli piccoli in un angolo della carta, a volte quasi bianchi | MISSING_PART-0201 | Media | Pezzo centrato e più grande; scartare i ritagli quasi vuoti | C84.png |
| C85 | Telefono 360×800 | Figure molto piccole: cosa cercare in "oggetti nascosti", coniglio e carota nel labirinto, abbina 0002, conta 0201 | Apri questi giochi sul telefono piccolo | Media | Meno elementi, o personaggio più piccolo sul telefono | C85.png |
| C86 | Colora come il modello | L'errore è segnalato solo alla fine, senza dire quale parte è sbagliata | COLORING-0001: colora tutto con un colore sbagliato | Media | Far pulsare con calma la parte da rivedere | Passaggi |
| C87 | Bolle dei colori | "Di questo colore", ma l'esempio mostra due forme (stella e quadrato blu): può sembrare che conti la forma | BUBBLES-0001 | Media | Esempio con una macchia di colore | C87.png |
| C88 | Dashboard · home specialista (1280×800, tablet orizzontale) | Date tagliate con "…" e attaccate alla colonna vicina, titolo «للمراجعة» spezzato; nelle schede dei bambini l'ultima sincronizzazione è tagliata. Anche in inglese le date si toccano | Entra come specialista | Media | Data breve, colonne più larghe | C88.png |
| C89 | App · accesso | Il tasto Invio dalla password non fa nulla (3 volte su 3). Nella dashboard funziona | /sign-in, scrivi, premi Invio | Bassa | Inviare il modulo anche dalla tastiera | Passaggi |
| C90 | App · primo ingresso specialista | "Inserisci il codice dello specialista", ma nessuno l'ha mai scelto. Solo dopo 4 cifre qualsiasi l'app spiega che va creato | Entra con l'account specialista di prova | Media | Al primo ingresso dire subito "scegli un codice" | C90.png |
| C91 | Giochi con i cesti, telefono | Le etichette stanno sopra le colline e le piante: si leggono male | SORT_ROOMS-0201, SORT_TRANSPORT-0202 | Bassa | Etichetta dentro la carta | C91.png |
| C92 | Premi, telefono | Il pulsante «حديقتي» tocca il bordo alto dello schermo | Premi a 360×800 | Bassa | Spazio sopra il pulsante | C92.png |
| C93 | Genitore · attività a casa, utilità dei giochi | Figura del bambino nella pagina di Sara; in Progressi c'è la bambina | Area genitore → attività a casa | Bassa | Stessa figura ovunque | C93.png |
| C94 | Genitore · impostazioni | «شاشات سارة وألعابه … أجهزته»: maschile per una bambina | Impostazioni di Sara | Bassa | Frase neutra (`childComfortIntro` in `app_ar.arb`) | C72a.png |
| C95 | Memoria | Due giochi diversi (animali e forme) si chiamano entrambi «لعبة الذاكرة» / "Memory game" | Confronta MEMORY_ANIMAL-0001 e MEMORY_SHAPE-0001 | Bassa | Nomi diversi | Dati del gioco |
| C96 | Domestico o predatore? | Il gatto è l'esempio di "domestico", ma in un altro gioco è fra chi mangia carne: le due categorie si sovrappongono | CATEGORY_SORT-0101 e 0103 | Bassa · per lo specialista (D6) | "Vive con noi / vive nella natura" | Dati del gioco |
| C97 | Titoli arabo e inglese | «ماذا نفعل في الحمّام؟» (che cosa facciamo in bagno?) contro "What do we use to wash?"; il gioco chiede l'oggetto | OBJECT_FUNCTION-0201 | Bassa | Stesso significato | Dati del gioco |
| C98 | Genitore · consigli e utilità dei giochi | Dialetto egiziano («إزاي تساعدوا», «الحاجات اللي») accanto ad arabo standard nella stessa pagina | Area genitore → utilità dei giochi | Bassa · **domanda** | Scegliere un solo registro | Passaggi |
| C99 | Trova le differenze (0001) | Una forma mancante vicino a una che cambia colore sembra un oggetto spostato: difficile contare 3 differenze | SPOT_DIFFERENCE-0001 | Bassa | Allontanare le differenze | Passaggi |
| C100 | Oggi e mondi, telefono | L'ultima carta è tagliata di netto, sembra un errore più che un invito a scorrere (C09 risolto a metà) | "Oggi" a 360×800 | Bassa | Bordo sfumato o freccia | C100.png |
| C101 | Testo ingrandito | Con testo al 160% l'area genitore cresce bene; ingresso e schermi del bambino restano quasi uguali (limite 1,15 in `app.dart:185`) | Ingrandisci il testo e apri la home | Bassa · **domanda** | Confermare che il limite è voluto e scriverlo | Passaggi |
| C102 | Dashboard · lettore di schermo | `dir="rtl"` in `index.html` sposta le zone lette dal lettore di schermo rispetto ai pulsanti; togliendolo solo nella copia di prova tornano a posto | Attiva l'accessibilità e confronta le zone | Bassa | Togliere l'attributo, provare con un lettore vero | Passaggi |
| C103 | Giochi · telefono bloccato o altra app | Il gioco non reagisce quando l'app va in secondo piano: la voce potrebbe continuare | Da provare su un telefono | **Visto solo nel codice**, gravità da stabilire | Mettere in pausa da solo | – |

## 4. Mappa dei collegamenti

Sì = provato in questa sessione. "Server" = manca solo perché il server non è attivo (D7): non è un difetto.

| Funzione | Si apre da | Porta a | Funziona |
|---|---|---|---|
| Competenze / Genitore / Specialista | Scelta del percorso | Scelta bambino o bambina / area genitore / "presto disponibile" nella demo | Sì |
| Scelta bambino o bambina | Competenze | Gira il telefono → home | Sì, ma C74 e C75 |
| Allenamento di oggi | Home | Elenco di 5 giochi → scheda → gioco | Sì, senza prima voce (C66) |
| Mondi → (argomento) → gioco | Menu bambino | Gioco | Sì, con voce |
| Pausa, continua, esci | Gioco | Gioco / home | Sì, ma C68 |
| Aiuto | Gioco | 4 livelli | In parte (C78) |
| Fine gioco | Gioco | Stelle, "nuovo gioco", ritorno | Sì: 320 → 323 stelle in home e premi |
| Premi, giardino, traguardi, progressi | Menu bambino | Adesivi da mettere, mondi visitati | Sì |
| Impostazioni | Menu bambino | Somma per adulti; con risposta sbagliata cambia domanda | Sì |
| "Gioca ora" su un gioco | Genitore, "Oggi con…" | Dovrebbe aprire il gioco | **No** (C71) |
| Attività a casa, "fatto" | Area genitore | Settimana | Sì |
| Settimane passate, riassunto da copiare | Progressi | Settimana precedente, testo | Sì |
| Consigli, idee, utilità dei giochi | Area genitore | Pagine | Sì |
| Messaggi, notizie, appuntamenti, documenti, moduli | Contatto con il Centro | Invio, conferma, altro orario, modulo con domande obbligatorie | Sì con dati di prova. Documento vero: Server |
| Notifiche | Area genitore | Pagina giusta, anche per Youssef | Sì. Avvisi sul telefono: Server |
| Impostazioni del bambino | Area genitore | Dovrebbero cambiare i giochi | **No in prova** (C72) |
| Impostazioni generali: calma, contrasto, suono | Impostazioni | Tutta l'app | Sì |
| Consenso, accesso, ruoli | Accesso con account di prova | Consenso → percorso; "non ora" blocca il bambino; amministrazione → "usa la dashboard" | Sì, ma C89 e C90 |
| Dashboard: bambini, profilo, piano, risultati, rapporto | Menu specialista | Pagine | Sì |
| Assegna attività | Piano → biblioteca → «إسناد» | Torna al piano con l'attività salvata | Sì, solo 5 attività (C73) |
| Attività lontano dallo schermo | Piano | Pannello | Si apre; salvataggio non provato |
| Risposte alle famiglie, specialista | Contatto → Nour | Risposta inviata; l'avviso sul menu sparisce | Sì |
| Risposte alle famiglie, amministrazione | Contatto → motivo della lettura → Nour | Risposta inviata, visibile poi alla specialista | Sì |
| Annunci, appuntamenti, documenti, moduli | Contatto | Elenchi | Elenchi sì; creazione non provata |
| Utenti, bambini, rapporti, registro, conservazione | Menu amministrazione | Pagine | Si aprono; salvataggi non provati |
| Creazione di attività | Revisione contenuti | Modulo con lingua, immagini, difficoltà | Si apre; salvataggio non provato |

## 5. Difetti vecchi: come stanno

| N. | Stato visto oggi |
|---|---|
| C26 | **Sembra risolto**: la storia è fra i giochi, le pagine parlano, si arriva alla fine. In docs/23 è ancora "Aperto" |
| C09 | Risolto a metà: vedi C100 |
| C27 | Ancora in parte: molti giochi usano le stesse figure |
| C28 | Ancora presente: voci sintetiche |
| C45 | Ancora presente: consigli solo scritti |
| C46 | Ancora presente: "Oggi" sta sotto il menu sul telefono (si vede in C71a.png) |
| C60, C61, C62, C63, C65 | Ancora aperti nei documenti; non dipendono da questa prova |
| C64 | Nelle pagine aperte non ho visto codici al posto dei nomi |
| C05, C06, C07, C10, C11, C12, C25, C40, C41, C42 (testo), C43 | Funzioni presenti |
| C20, C24, C44 | **Non verificato**: adattamento della difficoltà, movimento del personaggio, promemoria su telefono |

## 6. Voci da ascoltare (la pronuncia non si può giudicare da qui)

Controllato: ogni istruzione apre il file giusto secondo i dati, nessun file manca, uscendo la voce si ferma. **Non controllato**: se la voce dice davvero le parole scritte. Da ascoltare per primi, in arabo e in inglese:

1. Istruzioni al femminile (clip che finiscono in `_girl`), in particolare «فرقعي», «رتّبي», «ضعي».
2. "Bravo" e "riprova" (3 e 2 frasi): si sentono a ogni risposta; una clip è tagliata a mano (C01, C28).
3. Emozioni, bambino e bambina: «غاضبة», «خائفة», «متفاجئ».
4. Parole simili o difficili: «منقار», «الريشة», cibi di «طعام أسمعه», oggetti di casa.
5. Storia "Il picnic": 4 pagine e 2 domande.
6. Domande delle situazioni sociali e degli oggetti (elettrodomestici, bagno).

## 7. Che cosa ho provato e che cosa no

**Come**: app e dashboard aperte nel browser con dati inventati, usate con tocchi e trascinamenti. L'app non si compila per il web così com'è (archivio cifrato): in una copia fuori dal repository ho sostituito solo quella parte con una memoria temporanea.

**Provato**
- 117 giochi aperti in inglese (nessun errore, istruzione giusta). In arabo tutti i 28 tipi presenti nell'app: 27 con almeno una partita arrivata alla fine o a una risposta giusta; "guarda e ripeti" provato ma non risolto.
- La versione più difficile di ogni tipo: finita quasi sempre; il puzzle 0002 e "segui la linea" 0005 solo in parte (limite del mio programma, non un difetto accertato).
- Percorsi completi di bambino, genitore, specialista e amministrazione, indicati nella mappa.
- Schermi principali in arabo e in inglese sulle 5 misure, distribuiti fra le lingue: **non** ogni schermo in ogni combinazione. Calma e contrasto alto in arabo sul telefono; testo al 160% sul telefono in due lingue.
- Immagini golden: a campione (circa 55 su 1033), non tutte. Nessun taglio nuovo; gli schermi del bambino "senza rete" e "serve un adulto" sono molto spogli.

**Non provato**
- Telefono o tablet vero, suono reale, velocità, blocco schermo, lettore di schermo vero.
- Server, sincronizzazione, notifiche sul telefono, pubblicazione dei contenuti (D7).
- Dati dopo aver chiuso e riaperto l'app: nella copia di prova la memoria è temporanea.
- Lavoro della specialista nell'app dopo il codice, inviti, promemoria.
- Salvataggi della dashboard segnati "non provato" nella mappa.
- La suite di test del repository non è stata eseguita.

## 8. Proposta di lavori, a gruppi

OK dell'utente ricevuto il 2026-12-23 per tutti i gruppi (capitolo 9). Le voci non sono ancora nel backlog: questa PR contiene solo documento e schermate.

| Gruppo | Contenuto | Difetti | Perché insieme |
|---|---|---|---|
| **A – L'inizio del gioco** | Prima voce, pausa, sequenza dopo la voce, pausa automatica | C66, C68, C70, C103 | Stesso comando delle voci |
| **B – Risposte giuste e domande chiare** | Ordini della frase, figure ambigue, regola detta a voce, categorie, lavarsi le mani | C69, C79, C80, C81, C82, C87, C96, C97 | Contenuti; servono nuove voci e l'occhio di uno specialista |
| **C – Promesse al genitore** | "Gioca ora", impostazioni del bambino, bambina o bambino dal profilo | C71, C72, C74, C75, C93, C94 | Stesso dato: quale bambino sta giocando |
| **D – Gesti, aiuti e risposta visiva** | Labirinto da trascinare, pezzo che entra, aiuti utili, errore nel colorare | C67, C76, C78, C86, C99 | Motori dei giochi |
| **E – Leggibilità sul telefono** | Testi e figure piccole, etichette, immagini delle carte, bordi | C77, C83, C84, C85, C91, C92, C95, C100 | Aspetto; servono schermate |
| **F – Specialista e dashboard** | Biblioteca, tabella tagliata, primo codice, Invio, lettore di schermo | C73, C88, C89, C90, C102 | Area del Centro |

Ordine consigliato: A, B, C, D, E, F.

**Domande per l'utente** (risposte nel capitolo 9)
- D66 – Ora che la scelta esiste, la home deve mostrare la bambina e un saluto al femminile? E la scelta va saltata quando il bambino è già noto? (C74, C75)
- Consigli ai genitori: dialetto egiziano o arabo standard? (C98)
- Il limite al testo ingrandito negli schermi del bambino è voluto? (C101)

## 9. Risposte dell'utente (2026-12-23, domande interattive, parola per parola)

| Domanda | Risposta |
|---|---|
| Quali gruppi correggere per primi? | "A – Inizio gioco (Recommended)", "B – Risposte giuste (Recommended)", "C – Promesse al genitore", "D, E, F – Il resto" |
| Home quando si sceglie "bambina" (D66; C74, C75) | "Tutto al femminile (Recommended)": figura della bambina e «يا بطلة»; la domanda si salta se il bambino è già scelto dal genitore |
| Consigli ai genitori: dialetto o arabo standard (C98) | "Arabo standard semplice (Recommended)": uguale al resto dell'app |

Ancora senza risposta: il limite al testo ingrandito negli schermi del bambino (C101).
Da riportare in `BACKLOG.md`, `DECISIONS.md` e `USER_INPUT.md` in un lavoro separato.
