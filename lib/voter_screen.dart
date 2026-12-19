import 'package:flutter/material.dart';

import 'register_view.dart';
import 'voter_form.dart';
import 'voter_register.dart';

class VoterScreen extends StatelessWidget {
  const VoterScreen({super.key, required this.register});
  final VoterRegister register;

  @override
  Widget build(BuildContext context) {
    return RegisterView<Voter>(
      title: 'Pemilih',
      icon: Icons.groups_rounded,
      emptyHint: 'Tambahkan pemilih pertama dengan NIM, nama, dan angkatan.',
      searchHint: 'Cari nama, NIM, atau angkatan',
      load: register.all,
      searchFields: (voter) => [voter.name, voter.nim, voter.cohort],
      formBuilder: (_) => VoterForm(register: register),
      rowBuilder: (voter) => _VoterRow(voter: voter),
    );
  }
}

class _VoterRow extends StatelessWidget {
  const _VoterRow({required this.voter});
  final Voter voter;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffe1eae8)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xffdff4ed),
              foregroundColor: const Color(0xff00695e),
              child: Text(voter.name.characters.first.toUpperCase()),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    voter.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Text('NIM ${voter.nim}'),
                      Text('Angkatan ${voter.cohort}'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
