import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../core/natures.dart';
import '../../core/type_matrix.dart';
import '../../providers/pokedex_provider.dart';
import '../../services/type_calculator.dart';
import '../../widgets/pagination_bar.dart';
import '../../widgets/type_badge.dart';

class DatabaseHubScreen extends StatelessWidget {
  const DatabaseHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tra cứu & Type Chart'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Type Chart'),
              Tab(text: 'Moves'),
              Tab(text: 'Items'),
              Tab(text: 'Abilities'),
              Tab(text: 'Natures'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _TypeChartTab(),
            _MovesTab(),
            _ItemsTab(),
            _AbilitiesTab(),
            _NaturesTab(),
          ],
        ),
      ),
    );
  }
}

class _TypeChartTab extends StatefulWidget {
  const _TypeChartTab();

  @override
  State<_TypeChartTab> createState() => _TypeChartTabState();
}

class _TypeChartTabState extends State<_TypeChartTab> {
  String _defType1 = 'fire';
  String? _defType2 = 'dark';
  String _atkType = 'water';

  Color _cellColor(double mult) {
    if (mult == 0.0) return const Color(0xFF475569);
    if (mult <= 0.25) return const Color(0xFF1E3A8A);
    if (mult < 1.0) return const Color(0xFF2563EB);
    if (mult >= 4.0) return const Color(0xFFDC2626);
    if (mult > 1.0) return const Color(0xFFF59E0B);
    return Colors.transparent;
  }

