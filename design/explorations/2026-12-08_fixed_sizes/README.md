# BK-111 – Same sizes on every phone (D61 C)

Before/after sheets made from the golden tests (before = previous commit, after = this change).

- `BK-111_<screen>_<ar|en>_before_after.png` – iphone (unchanged), ipad11 and ipad13 before/after.
- Phones up to 393 dp (phone_small, iphone) look exactly as before; larger phones (412, 440 dp) now keep the iphone sizes instead of growing.
- Tablets: text, buttons and logo use the phone sizes ×1.25 [Suggestion]; before they followed the screen width (about ×1.7). The factor is open for the user to confirm.
