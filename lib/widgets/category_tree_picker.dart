import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// One row of the buyer category tree the server sends (`category_tree`, the same data as the web picker).
/// Groups have no id and carry the server's [key]: `admin` (shown as "Default categories") first, then one
/// `city:...` group per seller city. The seller level in between is not shown to the buyer (the web shows only
/// city / category paths), so a city lists the categories of every seller in it.
class CategoryTreeNode {
  const CategoryTreeNode({this.id, required this.name, this.children = const [], this.key = ''});

  final int? id;
  final String name;
  final List<CategoryTreeNode> children;

  /// The group key (`admin`, `city:...`); empty on category rows.
  final String key;

  bool get isDefaultGroup => key == 'admin';

  /// This node's id and every id under it.
  Iterable<int> get ids sync* {
    if (id != null) yield id!;
    for (final child in children) {
      yield* child.ids;
    }
  }

  static CategoryTreeNode _parse(Map raw) {
    final kids = raw['children'] is List ? raw['children'] as List : const [];
    return CategoryTreeNode(
      id: int.tryParse('${raw['id'] ?? ''}'),
      name: '${raw['name'] ?? raw['category_name'] ?? ''}'.trim(),
      children: _flattenSellers(kids),
    );
  }

  /// Seller rows (`key: seller:...`) are replaced by their categories.
  static List<CategoryTreeNode> _flattenSellers(List raw) => [
        for (final item in raw.whereType<Map>())
          if ('${item['key'] ?? ''}'.startsWith('seller:'))
            ..._flattenSellers(item['children'] is List ? item['children'] as List : const [])
          else
            _parse(item),
      ];

  /// The groups from the server, empty ones left out. The admin group is shown as "Default categories".
  static List<CategoryTreeNode> groupsFrom(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final group in raw.whereType<Map>())
        if (group['children'] is List && (group['children'] as List).isNotEmpty)
          CategoryTreeNode(
            key: '${group['key'] ?? ''}',
            name: group['key'] == 'admin' ? 'Default categories' : '${group['name'] ?? ''}',
            children: _flattenSellers(group['children'] as List),
          ),
    ].where((group) => group.children.isNotEmpty).toList();
  }
}

/// A category row of the cascade, with where it sits.
class _Row {
  _Row(this.node, this.group, this.parent, this.path);

  final CategoryTreeNode node;
  final CategoryTreeNode group;
  final int? parent;

  /// "Default categories / Chana Dal": the group and the categories above it, with this one.
  final String path;

  int get id => node.id!;
}

/// One option of a cascade step (a city or a category).
class _Option {
  const _Option({required this.key, required this.name, this.context, required this.checked, this.enabled = true,
      this.badge});

  final String key;
  final String name;
  final String? context;
  final bool checked;
  final bool enabled;
  final String? badge;
}

/// Buyer category picker, built like the seller's Create Offer category steps: one dropdown field per step -
/// City, then Category, Subcategory and Product Quality. Each field opens a list with a search box, "Select all"
/// and a tick box per row, so many can be picked at once. Default (admin) categories are always offered; a city
/// adds the categories of its sellers (only sellers with the buyer's branch and tag are sent by the server).
///
/// Same rules as the web picker: ticking a category selects that category (a main category alone covers
/// everything under it) and opens its sub-categories in the next step; unticking also clears everything under
/// it. [disabled] ids cannot be selected (a parent that is only there to reach approved sub-categories, or one
/// already approved / waiting) - when something under them is still free, ticking them only opens the next step.
/// [badges] shows a label next to an id (e.g. "Pending").
class CategoryTreePicker extends StatefulWidget {
  const CategoryTreePicker({
    super.key,
    required this.groups,
    required this.selected,
    required this.onChanged,
    this.disabled = const {},
    this.badges = const {},
    this.emptyText = 'No categories to show.',
  });

  final List<CategoryTreeNode> groups;
  final Set<int> selected;
  final Set<int> disabled;
  final Map<int, String> badges;
  final ValueChanged<Set<int>> onChanged;
  final String emptyText;

  static String stepLabel(int depth) => const ['Category', 'Subcategory', 'Product Quality'][depth.clamp(0, 2)];

  @override
  State<CategoryTreePicker> createState() => _CategoryTreePickerState();
}

class _CategoryTreePickerState extends State<CategoryTreePicker> {
  final Map<int, _Row> _rows = {};
  late Set<int> _selected;

  /// Ticked rows that are not selected themselves (disabled parents ticked to reach their sub-categories).
  final Set<int> _opened = {};
  final Set<String> _cities = {};

  @override
  void initState() {
    super.initState();
    _index();
    _selected = {...widget.selected};
    _followSelection();
  }

