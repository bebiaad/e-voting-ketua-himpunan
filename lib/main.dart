import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'ballot_screen.dart';
import 'candidate_register.dart';
import 'candidate_screen.dart';
import 'election_database.dart';
import 'results.dart';
import 'results_screen.dart';
import 'session_screen.dart';
import 'voter_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final directory = await getApplicationSupportDirectory();
    final database = ElectionDatabase.open(
      path.join(directory.path, 'register.db'),
    );
    runApp(ElectionApp(database: database));
  } on Exception {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Data pemilihan gagal dibuka.'),
                TextButton(onPressed: main, child: const Text('Coba lagi')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ElectionApp extends StatelessWidget {
  const ElectionApp({super.key, required this.database});

  final ElectionDatabase database;

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xff00695e);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'E-Voting Ketua Himpunan',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: teal).copyWith(
          primary: teal,
          surface: Colors.white,
          onSurface: const Color(0xff142f30),
        ),
        scaffoldBackgroundColor: const Color(0xfff5f8f8),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xffd8e3e2)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: _Home(database: database),
    );
  }
}

class _Home extends StatefulWidget {
  const _Home({required this.database});
  final ElectionDatabase database;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;

  late final AppLifecycleListener _lifecycle;
  SessionOverview? _overview;
  ElectionResults? _results;
  List<Candidate> _options = const [];

  @override
  void initState() {
    super.initState();
    _readOverview();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _readOverview() {
    final db = widget.database;
    try {
      _results = _tab == 4 ? db.results() : null;
      _options = _tab == 3 ? db.candidates.all().reversed.toList() : const [];
      _overview = (
        isOpen: _results?.isOpen ?? db.session.isOpen,
        voters: _results?.registered ?? db.voters.registeredCount,
        candidates:
            _results?.candidates.length ?? db.candidates.registeredCount,
      );
    } on Exception {
      _results = null;
      _overview = null;
    }
  }

  void _refresh() => setState(_readOverview);

  void _select(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      _tab = index;
      _readOverview();
    });
  }

  void _setOpen(bool open) {
    try {
      widget.database.session.setOpen(open);
    } on Exception {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status sesi gagal diubah. Coba lagi.')),
      );
    }
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  _Header(
                    isOpen: _overview?.isOpen,
                    onSession: () => _select(2),
                    onRefresh: _tab >= 2 ? _refresh : null,
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      VoterScreen(register: widget.database.voters),
                      CandidateScreen(register: widget.database.candidates),
                      SessionScreen(
                        overview: _overview,
                        onSetOpen: _setOpen,
                        onRetry: _refresh,
                        onVoters: () => _select(0),
                        onCandidates: () => _select(1),
                      ),
                      // Dispose the draft when a voter leaves the ballot.
                      if (_tab == 3)
                        BallotScreen(
                          isOpen: _overview?.isOpen,
                          candidates: _options,
                          ballots: widget.database.ballots,
                          refresh: _refresh,
                        )
                      else
                        const SizedBox.shrink(),
                      if (_tab == 4)
                        ResultsScreen(results: _results, onRetry: _refresh),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xffccf4e6),
        selectedIndex: _tab,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Pemilih',
          ),
          NavigationDestination(
            icon: Icon(Icons.co_present_outlined),
            selectedIcon: Icon(Icons.co_present_rounded),
            label: 'Kandidat',
          ),
          NavigationDestination(
            icon: Icon(Icons.how_to_vote_outlined),
            selectedIcon: Icon(Icons.how_to_vote_rounded),
            label: 'Sesi',
          ),
          NavigationDestination(
            icon: Icon(Icons.ballot_outlined),
            selectedIcon: Icon(Icons.ballot_rounded),
            label: 'Pilih',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Hasil',
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.isOpen,
    required this.onSession,
    required this.onRefresh,
  });
  final bool? isOpen;
  final VoidCallback onSession;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact =
        size.width < 360 ||
        size.height < 640 ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, compact ? 8 : 20, 20, 0),
      child: Row(
        children: [
          if (!compact) ...[
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xffd1f3e8),
                borderRadius: BorderRadius.all(Radius.circular(13)),
              ),
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.how_to_vote_rounded,
                  color: Color(0xff00695e),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'E-Voting',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                if (!compact)
                  const Text(
                    'Ketua Himpunan',
                    style: TextStyle(color: Color(0xff51696b)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (onRefresh != null)
            IconButton(
              tooltip: 'Perbarui status',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            )
          else
            TextButton.icon(
              onPressed: onSession,
              style: TextButton.styleFrom(
                backgroundColor: isOpen == true
                    ? const Color(0xffd1f3e8)
                    : const Color(0xffe7eded),
                foregroundColor: isOpen == true
                    ? const Color(0xff005a4c)
                    : const Color(0xff42595a),
              ),
              icon: Icon(switch (isOpen) {
                true => Icons.lock_open_rounded,
                false => Icons.lock_outline_rounded,
                null => Icons.help_outline,
              }, size: 16),
              label: Text(switch (isOpen) {
                true => 'Terbuka',
                false => 'Ditutup',
                null => 'Cek sesi',
              }),
            ),
        ],
      ),
    );
  }
}
