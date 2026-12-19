import 'dart:io';

import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'FR-01 keeps all fields, text NIM and registered count across restarts',
    () {
      final directory = Directory.systemTemp.createTempSync('voter-test-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final path = '${directory.path}/register.db';
      final first = ElectionDatabase.open(path);
      try {
        expect(first.voters.registeredCount, 0);
        expect(first.voters.add(Voter('0012', "Ana D'Souza", '2024')), isTrue);
        expect(first.voters.add(Voter('12', 'Eka', '2023')), isTrue);
      } finally {
        first.close();
      }

      final reopened = ElectionDatabase.open(path);
      addTearDown(reopened.close);
      expect(reopened.voters.registeredCount, 2);
      final voter = reopened.voters.all().singleWhere((v) => v.nim == '0012');
      expect(voter.name, "Ana D'Souza");
      expect(voter.cohort, '2024');
    },
  );

  test('duplicate NIM cannot overwrite the first record or inflate R', () {
    final register = ElectionDatabase.open(':memory:');
    addTearDown(register.close);
    register.voters.add(Voter(' A-01 ', ' Eka ', ' 2023 '));
    expect(register.voters.add(Voter('A-01', 'Adi', '2025')), isFalse);
    expect(register.voters.registeredCount, 1);
    expect(register.voters.all().single.name, 'Eka');
    expect(register.voters.all().single.cohort, '2023');
  });

  test('blank fields cannot be saved', () {
    for (final values in [
      (' ', 'Eka', '2024'),
      ('01', ' ', '2024'),
      ('01', 'Eka', ''),
    ]) {
      expect(() => Voter(values.$1, values.$2, values.$3), throwsArgumentError);
    }
  });
}
