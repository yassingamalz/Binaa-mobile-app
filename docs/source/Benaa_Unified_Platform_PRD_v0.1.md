# BENAA | بناء — Unified Center Platform
## Product requirements, screen architecture and evaluation brief

**Version:** 0.1 — proposal for critical review  
**Status:** Not approved for implementation  
**Primary language:** Arabic (RTL), Egyptian Arabic audio; English secondary  
**Organization:** مركز بناء  
**Brand reference supplied in prior discussion:** https://www.facebook.com/binaaa.center (unverified; verify ownership, services and identity before use).  
**Proposed slogan:** احنا بنبني مع بعض (verify against official branding).

## 0. Instructions for Claude

Act as a senior product architect, UX lead, software architect and critical reviewer. Evaluate this document, challenge assumptions, identify omissions, and propose a coherent implementation strategy. Do not start implementation until scope and architecture are reviewed. Distinguish confirmed requirements, recommendations, assumptions and unresolved questions. Do not invent clinical evidence, assessment validity, legal requirements or details about Benaa. Seek specialist approval for rehabilitation content. If working in an existing repository, inspect its architecture and documentation before proposing changes; do not overwrite existing decisions without justification.

Return an executive verdict, prioritized findings (critical/high/medium/low), revised module and screen inventory, permission matrix, navigation graph, domain model, API boundaries, design system, MVP backlog, acceptance criteria, risk register, test strategy and architectural decision records. Provide alternatives and trade-offs, particularly where this proposal over-engineers the first release. Write approved documentation into `docs/` only if repository access and permission are available.

## 1. Product vision and scope

Build **one Benaa Center application**, not a separate Benaa Kids product. Skills Development (تنمية المهارات) is an integrated module alongside center operations, assessment, individual plans, sessions, reporting, family communication and payments. A child-facing experience is launched from the same application, with protected exit to the adult interface. All modules share a child identity and authorized data model. One product, one authentication boundary and coherent branding; role-specific layouts do not imply separate products.

The platform supports in-center specialist-guided training and supervised home training. Digital games complement professional intervention; they do not diagnose, replace physical training, or guarantee clinical improvements. The product should be usable for children with different functional abilities, including developmental delays, learning difficulties, communication needs and attention difficulties. Initial suggested age range 3–12 is a hypothesis, not an eligibility rule. Activities are matched to functional ability and specialist goals, not age alone.

### Goals and measures

- Reduce duplicate administrative entry and scheduling conflicts.
- Connect assessments, goals, sessions, home activities and progress in a traceable workflow.
- Enable specialists to configure and reuse exercises without coding.
- Make family access simple while protecting clinical information.
- Measure task completion, independent responses, assistance and skill-specific progress; validate whether outcomes transfer beyond the app.
- Track operational metrics (appointment attendance, time to create plans, reporting time), usability (task completion, accessibility failures) and training metrics (assigned activity completion and goal review). Establish baselines during pilot rather than inventing targets.

### Non-goals for MVP

Autonomous diagnosis, unvalidated psychometric scoring, AI treatment recommendations, public child profiles, child leaderboards, advertising, unrestricted child messaging, full accounting/payroll, multi-center SaaS commercialization, and a large catalog of games before pilot validation.

## 2. Roles and access

| Role | Scope | Key permissions | Restrictions |
|---|---|---|---|
| Child | Own supervised profile | Play assigned/approved games, see rewards, pause/exit | No clinical records, payments, adult messaging or administration |
| Parent/guardian | Explicitly linked children | View released reports, schedule/request visits, assigned home activities, invoices, consent | No other families or private specialist notes |
| Specialist | Assigned cases | Assessments, goals, plans, session notes, assign activities, review results | No unrestricted financial or unrelated case access |
| Receptionist | Authorized center/branch | Register families, appointments, check-in, approved payment workflows | No detailed clinical notes by default |
| Center manager | Authorized center/branch | Staff, operations, service catalog, financial oversight | Clinical access only with explicit legitimate permission |
| System administrator | System configuration | Accounts, roles, audit, configuration | No blanket access to clinical content; controlled support access |
| Content author/reviewer (proposed permissions) | Activity content | Draft, review, approve and publish | Separate approval from authorship where feasible |

Use server-enforced authorization, deny by default, resource-level scope, guardian verification, role switching only for authorized roles, protected child mode, and explicit release of reports to parents. Multiple guardians and siblings must be supported. Resolve custody/consent exceptions manually with authorized staff. Define audit and emergency access policy before pilot.

## 3. Product modules and navigation

| Module | Responsibility |
|---|---|
| Identity and profiles | Accounts, permissions, guardianship, child identity, consent |
| Center operations | Registration, services, appointments, attendance, rooms, staffing |
| Assessments | Templates, assessment records, specialist interpretations |
| Individual plans | Developmental profiles, measurable goals, interventions, reviews |
| Sessions | Preparation, live activity execution, observations, completion |
| Skills development | Reusable game engines, activity catalog, assignments, child player, rewards |
| Progress and reports | Skill evidence, charts, specialist review, released reports |
| Family portal | Home training, appointments, recommendations, approved communication |
| Finance | Packages, invoices, payments, receipts, outstanding balances |
| Administration/content | Configuration, content lifecycle, audit, localization |

