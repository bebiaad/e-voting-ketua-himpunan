import 'package:e_voting_ketua_himpunan/election_database.dart';
import 'package:e_voting_ketua_himpunan/main.dart';
import 'package:e_voting_ketua_himpunan/voter_register.dart';
import 'package:e_voting_ketua_himpunan/voting_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ElectionDatabase db;
  setUp(() => db = ElectionDatabase.open(':memory:'));
  tearDown(() => db.close());

  Future<void> tap(WidgetTester tester, String title) async {
    final target = find.text(title);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'organizer opens and closes voting on a narrow phone without losing records',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 600);
      addTearDown(tester.view.reset);
      db.voters.add(Voter('00042', 'Eka', '2025'));
      final candidate = db.candidates.add('Putu');
      await tester.pumpWidget(ElectionApp(database: db));
      await tap(tester, 'Sesi');
      expect(find.text('Sesi ditutup'), findsOneWidget);
      await tap(tester, 'Buka sesi');
      expect(db.session.isOpen, isTrue);
      expect(find.text('Sesi terbuka'), findsOneWidget);
      await tap(tester, 'Pemilih');
      expect(find.text('NIM 00042'), findsOneWidget);
      await tap(tester, 'Sesi');
      await tap(tester, 'Tutup sesi');
      expect(db.session.isOpen, isFalse);
      expect(find.text('Sesi ditutup'), findsOneWidget);
      expect(db.voters.registeredCount, 1);
      expect(db.candidates.byId(candidate.id)?.label, 'Putu');
    },
  );

  testWidgets(
    'a stale open screen cannot authorize a write and refreshes on request',
    (tester) async {
      await tester.pumpWidget(ElectionApp(database: db));
      await tap(tester, 'Ditutup');
      await tap(tester, 'Buka sesi');
      db.session.setOpen(false);
      expect(find.text('Sesi terbuka'), findsOneWidget);
      expect(
        () => db.session.writeWhileOpen<int>((tx) => fail('unexpected write')),
        throwsA(isA<SessionClosed>()),
      );
      await tester.tap(find.byTooltip('Perbarui status'));
      await tester.pumpAndSettle();
      expect(find.text('Sesi ditutup'), findsOneWidget);
    },
  );

  testWidgets('returning to the session reads its current state', (
    tester,
  ) async {
    await tester.pumpWidget(ElectionApp(database: db));
    await tap(tester, 'Sesi');
    await tap(tester, 'Buka sesi');
    await tap(tester, 'Kandidat');
    db.session.setOpen(false);
    await tap(tester, 'Sesi');
    expect(find.text('Sesi ditutup'), findsOneWidget);
    expect(find.text('Tutup sesi'), findsNothing);
    expect(find.text('Buka sesi'), findsOneWidget);
  });
}
