-- BK-036 · Row Level Security policies per docs/11 §12.3 (policy matrix) and §12.4.
-- Every policy names `to authenticated`; no policy exists for anon.
-- No delete policy exists for any API role (soft delete / deletion workflow only).
-- Policies are permissive and OR-ed per command.

------------------------------------------------------------------------------
-- Tenancy and identity
------------------------------------------------------------------------------
create policy members_read_center on public.centers
  for select to authenticated using (private.is_member(id));
create policy admin_updates_center on public.centers
  for update to authenticated using (private.has_role(id, 'admin')) with check (private.has_role(id, 'admin'));

create policy staff_read_center_settings on public.center_settings
  for select to authenticated
  using (private.has_role(center_id, 'admin') or private.has_role(center_id, 'specialist'));
create policy admin_updates_center_settings on public.center_settings
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

-- Self, plus the people the matrix allows (private.can_read_profile).
create policy read_allowed_profiles on public.profiles
  for select to authenticated using (private.can_read_profile(id));
create policy update_own_profile on public.profiles
  for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy read_own_memberships on public.memberships
  for select to authenticated
  using (user_id = (select auth.uid()) or private.has_role(center_id, 'admin'));
create policy admin_inserts_memberships on public.memberships
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and granted_by = (select auth.uid()));
create policy admin_updates_memberships on public.memberships
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

create policy admin_reads_invitations on public.invitations
  for select to authenticated using (private.has_role(center_id, 'admin'));
create policy admin_inserts_invitations on public.invitations
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and invited_by = (select auth.uid()));
create policy admin_updates_invitations on public.invitations
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

create policy read_clinical_read_purposes on public.clinical_read_purposes
  for select to authenticated using (true);

create policy admin_reads_audit_log on public.audit_log
  for select to authenticated using (private.has_role(center_id, 'admin'));

------------------------------------------------------------------------------
-- Child, links, settings (D27, D33)
------------------------------------------------------------------------------
create policy admin_manages_children on public.children
  for select to authenticated using (private.has_role(center_id, 'admin'));
create policy admin_inserts_children on public.children
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and created_by = (select auth.uid()));
create policy admin_updates_children on public.children
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));
create policy family_and_staff_read_child on public.children
  for select to authenticated
  using (private.is_linked_guardian(id) or private.is_assigned_specialist(id));

create policy admin_manages_child_notes on public.child_admin_notes
  for all to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

create policy read_guardian_links on public.guardian_links
  for select to authenticated
  using ((guardian_user_id = (select auth.uid()) and private.is_linked_guardian(child_id))
         or private.is_assigned_specialist(child_id) or private.has_role(center_id, 'admin'));
create policy admin_inserts_guardian_links on public.guardian_links
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and linked_by = (select auth.uid()));
create policy admin_updates_guardian_links on public.guardian_links
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

create policy read_case_assignments on public.case_assignments
  for select to authenticated
  using (private.is_assigned_specialist(child_id) or private.is_linked_guardian(child_id)
         or private.has_role(center_id, 'admin'));
create policy admin_inserts_case_assignments on public.case_assignments
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and assigned_by = (select auth.uid()));
create policy admin_updates_case_assignments on public.case_assignments
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

-- D33: guardians and assigned specialists update comfort settings.
create policy read_comfort on public.child_comfort_settings
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));
create policy family_updates_comfort on public.child_comfort_settings
  for update to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id))
  with check (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id));

-- D33: accommodations – specialist writes, guardian reads only. Admin reads (docs/11 Q6).
create policy read_accommodations on public.child_accommodations
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));
create policy specialist_updates_accommodations on public.child_accommodations
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

-- D27: free practice – assigned specialist only; guardians have no access.
create policy staff_read_free_practice on public.free_practice_settings
  for select to authenticated
  using (private.is_assigned_specialist(child_id) or private.has_role(center_id, 'admin'));
create policy specialist_updates_free_practice on public.free_practice_settings
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy read_avatars on public.child_avatars
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));
create policy family_updates_avatars on public.child_avatars
  for update to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id))
  with check (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id));

------------------------------------------------------------------------------
-- Consent (docs/11 §16)
------------------------------------------------------------------------------
create policy read_consent_texts on public.consent_texts
  for select to authenticated
  using ((published_at is not null and (center_id is null or private.is_member(center_id)))
         or (center_id is not null and private.has_role(center_id, 'admin')));
create policy admin_inserts_consent_texts on public.consent_texts
  for insert to authenticated
  with check (center_id is not null and private.has_role(center_id, 'admin'));

