/// One row of the buyer's Approved categories (`approved_categories` from /api/buyer-categories/), listed as the
/// seller's categories are: each approved category with the categories above it, so the list is a tree. A row above
/// that is not approved itself has status ''.
class MyCategoryRow {
  final int id;
  final String name;
  final String display;
  final int? parentId;

  /// 'active' (approved), or '' for a category that is only above an approved one.
  final String status;
  final String ownerType;
  final String city;
  final String image;

  const MyCategoryRow({
    required this.id,
    required this.name,
    this.display = '',
    this.parentId,
    this.status = '',
    this.ownerType = '',
    this.city = '',
    this.image = '',
  });

  factory MyCategoryRow.fromJson(Map<String, dynamic> json) {
    String text(String key) => (json[key] ?? '').toString().trim();
    return MyCategoryRow(
      id: int.tryParse('${json['id']}') ?? 0,
      name: text('name'),
      display: text('display'),
      parentId: int.tryParse('${json['parent_id'] ?? ''}'),
      status: text('status').toLowerCase(),
      ownerType: text('owner_type'),
      city: text('city'),
      image: text('image'),
    );
  }

  String get title => display.isNotEmpty ? display : name;
  bool get isApproved => status == 'active';
}

/// A My Categories row with the rows under it.
class MyCategoryNode {
  final MyCategoryRow row;
  final List<MyCategoryNode> children;

  const MyCategoryNode(this.row, this.children);

  /// Builds the tree; with a [query], keeps the categories whose name (or a name below them) has it.
  static List<MyCategoryNode> treeFrom(List<MyCategoryRow> rows, {String query = ''}) {
    final ids = {for (final row in rows) row.id};
    final byParent = <int?, List<MyCategoryRow>>{};
    for (final row in rows) {
      byParent.putIfAbsent(ids.contains(row.parentId) ? row.parentId : null, () => []).add(row);
    }
    final q = query.trim().toLowerCase();
    // A category that matches keeps everything under it; one that does not stays only for a match below it.
    MyCategoryNode? build(MyCategoryRow row, Set<int> seen, bool keepAll) {
      if (!seen.add(row.id)) return null;
      final matched = keepAll || q.isEmpty || row.title.toLowerCase().contains(q);
      final kids = [
        for (final child in byParent[row.id] ?? const <MyCategoryRow>[]) build(child, seen, matched),
      ].whereType<MyCategoryNode>().toList();
      if (!matched && kids.isEmpty) return null;
      return MyCategoryNode(row, kids);
    }

    return [for (final row in byParent[null] ?? const <MyCategoryRow>[]) build(row, <int>{}, false)]
        .whereType<MyCategoryNode>()
        .toList();
  }
}
