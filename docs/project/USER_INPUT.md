# User input log

Key statements from the user, word for word, with date. Never edited; new entries are appended.

## 2026-12-06 – Core principle: reusable game engines; center monitors play at home
> وأهم حاجة في المشروع من وجهة نظري هي بناء Game Engine قابل لإعادة الاستخدام. بدل ما نبرمج 500 لعبة منفصلة، نبرمج حوالي 25 محرك ألعاب، ونستخدمهم لإنتاج آلاف التدريبات المختلفة حسب المهارة والمستوى والخطة الفردية لكل طفل
> don't forget this part here, and that maybe for a kid that we have assigned some kind of games, he played it on the phone, and no, we from cancel, no, I mean we from the center we can control his statistics of the games and of this plane.

Interpretation (to be confirmed by the user):
1. The reusable game engine framework is the most important part of the project: about 25 engines generate thousands of exercises by skill, level and each child's individual plan.
2. A child plays assigned activities on a phone (e.g. at home); the center (specialists) can see and manage that child's game statistics and plan progress from the dashboard.

Applied to: BK-009, BK-013, BK-017, BK-021, BK-023 (acceptance criteria); D4 (offline/sync affects when the center sees home results).

## 2026-12-06 – Confirmation of "control"
Question: "Control" here means the center sees each child's stats and progress and can change the plan and the assigned activities. Is that right?
> Yes i conferm

The interpretation in the previous entry is confirmed.

## 2026-12-06 – Assessments and play without diagnosis (see D19)
> Bk009 corretto
> Il bambino cmq non avendo diagnosi fatte da noi può giocare lo stesso avendo solo per noi suggerimenti quando accendiamo al suo profilo

## 2026-12-06 – ChatGPT PRD supplied as input
> Ti ho messo anche le screen come ChatGPT ha suggerito, potrebbe essere una buona o brutta cosa, vedi tu, comunque questo qua è il suo suggerimento.

File saved verbatim: `docs/source/Benaa_Unified_Platform_PRD_v0.1.md` (status in the file: "proposal for critical review – not approved for implementation"). Input only; it does not replace user decisions.

## 2026-12-06 – Assets AR-003 – AR-006 delivered
17 images sent without text (one duplicate: boy avatar twice). Mapped to AR-003 (hero), AR-004 (4 poses), AR-005 (9 world icons), AR-006 (2 decorations). Logo AR-001 not included.

## 2026-12-06 – Batch 04 review
> BK-033: Vanno bene ora per testare ma devono essere modificate per avvicinare al ref + il deve essere rrl menu deve andare a destra rovicare il tutto
> BK-019: Approvato · Cifre: Occidentali 123 · Slogan EN: We build together
> Fedeltà (BK-034): Proporzioni e spazi, Icone e dettagli, Bambino più grande, Colori pastello delle tessere · RTL: Sì, tutto specchiato

## 2026-12-06 – Batch 05 review
> BK-034: Le spazi i testi non sono brn centralizzate si sovrappongono le dhape a volte i titoli il pulsante toggle Lingua, sistemi un attimo
> Gate G1: Approvo in 2 parti (Recommended) · Audio EN: Dipende dalla lingua rdelle impostazioni · Assegnare: Pubblicata (Recommended)

## 2026-12-06 – Open decisions answered
> D50: Decido dopo il pilota (Recommended) · D51: Nessuna (Recommended) · D52: A: per fasi (Recommended) · D39: Accetto (Recommended)
> D40: Qualsiasi specialista del bambino (Recommended) · D41: Scelta da elenco (Recommended) · D42: Sul server (Recommended)

## 2026-12-06 – Batch 06 review
> BK-095: Lo guardo dopo · Card telefono: Bambino piccolo (Recommended)

## 2026-12-06 – Batch 07 review
> BK-039/BK-096: Le schermate li approvo solo provandolo dal telefono qui approvo la parte visiva ui solo
> Motivi admin (D41): Va bene · Regole PIN (D42): Va bene
Rule from now on: screens get final approval only after the user tests them on a phone; screenshots approve the visual UI only.

