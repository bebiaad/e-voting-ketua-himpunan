import 'dart:io';

import 'package:e_voting_ketua_himpunan/ballot.dart';
import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/results.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  ElectionResults tally(int registered, List<int> votes, {int abstain = 0}) =>
      ElectionResults(
        registered: registered,
        abstentions: abstain,
        isOpen: false,
        candidates: [
          for (final (index, count) in votes.indexed)
            (id: index + 1, label: 'Example', votes: count),
        ],
      );

  test('AC-01 abstentions affect turnout only', () {
    final r = tally(200, [70, 45], abstain: 5);
    expect(r.participants, 120);
    expect(r.valid, 115);
    expect(r.turnout, '60%');
    expect(r.share(r.candidates.first), '60,87%');
    expect(r.share(r.candidates.last), '39,13%');
    expect(r.winner?.id, 1);
  });
  test(
    'AC-02 and AC-03 suppress a winner, including overlapping conditions',
    () {
      final low = tally(200, [55, 35]);
      expect(low.lowTurnout, isTrue);
      expect(low.winner, isNull);
      final tie = tally(200, [50, 50]);
      expect(tie.lowTurnout, isFalse);
      expect(tie.tied, isTrue);
      expect(tie.winner, isNull);
      final both = tally(200, [25, 25, 25]);
      expect(both.lowTurnout, isTrue);
      expect(both.tied, isTrue);
      expect(both.winner, isNull);
    },
  );
  test('exact counts decide a close lead and turnout even if rounded values coincide', () {
    final r = tally(200003, [50001, 50000]);
    expect(r.lowTurnout, isTrue);
    expect(r.tied, isFalse);
    expect(r.winner, isNull);
    final above = tally(200002, [50000, 50001]);
    expect(above.winner?.id, 2);
    expect(
      above.share(above.candidates.first),
      above.share(above.candidates.last),
    );
  });
  test('lower tie, zero votes and exact half of a hundredth', () {
    final r = tally(32, [1, 30, 1, 0]);
    expect(r.winner?.id, 2);
    expect(r.share(r.candidates.first), '3,13%');
    expect(r.share(r.candidates.last), '0,00%');
  });
  test('absent rates cannot yield a winner', () {
    final empty = tally(0, []);
    expect(empty.turnout, isNull);
    expect(empty.winner, isNull);
    final abstain = tally(4, [0, 0], abstain: 4);
    expect(abstain.turnout, '100%');
    expect(abstain.share(abstain.candidates.first), isNull);
    expect(abstain.winner, isNull);
  });
  test('snapshot includes idle candidates, keeps duplicate names distinct and rejects inconsistent counts', () {
    final dir = Directory.systemTemp.createTempSync('results-test-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/register.db';
    final db = ElectionDatabase.open(path);
    addTearDown(db.close);
    db.voters.add(Voter('001', 'Eka', '2025'));
    db.candidates.add('Sari');
    final second = db.candidates.add('Sari');
    db.session.setOpen(true);
    expect(
      db.ballots.submit('001', Choice.candidate(second.id)),
      Submission.accepted,
    );
    final r = db.results();
    expect(r.winner?.id, second.id);
    expect(r.candidates.map((c) => c.votes), unorderedEquals([0, 1]));
    final probe = sqlite3.open(path);
    addTearDown(probe.close);
    probe.execute('UPDATE abstentions SET votes=1');
    expect(db.results, throwsA(isA<InconsistentResults>()));
  });
}