Navigation shells:
- Parent: Home / Training / Sessions / Progress / Account.
- Child: My world / Journey / Play / Rewards. Protected exit; no external links or adult actions.
- Specialist: Dashboard / Cases / Sessions / Library / More.
- Reception/management: Dashboard / Children / Schedule / Finance / More; permissions filter destinations.
- Admin: responsive sidebar for configuration, content, users, security and audit.

```mermaid
flowchart TD
  A[Login] --> B[Authorized role/profile selection]
  B --> P[Parent dashboard]
  B --> S[Specialist dashboard]
  B --> M[Center operations]
  B --> D[Administration]
  P --> C[Protected child mode]
  S --> C
  S --> E[Assessment and plan]
  E --> F[Assign activities]
  F --> C
  C --> G[Activity attempts and results]
  G --> H[Specialist review]
  H --> E
  H --> I[Released parent report]
  I --> P
  C --> J[Protected exit]
  J --> B
```

## 4. Screen inventory

The inventory contains 125 conceptual functional screens plus 25 game engines. Screens may be tabs, dialogs, reusable routes or responsive panels rather than separate implementations. Priority labels: P0 = core pilot; P1 = next release; P2 = expansion. They are provisional and must be challenged. All screens inherit the global state/accessibility requirements in section 5.

### 4.1 Shared

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| SH01 | Splash screen | شاشة البداية | Initialize app and restore session | P0 |
| SH02 | Welcome | مرحبًا بك في بناء | Introduce center and sign-in options | P1 |
| SH03 | Login | تسجيل الدخول | Authenticate authorized users | P0 |
| SH04 | Account registration | إنشاء حساب | Invite or request account with guardian verification | P0 |
| SH05 | Password recovery | استعادة كلمة المرور | Recover adult access securely | P0 |
| SH06 | Profile selection | اختيار الملف الشخصي | Choose authorized role or child | P0 |
| SH07 | Notifications | الإشعارات | Read scoped alerts | P1 |
| SH08 | Personal profile | الملف الشخصي | Review and update permitted profile fields | P0 |
| SH09 | Settings | الإعدادات | Language, accessibility and privacy settings | P0 |
| SH10 | Help and support | المساعدة والدعم | Contact approved support | P1 |
| SH11 | About Benaa | عن مركز بناء | Display verified center information | P1 |
| SH12 | Privacy and consent | الخصوصية والموافقات | Record and review consent | P0 |

### 4.2 Parent

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| PA01 | Parent dashboard | الرئيسية | See child status and next actions | P0 |
| PA02 | My children | أطفالي | Switch linked children | P0 |
| PA03 | Child profile | ملف الطفل | View permitted profile data | P0 |
| PA04 | Upcoming appointments | المواعيد القادمة | View scheduled appointments | P0 |
| PA05 | Book a session | حجز جلسة | Request available session | P1 |
| PA06 | Session details | تفاصيل الجلسة | View time, service and instructions | P0 |
| PA07 | Session history | سجل الجلسات | Review attended sessions | P1 |
| PA08 | Individual development plan | الخطة الفردية | View released goals and plan | P0 |
| PA09 | Assigned home activities | التدريبات المنزلية | Launch approved training | P0 |
| PA10 | Child progress | تطور الطفل | View released progress summary | P0 |
| PA11 | Skill-specific progress | تطور المهارات | Inspect reviewed skill evidence | P1 |
| PA12 | Assessment results | نتائج التقييمات | Read released interpretations | P1 |
| PA13 | Specialist recommendations | توصيات الأخصائي | Read practical guidance | P0 |
| PA14 | Reports and documents | التقارير والمستندات | View authorized reports | P1 |
| PA15 | Payments and invoices | المدفوعات والفواتير | View invoices and receipts | P1 |
| PA16 | Subscription packages | الباقات والاشتراكات | View package usage | P2 |
| PA17 | Specialist communication | التواصل مع الأخصائي | Send controlled family messages | P1 |
| PA18 | Parent educational resources | إرشادات لأولياء الأمور | Browse approved resources | P2 |
| PA19 | Child access and parental controls | إعدادات استخدام الطفل | Manage child mode and sensory settings | P0 |

