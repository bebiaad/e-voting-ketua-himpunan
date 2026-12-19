import 'dart:io';

import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/voting_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late String path;
  late ElectionDatabase db;

  setUp(() {
    final directory = Directory.systemTemp.createTempSync('session-test-');
    addTearDown(() => directory.deleteSync(recursive: true));
    path = '${directory.path}/register.db';
    db = ElectionDatabase.open(path);
    addTearDown(() => db.close());
  });

  test(
    'FR-03 starts closed and preserves open and closed states across restarts',
    () {
      expect(db.session.isOpen, isFalse);
      db.session.setOpen(true);
      db.close();
      db = ElectionDatabase.open(path);
      expect(db.session.isOpen, isTrue);
      db.session.setOpen(false);
      db.close();
      db = ElectionDatabase.open(path);
      expect(db.session.isOpen, isFalse);
    },
  );

  test('B1 session check protects both kinds of write, including stale submissions', () {
    final organizer = ElectionDatabase.open(path);
    addTearDown(organizer.close);
    // Test-only counts stand in for the two M4 writes.
    final probe = sqlite3.open(path);
    addTearDown(probe.close);
    probe.execute('CREATE TABLE example_counts (kind TEXT)');
    List<Object?> counts() => probe
        .select('SELECT kind FROM example_counts ORDER BY rowid')
        .map((row) => row['kind'])
        .toList();
    int submit(String kind) => db.session.writeWhileOpen((tx) {
      tx.execute('INSERT INTO example_counts VALUES (?)', [kind]);
      return tx.updatedRows;
    });

    const choices = ['candidate', 'abstain'];
    for (final kind in choices) {
      expect(() => submit(kind), throwsA(isA<SessionClosed>()));
    }
    expect(counts(), isEmpty);
    organizer.session.setOpen(true);
    for (final kind in choices) {
      expect(submit(kind), 1);
    }
    expect(db.session.isOpen, isTrue);
    organizer.session.setOpen(false);
    for (final kind in choices) {
      expect(() => submit(kind), throwsA(isA<SessionClosed>()));
    }
    expect(counts(), choices);
    organizer.session.setOpen(true);
    expect(counts(), choices);
  });

  test('a close cannot interleave with an accepted write', () {
    final organizer = ElectionDatabase.open(path);
    addTearDown(organizer.close);
    db.session.setOpen(true);
    final result = db.session.writeWhileOpen((tx) {
      expect(tx.autocommit, isFalse);
      expect(
        () => organizer.session.setOpen(false),
        throwsA(isA<SqliteException>()),
      );
      return 42;
    });
    expect(result, 42);
    organizer.session.setOpen(false);
    expect(db.session.isOpen, isFalse);
  });

  test('an async callback cannot outlive the lock', () {
    db.session.setOpen(true);
    var started = false;
    expect(
      () => db.session.writeWhileOpen((tx) async {
        started = true;
        return 1;
      }),
      throwsArgumentError,
    );
    expect(started, isFalse);
  });

  test('a failing write rolls back and releases the session lock', () {
    db.session.setOpen(true);
    expect(
      () => db.session.writeWhileOpen<int>((tx) {
        tx.execute("INSERT INTO candidates (label) VALUES ('Test')");
        throw StateError('Example failure');
      }),
      throwsStateError,
    );
    expect(db.candidates.all(), isEmpty);
    db.session.setOpen(false);
    expect(db.session.isOpen, isFalse);
  });
}
