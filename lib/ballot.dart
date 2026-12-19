import 'voting_session.dart';

/// No selection is represented by an absent Choice in the form. The only
/// way to construct a Choice without a candidate is an explicit abstention.
final class Choice {
  const Choice.candidate(int id) : candidateId = id;
  const Choice.abstain() : candidateId = null;

  final int? candidateId;
}

enum Submission { accepted, closed, unregistered, duplicate, missingCandidate }

class Ballots {
  Ballots(this._session);
  final VotingSession _session;

  Submission submit(String nim, Choice choice) {
    final key = nim.trim();
    try {
      return _session.writeWhileOpen((tx) {
        final id = choice.candidateId;
        if (tx.select('SELECT 1 FROM voters WHERE nim = ?', [key]).isEmpty) {
          return Submission.unregistered;
        }
        if (id != null &&
            tx.select('SELECT 1 FROM candidates WHERE id = ?', [id]).isEmpty) {
          return Submission.missingCandidate;
        }

        tx.execute(
          'INSERT INTO participation (nim) VALUES (?) ON CONFLICT(nim) DO NOTHING',
          [key],
        );
        if (tx.updatedRows == 0) return Submission.duplicate;

        if (id == null) {
          tx.execute('UPDATE abstentions SET votes = votes + 1 WHERE id = 1');
        } else {
          tx.execute(
            '''
            INSERT INTO candidate_totals(candidate_id, votes) VALUES (?, 1)
            ON CONFLICT(candidate_id) DO UPDATE SET votes = votes + 1
          ''',
            [id],
          );
        }
        if (tx.updatedRows != 1) throw const CountUnavailable();
        return Submission.accepted;
      });
    } on SessionClosed {
      return Submission.closed;
    }
  }
}

class CountUnavailable implements Exception {
  const CountUnavailable();
}
