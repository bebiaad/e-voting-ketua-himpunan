import 'package:sqlite3/sqlite3.dart';

import 'ballot.dart';
import 'candidate_register.dart';
import 'results.dart';
import 'voter_register.dart';
import 'voting_session.dart';

class ElectionDatabase {
  ElectionDatabase.open(String path) : _db = sqlite3.open(path) {
    try {
      _db.execute('''
        PRAGMA busy_timeout = 1500;
        PRAGMA foreign_keys = ON;
        CREATE TABLE IF NOT EXISTS voters (
          nim TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          cohort TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS candidates (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          label TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS voting_session (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          is_open INTEGER NOT NULL CHECK (is_open IN (0, 1))
        );
        INSERT INTO voting_session (id, is_open) VALUES (1, 0)
          ON CONFLICT(id) DO NOTHING;
        CREATE TABLE IF NOT EXISTS participation (
          nim TEXT PRIMARY KEY NOT NULL REFERENCES voters(nim)
        ) WITHOUT ROWID;
        CREATE TABLE IF NOT EXISTS candidate_totals (
          candidate_id INTEGER PRIMARY KEY REFERENCES candidates(id),
          votes INTEGER NOT NULL CHECK (votes >= 0)
        );
        CREATE TABLE IF NOT EXISTS abstentions (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          votes INTEGER NOT NULL CHECK (votes >= 0)
        );
        INSERT INTO abstentions (id, votes) VALUES (1, 0)
          ON CONFLICT(id) DO NOTHING;
      ''');
    } catch (_) {
      _db.close();
      rethrow;
    }
  }

  final Database _db;
  late final voters = VoterRegister(_db);
  late final candidates = CandidateRegister(_db);

  late final session = VotingSession(_db);
  late final ballots = Ballots(session);

  // One SELECT gives all rows the same SQLite read snapshot, even when
  // another connection submits a ballot. Keep a row for an empty slate.
  ElectionResults results() {
    final rows = _db.select('''
      SELECT s.is_open, a.votes AS abstentions,
             (SELECT COUNT(*) FROM voters) AS registered,
             (SELECT COUNT(*) FROM participation) AS claims,
             c.id, c.label, COALESCE(t.votes, 0) AS votes
      FROM voting_session s CROSS JOIN abstentions a
      LEFT JOIN candidates c ON 1 = 1
      LEFT JOIN candidate_totals t ON t.candidate_id = c.id
      WHERE s.id = 1 AND a.id = 1
      ORDER BY votes DESC, c.id
    ''');
    if (rows.isEmpty) throw const InconsistentResults();
    final first = rows.first;
    final result = ElectionResults(
      isOpen: first['is_open'] == 1,
      registered: first['registered'] as int,
      abstentions: first['abstentions'] as int,
      candidates: [
        for (final row in rows)
          if (row['id'] != null)
            (
              id: row['id'] as int,
              label: row['label'] as String,
              votes: row['votes'] as int,
            ),
      ],
    );
    if (result.participants != first['claims'] ||
        result.participants > result.registered) {
      throw const InconsistentResults();
    }
    return result;
  }

  void close() => _db.close();
}
