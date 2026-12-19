import 'package:sqlite3/sqlite3.dart';

class Voter {
  Voter(String nim, String name, String cohort)
    : nim = nim.trim(),
      name = name.trim(),
      cohort = cohort.trim() {
    if (this.nim.isEmpty || this.name.isEmpty || this.cohort.isEmpty) {
      throw ArgumentError('NIM, nama, dan angkatan wajib diisi.');
    }
  }

  final String nim;
  final String name;
  final String cohort;
}

class VoterRegister {
  VoterRegister(this._db);

  final Database _db;

  /// R for participation, independent of the current search.
  int get registeredCount =>
      _db.select('SELECT COUNT(*) AS total FROM voters').single['total'] as int;

  /// Returns false for a duplicate NIM without modifying the original record.
  bool add(Voter voter) {
    _db.execute(
      'INSERT INTO voters (nim, name, cohort) VALUES (?, ?, ?) '
      'ON CONFLICT(nim) DO NOTHING',
      [voter.nim, voter.name, voter.cohort],
    );
    return _db.updatedRows == 1;
  }

  List<Voter> all() => [
    for (final row in _db.select(
      'SELECT nim, name, cohort FROM voters ORDER BY rowid DESC',
    ))
      Voter(
        row['nim'] as String,
        row['name'] as String,
        row['cohort'] as String,
      ),
  ];
}
