import 'dart:io';

import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('FR-02 adds candidates to an M1 database and resolves the same ID after restart', () {
    final temp = Directory.systemTemp.createTempSync('m2-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final path = '${temp.path}/register.db';
    final old = sqlite3.open(path);
    old.execute(
      'CREATE TABLE voters (nim TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL, cohort TEXT NOT NULL)',
    );
    old.execute("INSERT INTO voters VALUES ('00042', 'Eka', '2025')");
    old.close();

    final first = ElectionDatabase.open(path);
    final chosen = first.candidates.add("  D'Angga  ");
    final other = first.candidates.add("D'Angga");
    expect(other.id, isNot(chosen.id));
    first.close();

    final db = ElectionDatabase.open(path);
    addTearDown(db.close);
    expect(db.voters.registeredCount, 1);
    expect(db.voters.all().single.nim, '00042');
    expect(db.candidates.all().map((c) => c.id), [other.id, chosen.id]);
    final resolved = db.candidates.byId(chosen.id)!;
    expect(resolved.id, chosen.id);
    expect(resolved.label, "D'Angga");
    expect(db.candidates.byId(-1), isNull);
    expect(db.candidates.add('Rani').id, greaterThan(other.id));
  });

  test('empty labels cannot create unusable candidate choices', () {
    final db = ElectionDatabase.open(':memory:');
    addTearDown(db.close);
    expect(() => db.candidates.add('  '), throwsArgumentError);
    expect(db.candidates.all(), isEmpty);
  });
}
