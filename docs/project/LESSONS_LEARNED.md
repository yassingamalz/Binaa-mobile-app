# Lezioni imparate – Benaa (Batch 01–07 + APK di test)

Aggiornato: 2026-12-19. Solo fatti accaduti nel progetto; le proposte sono marcate **[Suggestion]**.

## 1. Git e disciplina del repository

| # | Cosa è successo | Effetto | Lezione / azione |
|---|---|---|---|
| L1 | Batch 03: le cancellazioni BK-029 messe in stage da un subagente sono finite nel commit docs `c2871a0` (da solo non compila; `1d598ed` lo sistema). | Regola "cancellazioni in commit separato" violata. Storia non riscritta. | `git add <file> && git commit` committa tutto lo stage. Da allora: `git commit -- <percorsi>` sempre. |
| L2 | Batch 07: la cancellazione di `locale_scope.dart` è finita nel commit `42ab3c1` insieme ad altre modifiche. | Stessa regola violata una seconda volta, pur con `git commit -- <percorsi>`. | Il comando non basta se il percorso cancellato è tra quelli passati. **[Suggestion]** Prima di ogni commit: `git status --short \| grep '^ D\|^D'` e, se ci sono cancellazioni, commit dedicato. |
| L3 | Batch 06: un riavvio del container ha interrotto un subagente a metà. | Lavoro recuperato con `WIP: recovered changes` (`83cb578`) e completato da un nuovo subagente. | La regola "`git status` all'inizio, WIP se sporco" funziona. **[Suggestion]** Subagenti lunghi: commit intermedi per task. |

## 2. Subagenti e orchestrazione

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L4 | I subagenti hanno toccato lo stage git condiviso (L1). | Nel brief: "non fare commit e non toccare lo stage"; commit solo dall'orchestratore. |
| L5 | Parallelo max 3 su percorsi separati: nessun conflitto di file nei Batch 04–07. | Mantenere la regola dei percorsi posseduti. |

## 3. Coerenza tra documenti e codice

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L6 | `docs/12` usava la tabella `events` e `ingest_events` come security invoker; lo schema BK-020 dice `result_events` e security definer. | Dopo ogni doc tecnico, confronto incrociato con migrazioni/schema prima del commit. |
| L7 | `ReviewStatus` nei modelli mancava di `published` e `changes_requested` presenti nel database; trovato da un nuovo test di parità (fix `9adfc44`). | I test di parità enum ↔ database trovano bug reali: tenerli in CI. |
| L8 | `docs/11` e le migrazioni BK-036 divergevano in alcuni punti. | Regola scritta: in caso di differenza vincono le migrazioni; nota nel doc. |

## 4. UI, schermate e approvazione

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L9 | BK-033: "Troppo diverso" dai riferimenti + richiesta RTL completo → BK-034. BK-034: spazi, sovrapposizioni, toggle lingua → BK-095. | Tre giri sulla stessa schermata. Misurare proporzioni sui riferimenti e testare sovrapposizioni/centratura **prima** della consegna (introdotto in BK-095: 93 test di layout). |
| L10 | Regola dell'utente (2026-12-06): gli screenshot approvano solo la parte visiva; l'approvazione finale delle schermate avviene solo provando su telefono. | Ogni item UI richiede anche una build installabile (APK) per chiudersi `Done`. |
| L11 | Due nuovi controlli in Batch 07 hanno trovato testi tagliati da limiti di righe. | I test automatici di overflow/taglio vanno su tutte le lingue e tutti i device della matrice. |

## 5. Asset e immagini

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L12 | Pulizia hero: il primo riempimento ha copiato il verde della pianta nel cielo; rifatto con fit di gradiente ai minimi quadrati. | Controllare sempre a occhio il risultato di un ritocco automatico prima di integrarlo. |
| L13 | Copie dei riferimenti fallite per glob sbagliati. | Usare i nomi reali dei file (`ls`) invece di pattern presunti. |

## 6. Ambiente e strumenti

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L14 | `initdb` di PostgreSQL falliva per permessi nello scratchpad e in `/home/postgres`. | Usare `/var/tmp/pgbenaa` di proprietà dell'utente postgres. |
| L15 | Prima SQL BK-020 falliva per tabelle mancanti; corretto, poi 0 errori e smoke test RLS. | Eseguire sempre l'SQL su PostgreSQL locale, non solo rileggerlo. |
| L16 | APK: Android SDK assente; installato in `/home/user/android-sdk`. Primo build fallito per HTTP 429 da Maven Central; riuscito al retry. | Errori di rete 429 ⇒ retry con attesa prima di cambiare configurazione. Il container è effimero: l'SDK va reinstallato in una nuova sessione. **[Suggestion]** salvarlo in uno script di setup dell'ambiente. |
| L17 | Non verificati finora: Supabase reale, CI su GitHub, build iOS, app su telefono vero. | Scriverlo sempre nel report; mai dichiarare un controllo non eseguito. |