### 4.3 Skills development — child mode

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| SK01 | Child home | عالم بناء | Launch next assigned activity | P0 |
| SK02 | Avatar selection | اختر شخصيتك | Choose safe preset avatar | P1 |
| SK03 | Daily training | تدريب اليوم | Show manageable assigned activity list | P0 |
| SK04 | Developmental domains | عالم المهارات | Browse approved domains | P1 |
| SK05 | Domain details | المهارات الفرعية | Show available skills and exercises | P1 |
| SK06 | Learning journey | رحلتي | Visualize personal milestones | P1 |
| SK07 | Assigned activities | تدريباتي | Select assigned exercise | P0 |
| SK08 | Activity details | تفاصيل النشاط | Preview goal and start | P0 |
| SK09 | Interactive instructions | هيا نتعلم | Demonstrate interaction with audio | P0 |
| SK10 | Activity player | النشاط | Run configured engine and record attempts | P0 |
| SK11 | Activity paused | استراحة | Pause, resume or safe exit | P0 |
| SK12 | Activity completed | أحسنت | Provide supportive completion feedback | P0 |
| SK13 | Activity results | نتائج التدريب | Show non-clinical age-appropriate feedback | P0 |
| SK14 | Achievements | إنجازاتي | Show personal achievements | P1 |
| SK15 | Badge collection | أوسمتي | Display earned badges | P1 |
| SK16 | Rewards collection | مكافآتي | Show optional rewards | P2 |
| SK17 | Avatar customization | شخصيتي | Customize preset appearance | P2 |
| SK18 | Free practice | العب وتعلم | Play specialist-approved activities | P1 |
| SK19 | Daily training completed | أنجزت تدريب اليوم | Close training without pressure | P1 |
| SK20 | Protected exit | العودة إلى الحساب | Require adult reauthentication when appropriate | P0 |

### 4.4 Specialist

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| SP01 | Specialist dashboard | لوحة الأخصائي | Summarize cases and next actions | P0 |
| SP02 | Today's sessions | جلسات اليوم | List scheduled work | P0 |
| SP03 | Assigned children | الحالات المسندة | Search authorized cases | P0 |
| SP04 | Child clinical profile | الملف التأهيلي | View clinical context with access controls | P0 |
| SP05 | Case history | تاريخ الحالة | Record history and relevant context | P0 |
| SP06 | Developmental profile | الملف النمائي | Review strengths and support needs | P0 |
| SP07 | Assessment library | مكتبة التقييمات | Choose authorized assessment templates | P0 |
| SP08 | Conduct assessment | إجراء تقييم | Record observations using approved workflow | P0 |
| SP09 | Record assessment results | تسجيل نتائج التقييم | Save results and interpretation | P0 |
| SP10 | Assessment comparison | مقارنة التقييمات | Compare compatible records and versions | P1 |
| SP11 | Create individual plan | إعداد خطة فردية | Draft and approve plan | P0 |
| SP12 | Define developmental goals | تحديد الأهداف | Set observable goals | P0 |
| SP13 | Goal details and mastery criteria | تفاصيل الهدف | Define criteria and review date | P0 |
| SP14 | Activity library | مكتبة الأنشطة | Search approved activities | P0 |
| SP15 | Activity preview | معاينة النشاط | Trial activity without recording child data | P0 |
| SP16 | Configure activity | تخصيص النشاط | Set difficulty, prompts and accommodations | P0 |
| SP17 | Assign activities | إسناد التدريبات | Link approved exercise to child goal | P0 |
| SP18 | Build training session | إعداد الجلسة | Arrange planned activities | P0 |
| SP19 | Live session mode | إدارة الجلسة | Run session and record assistance | P0 |
| SP20 | Record clinical observations | الملاحظات التأهيلية | Save private or releasable notes | P0 |
| SP21 | Session summary | ملخص الجلسة | Review completion and next actions | P0 |
| SP22 | Activity performance analysis | تحليل أداء الطفل | Inspect attempts and error patterns | P0 |
| SP23 | Skill mastery tracking | متابعة إتقان المهارات | Review evidence against criteria | P0 |
| SP24 | Progress comparison | مقارنة التطور | Compare appropriate time periods | P1 |
| SP25 | Create progress report | إعداد تقرير | Draft, review and release report | P1 |
| SP26 | Home training assignment | إعداد التدريب المنزلي | Assign supervised home exercises | P0 |
| SP27 | Parent recommendations | توصيات الأسرة | Publish actionable guidance | P0 |
| SP28 | Specialist calendar | جدول الجلسات | View and manage authorized availability | P0 |
| SP29 | Communication | التواصل | Respond to approved messages | P1 |
| SP30 | Specialist resources | المصادر العلمية والتدريبية | Access reviewed materials | P2 |

