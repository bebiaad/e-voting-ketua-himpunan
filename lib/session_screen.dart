import 'package:flutter/material.dart';

typedef SessionOverview = ({bool isOpen, int voters, int candidates});

class SessionScreen extends StatelessWidget {
  const SessionScreen({
    super.key,
    required this.overview,
    required this.onSetOpen,
    required this.onRetry,
    required this.onVoters,
    required this.onCandidates,
  });

  final SessionOverview? overview;
  final ValueChanged<bool> onSetOpen;
  final VoidCallback onRetry;
  final VoidCallback onVoters;
  final VoidCallback onCandidates;

  @override
  Widget build(BuildContext context) {
    final data = overview;
    if (data == null) {
      return Center(
        child: TextButton(
          onPressed: onRetry,
          child: const Text('Gagal memuat sesi. Coba lagi'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        const Text(
          'Sesi pemilihan',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _SessionCard(isOpen: data.isOpen, onSetOpen: onSetOpen),
        const SizedBox(height: 28),
        const Text(
          'Data pemilihan',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0xffe1eae8)),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _RegisterLink(
                label: 'Daftar pemilih',
                count: data.voters,
                icon: Icons.groups_outlined,
                onTap: onVoters,
              ),
              const Divider(height: 1, indent: 60, color: Color(0xffe1eae8)),
              _RegisterLink(
                label: 'Daftar kandidat',
                count: data.candidates,
                icon: Icons.co_present_outlined,
                onTap: onCandidates,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.isOpen, required this.onSetOpen});

  final bool isOpen;
  final ValueChanged<bool> onSetOpen;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: isOpen
              ? const [Color(0xff084843), Color(0xff00695e)]
              : const [Color(0xff20353f), Color(0xff364f5b)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0x20ffffff),
                  child: Icon(
                    isOpen
                        ? Icons.lock_open_rounded
                        : Icons.lock_outline_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      isOpen ? 'Sesi terbuka' : 'Sesi ditutup',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              isOpen
                  ? 'Pemilih dapat memilih kandidat atau abstain selama sesi terbuka.'
                  : 'Pilihan kandidat dan abstain tidak diterima selama sesi ditutup.',
              style: const TextStyle(
                color: Color(0xffedf7f5),
                fontSize: 15,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => onSetOpen(!isOpen),
              style: FilledButton.styleFrom(
                backgroundColor: isOpen
                    ? Colors.white
                    : const Color(0xffa5f3d3),
                foregroundColor: const Color(0xff003d34),
              ),
              icon: Icon(
                isOpen ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
                size: 19,
              ),
              label: Text(
                isOpen ? 'Tutup sesi' : 'Buka sesi',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegisterLink extends StatelessWidget {
  const _RegisterLink({
    required this.label,
    required this.count,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final int count;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: const Color(0xff00695e)),
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
