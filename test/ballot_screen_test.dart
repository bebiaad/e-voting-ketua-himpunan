import 'dart:io';

import 'package:e_voting_ketua_himpunan/ballot.dart';
import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/main.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sqlite3/sqlite3.dart';

void main() {
  late Database probe;
  late ElectionDatabase db;
  setUp(() {
    final dir = Directory.systemTemp.createTempSync('ballot-app-');
    final path = '${dir.path}/register.db';
    addTearDown(() => dir.deleteSync(recursive: true));
    db = ElectionDatabase.open(path);
    addTearDown(db.close);
    probe = sqlite3.open(path);
    addTearDown(probe.close);
    db.voters.add(Voter('00042', 'Eka', '2025'));
    db.voters.add(Voter('00057', 'Rani', '2024'));
    db.candidates.add('Putu');
    db.candidates.add('Intan');
  });
  void checkTotals(int abstain) {
    expect(probe.select('SELECT nim FROM participation').length, 1 + abstain);
    final tally = probe
        .select('SELECT candidate_id, votes FROM candidate_totals')
        .single;
    expect(tally['candidate_id'], 1);
    expect(tally['votes'], 1);
    expect(
      probe.select('SELECT votes FROM abstentions').single['votes'],
      abstain,
    );
  }

  Future<void> tap(WidgetTester t, String text) async {
    final target = find.text(text);
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<void> review(WidgetTester t, String nim, String choice) async {
    await t.enterText(find.byType(TextField), nim);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await tap(t, choice);
    await tap(t, 'Periksa pilihan');
  }

  testWidgets(
    'AC-04 a candidate vote cannot be replaced by an abstention on a small phone',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 600);
      addTearDown(t.view.reset);
      await t.pumpWidget(ElectionApp(database: db));
      await tap(t, 'Pilih');
      expect(find.text('Sesi ditutup'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tap(t, 'Sesi');
      await tap(t, 'Buka sesi');
      await tap(t, 'Pilih');
      await review(t, '00042', 'Putu');
      await tap(t, 'Kirim suara');
      expect(find.text('Suara tercatat'), findsOneWidget);
      expect(find.textContaining('00042'), findsNothing);
      expect(find.text('Putu'), findsNothing);
      checkTotals(0);
      await tap(t, 'Pemilih berikutnya');
      await review(t, '00042', 'Abstain');
      await tap(t, 'Kirim suara');
      expect(find.text('NIM sudah digunakan'), findsOneWidget);
      checkTotals(0);
      await tap(t, 'Pemilih berikutnya');
      await review(t, '00057', 'Abstain');
      await tap(t, 'Kirim suara');
      expect(find.text('Suara tercatat'), findsOneWidget);
      checkTotals(1);
      expect(
        db.ballots.submit('00057', const Choice.candidate(1)),
        Submission.duplicate,
      );
    },
  );

  testWidgets('B1 closing during confirmation refreshes the stale ballot', (
    t,
  ) async {
    db.session.setOpen(true);
    await t.pumpWidget(ElectionApp(database: db));
    await tap(t, 'Pilih');
    await review(t, '00042', 'Abstain');
    db.session.setOpen(false);
    await tap(t, 'Kirim suara');
    expect(find.text('Sesi ditutup'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    db.session.setOpen(true);
    expect(
      db.ballots.submit('00042', const Choice.abstain()),
      Submission.accepted,
    );
  });

  testWidgets('unknown NIM can be corrected before submitting again', (
    t,
  ) async {
    db.session.setOpen(true);
    await t.pumpWidget(ElectionApp(database: db));
    await tap(t, 'Pilih');
    await review(t, '42', 'Putu');
    await tap(t, 'Kirim suara');
    expect(find.textContaining('NIM belum terdaftar'), findsOneWidget);
    expect(probe.select('SELECT nim FROM participation'), isEmpty);
    await review(t, '00042', 'Putu');
    await tap(t, 'Kirim suara');
    checkTotals(0);
  });

  testWidgets('cancel, leave and return clears the pending NIM and choice', (
    t,
  ) async {
    db.session.setOpen(true);
    await t.pumpWidget(ElectionApp(database: db));
    await tap(t, 'Pilih');
    await review(t, '00042', 'Intan');
    await tap(t, 'Kembali');
    await tap(t, 'Pemilih');
    await tap(t, 'Pilih');
    expect(find.text('00042'), findsNothing);
    await t.enterText(find.byType(TextField), '00057');
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -400));
    await t.pumpAndSettle();
    expect(
      t
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Periksa pilihan'),
          )
          .onPressed,
      isNull,
    );
    expect(
      db.ballots.submit('00042', const Choice.abstain()),
      Submission.accepted,
    );
  });
}