## 7. Project management

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L18 | Domande all'utente come scelte selezionabili: risposte rapide e registrate parola per parola in DECISIONS.md (D1–D52). | Continuare così. |
| L19 | Numerazione roadmap e batch sfalsata di uno (roadmap "Batch 07" = prossimo Batch 08). | **[Suggestion]** Allineare la numerazione in `docs/15` o aggiungere una tabella di corrispondenza. |
| L20 | Decisioni aperte che bloccano parti di lavoro: D6, D7, D21, D30, D31 (es. flavors nativi e ID app → D21; error reporting → D31). | Lavorare su **[Assumption – pending Dx]** e ricordarle in ogni report. |

## 8. Test su telefono (2026-12-06)

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L21 | Primo test dell'APK: barra delle notifiche visibile in orizzontale nelle schermate bambino; home giudicata "troppi contenuti messi insieme". Nessuno dei due problemi era visibile negli screenshot/golden. | Gli screenshot non mostrano barre di sistema né la percezione d'insieme su un vero telefono: testare l'APK presto, non solo a fine lavoro. Fix: BK-098 (schermo intero); rifacimento: BK-099 con nuovi riferimenti ChatGPT (AR-010 – AR-012). |
| L22 | Tre giri di rifinitura (BK-033 → BK-034 → BK-095) su una home con troppi elementi. | Decidere prima **cosa** sta in una schermata (contenuti minimi), poi rifinire spazi e stile. |

## 9. Voci generate (2026-12-08)

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L23 | Le istruzioni di tono nel testo ("Say excitedly…") venivano a volte lette dalla voce; i modelli vocali Gemini della chiave rifiutano l'istruzione separata. Il primo controllo con trascrizione non ha visto "Say excitedly" all'inizio della clip inglese: l'ha sentito l'utente. | Generare senza prefisso quando possibile; controllare ogni clip con una trascrizione parola per parola con i tempi ("every single word, including quiet words at the start"); l'ultimo controllo resta l'ascolto dell'utente. |
| L24 | Domande lasciate come testo in fondo alla risposta. | Regola D65: domande in un artefatto o come domande interattive (CLAUDE.md §11). |
| L25 | APK 2026-12-08: Maven Central answered 429 through the proxy for over an hour; Gradle then cached "not found" for files that exist. | With the user's OK (2026-12-08, "Use the mirror (Recommended)"): Gradle init script in `~/.gradle/init.d/mirror.gradle` (outside the repo) pointing to Google's mirror of Maven Central, plus `--refresh-dependencies` once. |
| L26 | 2026-12-08: the first mirror script added repositories in `allprojects` ("prefer settings repositories" error); the plugin portal redirects to Maven Central too. | Script now swaps the Maven Central URL in place and puts the mirror first in pluginManagement and buildscript, keeping `gradlePluginPortal()`. User rule (interactive answer, verbatim): "Remember always to use thr mirror". |
| L27 | 2026-12-09: a question that reopened an approved choice (welcome buttons V3) was answered "Icons like the ref (Recommended)", but the user did not mean to change the approved screen; APK files were named «benaa-…» although the app is «Binaa» (D60). | Do not reopen an approved choice through a general rule; if a reference differs from an approved screen, keep the approved one and only mention it. Name every file the user sees «binaa-…»; «benaa» stays only in code names until BK-112. |
| L28 | 2026-12-09: in a new container the mirror init script was written again; adding the mirror to `pluginManagement` removed Gradle's implicit plugin portal, so Flutter's own Gradle plugin build could not find `kotlin-dsl` (BUILD FAILED in 30 s). | The script now adds `gradlePluginPortal()` and `google()` back after the mirror once the settings are read; the APK then built in about 5 minutes. Keep this script with the SDK setup of every new session. |

## 10. Immagini generate con Codex CLI (2026-12-19)

Procedura: `design/asset-generation-codex.md`. Claude prepara il prompt, Codex genera con l'abbonamento ChatGPT, Claude controlla ogni file prima di integrarlo.

