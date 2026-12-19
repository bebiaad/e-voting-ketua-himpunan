import 'package:sqlite3/sqlite3.dart';

class SessionClosed implements Exception {
  const SessionClosed();
}

class VotingSession {
  VotingSession(this._db);

  final Database _db;

  bool get isOpen {
    final rows = _db.select('SELECT is_open FROM voting_session WHERE id = 1');
    if (rows.isEmpty) throw const SessionUnavailable();
    return rows.single['is_open'] == 1;
  }

  void setOpen(bool open) {
    _db.execute('UPDATE voting_session SET is_open = ? WHERE id = 1', [
      open ? 1 : 0,
    ]);
    if (_db.updatedRows != 1) throw const SessionUnavailable();
  }

  /// Run the whole synchronous ballot write under the same lock as session changes.
  /// A cached screen state cannot authorize a submission.
  T writeWhileOpen<T extends Object>(T Function(Database tx) write) {
    _db.execute('BEGIN IMMEDIATE');
    try {
      if (!isOpen) throw const SessionClosed();
      // A callback that always throws returns Never, a subtype of Future too.
      if (write is Future<Object?> Function(Database) &&
          write is! Never Function(Database)) {
        throw ArgumentError('Session writes must be synchronous');
      }
      final result = write(_db);
      if (result is Future) {
        throw ArgumentError('Session writes must be synchronous');
      }
      _db.execute('COMMIT');
      return result;
    } catch (_) {
      if (!_db.autocommit) _db.execute('ROLLBACK');
      rethrow;
    }
  }
}

class SessionUnavailable implements Exception {
  const SessionUnavailable();
}
