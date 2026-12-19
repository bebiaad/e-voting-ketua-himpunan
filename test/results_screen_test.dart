import 'package:e_voting_ketua_himpunan/ballot.dart';
import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/main.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ElectionDatabase db;
  setUp(() => db = ElectionDatabase.open(':memory:'));
  tearDown(() => db.close());

  // Send example ballots through the same transaction as the confirmation dialog.
  void election(int a, int b, int abstain, {bool close = true}) {
    final first = Choice.candidate(db.candidates.add('A').id);
    final second = Choice.candidate(db.candidates.add('B').id);
    db.session.setOpen(true);
    for (var i = 0; i < 200; i++) {
      final nim = i.toString().padLeft(4, '0');
      db.voters.add(Voter(nim, 'Example $i', '2025'));
      if (i < a + b + abstain) {
        final choice = i < a
            ? first
            : i < a + b
            ? second
            : const Choice.abstain();
        expect(db.ballots.submit(nim, choice), Submission.accepted);
      }
    }
    if (close) db.session.setOpen(false);
  }

  Future<void> showResults(WidgetTester t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 600);
    addTearDown(t.view.reset);
    await t.pumpWidget(ElectionApp(database: db));
    await t.tap(find.text('Hasil'));
    await t.pumpAndSettle();
  }

  void checkRow(int id, String name, int votes, String share) {
    final tile = find.byKey(ValueKey('result-$id'));
    for (final label in [name, 'ID kandidat $id', '$votes suara', share]) {
      expect(
        find.descendant(of: tile, matching: find.text(label)),
        findsOneWidget,
      );
    }
  }

  testWidgets(
    'AC-01 recap on a small phone shows the exact winner and shares',
    (t) async {
      election(70, 45, 5);
      await showResults(t);
      for (final label in [
        'Pemenang',
        '60%',
        '120 dari 200 pemilih',
        '115',
        '5',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('A'), findsNWidgets(2));
      expect(find.textContaining('0000'), findsNothing);
      checkRow(1, 'A', 70, '60,87%');
      checkRow(2, 'B', 45, '39,13%');
      await t.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await t.pumpAndSettle();
      expect(find.text('39,13%').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('AC-02 90 of 200 is invalid', (t) async {
    election(60, 25, 5);
    await showResults(t);
    expect(find.text('45%'), findsOneWidget);
    expect(find.text('Tidak sah'), findsOneWidget);
    expect(find.text('Pemenang'), findsNothing);
  });

  testWidgets('AC-03 tie for first with exactly half participating', (t) async {
    election(50, 50, 0);
    await showResults(t);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Pemilihan ulang'), findsOneWidget);
    expect(find.text('Pemenang'), findsNothing);
    checkRow(1, 'A', 50, '50,00%');
    checkRow(2, 'B', 50, '50,00%');
  });

  testWidgets(
    'same-name ballot choice survives a rejected retry and session close in the UI',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      db.voters.add(Voter('001', 'Eka', '2025'));
      db.candidates.add('Sari');
      db.candidates.add('Sari');
      await t.pumpWidget(ElectionApp(database: db));
      Future<void> tap(String label) async {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }

      await tap('Sesi');
      await tap('Buka sesi');
      await tap('Pilih');
      for (final option in ['ID kandidat 2', 'Abstain']) {
        await t.enterText(find.byType(TextField), '001');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        await tap(option);
        await tap('Periksa pilihan');
        await tap('Kirim suara');
        if (option == 'Abstain') {
          expect(find.text('NIM sudah digunakan'), findsOneWidget);
        } else {
          expect(find.text('Suara tercatat'), findsOneWidget);
          await tap('Pemilih berikutnya');
        }
      }
      await tap('Sesi');
      await tap('Tutup sesi');
      await tap('Hasil');
      expect(find.text('1 dari 1 pemilih'), findsOneWidget);
      expect(find.text('ID kandidat 2  ·  1 suara'), findsOneWidget);
      checkRow(1, 'Sari', 0, '0,00%');
      checkRow(2, 'Sari', 1, '100,00%');
    },
  );

  testWidgets('AC-04 a rejected second submission preserves displayed totals', (
    t,
  ) async {
    election(70, 45, 5, close: false);
    await showResults(t);
    checkRow(1, 'A', 70, '60,87%');
    expect(
      db.ballots.submit('0000', const Choice.abstain()),
      Submission.duplicate,
    );
    await t.tap(find.byTooltip('Perbarui status'));
    await t.pumpAndSettle();
    expect(find.text('120 dari 200 pemilih'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    checkRow(1, 'A', 70, '60,87%');
    checkRow(2, 'B', 45, '39,13%');
  });

  testWidgets(
    'B3 one abstention takes 49.5% to 50% without changing either share',
    (t) async {
      election(60, 39, 0, close: false);
      await showResults(t);
      expect(find.text('Hasil sementara'), findsOneWidget);
      expect(find.text('49,5%'), findsOneWidget);
      expect(find.text('Tidak sah'), findsOneWidget);
      checkRow(1, 'A', 60, '60,61%');
      checkRow(2, 'B', 39, '39,39%');
      expect(
        db.ballots.submit('0099', const Choice.abstain()),
        Submission.accepted,
      );
      db.session.setOpen(false);
      await t.tap(find.byTooltip('Perbarui status'));
      await t.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Pemenang'), findsOneWidget);
      expect(find.text('Hasil sementara'), findsNothing);
      checkRow(1, 'A', 60, '60,61%');
      checkRow(2, 'B', 39, '39,39%');
    },
  );

  testWidgets('low turnout and a tie show both facts without a winner', (
    t,
  ) async {
    election(40, 40, 0);
    await showResults(t);
    expect(find.text('Tidak ada pemenang'), findsOneWidget);
    expect(find.textContaining('50%'), findsOneWidget);
    expect(find.textContaining('seri'), findsOneWidget);
  });
  testWidgets(
    'no voters or valid votes shows absent rates and refreshes on entry',
    (t) async {
      await showResults(t);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Pemenang'), findsNothing);
      await t.tap(find.text('Sesi'));
      await t.pumpAndSettle();
      election(0, 0, 100);
      await t.tap(find.text('Hasil'));
      await t.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);
      checkRow(1, 'A', 0, '—');
      checkRow(2, 'B', 0, '—');
      expect(find.text('Pemenang'), findsNothing);
    },
  );
}