### 4.5 Reception and management

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| CM01 | Center dashboard | لوحة إدارة المركز | Show operational overview | P0 |
| CM02 | Children directory | سجل الأطفال | Search authorized registrations | P0 |
| CM03 | Register new child | تسجيل طفل جديد | Create child and guardian linkage | P0 |
| CM04 | Parent directory | سجل أولياء الأمور | Manage contact and guardian records | P0 |
| CM05 | Waiting list | قائمة الانتظار | Manage requests awaiting capacity | P1 |
| CM06 | Appointment calendar | جدول المواعيد | Manage availability and appointments | P0 |
| CM07 | Book appointment | حجز موعد | Create appointment with conflict checks | P0 |
| CM08 | Specialist assignment | إسناد الحالات | Assign authorized professional | P0 |
| CM09 | Attendance and check-in | الحضور والاستقبال | Record arrival/no-show | P0 |
| CM10 | Rooms management | إدارة الغرف | Manage room availability | P1 |
| CM11 | Services directory | خدمات المركز | Maintain approved services | P0 |
| CM12 | Packages management | إدارة الباقات | Configure package terms | P1 |
| CM13 | Child subscriptions | اشتراكات الأطفال | Manage package entitlements | P1 |
| CM14 | Create invoice | إنشاء فاتورة | Generate itemized invoice | P1 |
| CM15 | Record payment | تسجيل دفعة | Record payment and receipt | P1 |
| CM16 | Outstanding payments | المستحقات | Review balances | P1 |
| CM17 | Financial reports | التقارير المالية | Summarize authorized transactions | P2 |
| CM18 | Employee directory | سجل الموظفين | Manage staff identities | P0 |
| CM19 | Employee profile | ملف الموظف | Manage role and assignment info | P0 |
| CM20 | Staff schedules | جداول العمل | Maintain availability | P0 |
| CM21 | Staff attendance | حضور الموظفين | Record attendance | P2 |
| CM22 | Expenses management | إدارة المصروفات | Record operational expenses | P2 |
| CM23 | Operational analytics | مؤشرات أداء المركز | Review utilization and attendance | P2 |
| CM24 | Branch management | إدارة الفروع | Configure branch scope | P2 |
| CM25 | Announcements | الإعلانات | Publish scoped notices | P1 |

### 4.6 System and content administration

| ID | Screen | Arabic | Core purpose/action | Priority |
|---|---|---|---|---|
| AD01 | System dashboard | إدارة النظام | Review system health and tasks | P1 |
| AD02 | Users management | إدارة المستخدمين | Invite, suspend and manage accounts | P0 |
| AD03 | Roles and permissions | الأدوار والصلاحيات | Configure scoped access | P0 |
| AD04 | Developmental domains editor | إدارة المجالات النمائية | Maintain versioned domains | P0 |
| AD05 | Skills taxonomy editor | إدارة المهارات | Maintain skill definitions | P0 |
| AD06 | Game engine catalog | محركات الألعاب | Manage engine versions and schemas | P0 |
| AD07 | Activity content builder | إنشاء الأنشطة | Create validated exercise configurations | P0 |
| AD08 | Question bank | بنك الأسئلة | Manage reviewed question sets | P1 |
| AD09 | Media and assets library | مكتبة الوسائط | Upload and license approved assets | P0 |
| AD10 | Assessment templates | قوالب التقييمات | Manage permitted templates and versions | P0 |
| AD11 | Intervention plan templates | قوالب الخطط الفردية | Manage reusable plan templates | P1 |
| AD12 | Report templates | قوالب التقارير | Maintain report layouts | P1 |
| AD13 | Content review and approval | مراجعة واعتماد المحتوى | Review, publish and retire versions | P0 |
| AD14 | Rewards management | إدارة المكافآت | Configure optional positive rewards | P2 |
| AD15 | Notification templates | قوالب الإشعارات | Manage safe notification copy | P1 |
| AD16 | Localization management | إدارة اللغات | Manage translations and audio | P1 |
| AD17 | Audit logs | سجل العمليات | Review security and content events | P0 |
| AD18 | Backup and data management | إدارة البيانات والنسخ الاحتياطي | Monitor recovery and deletion workflows | P0 |
| AD19 | System configuration | إعدادات النظام | Manage safe feature flags and settings | P0 |

## 5. Screen specification contract and design system

For each screen, Claude must expand the inventory into a route specification: ID, authorized roles and resource scope, entry/exit routes, layout, components, fields, actions, validation, data and API dependencies, accessibility, analytics events, and testable acceptance criteria. All screens must handle loading, empty, error, retry, offline (where applicable), permission denied, validation and success states. Destructive or irreversible actions require clear confirmation. Do not expose private records in notification previews or child mode.

### Professional visual system

Arabic-first RTL, responsive phone/tablet/desktop, clear typography, consistent spacing, restrained motion, legible contrast, large touch targets, accessible forms, appropriate Arabic numeral/date handling and predictable navigation. Use verified Benaa branding; colors and typography are not yet approved. Create reusable dashboard cards, profile headers, filters, calendars, tables, goal cards, timeline, progress charts, forms, document viewer and permission-aware actions. Avoid generic decorative dashboards that hide essential workflows.

### Child visual system

Friendly original 2D illustrations, large targets, one clear task per view, optional audio instruction in Egyptian Arabic, predictable feedback and low-stimulation mode. No mandatory timer, no punishment, no social ranking or loss of streak rewards. Support reduced motion, muted sounds, replayable instructions, alternative tap interactions for drag tasks, sufficient contrast, and a protected adult exit. Do not rely on text, color, sound or fine motor precision alone. Respect sensory and motor accommodations configured by specialists. Test on actual devices with supervised users.