## 2026-12-06 – Phone test and BK-101 review
> Phone test: bruttissimo il fatto che non si nasconde la notifica quando si gira il telefono [...] l'applicativo secondo me è troppo brutto dal punto di vista di tanti contenuti messi insieme. Secondo me dobbiamo rifare delle schermate con ChatGPT, così hai il reference visivo e lo chiediamo poi.
> BK-101: Le schermate sono buffer, devono matchare un attimo quello che avevamo pensato nel riferimento. Quindi stoppa un attimo perché dobbiamo rifare le schermate. Non stoppi quello che gira già, e per le nuove modifiche dobbiamo avere soltanto il file delle modifiche, non tutto, proprio solo la parte della modifica.
Rules from now on:
- Screen work is paused until the user sends the new references; screens must match the reference.
- Packages contain only the files of the new modification (no full-repo zip), split into parts of at most 30 MB.

## 2026-12-06 – Screen rules, inventory, splash, portrait entry
> dobbiamo definire delle regole generali per le schermate. Le schermate devono essere playful [...] molto vivaci. [...] dobbiamo avere lo scheletro del colore proprio di tutto [...] ma devono comunque corrispondere allo stile dell'app. [...] Dobbiamo iniziare da lì, è proprio da zero. [...] adesso definiamo anche tutte le schermate che dobbiamo fare, e queste decisioni, queste informazioni le dobbiamo mettere anche sul repository [...] Dobbiamo tornare anche un attimo indietro per fare lo splash screen, che deve essere anche essa vivace. Il fatto che quando si iniziano i giochi si passa subito allo schermata orizzontale, secondo me è sbagliato. Il verticale deve entrare, start now [...] Lì si inizia solo a ruotare la schermata.
> Answers: Rotazione "Sì, così (Recommended)" · Nome giochi "تنمية المهارات / Skill Building" · Nome genitori "ولي الأمر / Parent" · Da zero "Dipende dalla scteen che facciamo e la logica"
Written into: docs/21-screen-guidelines.md, docs/22-screen-inventory.md, D53–D55, BK-102–BK-104, AR-014–AR-016.

## 2026-12-07 – BK-103 review and picker card shape
> Ma perché le dimensioni sono sempre diverse? Perché non segui il reference come ti mandato?
> Allora, le nostre schermate sembrano che hanno tanta negative spaces. Il dimensionamento deve allargare un attimo le nostre cose. [...] dobbiamo avere pulsanti che vanno con il resto dell'app, non proprio del riferimento. [...] Le card, per non avere una card così tolta a metà, possono essere swapped, no, scorrevole, quindi da fare swapping.
> Card picker: "Card larghe come reference (Recommended)"
> No, le card devono essere le due che erano nel riferimento, poi si scorre verso destra o sinistra, swap, e si trova l'altra, e poi uno spazio sotto per un'altra card.
> Conferma layout: "Sì, così" (pagina 1 = due card del riferimento; pagina 2 = الأخصائي + spazio per una card futura; pallini)
Written into: docs/21 R5–R7, BK-103.

## 2026-12-08 – Cards with the picture going out of the card, APK mirror, next order
> Vorrei avere anche le card, le schede con gli asset che sono dentro, che escono leggermente dalla card come riferimenti. Dobbiamo farli.
> Ma non dovrebbe essere per tutte le carte, solo le carte in cui il riferimento ha questo effetto qua.
> Answers: APK mirror "Remember always to use thr mirror" · Next order "BK-101 → BK-110 → voices (Recommended)" · C01 card "Screen should be look like the reference"
Written into: BK-099, LESSONS_LEARNED L26, CHANGELOG.

## 2026-12-09 – BK-099 / BK-101 approval, AR-020
> Answers: BK-099 "Not tested yet" · AR-020 "Close AR-020 (Recommended)" · BK-101 "Not tested yet"
Written into: BACKLOG BK-099, BK-101; ASSET_REQUESTS AR-020.

## 2026-12-09 – Same style as the references everywhere
> Fonts and icons and spaces should also be, and sizes should be also like the reference.
> This is for the whole application, at least for giving the same style.
> Answers: font "Cairo 800 (Recommended)" · rail "B, bigger like ref (Recommended)" · icons "Purple, bigger (Recommended)" · scope "Tokens first, then all (Recommended)"
Written into: D69, BK-113.

## 2026-12-09 – BK-113 follow-up
> Answers: welcome buttons "Icons like the ref (Recommended)" · picker "For what already approved keep it" · BK-113 "Not tested yet"
Written into: BK-113, CHANGELOG.

