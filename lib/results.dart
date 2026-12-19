typedef CandidateTotal = ({int id, String label, int votes});

class InconsistentResults implements Exception {
  const InconsistentResults();
}

/// One immutable snapshot. An empty tally has no leader or candidate shares.
class ElectionResults {
  ElectionResults({
    required this.isOpen,
    required this.registered,
    required this.abstentions,
    required List<CandidateTotal> candidates,
  }) : candidates = List.unmodifiable(candidates);

  final bool isOpen;
  final int registered;
  final int abstentions;
  final List<CandidateTotal> candidates;

  late final int valid = candidates.fold<int>(0, (sum, c) => sum + c.votes);
  int get participants => valid + abstentions;
  bool get lowTurnout => 2 * participants < registered;

  late final List<CandidateTotal> leaders = _leaders();
  List<CandidateTotal> _leaders() {
    if (valid == 0) return const [];
    final highest = candidates
        .reduce((a, b) => a.votes >= b.votes ? a : b)
        .votes;
    return List.unmodifiable(candidates.where((c) => c.votes == highest));
  }

  bool get tied => leaders.length > 1;
  CandidateTotal? get winner =>
      registered > 0 && !lowTurnout && leaders.length == 1
      ? leaders.single
      : null;
}

extension IndonesianRates on ElectionResults {
  String? share(CandidateTotal c) =>
      valid == 0 ? null : _percent(c.votes, valid);

  String? get turnout {
    if (registered == 0) return null;
    final text = _percent(participants, registered, compact: true);
    // Avoid showing a rounded 50% next to an invalid result.
    if (lowTurnout && text == '50%') return '<50%';
    return text;
  }

  // Round once to the nearest hundredth of a percent using integer counts.
  static String _percent(int part, int total, {bool compact = false}) {
    final hundredths = (part * 10000 + total ~/ 2) ~/ total;
    final whole = hundredths ~/ 100;
    final fraction = hundredths % 100;
    if (compact && fraction == 0) return '$whole%';
    final decimals = compact && fraction % 10 == 0
        ? (fraction ~/ 10).toString()
        : fraction.toString().padLeft(2, '0');
    return '$whole,$decimals%';
  }
}