| # | Cosa è successo | Lezione / azione |
|---|---|---|
| L29 | `codex login status` diceva "Logged in using ChatGPT", ma il login salvato (luglio) era scaduto: la prima generazione è fallita con "access token could not be refreshed". | Lo stato non basta: prima di generare fare una chiamata reale (`codex exec "Reply OK."`). Lo fa `tool/assets/codex_generate.ps1`. |
| L30 | Il primo `codex login` dal browser si è chiuso da solo con l'account già aperto nel browser, che era un account Free. | Usare sempre `codex login --device-auth`: link + codice, e l'utente sceglie l'account. |
| L31 | Con il piano Free Codex CLI funziona, ma lo strumento `image_gen` non c'è (provato con tre modelli, con e senza config utente). | Serve ChatGPT Plus o superiore. Controllare `chatgpt_plan_type` nel token di `~/.codex/auth.json` prima di generare (lo fa lo script). |
| L32 | Dopo l'attivazione di Plus il token salvato diceva ancora "free". | Dopo un cambio di piano: `codex logout` e nuovo `codex login --device-auth`. |
| L33 | Alla domanda "hai uno strumento per generare immagini?" Codex ha risposto "YES imagegen", ma era il nome della skill, non lo strumento. | Non fidarsi della risposta: leggere il log della generazione vera o chiedere del "callable tool, not a skill". |
| L34 | Senza lo strumento, Codex propone uno script di riserva che usa una chiave API a pagamento. | Il prompt vieta fallback, script e disegno con codice; `OPENAI_API_KEY` mai impostata. Regola dell'utente: niente API a pagamento. |
| L35 | `image_gen` produce 1254 × 1254; Codex ha ridimensionato a 1024 × 1024 solo perché il prompt lo chiedeva. | Chiedere sempre la dimensione finale nel prompt e verificarla sul file. |
| L36 | apple_red: dentro l'oggetto alfa 252 (non 255) e puntini rossi quasi trasparenti sul bordo, visibili solo su fondo scuro. | Controllo con anteprima su bianco e su scuro; pulizia come `clean_ar018.py` (alfa < 16 → 0, ≥ 240 → 255) con `check_asset.ps1 -Clean`. |
| L37 | In ASSET_REQUESTS le icone dei mondi sono indicate in `assets/illustrations/worlds/`, ma stanno in `apps/benaa_app/assets/illustrations/worlds/`. | Scrivere nelle richieste il percorso completo dalla radice del repository. |
| L38 | Il terminale integrato dell'app Claude non riusciva ad avviare `codex login` (riga lasciata a metà). | Avviare il login in background e leggere link e codice dal log. |
| L39 | Pillow non è installato su questo PC Windows. | I controlli automatici (`check_asset.ps1`) usano .NET System.Drawing, già presente in Windows. |
| L40 | AR-028: ogni immagine esce con un'inquadratura diversa (margini dal 2% al 24%; banana sotto l'8%), quindi le 12 icone affiancate avevano dimensioni diverse. | Non rigenerare per i margini: `check_asset.ps1 -Reframe 10` ritaglia il soggetto, lo centra e lo porta al 10% di margine. Tutte le icone di un set hanno così la stessa dimensione visiva. |
| L41 | AR-028: la prima mucca aveva macchie e muso rosa (colori armonizzati con la palette) e sembrava un maialino. | Quando un colore è ciò che fa riconoscere l'oggetto (macchie bianche e nere della mucca), scriverlo nel soggetto del prompt. Rifatta una volta, poi corretta. |
| L42 | 2026-12-19: for BK-058 the first plan was to use the drawn shapes, while the user wanted the animals of the reference; the user asked to make it a rule (verbatim): "dobbiamo mettere anche per il futturo come lezione di generare aqulaisi cosa che voglaimo con cli di codex". | Every image or asset the project needs (illustrations, objects, characters, backgrounds, rewards) is generated with Codex CLI following `design/asset-generation-codex.md` (D73), with Claude checking each file and the user approving the first image of each family. The user is no longer asked to make images by hand in ChatGPT; a placeholder is only a temporary state while the generation runs. |
| L43 | 2026-12-22: the user heard the style instruction in "bravo". The clips were from before L23; the later round fixed only new clips, nobody checked the old ones. | When a defect in generated files is found, check every file made with the same method. The guard is automatic: `bk126_voice_clips_test.dart` compares the length of a clip with its text. |
| L44 | 2026-12-22: 19 finished games were in the app but no child could reach them, because the list of offered games was never extended. | A game is done when a child can open it from the app. Each new activity is added to the list or its reason for staying out is written in the backlog. |
| L45 | 2026-12-22: agents working in parallel broke lists of each other: three new game types had no name in the dashboard, two requirements got the same number. | After each merge run all suites, not only those of the merged part, and search for duplicate IDs. New work that adds a game type names the dashboard files in its brief. |
| L46 | 2026-12-23: to keep a test green the orchestrator asked an agent to put games into other skills and to drop some; the skill label is what the specialist reads. | A limit that comes from a test is questioned first. Content and skill labels are never bent to fit a test. |