## 2026-12-09 – Welcome icons and the name
> Why did you regenerate it with icons on the welcome screen? Buttons and why did you call it benna again?
> Answer: welcome buttons "Text only, like before (V3)"
Written into: BK-113, CHANGELOG, LESSONS_LEARNED L27; APK files renamed «binaa-…».

## 2026-12-19 – Local setup on the user's PC, next block, goldens, voices, work as PR
> Answers: next block "BK-058 memory cards (Recommended),Skills world → games" · goldens on Windows "Linux CI is the reference (Recommended)" · voices (GEMINI_API_KEY not set) "Later" · phone test "emualtor in piu aspetta che il repo si agginra cosi ongi immaigne che ti srrve o asset lo prendiamo da cli chatgpt"
> Repo updated, go
> devi lavoroare come pr

Interpretation: emulator for now; images and assets come from the ChatGPT/Codex CLI procedure (D73). New work goes on a branch from main and reaches main through a pull request.
Written into: BK-058, BK-064, CHANGELOG; branch `binaa/bk-058-064-memory-skills-world`.

## 2026-12-19 – Memory game images and Codex as the rule for every asset
> Answer: memory game images "New animals via Codex"
> stati utilizzando chatgpt cli per le foto? vedi che un'altra sessione ha fatto anche delel cose che hai su main ora come pr con merge
> dobbiamo mettere anche per il futturo come lezione di generare aqulaisi cosa che voglaimo con cli di codex

Written into: LESSONS_LEARNED L42, ASSET_REQUESTS AR-029, BK-058.

## 2026-12-19 – Parallel sessions: BK-114 and BK-053 (interactive questions, D65)
> BK-114: PostgreSQL version "17 (Recommended)" · backend job image "Sì, allinea (Recommended)" · Supabase CLI "Fissa a 3.7.0 (Recommended)"
> BK-053: validator language and location "Python in tool/content (Recommended)" · missing referenced image "Error (Recommended)"

Written into: BK-114, BK-053, BK-115, D74, D75, D76.

## 2026-12-19 – gh and main
> già fatto il gh
> sistemi main e dammi il commando per inizare la prossiama sessione ora che abbaimo chatgtp a desopoisine

Interpretation: open PR #5 with gh; bring main in order by merging the finished PRs (#3 BK-114, #4 BK-053, then #5 once green) and recording their tracking lines; then give the prompt for the next session, which generates its images with Codex CLI (D73).
Written into: BACKLOG, DECISIONS, CHANGELOG.

## 2026-12-19 – Next block BK-083 and BK-064 open questions (interactive questions, D65)
> Answers: block "BK-083 emozioni (Recommended)" · emotions "6 emozioni" · faces "Bambino e bambina" · game mode "Parola → volto (Recommended)"
> Answers: sixth emotion "Calmo (Recommended)" · girl "Coetanea, codini (Recommended)" · BK-064 "fatto oggi" check "Sì, spunta leggera (Recommended)" · after a game "Al mondo (Recommended)"
> Answers: BK-064 empty state «لا توجد ألعاب هنا الآن» / «عوالم أخرى» "Sì, va bene (Recommended)" · go "Sì, procedi (Recommended)"

Interpretation: BK-083 on branch `binaa/bk-083-emotions` with the six emotions happy, sad, angry, scared, surprised, calm, each on the boy and on a girl of the same age with two pigtails (12 faces, AR-030, Codex CLI, D73); first face (boy, happy) shown for approval before the other eleven. Demo mode word → face. BK-064 in the same PR: a light check on the world's cards for activities played today; return to the world after a game and the empty-state text stay as they are.
Written into: BK-083, BK-064, AR-030, CHANGELOG.

## 2026-12-19 – AR-030 first face and the girl (interactive questions, D65)
> Answers: first face (boy, happy) "OK, procedi (Recommended)" · girl "Quella già nell'app (Recommended)"

Interpretation: the other eleven faces follow the approved boy face; the girl is the one already in the app (`girl_avatar.png`: curly hair in two puffs with orange hair ties, pink hoodie, purple backpack), which also fits the earlier answer "Coetanea, codini".
Written into: AR-030, design/asset-style.md (<GIRL>).

## 2026-12-19 – BK-083 face size
> Answer: "Yes, bigger faces"

Interpretation: the faces in the BK-083 answer cards were about 59% of the card (card margin + the 10% padding of the AR-030 pictures); now the picture fills 92% of the card (face about 74%). Card size unchanged (D61). Only ENG.EMOTION_FACES changes.
Written into: BK-083, CHANGELOG.

