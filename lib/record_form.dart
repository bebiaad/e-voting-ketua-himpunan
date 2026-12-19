import 'package:flutter/material.dart';

class RecordForm extends StatefulWidget {
  const RecordForm({
    super.key,
    required this.noun,
    required this.fields,
    required this.onSave,
  });

  final String noun;
  final List<(String, TextCapitalization)> fields;

  /// Return a message to keep the form open, or null on success.
  final String? Function(List<String>) onSave;

  @override
  State<RecordForm> createState() => _RecordFormState();
}

class _RecordFormState extends State<RecordForm> {
  final _form = GlobalKey<FormState>();
  late final _values = List.filled(widget.fields.length, '');
  String? _error;

  void _save() {
    final form = _form.currentState!;
    if (!form.validate()) return;
    form.save();
    try {
      final error = widget.onSave(_values);
      if (error == null) {
        Navigator.pop(context, true);
      } else {
        setState(() => _error = error);
      }
    } on Exception {
      setState(() => _error = 'Gagal menyimpan ${widget.noun}. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Form(
            key: _form,
            onChanged: () {
              if (_error != null) setState(() => _error = null);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tambah ${widget.noun}',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                for (final (index, (label, capitalization))
                    in widget.fields.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: TextFormField(
                      decoration: InputDecoration(labelText: label),
                      autocorrect: false,
                      textCapitalization: capitalization,
                      onSaved: (value) => _values[index] = value!.trim(),
                      textInputAction: index == widget.fields.length - 1
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onFieldSubmitted: index == widget.fields.length - 1
                          ? (_) => _save()
                          : null,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Wajib diisi.'
                          : null,
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _save,
                  child: Text('Simpan ${widget.noun}'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
