# Skills Clinic manual test notes — 29 November 2026

Reported from the Chrome mentor and Android mentee walkthrough. The core flow generally worked. These are observations and design requests, with unconfirmed causes left open.

## Run 1 — Targeted STAR session

| Step | Observed result | Follow-up |
| --- | --- | --- |
| 1. Mentor profile | Edits persisted in the database. The profile overview eventually showed the new name and details, but the delay made the save look unsuccessful. Sunday appeared missing in the weekly availability editor. | Show saved changes promptly and verify all seven days are discoverable on the tested viewport. |
| 2. Request form | Field values survived advancing to mentor selection. Returning home lost them. | Preserve the unsent draft when returning home and reopening the form. |
| 3. Mentor selection | Passed. | See picker polish under Run 2. |
| 4. Confirmation | Passed. | Improve request detail layout and confirmation interaction. |
| 5. Readiness | Readiness changes reload the room noticeably. | Update the changed participant’s status in place and promptly reflect it on the other device. |
| 6. QR check-in | Scanning did not work in the device test. | Manual Ready is preferred as a possible replacement. QR removal is a proposal. |
| 7–8. Completion and feedback | No separate result recorded for these steps in Run 1. | Replace the numeric rating dropdown with a tappable five-star control. |

## Other runs

- **Run 2 — Offline and off-topic mentor selection.** Flow worked. Improve the picker presentation.
- **Run 3 — Open request, manual readiness and non-STAR completion.** Flow worked. Add Expressive confirmation dialogs for consequential actions. Keep routine, reversible interactions quick.
- **Run 4 — Cancellation.** Mentee cancellation worked. The mentor screen did not update automatically. Refreshing showed what appeared to be a password-recovery error. Exact message and cause are unconfirmed.
- **Run 4 — Schedule validation.** Validation worked. Put start and end time together in one editor, with typed numeric values and up/down controls.
- **Run 4 — Navigation.** The earlier navigation crash did not recur. Keep bottom navigation visible in Profile.
- **Run 4 — Authentication and onboarding.** Google sign-in, logout and fresh-account onboarding worked. Chrome still shows the Supabase hostname on Google’s sign-in screen.

## Screenshot-specific design notes

- **Request details.** Align the yellow STAR program badge to the right. Use consistent typography and predictable label/value columns across requests and history. The STAR badge is separate from the five-star rating input.
- **Session room.** Carry the original request information into the confirmed room. Keep it collapsed by default behind a clearly labeled details toggle so readiness stays prominent.
- **Visual references in the chat.** Chrome sign-in prompt, Requested you / Web development request details, and the two-participant session room. Preserve the existing Expressive palette during revisions.

## December 3 follow-up after Chapter 3 documentation

- Reproduce the Active rooms list failing to update on the other device after a mentor claims a request. Verify both roles without manual refresh.
- Consider replacing Recent history on mentee Home with Active rooms. Keep the separate History tab. Review placement against the upcoming Figma redesign.