## 2026-12-19 – Status review and the complete application
> Vorrei capire rispetto al piano originale a che punto si trova il progetto, cosa che è stato completato, cosa che manca, cosa dovrebbe essere corretto.
> Sì, puoi preparare il piano e poi andare in parallelo su uno delle prossime git utilizzando le stesse indicazioni che sta facendo l'altra sessione, cioè per qualsiasi immagine o testo di natura molto fluida nel linguaggio parlato arabo, utilizzi codex che ce l'hai a disposizione. Per il resto lo fai tu. Vorrei chiudere l'applicativo, non solo le MVP, a breve, quindi vai un po' spedito. Puoi anche utilizzare diversi agent per lavorare su n cosa per chiudere una parte del progetto completamente e testarlo in autonomia, giustamente.

Interpretation: the goal is now the complete application (waves A, B, C in PLAN.md), not only the MVP; parallel tracks with agents in separate worktrees and PRs; images and spoken Egyptian Arabic text through Codex CLI, the rest by Claude; each track tests its own work.
Written into: PLAN.md, TIMELINE.md, CLAUDE.md (sections 1 and 5), BACKLOG (BK-032, BK-034, BK-095 superseded), CHANGELOG.

## 2026-12-19 – Codex timer, merges and dashboard approval
> Metti un timer per recuperare con ChatGPT le images appena inizia, falli e inizi a fare il pull request una volta che hai avuto le image, se per caso ti servono.
> Provi ora che chatgpt risponde
> Answers (interactive questions, D65): merge "Unisci #8 e #10 (Recommended)" · dashboard screens "Approvate, ritocchi dopo"

Interpretation: Codex retried at 13:06 and used for the BK-051 Arabic review; PR #8 and PR #10 merged into main; BK-045–048 approved, later touch-ups go to a new backlog item.
Written into: BK-045–048, CHANGELOG.

## 2026-12-19 – Merge open PRs, approval only at the final test
> Unisci tutto se abbiamo qualcosa di aperto, ma l'approvazione lo faccio solo quando faccio il test finale.

Interpretation: Claude merges every open PR once its CI is green, without asking per PR; the user gives visual approvals only at the final test of the application, so items stay `Awaiting visual approval (final test)` and Claude does not ask for approval of each screen in between.
Written into: PLAN.md (how we work), CLAUDE.md section 6.

## 2026-12-19 – Next block: BK-083 follow-ups and BK-061 content (interactive questions, D65)
> Answers: PR #6 "Sì, mergiala ora (Recommended)" · block "Seguiti + BK-061 (Recommended)" · images "Vestiti (Recommended),Oggetti di casa (Recommended),Verdure e cibo,Veicoli" · activities "≥2 per motore, oggetti veri (Recommended)"

Interpretation: PR #6 merged into main (d7e39cb) with BK-083 and BK-064 still awaiting visual approval. New branch `binaa/bk-083-followups-bk-061-content` from main: the three BK-083 follow-ups (emotion chosen in the result event, test helper `currentAnswer`, real engine checks in the d71 test) and a first BK-061 slice: the shared picture bank CS-OBJECTS-01 with four new families generated with Codex CLI (clothes AR-031, home things AR-032, vegetables and food AR-033, vehicles AR-034, six each; first image of each family shown for approval) plus the AR-028 fruit and animals, and new demo activities so every engine has at least two. Voices stay "later".
Written into: BK-061, BK-083, AR-031 – AR-034, CHANGELOG.

## 2026-12-19 – AR-031 – AR-034 first images (interactive question, D65)
> Answer: first images (t-shirt, cup, carrot, car) "Rifai l'auto, poi procedi"

Interpretation: t-shirt, cup and carrot approved as the first image of their family; the car is generated again without the handle on the roof, then the other 20 pictures follow.
Written into: AR-031 – AR-034.

## 2026-12-19 – D77 and D78 (interactive questions, D65)
> Answers: D77 "Muta ora, streaming dopo (Recommended)" · D78 "Configurabile per centro"

Interpretation: the dashboard preview stays silent until the backend exists (D7), then streams audio from storage; the "new home results" window becomes a center setting (BK-118).
Written into: D77, D78, BK-118.

