-- BK-130 · Three engine families were added after the brief (docs/04 section 4.3):
-- F8 Bubbles, F9 Coloring, F10 Build. The check of 20261206090300_content.sql knew F1 to F7.
-- Runs before the taxonomy_sync migration that adds the engines.

alter table public.engines drop constraint engines_family_check;
alter table public.engines add constraint engines_family_check
  check (family in ('F1','F2','F3','F4','F5','F6','F7','F8','F9','F10'));