Proposed child worlds: عالم التفكير (cognition), عالم التركيز (attention), عالم الأشكال والألوان (visual perception), عالم الأصوات (auditory perception), عالم الكلام (language), عالم الحركة (motor), عالم المشاعر (social/emotional), عالم التعلم (academic readiness), عالم الاستقلالية (daily living). These are optional presentation metaphors; validate them with families and specialists.

## 6. Developmental curriculum and skill taxonomy

| Domain | Example skills |
|---|---|
| Cognitive | Working memory, classification, sequencing, cause/effect, reasoning, problem solving, planning |
| Attention | Sustained, selective, visual and auditory attention; shifting; response inhibition |
| Visual perception | Discrimination, matching, visual memory, figure-ground, spatial relationships, closure |
| Auditory perception | Environmental sound identification, discrimination, auditory memory, sequencing, following instructions |
| Speech and language | Receptive and expressive vocabulary, naming, sentence construction, comprehension, phonological awareness |
| Motor | Hand-eye coordination, tracing, finger control, motor planning; physical activities logged separately |
| Social and emotional | Recognizing emotions in context, turn taking, communication, self-regulation, safe social responses |
| Academic readiness | Counting, quantity, letters, sounds, reading and writing readiness |
| Daily living | Hygiene, dressing, organization, routines, safety and independence |

Every skill requires a stable ID, parent domain, operational definition, prerequisites where justified, observable objective, evidence criteria, accommodations, content references, version and specialist approval. Distinguish training levels from clinical developmental ages; avoid claiming an age equivalence without validation. Goals can reference multiple skills but must have measurable observable criteria. Support non-digital interventions and observation records. Avoid imposing rigid linear prerequisites for all children.

## 7. Game engine architecture

Implement reusable engines driven by versioned, validated configuration, not hundreds of hardcoded screens. Suggested catalog:

| ID | Engine | Interaction and measurement |
|---|---|---|
| GE01 | Matching pairs | Reveal/select cards; correct pairs, attempts, assistance |
| GE02 | Object matching | Tap or drag to matching object; accuracy, attempts |
| GE03 | Odd one out | Choose different item; accuracy, prompts |
| GE04 | Classification | Place items into categories; placement errors |
| GE05 | Pattern completion | Select missing element; accuracy by pattern |
| GE06 | Sequencing | Order items; correct positions, assistance |
| GE07 | Visual memory | Recall previously displayed objects; recall accuracy |
| GE08 | Auditory memory | Recall heard items; order and accuracy |
| GE09 | Sound recognition | Match audio to image; recognition accuracy |
| GE10 | Hidden objects | Search for target; hits, false selections |
| GE11 | Picture completion | Select missing image part; accuracy |
| GE12 | Puzzle | Assemble pieces; completion and assistance |
| GE13 | Tracing | Follow path; deviation, completion, accommodations |
| GE14 | Maze | Navigate path; completion and errors |
| GE15 | Emotion recognition | Match contextual emotion cues; review ambiguity |
| GE16 | Social scenarios | Choose contextually appropriate response; reviewed scoring |
| GE17 | Sentence construction | Arrange pictures/words; accepted alternatives |
| GE18 | Counting | Match quantities; accuracy |
| GE19 | Comparison | Compare sizes/quantities; accuracy |
| GE20 | Spot differences | Identify changes; hits and false selections |
| GE21 | Instruction following | Complete spoken directions; steps completed |
| GE22 | Object functionality | Match objects with their uses; accuracy |
| GE23 | Daily routines | Arrange everyday activities; accept valid alternatives |
| GE24 | Interactive story | Listen/view and answer; comprehension |
| GE25 | Response inhibition | Respond to target stimuli only; omissions and commissions |

Suggested pilot engines: GE01–GE06, GE09, GE21. Select final eight with Benaa specialists based on intended goals, accessibility, content cost and validation. Implement one vertical slice with GE03 before scaling.

### Engine contract

Each engine implements initialize(config, seed), render, handleInput, pause, resume, finish, and emit normalized events. Engine must expose version, JSON schema, supported accommodations, validation rules and deterministic replay where appropriate. Separate UI rendering from scoring and event recording. Save assignment and content versions, not just activity IDs. Randomization must preserve the intended challenge and avoid ambiguous answers. Never use raw timing to penalize a child when assistive settings, device delays or interruptions affect response times.

Example draft configuration (illustrative, not validated clinical content):

```json
{
  "activityId": "visual-discrimination-001",
  "version": 1,
  "engine": {"id": "GE03", "version": 1},
  "skillIds": ["visual.discrimination"],
  "title": {"ar": "اختر الشكل المختلف", "en": "Find the different shape"},
  "instructionAudioAssetId": "audio-ar-eg-001",
  "difficulty": {"level": 1, "options": 4},
  "trials": [{"id": "t1", "options": ["circle1", "circle2", "square", "circle3"], "correctOptionIds": ["square"]}],
  "accessibility": {"audioReplay": true, "reducedMotion": true, "untimed": true},
  "feedback": {"positiveReinforcement": true, "retryAllowed": true},
  "reviewStatus": "DRAFT"
}
```

