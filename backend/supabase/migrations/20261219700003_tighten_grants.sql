-- BK-080 · Security review finding (docs/security/security-review.md, RLS coverage):
-- these insert/update grants to authenticated had no matching RLS policy, so every API
-- write was already refused by RLS. Rows come from security definer functions, triggers or
-- the service role. Revoking the grants removes the unused surface; tests/sql/71 now fails
-- if a write grant without a policy comes back.
revoke insert on public.center_settings, public.centers, public.child_accommodations,
  public.child_avatars, public.child_comfort_settings, public.free_practice_settings,
  public.profiles
  from authenticated;
revoke update on public.consent_texts, public.parent_reports, public.review_marks
  from authenticated;
