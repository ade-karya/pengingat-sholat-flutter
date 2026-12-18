import 'package:material_ui/material_ui.dart';

import '../data/dalil_data.dart';
import 'md_components.dart';
import 'prayer_style.dart';

class DalilScreen extends StatefulWidget {
  const DalilScreen({super.key});

  @override
  State<DalilScreen> createState() => _DalilScreenState();
}

class _DalilScreenState extends State<DalilScreen> {
  final TextEditingController _queryController = TextEditingController();
  String _query = '';
  String _filter = 'Semua';
  String? _expandedTitle;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <(String, List<Dalil>)>[];
    for (final (group, items) in DalilData.grouped()) {
      final filtered = items.where((d) {
        final matchesFilter = _filter == 'Semua' || d.category == _filter;
        final q = _query.toLowerCase();
        final matchesQuery = q.isEmpty ||
            d.title.toLowerCase().contains(q) ||
            d.translation.toLowerCase().contains(q) ||
            d.source.toLowerCase().contains(q) ||
            d.explanation.toLowerCase().contains(q) ||
            d.prayerGroup.toLowerCase().contains(q);
        return matchesFilter && matchesQuery;
      }).toList();
      if (filtered.isNotEmpty) grouped.add((group, filtered));
    }
    final shownCount =
        grouped.fold<int>(0, (sum, group) => sum + group.$2.length);

    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 132),
      children: <Widget>[
        const MdPageHeader(
          eyebrow: "Al-Qur'an & Hadits",
          title: 'Dalil & Sumber',
          subtitle:
              'Disusun per shalat mengikuti perjalanan sehari — dasar waktu, bacaan, dan sunnah tiap waktu. '
              'Nomor hadits mengikuti penomoran yang umum dipakai (Fathul Bari untuk Bukhari, '
              'Syarh Muslim untuk Muslim).',
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _queryController,
            onChanged: (value) => setState(() => _query = value),
            style: MdText.body,
            decoration: InputDecoration(
              labelText: 'Cari judul, lafal, atau sumber…',
              labelStyle: MdText.small,
              prefixIcon: const Icon(Icons.search, size: 21),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _queryController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close, size: 20),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MdColors.line, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MdColors.line, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: MdColors.blue, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final item in <String>['Semua', 'Wajib', 'Sunnah'])
                MdChoiceChip(
                  label: item,
                  selected: _filter == item,
                  onTap: () => setState(() => _filter = item),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            '$shownCount dalil ditampilkan'
            '${_query.isNotEmpty ? ' untuk “$_query”' : ''}',
            style: MdText.label,
          ),
        ),
        const SizedBox(height: 6),
        if (grouped.isEmpty)
          const MdEmptyState(
            icon: Icons.search_off,
            title: 'Tidak ditemukan',
            message:
                'Coba kata kunci lain, misalnya “rawatib”, “dhuha”, atau “waktu”.',
          ),
        for (final (group, items) in grouped) ...<Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
            child: _DalilGroupHeader(group: group, count: items.length),
          ),
          for (final dalil in items)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: _DalilCard(
                dalil: dalil,
                expanded: _expandedTitle == dalil.title,
                onTap: () => setState(() {
                  _expandedTitle =
                      _expandedTitle == dalil.title ? null : dalil.title;
                }),
              ),
            ),
        ],
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: MdInfoNote(
            'Hadits dengan derajat hasan (mis. qabliyah Ashar, Isyraq) ditandai apa adanya pada kartu '
            'masing-masing — tidak disamarkan sebagai sahih mutlak. Silakan verifikasi pada kitab '
            'induk / syarahnya.',
          ),
        ),
      ],
    );
  }
}

class _DalilGroupHeader extends StatelessWidget {
  const _DalilGroupHeader({required this.group, required this.count});

  final String group;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MdColors.blueSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MdColors.blue.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      child: Row(
        children: <Widget>[
          MdIconBadge(
            icon: dalilGroupIcon(group),
            size: 40,
            container: Colors.white70,
            color: MdColors.blue,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  group,
                  style: MdText.subtitle.copyWith(color: MdColors.blueDark),
                ),
                Text(
                  dalilGroupSubtitle(group),
                  style: MdText.small.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white70,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: MdColors.blue.withValues(alpha: 0.18),
                width: 1.5,
              ),
            ),
            child: Text(
              '$count dalil',
              style: MdText.label.copyWith(color: MdColors.blue),
            ),
          ),
        ],
      ),
    );
  }
}

class _DalilCard extends StatelessWidget {
  const _DalilCard({
    required this.dalil,
    required this.expanded,
    required this.onTap,
  });

  final Dalil dalil;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradeShort = dalil.grade.split(' (').first;
    final gradeContainer = dalil.grade.startsWith("Al-Qur'an")
        ? MdColors.blue
        : dalil.grade.contains('Hasan') && !dalil.grade.startsWith('Sahih')
            ? MdColors.goldSoft
            : dalil.grade.startsWith('Sahih')
                ? MdColors.blueSoft
                : MdColors.surfaceVariant;
    final gradeContent = dalil.grade.startsWith("Al-Qur'an")
        ? Colors.white
        : dalil.grade.contains('Hasan') && !dalil.grade.startsWith('Sahih')
            ? const Color(0xFF8A5A00)
            : dalil.grade.startsWith('Sahih')
                ? MdColors.blue
                : MdColors.muted;
    return MdCard(
      onTap: onTap,
      color: expanded ? MdColors.surfaceVariant : Colors.white,
      border: Border.all(
        color: expanded
            ? MdColors.blue.withValues(alpha: 0.28)
            : MdColors.line,
        width: 1.5,
      ),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        MdTag(
                          dalil.category,
                          container: dalil.category == 'Wajib'
                              ? MdColors.blue
                              : MdColors.goldSoft,
                          contentColor: dalil.category == 'Wajib'
                              ? Colors.white
                              : const Color(0xFF8A5A00),
                        ),
                        MdTag(
                          gradeShort,
                          container: gradeContainer,
                          contentColor: gradeContent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(dalil.title, style: MdText.subtitle),
                    const SizedBox(height: 2),
                    Text(dalil.source, style: MdText.small),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                size: 22,
                color: MdColors.blue,
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SizedBox(height: 8),
                      const Divider(height: 1, color: MdColors.line),
                      const SizedBox(height: 10),
                      MdArabicText(dalil.arabic),
                      const SizedBox(height: 8),
                      Text(
                        dalil.translation,
                        style: MdText.body.copyWith(
                          fontStyle: FontStyle.italic,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.verified,
                            size: 15,
                            color: MdColors.blue,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${dalil.source} • ${dalil.grade}',
                              style: MdText.small.copyWith(
                                color: MdColors.blue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(dalil.explanation, style: MdText.small),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