## 2026-12-21 – Next block: BK-056, BK-116, BK-117 (interactive questions, D65)
> Answers: block "BK-056 + BK-116 + BK-117 (Recommended)" · BK-056 sound "Parola parlata (Recommended)" · BK-117 format "WebP 512 px (Recommended)" · BK-116 "Esistente + 1 nuova (Recommended)"

Interpretation: one PR from main on `binaa/bk-056-116-117-sound-odd-webp` (worktree Binaa-next3): the sound–picture engine with spoken words (Egyptian Arabic and English), odd one out with different members of a kind on ACT-ODD_OBJECT-0001 plus one new activity, content pictures as 512 px WebP with the originals kept outside the app.
Written into: BK-056, BK-116, BK-117, CHANGELOG.

## 2026-12-21 – Continue without the PC
> I don't have the PC connected. Could you continue until we connect the PC or not?

Interpretation: the PC still answered the session's commands, so the work went on there.
Written into: no tracking change.

## 2026-12-21 – GEMINI_API_KEY for the BK-056 voices (interactive question, D65)
> Answer: "in una chat futura faremo tutte le voci"

Interpretation: no voices in this PR; BK-056 ships the engine, tests and goldens without a bundled activity; all voices (sound–picture words and the missing instructions) go to a later chat, new item BK-119, with the Codex text and the TTS script ready.
Written into: BK-056, BK-119, CHANGELOG.

## 2026-12-21 – Next block: close G3, wave C3 PR, logo (interactive questions, D65)
> Answers: block "Chiudere G3 (Recommended)" · wave C3 "Aprila tu" · AR-001 logo "Chiedo il file al Centro (Recommended)"

Interpretation: the start message of this session described an older main (BK-083 and the first BK-061 slice were already merged), so the block was chosen again from the current backlog. The orchestrator opens the PR for `binaa/wave-c3-engines` (BK-084, BK-085, BK-086, BK-094) and merges it with CI green; then one PR on `binaa/bk-060-115-052-g3` with BK-060, BK-115 and the BK-052 contract test suite. AR-001 stays open until the Center sends the original vector logo; Codex makes raster images only and is not used to redraw the Center's logo.
Written into: BACKLOG BK-084 – BK-086, BK-094, CHANGELOG, ASSET_REQUESTS AR-001.

## 2026-12-22 – D79 budget per activity (interactive question, D65)
> Answer: D79 "2 MB (Recommended)"

Interpretation: the validator keeps the limit of 2 MiB per activity (pictures and audio an activity downloads); it is no longer an assumption. PR #19 (wave C3) and PR #20 (G3) were merged with CI green before the question.
Written into: DECISIONS D79, BACKLOG BK-115, tool/content/validate.py, tool/content/README.md, CHANGELOG.

## 2026-12-22 – The full application: open decisions (interactive questions, D65)
> I don't want just a pilot application, but the full functionality application also.
> Answers: D7 "Free now, paid at launch (Recommended)" · D6 "Build now, name later (Recommended)" · D21 "com.binaacenter.mobile" · D30 "Private first, then public (Recommended)" · BK-030 "Center announcements,Parent–specialist messages,Appointments,Documents and forms" · BK-093 "Only our center"
> parents comunication for now leave it under build
> yes, start now and do the rename after PR 20 and look also from what comed from antoher chat

Interpretation: the goal is the complete application for one center. The four parts of BK-030 are its later scope; for now the parent home shows a "Soon" tile. Multi-center (BK-093) stays out. First the connections (internet permission, invitation links, sync status), then the rename BK-112 with the new application ID.
Written into: DECISIONS D6, D7, D21, D30, BACKLOG BK-030, BK-040, BK-051, BK-093, BK-112, BK-120, CHANGELOG.

## 2026-12-22 – Voices, stronger games, parents, critique
> Controlli un attimo le app perché le voci, soprattutto quando le dice che provi un'altra volta o bravo perché sia andata bene, secondo me è stata tolta in modo sbagliato perché si sente l'indicazione a Gemini. Sistemali. L'app secondo me è ancora scarso, deve essere ancora più forte, giochi diversi, giochi ancora più buoni, si gioca in modo costante, quello che per i parenti ad oggi è molto scarso. Fai che ChatGPT ti farebbe anche te una critica approfondita dell'app in modo tale che lo custodiamo quello che manca.