  @override
  void didUpdateWidget(CategoryTreePicker old) {
    super.didUpdateWidget(old);
    if (!identical(old.groups, widget.groups)) _index();
    if (!_same(widget.selected, _selected)) {
      _selected = {...widget.selected};
      _opened.removeWhere((id) => !_rows.containsKey(id));
      _followSelection();
    }
  }

  static bool _same(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);

  void _index() {
    _rows.clear();
    void walk(CategoryTreeNode group, List<CategoryTreeNode> nodes, int? parent, String path) {
      for (final node in nodes) {
        final here = '$path / ${node.name}';
        if (node.id != null) _rows[node.id!] = _Row(node, group, parent, here);
        walk(group, node.children, node.id ?? parent, here);
      }
    }

    for (final group in widget.groups) {
      walk(group, group.children, null, group.name);
    }
  }

  /// A saved / incoming choice opens its city and the steps above it.
  void _followSelection() {
    for (final id in _selected) {
      var row = _rows[id];
      if (row != null) _cities.add(row.group.key);
      while (row != null && row.parent != null) {
        if (!_selected.contains(row.parent)) _opened.add(row.parent!);
        row = _rows[row.parent];
      }
    }
  }

  List<CategoryTreeNode> get _cityGroups => widget.groups.where((group) => !group.isDefaultGroup).toList();

  bool _chosen(int id) => _selected.contains(id) || _opened.contains(id);

  /// Something under (or at) this row can still be picked.
  bool _available(CategoryTreeNode node) => node.ids.any((id) => !widget.disabled.contains(id));

  void _emit(void Function() change) {
    final before = {..._selected};
    setState(change);
    if (!_same(before, _selected)) widget.onChanged({..._selected});
  }

  void _clearUnder(CategoryTreeNode node) {
    _selected.removeAll(node.ids);
    _opened.removeAll(node.ids);
  }

  void _choose(_Row row, bool value) {
    if (!value) return _clearUnder(row.node);
    if (widget.disabled.contains(row.id)) {
      if (_available(row.node)) _opened.add(row.id);
    } else {
      _selected.add(row.id);
    }
  }

  void _chooseCity(CategoryTreeNode group, bool value) {
    if (value) {
      _cities.add(group.key);
    } else {
      _cities.remove(group.key);
      for (final node in group.children) {
        _clearUnder(node);
      }
    }
  }

  /// The category rows of each step: Category = the roots of the default categories and of the chosen cities;
  /// each next step = the children of the rows chosen in the step before.
  List<List<_Row>> _steps() {
    final steps = <List<_Row>>[];
    var rows = _rows.values
        .where((row) => row.parent == null && (row.group.isDefaultGroup || _cities.contains(row.group.key)))
        .toList();
    for (var depth = 0; depth < 2 || rows.isNotEmpty; depth++) {
      steps.add(rows);
      final parents = {for (final row in rows) if (_chosen(row.id)) row.id};
      rows = _rows.values.where((row) => parents.contains(row.parent)).toList();
      if (depth > 20) break;
    }
    return steps;
  }

  String _context(_Row row) {
    final at = row.path.lastIndexOf(' / ');
    return at < 0 ? '' : row.path.substring(0, at);
  }

