import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../services/buyer_services.dart';
import '../../../../widgets/category_tree_picker.dart';

/// What the category part of the Post / Edit Requirement form holds right now.
class RequirementSelection {
  const RequirementSelection({required this.categoryIds, required this.brandIds, required this.brandsReady});

  final List<int> categoryIds;
  final List<int> brandIds;

  /// False while the brands of a new category choice are still loading (the form waits before saving).
  final bool brandsReady;
}

typedef RequirementBrandLoader = Future<List<Map<String, dynamic>>> Function(List<int> categoryIds);

Future<List<Map<String, dynamic>>> _serverBrands(List<int> categoryIds) async {
  final data = await BuyerServices.getRequirementFormOptions(categoryIds: categoryIds);
  final brands = data['brands'];
  return brands is List ? [for (final brand in brands.whereType<Map>()) Map<String, dynamic>.from(brand)] : const [];
}

int? _id(Object? value) => int.tryParse('${value ?? ''}');

/// The ids of the categories the buyer may choose (their approved ones) in the form options.
Set<int> approvedRequirementCategoryIds(Map<String, dynamic> options) => {
      for (final row in (options['categories'] is List ? options['categories'] as List : const []).whereType<Map>())
        if (_id(row['id']) != null) _id(row['id'])!,
    };

/// Categories and their brands in the Post / Edit Requirement form, same as the web form and laid out like the
/// seller's Create Offer: the buyer's approved categories as City -> Category -> Subcategory steps (each with
/// Select all); the brands mapped to the chosen categories come with them, all ticked (a brand can be unticked).
/// No approved category: the message and a "Send Category for Approval" button that opens the category page.
class RequirementCategorySection extends StatefulWidget {
  const RequirementCategorySection({
    super.key,
    required this.options,
    required this.onChanged,
    required this.onRequestApproval,
    this.initialCategoryIds = const [],
    this.initialBrandIds,
    this.loadBrands = _serverBrands,
  });

  /// The form options from the server (`BuyerServices.getRequirementFormOptions`).
  final Map<String, dynamic> options;
  final ValueChanged<RequirementSelection> onChanged;
  final VoidCallback onRequestApproval;
  final List<int> initialCategoryIds;

  /// The saved brands when editing; null for a new requirement (every mapped brand is ticked).
  final List<int>? initialBrandIds;
  final RequirementBrandLoader loadBrands;

  @override
  State<RequirementCategorySection> createState() => _RequirementCategorySectionState();
}

class _RequirementCategorySectionState extends State<RequirementCategorySection> {
  late Set<int> _categories = {...widget.initialCategoryIds};
  late Set<int> _brandIds = {...?widget.initialBrandIds};
  Set<int> _knownBrandIds = {};
  List<Map<String, dynamic>> _brands = const [];
  bool _brandsLoading = false;
  String? _brandError;
  int _revision = 0;

  Set<int> get _approved => approvedRequirementCategoryIds(widget.options);

  @override
  void initState() {
    super.initState();
    if (_categories.isNotEmpty && _categories.every(_approved.contains)) {
      // After the first frame: loading reports to the form, which must not rebuild while it is building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadBrands(preserve: widget.initialBrandIds != null);
      });
    }
  }

  void _report() => widget.onChanged(RequirementSelection(
        categoryIds: _categories.toList(),
        brandIds: _brandIds.toList(),
        brandsReady: !_brandsLoading,
      ));

  Future<void> _loadBrands({bool preserve = false}) async {
    final revision = ++_revision;
    if (_categories.isEmpty) {
      setState(() {
        _brands = const [];
        _brandIds = {};
        _knownBrandIds = {};
        _brandsLoading = false;
        _brandError = null;
      });
      _report();
      return;
    }
    setState(() {
      _brandsLoading = true;
      _brandError = null;
    });
    _report();
    try {
      final rows = await widget.loadBrands(_categories.toList());
      if (!mounted || revision != _revision) return;
      final valid = {for (final row in rows) if (_id(row['id']) != null) _id(row['id'])!};
      setState(() {
        _brands = rows;
        _brandIds = _brandIds.where(valid.contains).toSet();
        // Brands of a newly chosen category come ticked; the buyer's own unticks are kept.
        if (!preserve) _brandIds.addAll(valid.difference(_knownBrandIds));
        _knownBrandIds = valid;
        _brandsLoading = false;
      });
    } catch (error) {
      if (!mounted || revision != _revision) return;
      setState(() {
        _brandsLoading = false;
        _brandError = 'Could not load the brands of these categories. Select the category again to retry.';
      });
    }
    _report();
  }

  void _setCategories(Set<int> next) {
    setState(() => _categories = next);
    _loadBrands();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final approved = _approved;
    final unavailable = _categories.where((id) => !approved.contains(id)).toList();
    final labelStyle = theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600);

    if (approved.isEmpty) {
      // Same card as Create Offer's "You don't have a category yet".
      const color = Color(0xFFE65100);
      return Container(
        key: const Key('no-approved-categories'),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.category_outlined, color: color),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No approved categories available',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose the categories you buy and send them for approval. Once approved, you can post a requirement in them.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('send-category-for-approval'),
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: widget.onRequestApproval,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Send Category for Approval'),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (unavailable.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Saved categories no longer approved for you. Remove them before saving:',
                  style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
                ),
                for (final id in unavailable)
                  InputChip(
                    key: Key('unavailable-category-$id'),
                    label: Text('Category #$id'),
                    onDeleted: () => _setCategories({..._categories}..remove(id)),
                    deleteButtonTooltipMessage: 'Remove',
                  ),
              ],
            ),
          ),
        CategoryTreePicker(
          groups: CategoryTreeNode.groupsFrom(widget.options['category_tree']),
          selected: _categories,
          disabled: {
            for (final id in (widget.options['structural_category_ids'] is List
                ? widget.options['structural_category_ids'] as List
                : const []))
              if (_id(id) != null) _id(id)!,
          },
          onChanged: _setCategories,
          emptyText: 'No approved categories to show.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('send-category-for-approval'),
            onPressed: widget.onRequestApproval,
            icon: const Icon(Icons.add, size: 18),
            label: Text('Send more categories for approval'.tr),
          ),
        ),
        const SizedBox(height: 4),
        Text('Brands'.tr, style: labelStyle),
        const SizedBox(height: 6),
        if (_categories.isEmpty)
          Text('Select a category: its brands come with it.'.tr)
        else if (_brandsLoading)
          const Text('Loading the brands of these categories', key: Key('requirement-brands-loading'))
        else if (_brandError != null)
          Text(_brandError!, style: TextStyle(color: theme.colorScheme.error))
        else if (_brands.isEmpty)
          const Text('No brand is mapped to these categories: the requirement is unbranded.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final brand in _brands)
                FilterChip(
                  key: Key('requirement-brand-${brand['id']}'),
                  label: Text('${brand['brand_name'] ?? brand['name'] ?? ''}'),
                  selected: _brandIds.contains(_id(brand['id'])),
                  onSelected: (value) {
                    setState(() => value ? _brandIds.add(_id(brand['id'])!) : _brandIds.remove(_id(brand['id'])));
                    _report();
                  },
                ),
            ],
          ),
      ],
    );
  }
}
