# E-Voting Ketua Himpunan · Product requirements

**Draft for MVP planning** · [Software requirements](SRS.md) · [Flutter technical design](TDD.md)

## Goal

Run a student association chair election from a Flutter app. An organizer can prepare the voter and candidate lists, open and close voting, and explain the outcome from the recap. A voter can choose one candidate or abstain and see whether the submission was accepted.

## First release

The following rows are proposed issue boundaries. Each issue can use the linked specification and its acceptance checks. The organizer and voter describe workflows. Access permissions still need a decision.

| Issue | User outcome | Acceptance check | Depends on |
| --- | --- | --- | --- |
| M1 · Voter records | The organizer can record and view NIM (student number), name and cohort (angkatan). | A saved record shows all three values. The register provides the voter count used in the recap. | — |
| M2 · Candidate records | The organizer can record and view candidates. | Each candidate can be identified consistently on the list, ballot and recap. | — |
| M3 · Voting session | The organizer can open and close voting. | The app reflects the current state. A closed session blocks both choices, including submissions from a stale screen. | — |
| M4 · Ballot | The voter can choose one candidate or abstain. | One NIM can contribute once. A subsequent attempt leaves all counts unchanged, even if the voter switches choices. | M1, M2, M3 |
| M5 · Results | The organizer can read the counts, percentages, participation and outcome. | The recap distinguishes abstentions from candidate votes and reproduces all applicable worked examples. | M1, M2, M4 |

**Later enhancement** — A live chart can reuse the recap totals and refresh after each accepted ballot. The MVP can ship without it.

## Release evidence

Use the four [worked examples](SRS.md#worked-examples) in the app. Record the observed recap or rejection for each example. Include the registered count and separate abstention count wherever specified. Check both paths through the session gate and the exact 50% boundary. Resolve the [open decisions](SRS.md#open-decisions) that affect the release before claiming full coverage.

This draft describes intended behavior. No implementation or test run is implied.