  String _multLabel(double mult) {
    if (mult == 0.0) return '0';
    if (mult == 0.25) return '¼';
    if (mult == 0.5) return '½';
    if (mult == 2.0) return '2';
    if (mult == 4.0) return '4';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final defendList = [_defType1, if (_defType2 != null && _defType2 != _defType1) _defType2!];
    final defResult = TypeCalculator.classify(
      TypeCalculator.defensiveProfile(defendList),
    );
    final atkResult = TypeCalculator.attackSummary(_atkType);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tính tương khắc phòng thủ (1–2 hệ)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _defType1,
                        decoration: const InputDecoration(labelText: 'Hệ 1'),
                        items: AppConstants.types
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text(AppConstants.titleCase(t)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _defType1 = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _defType2,
                        decoration: const InputDecoration(labelText: 'Hệ 2'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Không có'),
                          ),
                          ...AppConstants.types.map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(AppConstants.titleCase(t)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _defType2 = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (defResult.doubleWeaknesses.isNotEmpty)
                  _TypeListRow('Yếu ×4', defResult.doubleWeaknesses),
                if (defResult.weaknesses.isNotEmpty)
                  _TypeListRow('Yếu ×2', defResult.weaknesses),
                if (defResult.resistances.isNotEmpty)
                  _TypeListRow('Kháng ×0.5', defResult.resistances),
                if (defResult.doubleResistances.isNotEmpty)
                  _TypeListRow('Kháng ×0.25', defResult.doubleResistances),
                if (defResult.immunities.isNotEmpty)
                  _TypeListRow('Miễn nhiễm', defResult.immunities),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hiệu quả hệ tấn công',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _atkType,
                  decoration: const InputDecoration(labelText: 'Chọn hệ tấn công'),
                  items: AppConstants.types
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(AppConstants.titleCase(t)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _atkType = v);
                  },
                ),
                const SizedBox(height: 12),
                if (atkResult.superEffective.isNotEmpty)
                  _TypeListRow('Siêu hiệu quả ×2', atkResult.superEffective),
                if (atkResult.notVeryEffective.isNotEmpty)
                  _TypeListRow('Kém hiệu quả ×0.5', atkResult.notVeryEffective),
                if (atkResult.noEffect.isNotEmpty)
                  _TypeListRow('Vô hiệu ×0', atkResult.noEffect),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Ma trận đầy đủ 18 × 18 (vuốt ngang)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(
                      width: 58,
                      child: Text(
                        'Atk\\Def',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...AppConstants.types.map(
                      (d) => Container(
                        width: 30,
                        height: 24,
                        alignment: Alignment.center,
                        margin: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: AppConstants.typeColor(d),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          d.substring(0, 3).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                ...AppConstants.types.map(
                  (a) => Row(
                    children: [
                      Container(
                        width: 56,
                        height: 26,
                        alignment: Alignment.center,
                        margin: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: AppConstants.typeColor(a),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          AppConstants.titleCase(a),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...AppConstants.types.map((d) {
                        final m = TypeMatrix.get(a, d);
                        return Container(
                          width: 30,
                          height: 26,
                          alignment: Alignment.center,
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            color: _cellColor(m),
                            borderRadius: BorderRadius.circular(4),
                            border: m == 1.0
                                ? Border.all(
                                    color: Theme.of(context)
                                        .dividerColor
                                        .withValues(alpha: 0.4),
                                  )
                                : null,
                          ),
                          child: Text(
                            _multLabel(m),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TypeListRow extends StatelessWidget {
  final String label;
  final List<String> types;
  const _TypeListRow(this.label, this.types);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children:
                  types.map((t) => TypeBadge(type: t, compact: true)).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MovesTab extends StatefulWidget {
  const _MovesTab();

  @override
  State<_MovesTab> createState() => _MovesTabState();
}

class _MovesTabState extends State<_MovesTab> {
  static const int _pageSize = 20;
  String _query = '';
  String? _type;
  String? _cat;
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<PokedexProvider>().moves.where((m) {
      if (_type != null && m.type != _type) return false;
      if (_cat != null && m.category != _cat) return false;
      if (_query.isNotEmpty &&
          !m.displayName.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    final totalPages = (list.length / _pageSize).ceil().clamp(1, 999);
    final safePage = _page.clamp(1, totalPages);
    final pageList = list.skip((safePage - 1) * _pageSize).take(_pageSize).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Tìm chiêu thức (vd: Fake Out, Make It Rain)...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() {
                  _query = v;
                  _page = 1;
                }),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _type,
                      decoration: const InputDecoration(
                        labelText: 'Hệ',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Tất cả hệ'),
                        ),
                        ...AppConstants.types.map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(AppConstants.titleCase(t)),
                            )),
                      ],
                      onChanged: (v) => setState(() => _type = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _cat,
                      decoration: const InputDecoration(
                        labelText: 'Loại',
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Tất cả'),
                        ),
                        DropdownMenuItem(value: 'physical', child: Text('Physical')),
                        DropdownMenuItem(value: 'special', child: Text('Special')),
                        DropdownMenuItem(value: 'status', child: Text('Status')),
                      ],
                      onChanged: (v) => setState(() => _cat = v),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: pageList.length,
            itemBuilder: (context, idx) {
              final m = pageList[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          m.displayName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TypeBadge(type: m.type, compact: true),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 3),
                      Text(
                        '${AppConstants.titleCase(m.category)} · Power ${m.power ?? '—'} · Acc ${m.accuracy ?? '—'} · PP ${m.pp}${m.priority != 0 ? ' · Pri ${m.priority > 0 ? '+${m.priority}' : m.priority}' : ''}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(m.description, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        PaginationBar(
          currentPage: safePage,
          totalPages: totalPages,
          totalItems: list.length,
          onPageChanged: (p) => setState(() => _page = p),
        ),
      ],
    );
  }
}

class _ItemsTab extends StatefulWidget {
  const _ItemsTab();

  @override
  State<_ItemsTab> createState() => _ItemsTabState();
}

class _ItemsTabState extends State<_ItemsTab> {
  static const int _pageSize = 20;
  String _query = '';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<PokedexProvider>().items
        .where((i) => i.displayName.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final totalPages = (list.length / _pageSize).ceil().clamp(1, 999);
    final safePage = _page.clamp(1, totalPages);
    final pageList = list.skip((safePage - 1) * _pageSize).take(_pageSize).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm vật phẩm (vd: Assault Vest, Choice Scarf)...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() {
              _query = v;
              _page = 1;
            }),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: pageList.length,
            itemBuilder: (context, idx) {
              final item = pageList[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Image.network(
                    item.spriteUrl,
                    width: 34,
                    height: 34,
                    errorBuilder: (c, e, s) => const Icon(Icons.inventory_2),
                  ),
                  title: Text(
                    item.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    item.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              );
            },
          ),
        ),
        PaginationBar(
          currentPage: safePage,
          totalPages: totalPages,
          totalItems: list.length,
          onPageChanged: (p) => setState(() => _page = p),
        ),
      ],
    );
  }
}

class _AbilitiesTab extends StatefulWidget {
  const _AbilitiesTab();

  @override
  State<_AbilitiesTab> createState() => _AbilitiesTabState();
}

class _AbilitiesTabState extends State<_AbilitiesTab> {
  static const int _pageSize = 20;
  String _query = '';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final list = context.watch<PokedexProvider>().abilities
        .where((a) =>
            a.displayName.toLowerCase().contains(_query.toLowerCase()) ||
            a.description.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final totalPages = (list.length / _pageSize).ceil().clamp(1, 999);
    final safePage = _page.clamp(1, totalPages);
    final pageList = list.skip((safePage - 1) * _pageSize).take(_pageSize).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm Ability (vd: Intimidate, Grassy Surge)...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() {
              _query = v;
              _page = 1;
            }),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: pageList.length,
            itemBuilder: (context, idx) {
              final ab = pageList[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.auto_awesome, size: 18),
                  ),
                  title: Text(
                    ab.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    ab.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              );
            },
          ),
        ),
        PaginationBar(
          currentPage: safePage,
          totalPages: totalPages,
          totalItems: list.length,
          onPageChanged: (p) => setState(() => _page = p),
        ),
      ],
    );
  }
}

class _NaturesTab extends StatelessWidget {
  const _NaturesTab();

  @override
  Widget build(BuildContext context) {
    final list = NaturesData.all;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, idx) {
        final n = list[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.psychology_outlined, size: 18),
            ),
            title: Text(
              n.displayName,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            trailing: Text(
              n.effectLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        );
      },
    );
  }
}