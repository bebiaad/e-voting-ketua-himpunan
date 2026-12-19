import 'package:flutter/material.dart';

import 'candidate_register.dart';
import 'record_form.dart';
import 'register_view.dart';

class CandidateScreen extends StatelessWidget {
  const CandidateScreen({super.key, required this.register});
  final CandidateRegister register;

  @override
  Widget build(BuildContext context) {
    return RegisterView<Candidate>(
      title: 'Kandidat',
      icon: Icons.co_present_rounded,
      emptyHint: 'Tambahkan nama tampilan untuk kandidat pertama.',
      searchHint: 'Cari nama atau ID kandidat',
      load: register.all,
      searchFields: (candidate) => [candidate.label, candidate.id.toString()],
      formBuilder: (_) => RecordForm(
        noun: 'kandidat',
        fields: const [('Nama tampilan', TextCapitalization.words)],
        onSave: (values) {
          register.add(values.single);
          return null;
        },
      ),
      rowBuilder: (candidate) => ListTile(
        key: ValueKey(candidate.id),
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xffe1eae8)),
          borderRadius: BorderRadius.circular(16),
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xffdff4ed),
          foregroundColor: const Color(0xff00695e),
          child: Text(candidate.label.characters.first.toUpperCase()),
        ),
        title: Text(
          candidate.label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('ID kandidat ${candidate.id}'),
      ),
    );
  }
}