Interpretation: replace every clip that says the instruction and prevent it from coming back; more and more varied games that follow each other; a richer parent area ("parenti" read as parents); a critique kept in the repository. ChatGPT is on the user's PC, so its critique needs the user (prompt ready).
Written into: BACKLOG BK-126 – BK-136, docs/23-critica-app.md, docs/07, docs/08, CHANGELOG, TIMELINE, PLAN, LESSONS_LEARNED L43 – L44.

## 2026-12-22 – Complete everything with agents
> Le voci sono molto buoni lanci n agenti e gesticali x completare il tutto
> Answers (interactive questions): communication "Tutto il modulo" · how it went "Sì, risposte pronte (Recommended)" · delivery "PR e merge con CI verde (Recommended)"

Interpretation: the user heard the new voices and approves them. The open backlog items are built by subagents, at most three at a time, managed by the orchestrator. One PR to `main` (it includes #33 and #34), merged by Claude when CI is green.
Written into: DECISIONS D81, D82, BACKLOG BK-030, BK-124, BK-129 – BK-136.

## 2026-12-22 – New content topics for the backlog
> حُط في الbacklog إن إحنا محتاجين أكلات الحيوانات، طعام الحيوانات الأليفة، طعام الحيوانات الأليفة، طعام الحيوانات المفترسة، ومكان معيشة الحيوانات الأليفة ومكان معيشة الحيوانات المفترسة، والطيور وطعامها، والفرق بين الطيور والفرق بين الحيوانات، وأجزاء جسم الطيور وأجزاء جسم الحيوانات، وأجزاء المواصلات وأماكن سير المواصلات، العلاقات بين الأشياء اللي هي مصادر الأشياء، العلاقة بين الفرخة والبيضة، العلاقة بين البقرة واللبن، العلاقة بين النحلة والعسل، العلاقة بين الشاحن والموبايل، العلاقة بين الريموت والتلفزيون، العلاقة بين القلم والكراسة، أساء الأشياء ووظايفها، محتويات المنزل الوظايف بتاعت كل حاجة، الأجهزة الكهربائية من تصنيفها من الأجهزة اللي مش كهربائية، محتويات الحمام ووظايفها، محتويات المنزل، محتويات الحجرات، الحاجات دي موجودة في أوضة ايه، وكل حاجة ووظيفة الحاجة دي.

Interpretation: content topics to add to the backlog, not a request to build them now ("أساء الأشياء" read as "أسماء الأشياء", names of things).
Written into: BACKLOG BK-138 – BK-142.

## 2026-12-22 – Start of the new topics
> ابدأ في البنود دي بعد ما تخلص الشغل الحالي

Written into: BACKLOG BK-138 – BK-142 (start after the current wave).

## 2026-12-23 – Large worlds and answers to families (interactive questions, Arabic)
> عالم التفكير بقى فيه حوالي 45 لعبة … أقسمه لمواضيع بصور؟ → "أيوه، ابدأ دلوقتي (Recommended)"
> لو الأخصائي غايب، مين يرد على رسالة الأسرة؟ → "الإدارة ترد بنفسها"

Written into: BACKLOG BK-143, BK-144, DECISIONS D83.

## 2026-12-23 – Pictures with Codex CLI, one voice (interactive questions and chat, Arabic)
> بنكتس الارض غلط
> استخدم codex cli
> (first six pictures: sheep, hen, duck beak, fridge, lorry, kitchen) → "أكمل بنفس الشكل، ولكن في الحاجات اللي ليها شكل ستاندرد زي التلاجة وكده خلينا قريبين من الشكل بتاعها علشان الطفل ميبقاش مش قادر يحدد."
> (which recording of the sweeping sentence) → "3: بننضّف الأرض بإيه؟"

Written into: BACKLOG BK-134, ASSET_REQUESTS AR-039, AR-040, design/asset-style.md section 5.

## 2026-12-23 – Independent critique (interactive questions and chat, Italian)
> Quali gruppi di difetti vuoi correggere per primi? → "A – Inizio gioco (Recommended)", "B – Risposte giuste (Recommended)", "C – Promesse al genitore", "D, E, F – Il resto"
> Quando si sceglie "bambina", la home mostra ancora il bambino … → "Tutto al femminile (Recommended)"
> I consigli ai genitori mescolano dialetto egiziano e arabo standard → "Arabo standard semplice (Recommended)"
> (merge PR 40, write the backlog, start with group A?) → "Procedi"

Written into: BACKLOG BK-145 – BK-150, DECISIONS D66, D84, D85 (open).
