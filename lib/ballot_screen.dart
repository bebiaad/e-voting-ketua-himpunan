import 'package:flutter/material.dart';

import 'ballot.dart';
import 'candidate_register.dart';

class BallotScreen extends StatefulWidget {
  const BallotScreen({
    super.key,
    required this.isOpen,
    required this.candidates,
    required this.ballots,
    required this.refresh,
  });

  final bool? isOpen;
  final List<Candidate> candidates;
  final Ballots ballots;
  final VoidCallback refresh;

  @override
  State<BallotScreen> createState() => _BallotScreenState();
}

typedef _Option = ({int? id, String label});

class _BallotScreenState extends State<BallotScreen> {
  final _nim = TextEditingController();
  _Option? _selected;
  bool _busy = false;
  Submission? _result;
  String? _error;

  @override
  void dispose() {
    _nim.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(BallotScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen != true) {
      _nim.clear();
      _selected = null;
      _error = null;
    }
  }

  Future<void> _review() async {
    final nim = _nim.text.trim();
    final option = _selected;
    if (_busy || nim.isEmpty || option == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final id = option.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Kirim pilihan ini?'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('NIM $nim'),
            const SizedBox(height: 14),
            Text(
              option.label,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (id != null) Text('ID kandidat $id'),
            const SizedBox(height: 14),
            const Text('Setelah dikirim, pilihan tidak dapat diubah.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kirim suara'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    final choice = id == null ? const Choice.abstain() : Choice.candidate(id);
    try {
      _result = widget.ballots.submit(nim, choice);
      _error = switch (_result) {
        Submission.unregistered =>
          'NIM belum terdaftar. Periksa kembali NIM Anda.',
        Submission.missingCandidate =>
          'Kandidat tidak tersedia. Pilih kembali.',
        _ => null,
      };
      if (_result != Submission.unregistered) {
        _selected = null;
        _nim.clear();
      }
    } on Exception {
      _error = 'Status pengiriman belum diketahui. Periksa sesi sebelum mencoba lagi.';
    }
    setState(() => _busy = false);
    widget.refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_result == Submission.accepted || _result == Submission.duplicate) {
      final ok = _result == Submission.accepted;
      return _Notice(
        icon: ok
            ? Icons.check_circle_outline_rounded
            : Icons.info_outline_rounded,
        title: ok ? 'Suara tercatat' : 'NIM sudah digunakan',
        detail: ok
            ? 'Terima kasih sudah berpartisipasi.'
            : 'Suara sebelumnya tetap tercatat. Pilihan baru ditolak.',
        action: 'Pemilih berikutnya',
        onPressed: () {
          setState(() => _result = null);
          widget.refresh();
        },
      );
    }
    if (widget.isOpen != true) {
      final closed = widget.isOpen == false;
      return _Notice(
        icon: closed ? Icons.lock_outline_rounded : Icons.sync_problem_rounded,
        title: closed ? 'Sesi ditutup' : 'Status sesi belum tersedia',
        detail: _result == Submission.closed
            ? 'Sesi ditutup sebelum suara diterima. Suara tidak tercatat.'
            : 'Surat suara tersedia saat sesi dibuka.',
        action: 'Perbarui status',
        onPressed: widget.refresh,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const Text(
          'Surat suara',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Setiap NIM hanya dapat memilih sekali.',
          style: TextStyle(color: Color(0xff51696b)),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: _nim,
          decoration: const InputDecoration(
            labelText: 'NIM pemilih',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 24),
        const Text(
          'Pilih satu',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        RadioGroup<_Option>(
          groupValue: _selected,
          onChanged: (value) {
            FocusScope.of(context).unfocus();
            setState(() {
              _selected = value;
              _error = null;
            });
          },
          child: Column(
            children: [
              for (final c in widget.candidates)
                _tile((id: c.id, label: c.label)),
              _tile((id: null, label: 'Abstain')),
            ],
          ),
        ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy || _selected == null || _nim.text.trim().isEmpty
              ? null
              : _review,
          child: Text(_busy ? 'Menunggu konfirmasi…' : 'Periksa pilihan'),
        ),
      ],
    );
  }

  Widget _tile(_Option option) {
    final selected = option == _selected;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? const Color(0xffe3f8f0) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? const Color(0xff00695e) : const Color(0xffd8e3e2),
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: RadioListTile<_Option>(
          value: option,
          controlAffinity: ListTileControlAffinity.trailing,
          secondary: CircleAvatar(
            backgroundColor: option.id == null
                ? const Color(0xffedf1f2)
                : const Color(0xffccf4e6),
            foregroundColor: const Color(0xff00695e),
            child: option.id == null
                ? const Icon(Icons.remove_rounded)
                : Text(option.label.characters.first.toUpperCase()),
          ),
          title: Text(
            option.label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            option.id == null
                ? 'Tanpa memilih kandidat'
                : 'ID kandidat ${option.id}',
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onPressed,
  });
  final IconData icon;
  final String title, detail, action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 38,
              backgroundColor: const Color(0xffd1f3e8),
              child: Icon(icon, size: 40, color: const Color(0xff00695e)),
            ),
            const SizedBox(height: 20),
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(detail, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: onPressed, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
