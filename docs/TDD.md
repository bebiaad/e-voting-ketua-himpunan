# E-Voting Ketua Himpunan · Technical design document

**Proposed Flutter design** · [MVP scope](PRD.md) · [Voting requirements and examples](SRS.md)

The hardest constraint is accepting a ballot exactly once for a NIM while the session is open. A second device or a stale screen can bypass a disabled button. Use one authoritative write operation for both candidate votes and abstentions.

## Flutter responsibilities

| Component | Responsibility | Scope |
| --- | --- | --- |
| Voter and candidate views | Follow the supplied mobile designs when available. Preserve NIM as text, including leading zeros. Bind candidate selections to stable IDs. | M1, M2 |
| Session controls and ballot | Read session state. Submit one choice and show pending, accepted or rejected feedback. Refresh state after a stale submission. | M3, M4 |
| Election repository | Expose record reads and writes, session changes, ballot submission and a consistent recap snapshot. Hide storage details from widgets. | M1–M5 |
| Dart tally calculator | Derive participation, shares, leading candidates and threshold flags from one snapshot. Keep presentation rounding out of decisions. | M5 |
| Recap view | Format the calculated values and status. A future chart can subscribe to the same snapshots. | M5, later chart |

## Data and storage

- **Register** holds NIM, name and cohort. **Candidate records** use an internal ID and a display label. Required candidate fields are open.
- **Session state** determines whether voting is open. Opening and closing update this state without clearing participation.
- **Participation records** identify NIMs that have already voted in this election. Enforce uniqueness in durable storage across both choices.
- **Ballot totals** hold candidate counts by ID and a separate abstention count. Keep choices out of participation records and NIMs out of the recap. This separation alone does not establish ballot secrecy.

For multiple devices, all clients need a shared authority that can commit related changes together. For a single-device prototype, a transactional local store can provide the same interface on that device. Deployment model, identity verification and storage provider remain undecided. A cloud source repository does not supply shared voting state.

## Ballot write contract

Input is a NIM and exactly one choice, either a candidate ID or abstention. The following changes form one transaction, so all succeed or none take effect.

1. Read the authoritative session state in an order shared with open and close operations. Reject a closed session.
2. Claim the NIM with a unique write. Reject an existing claim, including one created by another device during this submission.
3. Increment exactly one candidate count or the separate abstention count. Roll back the claim if the increment fails.
4. Commit before reporting success. Re-read committed state after a lost response. A failed retry alone cannot establish which choice was accepted.

If close takes effect first, the write fails. If a ballot commits first, it stays counted after close. A failed transaction leaves no partial claim or count. The widgets may suppress repeated taps for convenience.

## Recap contract

Read the register count, candidate counts including zeroes, and abstention count together. Compare the sum of candidate counts plus abstentions to the participation record count as a consistency check. Use the [counting contract](SRS.md#counting-contract) for all calculations.

Return the leaders and the low-participation flag independently. For a tie below the participation threshold, retain both facts and suppress the winner. Leave display precedence to the product decision. Represent an undefined rate as absent so the UI never divides by zero. Use locale-aware formatting for percentages and keep two digits after the decimal separator for candidate shares.

## Test-first implementation plan

When implementation is authorized, write a failing check for each behavior, implement it, then refactor with the check passing.

| Layer | Checks to write | Evidence to capture |
| --- | --- | --- |
| Dart calculator | AC-01, AC-02, AC-03, B3 | Counts, candidate shares, participation, leaders and status |
| Storage integration | AC-04, B1, B2, B4, close during submission, failed increment | Accepted and rejected responses plus committed counts and NIM claims |
| Flutter widgets | Record fields, both ballot paths, closed state, duplicate feedback, Indonesian percentage formatting | Displayed values and action state |
| App walkthrough | Repeat AC-01 through AC-04 using the real data path | Setup, expected and observed behavior, pass or fail for each case |

These are planned checks. A review of this document cannot establish that the app enforces the rules.
