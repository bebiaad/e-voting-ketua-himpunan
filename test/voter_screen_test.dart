import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/main.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ElectionDatabase db;
  setUp(() => db = ElectionDatabase.open(':memory:'));
  tearDown(() => db.close());

  Future<void> openForm(WidgetTester tester) async {
    await tester.tap(find.text('Tambah pemilih'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    final button = find.text('Simpan pemilih');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('add, read, and reject a duplicate on a narrow phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ElectionApp(database: db));
    expect(find.text('Belum ada pemilih'), findsOneWidget);
    for (final name in ['Rani Putri', 'Eka']) {
      await openForm(tester);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '00075');
      await tester.enterText(fields.at(1), name);
      await tester.enterText(fields.at(2), '2025');
      await save(tester);
      if (name == 'Rani Putri') {
        expect(find.text(name), findsOneWidget);
        expect(find.textContaining('00075'), findsOneWidget);
        expect(find.textContaining('2025'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
      }
    }
    expect(find.text('NIM sudah terdaftar.'), findsOneWidget);
    expect(db.voters.registeredCount, 1);
    expect(db.voters.all().single.name, 'Rani Putri');
  });

  testWidgets('incomplete form gives field feedback and can be cancelled', (
    tester,
  ) async {
    await tester.pumpWidget(ElectionApp(database: db));
    await openForm(tester);
    await save(tester);
    expect(find.text('Wajib diisi.'), findsNWidgets(3));
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(db.voters.registeredCount, 0);
  });

  testWidgets(
    'search by name, NIM or cohort leaves total independent of filter',
    (tester) async {
      db.voters.add(Voter('001', 'Citra', '2023'));
      db.voters.add(Voter('002', 'Rani', '2024'));
      await tester.pumpWidget(ElectionApp(database: db));
      for (final query in ['ciTRA', '001', '2023', 'absent', '']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        expect(
          find.text('Citra'),
          query == 'absent' ? findsNothing : findsOneWidget,
        );
        expect(
          find.text('Rani'),
          query.isEmpty ? findsOneWidget : findsNothing,
        );
      }
    },
  );

  testWidgets(
    'a new record clears a previous search and remains visible after reopening',
    (tester) async {
      db.voters.add(Voter('01', 'Citra', '2023'));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ElectionApp(database: db));
      await tester.enterText(find.byType(TextField), 'Citra');
      await tester.pumpAndSettle();
      await openForm(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '00-A');
      await tester.enterText(fields.at(1), 'Putu');
      await tester.enterText(fields.at(2), '2025');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('Putu'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(ElectionApp(database: db));
      expect(find.text('NIM 00-A'), findsOneWidget);
      expect(find.text('Putu'), findsOneWidget);
      expect(find.text('Angkatan 2025'), findsOneWidget);
    },
  );

  testWidgets('a filtered roster of 200 still reports 200 registered voters', (
    tester,
  ) async {
    for (var i = 1; i <= 200; i++) {
      db.voters.add(Voter(i.toString().padLeft(5, '0'), 'Pemilih $i', '2025'));
    }
    await tester.pumpWidget(ElectionApp(database: db));
    await tester.enterText(find.byType(TextField), '00001');
    await tester.pumpAndSettle();
    expect(find.text('NIM 00001'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(db.voters.registeredCount, 200);
  });
}
