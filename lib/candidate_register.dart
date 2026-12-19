import 'package:sqlite3/sqlite3.dart';

class Candidate {
  const Candidate._(this.id, this.label);

  final int id;
  final String label;

  factory Candidate._fromRow(Row row) =>
      Candidate._(row['id'] as int, row['label'] as String);
}

class CandidateRegister {
  CandidateRegister(this._db);

  final Database _db;

  int get registeredCount =>
      _db.select('SELECT COUNT(*) AS total FROM candidates').single['total']
          as int;

  Candidate add(String displayLabel) {
    final label = displayLabel.trim();
    if (label.isEmpty) throw ArgumentError('Nama tampilan wajib diisi.');
    _db.execute('INSERT INTO candidates (label) VALUES (?)', [label]);
    return Candidate._(_db.lastInsertRowId, label);
  }

  List<Candidate> all() => _db
      .select('SELECT id, label FROM candidates ORDER BY id DESC')
      .map(Candidate._fromRow)
      .toList();

  /// Ballots and recaps resolve a stored ID even if labels repeat or order changes.
  Candidate? byId(int id) {
    final rows = _db.select('SELECT id, label FROM candidates WHERE id = ?', [
      id,
    ]);
    return rows.isEmpty ? null : Candidate._fromRow(rows.single);
  }
}