Content lifecycle: Draft → specialist review → approved → published → retired. Only approved versions can be assigned. Asset licensing, Arabic translation, audio, accessibility and correctness must be reviewed. Historical attempts keep their original content version. Authoring must preview the exact child experience before publication.

### Activity player sequence

Assignment → instruction/demonstration → practice if appropriate → trials → optional prompts → supportive feedback → completion or safe pause/exit → persist attempts → specialist review. Record independent versus assisted responses, number and type of prompts, first and subsequent responses, completion state and elapsed active time. Never conflate assisted success with independent mastery. A paused or abandoned activity is not a failed child.

## 8. Clinical workflow and operational rules

1. Register child and authorized guardians; record consent and accessibility preferences.
2. Assign specialist(s) and schedule assessment/session.
3. Record assessment instrument/version, observations and specialist interpretation. Licensed tests must not be copied without permission. Do not digitize scoring without validation.
4. Create developmental profile, strengths and support needs, measurable goals, target dates and review criteria.
5. Create versioned individual plan; approve it; assign in-center and home activities linked to goals.
6. Run session; record attendance, digital and non-digital activities, assistance and observations.
7. Collect normalized activity attempts and session outcome. Preserve offline sync state.
8. Specialist reviews evidence and updates goals or plan. Parent sees only explicitly released summaries.
9. Record plan revision with author, date and reason; retain appropriate history.

Appointment lifecycle: requested → confirmed → checked in → completed, cancelled or no-show. Prevent conflicts across specialist, room and child where relevant. Support exceptions with authorization and audit.

Plan lifecycle: draft → approved/active → under review → completed/archived or superseded. Reports: draft → reviewed → released → superseded. Invoice/payment lifecycle must support voids and corrections with audit, currency and precise decimals, never destructive removal of settled transactions. Define local billing rules with the center accountant.

## 9. Data and reporting model

Proposed logical entities (not final SQL schema):

| Entity | Key relationships / fields |
|---|---|
| User, Role, Permission, RoleAssignment | Account, scoped role, branch/resource permissions |
| Center, Branch, StaffProfile | Organizational scope and availability |
| Child, Guardian, GuardianLink, Consent | Child identity, guardian authority and versioned consent |
| CaseAssignment | Child, specialist, start/end, access scope |
| Service, Room, Availability, Appointment | Booking constraints, statuses, service and participants |
| Session, SessionActivity, Observation | Appointment, specialist, child, activities and note visibility |
| AssessmentTemplate, AssessmentRecord | Template version, assessor, raw evidence, interpretation, release status |
| Domain, Skill, SkillRelation | Versioned curriculum taxonomy |
| DevelopmentalProfile, Plan, PlanVersion, Goal | Child, goals, criteria, approval and review dates |
| GameEngine, EngineVersion | Config schema and capabilities |
| Activity, ActivityVersion, Asset | Versioned content, media and review state |
| ActivityAssignment | Child, goal, activity version, setting, schedule and accommodations |
| ActivityRun, TrialAttempt, PromptEvent | Assignment, session, engine version, device event IDs, responses, assistance and active duration |
| SkillEvidence, GoalReview | Aggregated and reviewed evidence, author and criteria |
| Report, ReportVersion, Release | Parent-visible approved output and visibility |
| Package, Entitlement, Invoice, Payment, Receipt | Billing and auditable ledger-like records |
| Conversation, Message, Notification | Authorized adult participants and approved communications |
| AuditEvent, SyncOperation | Security events, idempotency, synchronization status |

Use stable identifiers, versioned clinical and content records, UTC timestamps with local display, separation of private clinical notes from released reports, scoped queries and referential integrity. Retention and deletion must follow verified policy rather than unconditional permanent retention. Keep only necessary data; avoid raw child voice/video by default.

### Analytics and progress

Separate raw events from derived metrics and specialist interpretations. Record correct/incorrect/omitted responses, independent responses, assisted responses, prompt count, completion, error categories, active duration, content difficulty and context. Display trends by comparable versions and conditions; make missing data explicit. Example independent accuracy = independently correct eligible trials / eligible presented trials, with denominator and prompt policy defined. Do not compare scores across different activities without a validated normalization approach. Mastery is determined against specialist-defined criteria and review, not universal points. No automated diagnosis or developmental age estimates.

## 10. Technical architecture

Proposed stack, subject to evaluation of the existing repo and team constraints:

