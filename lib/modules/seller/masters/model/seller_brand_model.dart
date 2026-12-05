class SellerBrandModel {
  final int? id;
  final String? name;
  final String? logoUrl;
  final String? companyName;
  final String? description;

  /// active | pending | inactive | rejected
  final String status;

  /// The details of the web Brand Master row.
  final String code;
  final List<String> categoryNames;
  final int productCount;
  final String? createdAt;

  SellerBrandModel({
    this.id,
    this.name,
    this.logoUrl,
    this.companyName,
    this.description,
    this.status = 'active',
    this.code = '',
    this.categoryNames = const [],
    this.productCount = 0,
    this.createdAt,
  });

  factory SellerBrandModel.fromJson(Map<String, dynamic> json) {
    return SellerBrandModel(
      id: json['id'] as int?,
      name: json['name'] ?? json['brand_name'],
      logoUrl: json['logo_url'] ?? json['logo'] ?? json['image'],
      companyName: json['company_name'] ?? (json['company'] is Map ? json['company']['name'] : null),
      description: json['description'],
      status: (json['status'] ?? 'active').toString().toLowerCase(),
      code: _code(json),
      categoryNames: [
        if (json['category_names'] is List)
          for (final name in json['category_names'] as List) name.toString(),
      ],
      productCount: int.tryParse('${json['product_count'] ?? ''}') ?? 0,
      createdAt: json['created_at']?.toString(),
    );
  }

  /// The server's Brand ID; an older server sends none, and its format is "BR" + the number.
  static String _code(Map<String, dynamic> json) {
    final sent = json['brand_unique_id']?.toString().trim() ?? '';
    if (sent.isNotEmpty) return sent;
    final id = json['id'];
    return id == null ? '' : 'BR${id.toString().padLeft(3, '0')}';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'logo_url': logoUrl,
      'company_name': companyName,
      'description': description,
    };
  }
}