  Future<void> _openSheet({
    required String title,
    required List<_Option> Function() options,
    required void Function(String key, bool value) onToggle,
  }) {
    var query = '';
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          final theme = Theme.of(sheetContext);
          final all = options();
          final visible = [
            for (final option in all)
              if (query.isEmpty || '${option.name} ${option.context ?? ''}'.toLowerCase().contains(query)) option,
          ];
          final pickable = visible.where((option) => option.enabled).toList();
          final ticked = pickable.where((option) => option.checked).length;
          final allState = pickable.isEmpty || ticked == 0 ? false : (ticked == pickable.length ? true : null);
          void toggle(Iterable<_Option> rows, bool value) {
            for (final option in rows) {
              onToggle(option.key, value);
            }
            setSheet(() {});
          }

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * 0.8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Text(title.tr, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      key: const Key('category-sheet-search'),
                      decoration: InputDecoration(
                        hintText: 'Search @label'.trParams({'label': title.tr.toLowerCase()}),
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onChanged: (value) => setSheet(() => query = value.trim().toLowerCase()),
                    ),
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    key: const Key('category-select-all'),
                    tristate: true,
                    value: allState,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    title: Text(
                      '${'Select all'.tr}${pickable.isEmpty ? '' : ' (${pickable.where((o) => o.checked).length}/${pickable.length})'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onChanged: pickable.isEmpty ? null : (_) => toggle(pickable, allState != true),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: visible.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(all.isEmpty ? widget.emptyText.tr : 'No matching options.'.tr),
                          )
                        : ListView(
                            shrinkWrap: true,
                            children: [
                              for (final option in visible)
                                CheckboxListTile(
                                  key: Key('category-option-${option.key}'),
                                  value: option.checked,
                                  controlAffinity: ListTileControlAffinity.leading,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                  title: Row(
                                    children: [
                                      Expanded(child: Text(option.name)),
                                      if (option.badge != null) _badge(sheetContext, option.badge!),
                                    ],
                                  ),
                                  subtitle: option.context == null || option.context!.isEmpty
                                      ? null
                                      : Text(option.context!, style: const TextStyle(fontSize: 12)),
                                  onChanged: option.enabled ? (value) => toggle([option], value == true) : null,
                                ),
                            ],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton(
                      key: const Key('category-sheet-done'),
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text('Done'.tr),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _badge(BuildContext context, String text) {
    final theme = Theme.of(context);
    final approved = text.toLowerCase() == 'approved';
    final color = approved ? Colors.green.shade700 : theme.colorScheme.tertiary;
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }

  /// A step field, the same look as the Create Offer dropdowns: label above, the picked names inside.
  Widget _field({
    required String keyName,
    required String label,
    required IconData icon,
    required List<String> picked,
    required String placeholder,
    required VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final text = picked.isEmpty ? placeholder : '@count selected · @value'.trParams({'count': '${picked.length}', 'value': picked.join(', ')});
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Semantics(
            button: true,
            enabled: onTap != null,
            label: '$label: $text',
            excludeSemantics: true,
            child: InkWell(
              key: Key('category-field-$keyName'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: picked.isEmpty ? theme.disabledColor : const Color(0xFFE65100)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          color: picked.isEmpty || onTap == null ? theme.disabledColor : null,
                          fontWeight: picked.isEmpty ? FontWeight.w400 : FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_drop_down, color: onTap == null ? theme.disabledColor : null),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _Option _rowOption(_Row row) {
    final available = _available(row.node);
    return _Option(
      key: '${row.id}',
      name: row.node.name,
      context: _context(row),
      checked: _chosen(row.id),
      enabled: available || _chosen(row.id),
      badge: widget.badges[row.id],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(widget.emptyText.tr, key: const Key('category-picker-empty')),
      );
    }
    final cities = _cityGroups;
    final steps = _steps();
    final summary = [for (final id in _selected) _rows[id]?.path ?? 'Saved category #@id (unavailable)'.trParams({'id': '$id'})];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cities.isNotEmpty)
          _field(
            keyName: 'city',
            label: 'City'.tr,
            icon: Icons.location_city_outlined,
            picked: [for (final group in cities) if (_cities.contains(group.key)) group.name],
            placeholder: 'Select cities'.tr,
            onTap: () => _openSheet(
              title: 'City'.tr,
              options: () => [
                for (final group in cities)
                  _Option(key: group.key, name: group.name, checked: _cities.contains(group.key)),
              ],
              onToggle: (key, value) =>
                  _emit(() => _chooseCity(cities.firstWhere((group) => group.key == key), value)),
            ),
          ),
        for (var depth = 0; depth < steps.length; depth++)
          Builder(builder: (context) {
            final label = depth < 3 ? CategoryTreePicker.stepLabel(depth) : 'Product Quality · Level @value'.trParams({'value': '${depth + 1}'});
            final rowIds = {for (final row in steps[depth]) row.id};
            return _field(
              keyName: '$depth',
              label: label.tr,
              icon: Icons.category_outlined,
              picked: [for (final row in steps[depth]) if (_chosen(row.id)) row.node.name],
              placeholder: steps[depth].isEmpty
                  ? (depth == 0 ? 'No categories to show'.tr : 'Select a @label first'.trParams({'label': CategoryTreePicker.stepLabel(depth - 1).tr.toLowerCase()}))
                  : 'Select @label'.trParams({'label': label.tr.toLowerCase()}),
              onTap: steps[depth].isEmpty
                  ? null
                  : () => _openSheet(
                        title: label,
                        // Read again each time: a tick in this step can change nothing else in it.
                        options: () => [
                          for (final id in rowIds)
                            if (_rows[id] != null) _rowOption(_rows[id]!),
                        ],
                        onToggle: (key, value) {
                          final row = _rows[int.parse(key)];
                          if (row != null) _emit(() => _choose(row, value));
                        },
                      ),
            );
          }),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_selected.length} ${'categories selected'.tr}',
                key: const Key('category-tree-count'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              key: const Key('category-clear'),
              onPressed: _selected.isEmpty && _opened.isEmpty
                  ? null
                  : () => _emit(() {
                        _selected.clear();
                        _opened.clear();
                      }),
              child: Text('Clear selections'.tr),
            ),
          ],
        ),
        if (summary.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in summary)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text('• $line', style: theme.textTheme.bodySmall),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
