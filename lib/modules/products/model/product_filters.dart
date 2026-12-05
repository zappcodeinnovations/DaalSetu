/// The Offers page filters, as on the web: sent to /api/products/ as query parameters.
class ProductFilters {
  const ProductFilters({
    this.search = '',
    this.status = 'all',
    this.categoryId,
    this.sellerId,
    this.brandId,
    this.location = '',
    this.priceMin = '',
    this.priceMax = '',
    this.qtyMin = '',
    this.qtyMax = '',
    this.dateFrom,
    this.dateTo,
    this.sort = 'newest',
  });

  final String search;
  final String status;
  final int? categoryId;
  final int? sellerId;
  final int? brandId;
  final String location;

  /// Rate in Rs per quintal, whatever unit the offer is priced in.
  final String priceMin;
  final String priceMax;

  /// Remaining quantity in quintals.
  final String qtyMin;
  final String qtyMax;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String sort;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, String> toQuery() => {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (status != 'all') 'product_status': status,
        if (categoryId != null) 'category_id': '$categoryId',
        if (sellerId != null) 'seller': '$sellerId',
        if (brandId != null) 'brand': '$brandId',
        if (location.trim().isNotEmpty) 'location': location.trim(),
        if (priceMin.trim().isNotEmpty) 'price_min': priceMin.trim(),
        if (priceMax.trim().isNotEmpty) 'price_max': priceMax.trim(),
        if (qtyMin.trim().isNotEmpty) 'qty_min': qtyMin.trim(),
        if (qtyMax.trim().isNotEmpty) 'qty_max': qtyMax.trim(),
        if (dateFrom != null) 'date_from': _day(dateFrom!),
        if (dateTo != null) 'date_to': _day(dateTo!),
        if (sort != 'newest') 'sort': sort,
      };

  /// How many filters are on (search and sort not counted: they show on the page itself).
  int get activeCount => [
        status != 'all',
        categoryId != null,
        sellerId != null,
        brandId != null,
        location.trim().isNotEmpty,
        priceMin.trim().isNotEmpty || priceMax.trim().isNotEmpty,
        qtyMin.trim().isNotEmpty || qtyMax.trim().isNotEmpty,
        dateFrom != null || dateTo != null,
      ].where((on) => on).length;

  ProductFilters copyWith({
    String? search,
    String? status,
    int? Function()? categoryId,
    int? Function()? sellerId,
    int? Function()? brandId,
    String? location,
    String? priceMin,
    String? priceMax,
    String? qtyMin,
    String? qtyMax,
    DateTime? Function()? dateFrom,
    DateTime? Function()? dateTo,
    String? sort,
  }) =>
      ProductFilters(
        search: search ?? this.search,
        status: status ?? this.status,
        categoryId: categoryId != null ? categoryId() : this.categoryId,
        sellerId: sellerId != null ? sellerId() : this.sellerId,
        brandId: brandId != null ? brandId() : this.brandId,
        location: location ?? this.location,
        priceMin: priceMin ?? this.priceMin,
        priceMax: priceMax ?? this.priceMax,
        qtyMin: qtyMin ?? this.qtyMin,
        qtyMax: qtyMax ?? this.qtyMax,
        dateFrom: dateFrom != null ? dateFrom() : this.dateFrom,
        dateTo: dateTo != null ? dateTo() : this.dateTo,
        sort: sort ?? this.sort,
      );
}

/// One choice of a filter dropdown (category, seller, brand, status, sort).
class FilterChoice {
  const FilterChoice(this.value, this.label);

  final String value;
  final String label;

  int? get id => int.tryParse(value);
}

/// What the filters can choose from (GET /api/products/?view=filter_options).
class ProductFilterOptions {
  const ProductFilterOptions({
    this.categories = const [],
    this.sellers = const [],
    this.brands = const [],
    this.statuses = const [],
    this.sorts = const [],
  });

  final List<FilterChoice> categories;
  final List<FilterChoice> sellers;
  final List<FilterChoice> brands;
  final List<FilterChoice> statuses;
  final List<FilterChoice> sorts;

  static List<FilterChoice> _list(dynamic raw, String valueKey, String labelKey) => [
        for (final row in (raw is List ? raw : const []))
          if (row is Map) FilterChoice('${row[valueKey]}', '${row[labelKey] ?? row[valueKey]}'),
      ];

  factory ProductFilterOptions.fromJson(Map<String, dynamic> json) => ProductFilterOptions(
        categories: _list(json['categories'], 'id', 'path'),
        sellers: _list(json['sellers'], 'id', 'name'),
        brands: _list(json['brands'], 'id', 'name'),
        statuses: _list(json['statuses'], 'value', 'label'),
        sorts: _list(json['sorts'], 'value', 'label'),
      );
}
