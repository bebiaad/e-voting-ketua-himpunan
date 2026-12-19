import 'dart:io';
import 'dart:isolate';

import 'package:e_voting_ketua_himpunan/ballot.dart';
import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

// Each worker opens its own connection, then waits for the same start signal.
Future<Submission> race(String path, SendPort ready, Choice choice) =>
    Isolate.run(() async {
      final db = ElectionDatabase.open(path);
      final start = ReceivePort();
      try {
        ready.send(start.sendPort);
        await start.first;
        return db.ballots.submit('001', choice);
      } finally {
        start.close();
        db.close();
      }
    });

void main() {
  late String path;
  late ElectionDatabase db;
  late Database probe;
  late Choice a, b;
  const skip = Choice.abstain();

  setUp(() {
    final dir = Directory.systemTemp.createTempSync('ballot-test-');
    addTearDown(() => dir.deleteSync(recursive: true));
    path = '${dir.path}/register.db';
    db = ElectionDatabase.open(path);
    addTearDown(() => db.close());
    probe = sqlite3.open(path);
    addTearDown(probe.close);
    db.voters.add(Voter('001', 'Eka', '2025'));
    db.voters.add(Voter('002', 'Rani', '2025'));
    a = Choice.candidate(db.candidates.add('Sari').id);
    b = Choice.candidate(db.candidates.add('Sari').id);
    db.session.setOpen(true);
  });

  void counts(int first, int second, int abstain) {
    expect(
      probe.select('SELECT nim FROM participation').length,
      first + second + abstain,
    );
    expect(
      probe
          .select(
            'SELECT COALESCE(t.votes,0) AS n FROM candidates c '
            'LEFT JOIN candidate_totals t ON t.candidate_id=c.id ORDER BY c.id',
          )
          .map((row) => row['n']),
      [first, second],
    );
    expect(
      probe.select('SELECT votes FROM abstentions').single['votes'],
      abstain,
    );
  }

  test('AC-04 same names retain distinct IDs and a repeat changes nothing after restart', () {
    expect(db.ballots.submit(' 001 ', b), Submission.accepted);
    counts(0, 1, 0);
    db.session.setOpen(false);
    db.close();
    db = ElectionDatabase.open(path);
    db.session.setOpen(true);
    for (final choice in [a, b, skip]) {
      expect(db.ballots.submit('001', choice), Submission.duplicate);
      counts(0, 1, 0);
    }
    expect(probe.select('SELECT * FROM participation').columnNames, ['nim']);
  });

  test(
    'B1 close on another connection blocks both paths without consuming NIMs',
    () {
      final other = ElectionDatabase.open(path);
      addTearDown(other.close);
      expect(db.session.isOpen, isTrue);
      other.session.setOpen(false);
      expect(db.ballots.submit('001', a), Submission.closed);
      expect(db.ballots.submit('002', skip), Submission.closed);
      counts(0, 0, 0);
      other.session.setOpen(true);
      expect(db.ballots.submit('001', a), Submission.accepted);
      expect(db.ballots.submit('002', skip), Submission.accepted);
      other.session.setOpen(false);
      counts(1, 0, 1);
    },
  );

  test(
    'AC-01 ballot inputs persist 70 and 45 candidate votes plus 5 abstentions',
    () {
      for (var i = 3; i <= 200; i++) {
        db.voters.add(
          Voter(i.toString().padLeft(3, '0'), 'Example $i', '2025'),
        );
      }
      for (var i = 1; i <= 120; i++) {
        final choice = i <= 70
            ? a
            : i <= 115
            ? b
            : skip;
        expect(
          db.ballots.submit(i.toString().padLeft(3, '0'), choice),
          Submission.accepted,
        );
      }
      db.close();
      db = ElectionDatabase.open(path);
      expect(db.voters.registeredCount, 200);
      counts(70, 45, 5);
    },
  );

  test('B2 neither switch direction changes participation or any count', () {
    expect(db.ballots.submit('001', skip), Submission.accepted);
    expect(db.ballots.submit('001', a), Submission.duplicate);
    counts(0, 0, 1);
    expect(db.ballots.submit('002', a), Submission.accepted);
    expect(db.ballots.submit('002', skip), Submission.duplicate);
    counts(1, 0, 1);
  });

  test(
    'B4 concurrent candidate and abstention commit exactly one choice',
    () async {
      final ready = ReceivePort();
      addTearDown(ready.close);
      final results = Future.wait([
        race(path, ready.sendPort, a),
        race(path, ready.sendPort, skip),
      ]);
      final workers = await ready
          .take(2)
          .toList()
          .timeout(const Duration(seconds: 10));
      for (final worker in workers.cast<SendPort>()) {
        worker.send(true);
      }
      final responses = await results;
      expect(
        responses,
        unorderedEquals([Submission.accepted, Submission.duplicate]),
      );
      if (responses.first == Submission.accepted) {
        counts(1, 0, 0);
      } else {
        counts(0, 0, 1);
      }
    },
  );

  test('unknown NIM or missing candidate does not consume a vote', () {
    for (final nim in ['1', ' ', '003']) {
      expect(db.ballots.submit(nim, a), Submission.unregistered);
    }
    expect(
      db.ballots.submit('001', const Choice.candidate(99)),
      Submission.missingCandidate,
    );
    counts(0, 0, 0);
    expect(db.ballots.submit('001', a), Submission.accepted);
    counts(1, 0, 0);
  });

  test('failed count writes roll back both the increment and the NIM claim', () {
    for (final (operation, nim, choice) in [
      ('INSERT ON candidate_totals', '001', b),
      ('UPDATE ON abstentions', '002', skip),
    ]) {
      probe.execute(
        "CREATE TRIGGER stop_write AFTER $operation BEGIN SELECT RAISE(FAIL,'failure'); END",
      );
      expect(
        () => db.ballots.submit(nim, choice),
        throwsA(isA<SqliteException>()),
      );
      probe.execute('DROP TRIGGER stop_write');
      counts(0, 0, 0);
    }
    expect(db.ballots.submit('001', b), Submission.accepted);
    expect(db.ballots.submit('002', skip), Submission.accepted);
    counts(0, 1, 1);
  });
}
