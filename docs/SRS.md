# E-Voting Ketua Himpunan · Software requirements specification

**Draft** · [Product scope](PRD.md) · [Flutter design](TDD.md)

## Functional requirements

| ID | MVP issue | Observable behavior |
| --- | --- | --- |
| FR-01 | M1 | Record and display a voter's NIM, name and cohort. Use the number of registered voters for participation. |
| FR-02 | M2 | Record and display candidates. Each ballot choice maps to the same candidate in the recap. |
| FR-03 | M3 | Support opening and closing voting. Accept a submission only when voting is open at the time of acceptance. Reject both kinds of submission outside that state. |
| FR-04 | M4 | Accept one candidate selection or one abstention. Store abstentions separately. Either choice uses the NIM's single vote. Reject later attempts from that NIM. |
| FR-05 | M4 | A rejected submission changes neither participation nor candidate or abstention totals. Concurrent requests from one NIM can add at most one ballot. |
| FR-06 | M5 | Show registered voters, candidate totals, valid votes, abstentions, participation count and rate, candidate percentages and the outcome. |
| FR-07 | M5 | Apply the participation and highest-count rules below. Show no winner for an invalid result or a tie for the lead. |

## Counting contract

Let **R** be registered voters, **Cᵢ** the integer votes for candidate *i*, **V** the sum of candidate votes, **A** abstentions and **P = V + A** participants.

| Measure | Calculation | Interpretation |
| --- | --- | --- |
| Candidate share | Cᵢ / V × 100, where V > 0 | Show two decimal places. Abstentions never enter this denominator. Use a decimal comma in Indonesian, e.g. 60,87%. |
| Participation | P / R × 100, where R > 0 | Every accepted choice contributes once. |
| Invalid result | 2 × P < R, where R > 0 | Show *tidak sah*. Exactly 50% clears this threshold. |
| Tie for first | Two or more candidates share the highest count | Show *pemilihan ulang* with no winner. A tie below first place does not qualify. |
| Winner | Participation threshold met and a single leader with valid votes | Identify the leader by raw count. |

Compare integer counts before formatting. The table defines independent conditions. It leaves the display priority for overlapping conditions open.

## Worked examples

The four supplied acceptance cases have [observations from Flutter tests](../README.md#observed-flutter-test-results).

| Case | Given and action | Expected observation | Requirements |
| --- | --- | --- | --- |
| AC-01 | 200 registered, A 70, B 45, abstain 5 | 115 valid, 120 participants, 60% participation. A 60.87%, B 39.13%. A wins. | FR-01, FR-02, FR-04, FR-06, FR-07 |
| AC-02 | 200 registered, 90 total submissions accepted including any abstentions | 45% participation. Invalid result (*tidak sah*). No winner. | FR-06, FR-07 |
| AC-03 | A 50, B 50, tied for first | Re-election (*pemilihan ulang*). No winner. | FR-07 |
| AC-04 | A NIM that already voted submits again while voting is open | Reject the repeat. Preserve the original ballot and every total. | FR-03, FR-04, FR-05 |

AC-03 specifies no register size. To isolate the tie rule when a complete fixture is needed, use 200 registered and zero abstentions as **example setup**. That produces exactly 50% participation.

## Additional acceptance checks

| Case | Example setup | Expected observation |
| --- | --- | --- |
| B1 | Submit a candidate choice and an abstention from unused NIMs while closed. Repeat with voting open. | Neither closed attempt consumes a vote. Each open attempt can succeed once. |
| B2 | Start with an accepted abstention and retry for a candidate. Repeat in reverse with another NIM. | Both retries fail. One valid vote and one abstention remain. |
| B3 | 200 registered, A 60, B 39, then add one abstention | Participation moves from 49.5% to 50%. The result moves from invalid to A winning. Shares stay at 60.61% and 39.39%. |
| B4 | Two simultaneous submissions for the same unused NIM while open, one for A and one abstention | Exactly one is accepted under normal operation. Participation increases by one. Only the accepted choice changes its total. |

## Open decisions

- Which status takes priority when participation is below 50% and the lead is tied? Both rules exclude a winner.
- What should the recap display with no registered voters or no valid votes? The corresponding rate has no defined denominator.
- Which candidate fields are required? How are voters identified and register changes handled during voting? Who can manage records, control voting and view results?

Record decisions before implementing affected behavior. Do not infer extra election policy from sample data.