-- Guardian: own records for linked children [Assumption: not the other guardian's records].
create policy read_consent_records on public.consent_records
  for select to authenticated
  using ((guardian_user_id = (select auth.uid()) and private.is_linked_guardian(child_id))
         or private.is_assigned_specialist(child_id) or private.has_role(center_id, 'admin'));
create policy guardian_records_consent on public.consent_records
  for insert to authenticated
  with check (guardian_user_id = (select auth.uid()) and recorded_by = (select auth.uid())
              and method = 'in_app' and private.is_linked_guardian(child_id)
              and exists (select 1 from public.consent_texts t
                          where t.id = consent_text_id and t.published_at is not null and t.retired_at is null));
create policy admin_records_paper_consent on public.consent_records
  for insert to authenticated
  with check (private.has_role(center_id, 'admin') and recorded_by = (select auth.uid())
              and method = 'paper_recorded_by_admin'
              and exists (select 1 from public.guardian_links gl
                          where gl.child_id = consent_records.child_id
                            and gl.guardian_user_id = consent_records.guardian_user_id
                            and gl.unlinked_at is null));

------------------------------------------------------------------------------
-- Clinical, staff-only. Admin: no direct policy, only admin_read_child_clinical (D32).
------------------------------------------------------------------------------
create policy specialist_reads_profile_entries on public.developmental_profile_entries
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_profile_entries on public.developmental_profile_entries
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and author_id = (select auth.uid()));
create policy specialist_updates_profile_entries on public.developmental_profile_entries
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_assessments on public.assessment_records
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_assessments on public.assessment_records
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and author_id = (select auth.uid()));
create policy specialist_updates_assessments on public.assessment_records
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_own_observations on public.observations
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_writes_own_observations on public.observations
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and author_id = (select auth.uid()));
create policy specialist_updates_own_observations on public.observations
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_suggestions on public.staff_suggestions
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_dismisses_suggestions on public.staff_suggestions
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_review_marks on public.review_marks
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_review_marks on public.review_marks
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and reviewer_id = (select auth.uid()));

------------------------------------------------------------------------------
-- Plans and assignments
------------------------------------------------------------------------------
create policy specialist_reads_plans on public.plans
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_plans on public.plans
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and created_by = (select auth.uid()));
create policy specialist_updates_plans on public.plans
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_plan_versions on public.plan_versions
  for select to authenticated using (private.is_assigned_specialist(child_id));

create policy specialist_reads_goals on public.goals
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_goals on public.goals
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and created_by = (select auth.uid()));
create policy specialist_updates_goals on public.goals
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

create policy specialist_reads_assignments on public.assignments
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_inserts_assignments on public.assignments
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and created_by = (select auth.uid()));
create policy specialist_updates_assignments on public.assignments
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));
create policy guardian_reads_home_assignments on public.assignments
  for select to authenticated
  using (place in ('home','both') and private.is_linked_guardian(child_id));

create policy specialist_reads_assignment_history on public.assignment_history
  for select to authenticated using (private.is_assigned_specialist(child_id));

------------------------------------------------------------------------------
-- Devices, play and results (D26: no guardian policy on raw results)
------------------------------------------------------------------------------
create policy read_devices on public.devices
  for select to authenticated
  using (registered_by = (select auth.uid())
         or private.has_role(center_id, 'admin')
         or (private.has_role(center_id, 'specialist') and kind = 'center_tablet')
         or exists (select 1 from public.play_sessions s
                    where s.device_id = devices.id and private.is_assigned_specialist(s.child_id)));
create policy register_own_device on public.devices
  for insert to authenticated
  with check (registered_by = (select auth.uid()) and private.is_member(center_id)
              and (kind = 'home' or private.has_role(center_id, 'specialist') or private.has_role(center_id, 'admin')));
create policy update_own_device on public.devices
  for update to authenticated
  using (registered_by = (select auth.uid()))
  with check (registered_by = (select auth.uid()) and private.is_member(center_id));

create policy specialist_reads_sessions on public.play_sessions
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_reads_own_results on public.result_events
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_reads_trial_facts on public.trial_facts
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_reads_skill_summaries on public.skill_summaries
  for select to authenticated using (private.is_assigned_specialist(child_id));

-- Guardian reports (FR-AS-09): own linked child, home/both assignment, consent required.
create policy read_parent_reports on public.parent_reports
  for select to authenticated
  using (private.is_assigned_specialist(child_id) or private.is_linked_guardian(child_id));
create policy guardian_inserts_parent_reports on public.parent_reports
  for insert to authenticated
  with check (reported_by = (select auth.uid()) and private.is_linked_guardian(child_id)
              and private.has_active_consent(child_id)
              and exists (select 1 from public.assignments a
                          where a.id = assignment_id and a.child_id = parent_reports.child_id
                            and a.place in ('home','both')));

------------------------------------------------------------------------------
-- Releases (D26)
------------------------------------------------------------------------------
create policy guardian_reads_released on public.releases
  for select to authenticated
  using (revoked_at is null and private.is_linked_guardian(child_id));
