import 'package:flutter/material.dart';

import 'results.dart';

const _muted = Color(0xff51696b);
const _teal = Color(0xff00695e);
const _panel = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xffdce7e5))),
);

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.results,
    required this.onRetry,
  });
  final ElectionResults? results;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = results;
    if (r == null) {
      return Center(
        child: TextButton(
          onPressed: onRetry,
          child: const Text('Hasil gagal dimuat. Coba lagi'),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            r.isOpen ? 'Hasil sementara' : 'Hasil pemilihan',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _Outcome(r),
          const SizedBox(height: 14),
          _Participation(r),
          const SizedBox(height: 22),
          const Text(
            'Perolehan suara',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Persentase dihitung dari suara sah saja.',
            style: TextStyle(color: _muted),
          ),
          const SizedBox(height: 12),
          if (r.candidates.isEmpty)
            const Text('Belum ada kandidat')
          else
            DecoratedBox(
              decoration: _panel,
              child: Column(
                children: [
                  for (final (i, c) in r.candidates.indexed) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: Color(0xffe0ebe8),
                      ),
                    _CandidateRow(
                      key: ValueKey('result-${c.id}'),
                      candidate: c,
                      share: r.share(c),
                      leading: r.winner?.id == c.id,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome(this.r);
  final ElectionResults r;

  @override
  Widget build(BuildContext context) {
    final winner = r.winner;
    final (icon, title, detail) = switch ((r.lowTurnout, r.tied)) {
      (true, true) => (
        Icons.info_outline_rounded,
        'Tidak ada pemenang',
        'Partisipasi di bawah 50% dan perolehan suara tertinggi seri.',
      ),
      (true, false) => (
        Icons.info_outline_rounded,
        'Tidak sah',
        'Partisipasi di bawah 50%. Tidak ada pemenang.',
      ),
      (false, true) => (
        Icons.how_to_vote_outlined,
        'Pemilihan ulang',
        'Perolehan suara tertinggi seri. Tidak ada pemenang.',
      ),
      (false, false) when winner != null => (
        Icons.emoji_events_outlined,
        r.isOpen ? 'Unggul sementara' : 'Pemenang',
        'ID kandidat ${winner.id}  ·  ${winner.votes} suara',
      ),
      _ => (
        Icons.ballot_outlined,
        'Belum ada suara sah',
        r.registered == 0
            ? 'Belum ada pemilih terdaftar.'
            : 'Persentase kandidat belum tersedia.',
      ),
    };
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: winner != null
              ? const [Color(0xff084843), _teal]
              : const [Color(0xff20353f), Color(0xff364f5b)],
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: const Color(0x20ffffff),
            foregroundColor: winner != null
                ? const Color(0xffffdf95)
                : Colors.white,
            radius: 22,
            child: Icon(icon, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: winner == null ? 20 : 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (winner != null)
                  Text(
                    winner.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 5),
                Text(detail, style: const TextStyle(color: Color(0xffe1f4f1))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Participation extends StatelessWidget {
  const _Participation(this.r);
  final ElectionResults r;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _panel,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Partisipasi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${r.participants} dari ${r.registered} pemilih',
                      style: const TextStyle(color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                r.turnout ?? '—',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _teal,
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: Color(0xffe0ebe8)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, n) in [
                ('Suara sah', r.valid),
                ('Abstain', r.abstentions),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(color: _muted)),
                      Text(
                        '$n',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  const _CandidateRow({
    super.key,
    required this.candidate,
    required this.share,
    required this.leading,
  });
  final CandidateTotal candidate;
  final String? share;
  final bool leading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  candidate.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'ID kandidat ${candidate.id}',
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                share ?? '—',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: leading ? _teal : null,
                ),
              ),
              Text(
                '${candidate.votes} suara',
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
