# 22 – Screen inventory (all screens to build)

Status: v1, 2026-12-06; A-ROTATE added 2026-12-08. Screen IDs from `docs/07-sitemap.md`. Rules: `docs/21-screen-guidelines.md`. Orientation: D53 (phone). Update this table whenever a screen changes status.

Legend – Reference: ✅ exists · 🟡 exists but landscape/needs a portrait version · ❌ missing (asset request). Code: — none · old = built before the new rules (to redo).

## 1. Shared / entry (portrait on phone)

| ID | Screen | Phone orient. | Reference | Code today | Next step |
|---|---|---|---|---|---|
| A01 | Splash / شاشة البداية – lively (user 2026-12-06) | Portrait | ✅ BK-102_01 | built (BK-102), approved on the phone 2026-12-08 | – |
| A02 | Welcome / مرحبًا – "ابدأ الآن" | Portrait | ✅ BK-103_01 | built (BK-103), awaiting approval | BK-103 |
| A03 | Sign in / تسجيل الدخول | Portrait | ❌ | — | later (BK-040) |
| A04 | Profile / area picker / اختيار – cards «تنمية المهارات», «ولي الأمر», «الأخصائي» (D54, D56, D57), tap enters | Portrait | ✅ BK-103_02, BK-103_03 | built (BK-103), awaiting approval | BK-103 |
| A-ROTATE | Turn your phone / أدِر الهاتف – between the picker and Skill Building, only when the screen is in portrait | Portrait (free, turns with the phone) | look A chosen (D63), design/explorations/2026-12-08_rotate_phone | built with voice (BK-109), approved 2026-12-08 | – |
| A-GENDER | Boy / girl choice (ولد / بنت) before Skill Building – D66 C (cards now, profile later) | Portrait | ❌ AR-018 (girl), AR-019 (screen) proposed | — | BK-110 |
| A-COMING | Coming soon outside child mode (portrait), for parent and specialist until built | Portrait | ✅ BK-101_01 (content) | built (BK-103) | – |
| A05 | Consent / الموافقة | Portrait | ❌ | — | later (BK-041, D7) |
| A06 | Settings / الإعدادات | Portrait | ❌ | — | later (BK-044) |
| A07 | Adult gate / PIN (dialog) | Follows host | ❌ | placeholder dialog | later (BK-042/043) |
| A08 | Notifications | Portrait | ❌ | — | candidate |

## 2. Skill Building module – child (landscape; rotation starts here)

| ID | Screen | Reference | Code today | Next step |
|---|---|---|---|---|
| C01 | Child home / الرئيسية – content per user choice of 2026-12-06: start today's training, side menu, stars and medals | ✅ AR-010 BK-099_01 / _01b (new family) | rebuilt 2026-12-08 (BK-099, awaiting approval) | BK-099 |
| C02 | Skills world / عالم المهارات (9 worlds) | ✅ AR-011 BK-099_02 (new family; rail D68 B) | rebuilt 2026-12-08 (BK-099, awaiting approval) | BK-099 |
| C-COMING | Coming soon / قريبًا (one page for every part not developed) | ✅ BK-101_01 | built, changes requested (match the reference) | BK-101 |
| C03 | Today's activities (sheet) | part of BK-032_03 | — | later |
| C04 | Activity details | ✅ BK-032_04 | — | later |
| C05 | Activity player | ✅ BK-032_06 (odd one out) | — | engines phase |
| C06 | Activity completed / أحسنت! | ✅ BK-032_07 | — | later |
| C07 | Achievements / إنجازاتي | ✅ BK-032_08 | — (shows C-COMING) | later |
| C08 | Rewards / مكافآتي | ✅ BK-032_09 | — (shows C-COMING) | later |
| C09 | My progress / تطوري | ❌ | — (shows C-COMING) | later |
| Rail | Side menu style | ✅ BK-101_01 | built (BK-101) | with BK-101 |

## 3. Parent area «ولي الأمر» (portrait on phone)

| ID | Screen | Reference | Code today |
|---|---|---|---|
| P01 | Parent home | ❌ | — |
| P02 | Home activities and weekly plan | ❌ | — |
| P03 | Progress | ❌ | — |
| P04 | Recommendations and notes | ❌ | — |
| P05 | Child settings | ❌ | — |

Until built, the «ولي الأمر» tile opens C-COMING-style "coming soon" in portrait [Suggestion].

## 4. Specialist tablet tools

| ID | Screen | Reference | Code today |
|---|---|---|---|
| S01 | Specialist unlock and child switcher | ❌ | — |
| S02 | Center session overlay | ❌ | — |

## 5. Web dashboard (separate app, D2)
W01–W11 as in `docs/07-sitemap.md` §2.5. No references yet; out of the mobile app.

## 6. Suggested order [Suggestion]
1. A01 Splash (BK-102) → 2. A02 Welcome + A04 picker in portrait, rotation on entry to the module (BK-103) → 3. C01 + C02 (BK-099) → 4. C-COMING + rail fixed to the reference (BK-101) → 5. C04–C08 with the engines.