- Flutter shared application, responsive layouts for phone/tablet/desktop or web where suitable; evaluate Flame versus standard Flutter for game engines. Preserve one product and shared identity; responsive delivery targets may have different layout shells.
- Java Spring Boot modular monolith, PostgreSQL, REST APIs with OpenAPI, object storage for approved assets/documents, background job processing only where necessary, structured logs and monitoring.
- Modules: identity, organization, cases, scheduling, clinical, curriculum/content, training, reporting, billing, messaging and audit. Enforce module boundaries without premature microservices.
- Use local encrypted storage only for necessary offline training content and queued events; scoped caches, expiry, logout purge, no unrestricted clinical data caching. Server remains authoritative for permissions and clinical changes.
- Idempotent event ingestion, unique event IDs, retry with backoff, deduplication, explicit sync states and conflict handling. Do not silently overwrite specialist-authored records.
- Content manifests versioned and validated. Private documents use short-lived authorized links. Avoid exposing personally identifiable data in telemetry or asset URLs.

### Suggested API boundaries (illustrative)

| Area | Routes / operations |
|---|---|
| Identity | /auth/session, /me, /me/profiles, /consents |
| Cases | /children, /children/{id}, /guardian-links, /case-assignments |
| Scheduling | /availability, /appointments, /appointments/{id}/status |
| Clinical | /assessments, /plans, /plans/{id}/goals, /sessions, /observations |
| Content | /domains, /skills, /engines, /activities, /activity-versions, /publish |
| Training | /assignments, /activity-runs, /activity-runs/{id}/events, /sync |
| Reporting | /children/{id}/progress, /goal-reviews, /reports, /reports/{id}/release |
| Finance | /packages, /invoices, /payments, /receipts |
| Administration | /users, /roles, /audit-events, /settings |

All endpoints must enforce resource-level authorization independent of client navigation. Specify pagination, error contract, optimistic concurrency, idempotency, versioning and audit. Do not pass an arbitrary child ID and assume the caller is entitled to access it.

## 11. Privacy, security, accessibility and reliability

Children's and clinical data are sensitive. Confirm applicable Egyptian privacy, healthcare, professional and financial rules with qualified local advisers; evaluate GDPR only where applicable. Define data controller/processor roles, hosting region, consent/guardian authorization, retention, access/export/correction/deletion, breach response and vendor contracts. Do not assume a regulation applies or that the proposed controls alone establish compliance.

Security: least privilege, encrypted transport and storage, secure credential storage, MFA for privileged staff, session expiration, account recovery, audit access, encrypted backups and tested restoration, dependency scanning, secrets management, rate limits, secure document access, and cross-account/branch isolation testing. No advertising or third-party tracking in child mode. AI vendors cannot receive identifiable child data without an approved lawful and secure process.

Accessibility: target applicable WCAG 2.2 AA criteria for professional interfaces and test child interfaces with actual users and assistive needs. Validate RTL, text scaling, keyboard/focus, screen reader semantics, contrast, motor alternatives, audio captions/instructions and reduced motion. Establish performance budgets and supported device list after benchmarking. Reliability: define recovery objectives, sync behavior, crash reporting, availability targets and maintenance procedures with center staff.

## 12. AI and gamification (post-pilot)

Potential AI features: recommend activity difficulty, generate draft exercises, summarize reviewed data, Arabic speech recognition support and suggest areas for specialist review. Require approval of generated content, age-appropriate evaluation, bias testing, confidence handling and human override. No autonomous diagnostic or treatment decisions. Voice recording must be separately justified, consented and minimized. Start with transparent rules rather than AI for adaptive difficulty.

Gamification: optional stars, personal milestones, unlockable safe preset avatars and gentle animations. Reward effort and completion without making points equivalent to clinical mastery. No public leaderboard, pressure to maintain streaks, purchases for children or addictive engagement patterns.

## 13. MVP roadmap and vertical slices

| Phase | Deliverable / exit condition |
|---|---|
| 0 — Discovery | Verify center branding, roles, workflows, clinical taxonomy, consent, device constraints and pilot goals; approve MVP and architecture decisions |
| 1 — Foundation | Secure identity, role scopes, child/guardian records, consent, case assignment and appointment calendar; validate isolation |
| 2 — Clinical slice | Assessment record, one plan with measurable goals, session workflow, reviewed content library and assignment |
| 3 — Training slice | One reusable engine end-to-end, child mode, attempts and assistance, sync, specialist review; expand to selected eight engines after validation |
| 4 — Family slice | Parent access, home assignments, released goals/reports, accessibility and supervised usage |
| 5 — Operational expansion | Billing/packages as required, content authoring improvements, remaining engines based on observed demand |
| 6 — Later | Advanced analytics, optional AI, multi-branch operations and possible commercialization |

Priorities in the screen inventory are not delivery commitments. A P0 screen may be represented by a minimal tab or manual workflow. Use discovery to remove unnecessary screens. Pilot one specialist and a small authorized cohort, then expand only after feedback and safeguarding review. No timeline or cost is asserted without team, scope and capacity information.

### Initial epics and acceptance examples

