# Backend and authentication foundation

For a fresh Supabase project, apply `clinic_foundation.sql`,
`appointment_feed.sql`, `request_reads.sql`, `session_history.sql`, `profile_setup.sql`, `appointment_updates.sql`, `profile_links_feedback.sql`, `session_clock.sql`, and `open_mentor_requests.sql` in order.
Then run the `verify_*.sql` transaction scripts.

Project: CCE Skills Clinic
Project reference: dpbfgyhsshoosaolniqb
Dashboard: https://supabase.com/dashboard/project/dpbfgyhsshoosaolniqb

## Implemented
- Email/password registration and login; session persistence and sign-out.
- Signup creates a profile with a null role. After sign-in, `complete_onboarding`
  assigns the user's permanent role once. Both roles are available at onboarding.
- Role-aware home placeholder (appointment screens are not implemented yet).
- Database lifecycle RPC: create, claim, join, retarget, cancel, ready, finalize, feedback.
- Row locking serializes concurrent claims and Ready changes.
- Realtime enabled for appointments and participating mentors.
- Received ratings are inaccessible through the client API.
- Mentees can read the STAR flag on their own requests.
- Private student ID/contact fields are owner-only.
- The topic catalog starts with the four topics shown in the prototype plus Other.
- Both participants mark themselves ready in the session room.

## Mentor onboarding
Signed-in users can select Mentor directly. An existing Mentee account cannot switch roles through the app.
Both roles edit their profiles from Profile. Mentors maintain their specialties and weekly hours there.

## Run
From theregistry:
```
flutter pub get
flutter analyze
flutter test
flutter run
```
Only a publishable client key is included in main.dart. RLS and RPC checks enforce authorization.
Email confirmation remains enabled according to the project's Auth settings. Complete confirmation
then return to login. Actual email delivery needs checking with a real approved account.
Android recovery requires the exact redirect URL `cce-skills-clinic://auth/recovery`
in Authentication → URL Configuration → Redirect URLs. Request a fresh reset from
the installed app and open the email link on the same phone for the PKCE exchange.

## API
Call appointment_action with action and payload:
- create: topic, optional custom_topic (required for Other), target_mentor_id, scheduled_at,
  course_code, professor_name, is_star.
- claim / join / ready / cancel: appointment_id.
- retarget: appointment_id, target_mentor_id (null reopens it).
- finalize: appointment_id, notes (required), rating (1–5), optional remedial_score for STAR.
- feedback: appointment_id, rating (1–5), optional notes. Skipping feedback requires no write.

All lifecycle table writes are denied directly to clients; use the RPC.
Shared session notes live in session_logs, feedback notes in mentee_feedback,
and author-only ratings in session_ratings. This deliberately improves the original
plan, which stored received ratings alongside shared notes.
Dates use timestamptz; send UTC from Flutter and display local time.

## Verification
verify_foundation.sql exercises authenticated actors with temporary users, then rolls back:
create → claim → both Ready → in_progress → finalize → feedback, plus STAR visibility,
unrelated-mentee access and rating privacy.
Direct client status updates, role edits, and anonymous appointment reads are denied.
The private approvals table intentionally has RLS without client policies (deny all).
