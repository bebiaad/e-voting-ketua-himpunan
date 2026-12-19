import 'package:flutter/material.dart';

import 'record_form.dart';
import 'voter_register.dart';

class VoterForm extends StatelessWidget {
  const VoterForm({super.key, required this.register});

  final VoterRegister register;

  @override
  Widget build(BuildContext context) {
    return RecordForm(
      noun: 'pemilih',
      fields: const [
        ('NIM', TextCapitalization.none),
        ('Nama lengkap', TextCapitalization.words),
        ('Angkatan', TextCapitalization.none),
      ],
      onSave: (values) {
        final [nim, name, cohort] = values;
        return register.add(Voter(nim, name, cohort))
            ? null
            : 'NIM sudah terdaftar.';
      },
    );
  }
}
