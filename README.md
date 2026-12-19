# E-Voting Ketua Himpunan

Flutter app for electing a student association chair. This checkout implements [M1 · Voter records](https://github.com/bebiaad/e-voting-ketua-himpunan/issues/1), [M2 · Candidate records](https://github.com/bebiaad/e-voting-ketua-himpunan/issues/4), [M3 · Voting session](https://github.com/bebiaad/e-voting-ketua-himpunan/issues/3), [M4 · Ballot](https://github.com/bebiaad/e-voting-ketua-himpunan/issues/2), and [M5 · Results](https://github.com/bebiaad/e-voting-ketua-himpunan/issues/5).

## Run locally

Use Flutter with a Dart SDK compatible with `pubspec.yaml` and the toolchain for the target platform. For Linux, run these commands from the repository root.

```sh
flutter pub get
flutter run -d linux
```

On a configured Android or iOS development machine, use `flutter devices` and pass the device ID to `flutter run -d`.

## Check voter records

1. Tap **Tambah pemilih**. Enter example data such as NIM **00075**, name **Rani Putri**, and cohort **2025**.
2. Tap **Simpan pemilih**. Check all three fields and the total under **Pemilih terdaftar**.
3. Search by name, NIM or cohort. The total includes everyone even when filtering.
4. Try the same NIM again. The existing record and total stay unchanged.
5. Quit and reopen the app. The saved record should still appear.

## Check candidate records

1. Select **Kandidat** and tap **Tambah kandidat**.
2. Enter an example display name such as **Intan Permata** and tap **Simpan kandidat**.
3. Record the generated ID. Add another candidate with the same display name and check that the IDs differ.
4. Search by ID, switch to **Pemilih**, and check that voter records and the voter count are unchanged.
5. Reopen the app. Each candidate should have the same ID as before.

The display name is the only input for now. Additional candidate fields and editing permissions remain open. The ballot shows each candidate ID and stores counts by that ID, even when two labels match.

## Check the voting session

1. Open **Sesi**. A new register starts closed. Existing register entries are preserved.
2. Tap **Buka sesi**. The screen shows **Sesi terbuka**. Check the **Terbuka** shortcut on the voter and candidate tabs.
3. Quit and reopen the app. Confirm that the session remains open. Tap **Tutup sesi** and check **Sesi ditutup**.
4. Check that voter and candidate counts are unchanged. Reopening a session keeps the same election data.

The session status refreshes when switching tabs, resuming the app or tapping the refresh icon. Access permissions are undecided. This single-device prototype has no role restrictions.

## Check the ballot

Use example records on one installation. A submitted ballot persists across restarts and session changes.

1. With the session closed, open **Pilih**. The ballot is unavailable.
2. Open the session in **Sesi**, then return to **Pilih**. Enter a registered NIM, choose one candidate and tap **Periksa pilihan**.
3. Check the NIM and candidate ID. **Kembali** returns to the draft. **Kirim suara** submits it. The receipt shows **Suara tercatat** and omits both the NIM and choice.
4. Tap **Pemilih berikutnya**. Try the same NIM with **Abstain**. Expect **NIM sudah digunakan**. The original count stays in place.
5. Use another registered NIM to abstain, then retry with a candidate. The second submission is rejected.
6. Close and reopen voting. Repeat submissions are still rejected.

Both paths use `VotingSession.writeWhileOpen`. SQLite checks the session under the write lock, records the NIM once in `participation` and increments either `candidate_totals` or `abstentions` in the same transaction. A failed increment rolls back the NIM claim. A competing writer waits up to 1.5 seconds for the lock.

## Check the results

Open **Hasil** after submitting ballots. With voting open, **Hasil sementara** identifies a provisional result. Close voting in **Sesi** and return to **Hasil** for the outcome. The recap refreshes on entry, resume and manual refresh. It reads counts together and withholds the recap if participation records disagree with the counts.

The screen shows registered voters, participants, turnout, valid votes, abstentions and each candidate’s ID, count and percentage. Percentages exclude abstentions. A dash indicates an undefined rate. With low turnout and a tied lead together, the screen reports both facts and no winner. Priority remains undecided. The optional live chart is outside M5.

### Observed Flutter test results

The [recap tests](test/results_screen_test.dart) run the app with example records in a temporary SQLite database. They submit ballots through the same transaction as the UI and check the rendered results. A separate walkthrough selects the second of two identically named candidates in the UI, retries with an abstention, closes voting and checks the winning ID.

| Case | Example input | Observed |
| --- | --- | --- |
| AC-01 | 200 registered, A 70, B 45, 5 abstentions | 115 valid, 120 participants, 60% turnout. A wins with 60,87% against 39,13%. |
| AC-02 | 200 registered, A 60, B 25, 5 abstentions | 90 participants, 45% turnout. Tidak sah, no winner. |
| AC-03 | 200 registered, A 50, B 50, 0 abstentions | 50% turnout. Pemilihan ulang, no winner. |
| AC-04 | Retry an accepted NIM from AC-01 with an abstention | Rejected. Counts stay at 70, 45 and 5 with 120 participants. |
| B3 | 200 registered, A 60, B 39, then add one abstention | Turnout rises from 49,5% to 50%. A wins. Shares stay at 60,61% and 39,39%. |

## Local storage

Use sample data for development. Records are stored in a local SQLite file called `register.db` in the application support directory. Each installation has its own register. There is no synchronization or access control. The app checks the entered NIM against the register. Anyone with a registered NIM can submit it. Identity verification, permissions and ballot secrecy remain unresolved. Use this prototype for demonstrations only.

The repository trims outer whitespace and preserves NIM as text, including leading zeros. `VoterRegister.registeredCount` returns the total R for participation.

## Verify and build

```sh
flutter analyze
flutter test
flutter build linux --release
flutter build apk --debug --target-platform android-arm64
```

Keep the entire Linux bundle under `build/linux/x64/release/bundle/` together. Run the executable `e_voting_ketua_himpunan` inside it.

The Android ARM64 debug package is at `build/app/outputs/flutter-apk/app-debug.apk`.

The Flutter tests cover the registers, session state and the [ballot acceptance checks](docs/SRS.md#additional-acceptance-checks). They exercise duplicate submissions through the UI, a session closing during confirmation, concurrent submissions on two connections and failed writes.

[Product requirements](docs/PRD.md) · [Software requirements](docs/SRS.md) · [Technical design](docs/TDD.md)
