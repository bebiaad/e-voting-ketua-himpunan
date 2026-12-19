import 'package:flutter/material.dart';

class RegisterView<T> extends StatefulWidget {
  const RegisterView({
    super.key,
    required this.title,
    required this.icon,
    required this.searchHint,
    required this.emptyHint,
    required this.load,
    required this.searchFields,
    required this.formBuilder,
    required this.rowBuilder,
  });

  final String title;
  final IconData icon;
  final String searchHint;
  final String emptyHint;
  final List<T> Function() load;
  final List<String> Function(T) searchFields;
  final WidgetBuilder formBuilder;
  final Widget Function(T) rowBuilder;

  @override
  State<RegisterView<T>> createState() => _RegisterViewState<T>();
}

class _RegisterViewState<T> extends State<RegisterView<T>> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  List<T>? _records;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    try {
      _records = widget.load();
    } on Exception {
      _records = null;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _addRecord() async {
    FocusScope.of(context).unfocus();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 540),
      builder: widget.formBuilder,
    );
    if (!mounted || saved != true) return;
    _search.clear();
    _scroll.jumpTo(0);
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (records == null) {
      return Center(
        child: TextButton(
          onPressed: () => setState(_load),
          child: const Text('Gagal memuat daftar. Coba lagi'),
        ),
      );
    }
    final query = _search.text.trim().toLowerCase();
    final matches = query.isEmpty
        ? records
        : records
              .where(
                (record) => widget
                    .searchFields(record)
                    .any((s) => s.toLowerCase().contains(query)),
              )
              .toList();
    final compact = MediaQuery.sizeOf(context).height < 640;
    return CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(20, compact ? 12 : 24, 20, 16),
          sliver: SliverList.list(
            children: [
              _Summary(
                title: widget.title,
                icon: widget.icon,
                total: records.length,
                onAdd: _addRecord,
              ),
              SizedBox(height: compact ? 16 : 28),
              Text(
                'Daftar ${widget.title.toLowerCase()}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (records.isNotEmpty) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: widget.searchHint,
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (matches.isEmpty)
          SliverToBoxAdapter(
            child: _EmptyList(
              title: widget.title,
              hint: widget.emptyHint,
              searching: records.isNotEmpty,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.separated(
              itemCount: matches.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) => widget.rowBuilder(matches[index]),
            ),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.title,
    required this.icon,
    required this.total,
    required this.onAdd,
  });
  final String title;
  final IconData icon;

  final int total;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xff084843), Color(0xff00695e)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 12,
            top: 4,
            child: ExcludeSemantics(
              child: Icon(icon, size: 108, color: const Color(0x22ffffff)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$title terdaftar',
                  style: const TextStyle(
                    color: Color(0xffcdf5eb),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffa5f3d3),
                    foregroundColor: const Color(0xff003d34),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    'Tambah ${title.toLowerCase()}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({
    required this.title,
    required this.hint,
    required this.searching,
  });
  final String title;
  final String hint;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
      child: Column(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xffdeefeb),
            child: Icon(
              searching ? Icons.search_off_rounded : Icons.badge_outlined,
              size: 32,
              color: const Color(0xff00695e),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            searching
                ? '$title tidak ditemukan'
                : 'Belum ada ${title.toLowerCase()}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            searching ? 'Coba kata kunci lain.' : hint,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xff51696b)),
          ),
        ],
      ),
    );
  }
}
