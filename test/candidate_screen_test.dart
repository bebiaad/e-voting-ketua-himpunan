import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/main.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ElectionDatabase db;
  setUp(() => db = ElectionDatabase.open(':memory:'));
  tearDown(() => db.close());

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'create a candidate on a small phone and navigate back to voters',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      addTearDown(tester.view.reset);
      db.voters.add(Voter('00042', 'Eka', '2025'));
      await tester.pumpWidget(ElectionApp(database: db));
      await tap(tester, 'Kandidat');
      expect(find.text('Belum ada kandidat'), findsOneWidget);
      await tap(tester, 'Tambah kandidat');
      await tester.enterText(find.byType(TextFormField), '  Putu Sari  ');
      await tap(tester, 'Simpan kandidat');
      expect(find.text('Putu Sari'), findsOneWidget);
      expect(find.text('ID kandidat 1'), findsOneWidget);
      await tap(tester, 'Pemilih');
      expect(find.text('NIM 00042'), findsOneWidget);
      expect(db.voters.registeredCount, 1);
      await tap(tester, 'Kandidat');
      expect(find.text('Putu Sari'), findsOneWidget);
    },
  );

  testWidgets('empty label has feedback, dismissing saves nothing', (
    tester,
  ) async {
    await tester.pumpWidget(ElectionApp(database: db));
    await tap(tester, 'Kandidat');
    await tap(tester, 'Tambah kandidat');
    await tester.enterText(find.byType(TextFormField), '   ');
    await tap(tester, 'Simpan kandidat');
    expect(find.text('Wajib diisi.'), findsOneWidget);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(db.candidates.all(), isEmpty);
  });

  testWidgets(
    'same label, distinct IDs, search never changes total or identity',
    (tester) async {
      db.candidates.add('Intan');
      db.candidates.add('Intan');
      await tester.pumpWidget(ElectionApp(database: db));
      await tap(tester, 'Kandidat');
      expect(find.text('Intan'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), '1');
      await tester.pumpAndSettle();
      expect(find.text('Intan'), findsOneWidget);
      expect(find.text('ID kandidat 1'), findsOneWidget);
      expect(find.text('ID kandidat 2'), findsNothing);
      expect(find.text('2'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'INTAN');
      await tester.pumpAndSettle();
      expect(find.text('Intan'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Kandidat tidak ditemukan'), findsOneWidget);
      await tap(tester, 'Tambah kandidat');
      await tester.enterText(find.byType(TextFormField), 'Rani');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Rani'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    },
  );
}