| Epic | User story / acceptance criteria |
|---|---|
| Identity | As a guardian I can see only verified linked children; changing an ID in a request does not reveal other records. |
| Scheduling | As reception I can book an available specialist and child; conflicting bookings are rejected transactionally. |
| Assessment | As a specialist I can record a versioned assessment and private notes; private content is absent from parent responses. |
| Goals | As a specialist I can create an observable goal with criteria and review date; revisions retain provenance. |
| Content | As a reviewer I can preview, approve and publish a validated activity; draft or retired versions cannot be newly assigned. |
| Training | As a child I can complete an assigned exercise with audio and pause controls; no adult data is accessible. |
| Evidence | As a specialist I can differentiate independent and prompted responses; duplicates do not inflate metrics. |
| Offline | As a supervised child I can finish an authorized cached activity; reconnect retries synchronize each event once logically. |
| Reports | As a guardian I can read a released report; drafts and superseded visibility obey policy. |
| Accessibility | As a child with motor or sensory needs I can use approved accommodations without losing access to the exercise. |
| Administration | As an authorized administrator I can manage role scopes and review audit events; privileges cannot be silently escalated. |

## 14. Test and validation strategy

- Unit tests for scoring, engine config validation, goal criteria, finance calculations and permission policies.
- Integration tests for API authorization, booking conflicts, consent, content versioning, report release and event deduplication.
- End-to-end tests across registration → assessment → plan → assignment → child activity → review → parent report.
- Negative tests for cross-child/guardian/staff/branch access, expired sessions, unauthorized content, private notes and malformed events.
- Offline and device tests: interrupted session, duplicated or out-of-order events, low storage, crashes, app upgrade and logout.
- UX and accessibility tests in Arabic RTL, with specialists, guardians and supervised children, using appropriate consent.
- Specialist review for curriculum definitions, scoring rules, item clarity, accommodations and appropriate feedback; evaluate real-world transfer rather than assuming game score improvements imply clinical improvement.
- Operational acceptance with center staff, recovery drills and staged rollout with rollback criteria.

## 15. Risks and open decisions

| Risk / question | Proposed handling |
|---|---|
| Overly broad 125-screen scope | Consolidate routes and prioritize end-to-end pilot slice |
| Center identity/details unverified | Verify supplied Facebook URL, logo, address, services and slogan |
| Clinical validity of exercises | Specialist review and evidence mapping; no diagnostic claims |
| Children's privacy and unauthorized access | Guardian verification, scoped authorization, data minimization, audit |
| Sensitive communication | Adult-only channels, defined moderation and escalation policy |
| Device variability / offline use | Establish supported devices, encrypted scoped cache and idempotent sync |
| Arabic content and accessibility | Native-language review, voice and interaction alternatives |
| Existing system integration | Inventory current tools, data imports and migration needs before choosing architecture |
| Finance scope unclear | Confirm cash/online payment, receipts, packages and accounting integration |
| Staffing and budget unknown | Determine team capacity, content ownership and operating costs |
| Age range and target populations | Validate with center specialists; functional level takes precedence |
| Multi-center ambition | Defer SaaS requirements; preserve appropriate organizational boundary |

## 16. Required Claude output and evaluation rubric

Produce these documents (names are suggestions):

- `docs/00-executive-review.md`: verdict, contradictions, priority findings, assumptions and unresolved questions.
- `docs/01-product-scope.md`: revised vision, roles, modules, MVP and exclusions.
- `docs/02-screen-specifications.md`: complete screen inventory, per-screen specifications, consolidation and navigation graph.
- `docs/03-design-system.md`: shared brand, adult and child design tokens, component inventory, responsive and accessibility rules.
- `docs/04-curriculum-and-content.md`: reviewed taxonomy proposal, content model, authoring and review workflow.
- `docs/05-game-engines.md`: engine interfaces, schemas, events, scoring, accommodations, pilot engines and examples.
- `docs/06-domain-model.md`: entity relationship diagram, invariants, lifecycle transitions, data ownership and versioning.
- `docs/07-architecture-and-api.md`: architecture alternatives, module boundaries, API contracts, offline strategy, deployment and ADRs.
- `docs/08-security-and-privacy.md`: threat model, role/resource access matrix, safeguarding, retention and compliance verification tasks.
- `docs/09-backlog-and-roadmap.md`: epics, prioritized stories, dependencies, acceptance criteria and delivery slices.
- `docs/10-test-and-pilot.md`: test plan, pilot protocol, success measures, specialist validation and rollout gates.

Evaluate each area on a 1–5 scale with rationale: product coherence, MVP feasibility, clinical appropriateness, accessibility, usability, privacy/security, maintainability, data quality, content scalability and operational fit. Do not present subjective scores as validated measurements. Explicitly identify what should be removed, merged, changed or deferred. End with the smallest recommended implementation slice and decisions that require product-owner or specialist approval.

**Final instruction:** Benaa is ONE unified application. Skills Development is a module with a dedicated child-friendly mode, not a separately branded or separately authenticated application. Preserve this constraint throughout the review.