create policy specialist_reads_releases on public.releases
  for select to authenticated using (private.is_assigned_specialist(child_id));
create policy specialist_creates_releases on public.releases
  for insert to authenticated
  with check (private.is_assigned_specialist(child_id) and released_by = (select auth.uid()));
create policy specialist_revokes_releases on public.releases
  for update to authenticated
  using (private.is_assigned_specialist(child_id)) with check (private.is_assigned_specialist(child_id));

------------------------------------------------------------------------------
-- Content (D27, D48, docs/18)
------------------------------------------------------------------------------
create policy read_domains on public.domains for select to authenticated using (true);
create policy read_skills on public.skills for select to authenticated using (true);
create policy read_levels on public.developmental_levels for select to authenticated using (true);
create policy read_engines on public.engines for select to authenticated using (true);
create policy read_engine_skills on public.engine_skills for select to authenticated using (true);
create policy read_reward_definitions on public.reward_definitions for select to authenticated using (true);

-- Admin: all versions of global content and of their centers. Specialist: everything
-- except drafts (review queue + library). Guardian: playable versions only (D27, D48).
create policy staff_read_activity_versions on public.activity_versions
  for select to authenticated
  using ((center_id is null and private.has_role_anywhere('admin'))
         or (center_id is not null and private.has_role(center_id, 'admin'))
         or (review_status <> 'draft'
             and ((center_id is null and private.has_role_anywhere('specialist'))
                  or (center_id is not null and private.has_role(center_id, 'specialist')))));
create policy guardian_reads_playable_versions on public.activity_versions
  for select to authenticated
  using (review_status in ('published','retired')
         and private.guardian_may_play(activity_id, version, domain_code, suitable_for_home, review_status));

-- Dependent rows follow the visibility of their version (RLS applies inside the subquery).
create policy read_version_skills on public.activity_version_skills
  for select to authenticated
  using (exists (select 1 from public.activity_versions v
                 where v.activity_id = activity_version_skills.activity_id and v.version = activity_version_skills.version));
create policy read_version_locales on public.activity_version_locales
  for select to authenticated
  using (exists (select 1 from public.activity_versions v
                 where v.activity_id = activity_version_locales.activity_id and v.version = activity_version_locales.version));
create policy read_activities on public.activities
  for select to authenticated
  using (exists (select 1 from public.activity_versions v where v.activity_id = activities.id));
create policy read_content_sets on public.content_sets
  for select to authenticated
  using (center_id is null or private.is_member(center_id));
create policy read_content_set_versions on public.content_set_versions
  for select to authenticated
  using (exists (select 1 from public.content_sets cs where cs.id = content_set_id)
         and (review_status in ('published','retired')
              or private.has_role_anywhere('specialist') or private.has_role_anywhere('admin')));
create policy read_media_assets on public.media_assets
  for select to authenticated
  using (center_id is null or private.is_member(center_id));
create policy staff_read_content_reviews on public.content_reviews
  for select to authenticated
  using (private.has_role_anywhere('specialist') or private.has_role_anywhere('admin'));

------------------------------------------------------------------------------
-- Rewards and progress
------------------------------------------------------------------------------
create policy read_reward_unlocks on public.child_reward_unlocks
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));
create policy read_child_progress on public.child_progress
  for select to authenticated
  using (private.is_linked_guardian(child_id) or private.is_assigned_specialist(child_id)
         or private.has_role(center_id, 'admin'));

------------------------------------------------------------------------------
-- Privacy operations (docs/11 §17)
------------------------------------------------------------------------------
create policy read_deletion_requests on public.deletion_requests
  for select to authenticated
  using (private.has_role(center_id, 'admin') or private.is_assigned_specialist(child_id)
         or (requested_by = (select auth.uid()) and private.is_linked_guardian(child_id)));
create policy guardian_requests_deletion on public.deletion_requests
  for insert to authenticated
  with check (requested_by = (select auth.uid()) and status = 'requested'
              and (private.is_linked_guardian(child_id) or private.has_role(center_id, 'admin')));
create policy admin_decides_deletion on public.deletion_requests
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));

create policy read_export_requests on public.export_requests
  for select to authenticated
  using (private.has_role(center_id, 'admin') or private.is_assigned_specialist(child_id)
         or (requested_by = (select auth.uid()) and private.is_linked_guardian(child_id)));
create policy request_export on public.export_requests
  for insert to authenticated
  with check (requested_by = (select auth.uid()) and status = 'requested'
              and (private.is_linked_guardian(child_id) or private.has_role(center_id, 'admin')));
create policy admin_updates_export on public.export_requests
  for update to authenticated
  using (private.has_role(center_id, 'admin')) with check (private.has_role(center_id, 'admin'));
