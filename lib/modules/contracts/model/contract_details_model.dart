class ContractDetailModel {
  final int id;
  final String contractId;
  final String productTitle;
  final String productCategory;
  final String productBrand;
  final String buyerName;
  final String buyerUniqueId;
  final String sellerName;
  final String sellerMappedId;
  final String displaySellerId;
  final String displayBuyerId;
  final String quantityQtl;
  final String bags;
  final String dealAmount;
  final String dealQuantity;
  final String amountUnit;
  final String quantityUnit;
  final int? bagCount;
  final String packingWeightKg;
  final String loadingFrom;
  final String loadingTo;
  final String buyerRemark;
  final String sellerRemark;
  final String adminRemark;
  final String status;
  final String confirmedAt;
  final String transporterVisibleAt;
  final String transporterVisibilityReason;
  final String readyForLoadingAt;
  final String createdAt;
  final String updatedAt;
  final int? interestId;
  final int? productId;
  final int? buyerId;
  final int? sellerId;
  final int? confirmedByAdminId;
  final int? confirmedBranchId;
  final int? createdByUserId;
  final int? assignedSubAdminId;
  final int? readyForLoadingById;

  final String? truckNumber;
  final String? driverName;
  final String? driverMobile;
  final String? driverLicenseNumber;
  final String? transporterName;
  final String? transporterMobile;
  final String? bidAmount;

  /// Administration names (admin-only keys of the contract detail API).
  final String confirmedByAdminName;
  final String confirmedBranchName;
  final String createdByUserName;
  final String assignedSubAdminName;
  final String? buyerEmail;
  final String? sellerEmail;
  /// The person's own name (buyer_name / seller_name are the company display names).
  final String? buyerPersonName;
  final String? sellerPersonName;

  /// The rest of the web "Contract Details" (trade value, what was offered / asked, dates, GST, address, changes).
  final String? tradeValue;
  final String? sellerQuantity;
  final String? buyerOfferAmount;
  final String? buyerRequiredQuantity;
  final String? dealDate;
  final String? deliveryDate;
  final String? loadingFromDate;
  final String? loadingToDate;
  final String? buyerGst;
  final String? sellerGst;
  final String? buyerAddress;
  final String? sellerAddress;
  final List<Map<String, dynamic>> editHistory;
  final String? buyerCompany;
  final String? sellerCompany;
  final String? buyerMobile;
  final String? sellerMobile;
  final bool hasDeliveryChallan;
  final int? deliveryChallanId;
  final String? deliveryChallanNumber;

  /// Agreed Delivery Period, e.g. "12 Nov 2026 - 15 Nov 2026" (MoM point 8).
  final String deliveryPeriod;

  /// Company printed on the bill, chosen once by each party (MoM point 14):
  /// party, can_select, selected, current_company_id, options, *_company_name.
  final Map<String, dynamic> billCompany;

  /// Contract Management: timeline (start / expected / actual completion), activity history, quality tags,
  /// brand and both parties' branches, as the server sends them.
  final Map<String, dynamic> management;

  Map<String, dynamic> get timeline =>
      management['timeline'] is Map ? Map<String, dynamic>.from(management['timeline'] as Map) : const {};
  List<Map<String, dynamic>> get activity => [
        for (final row in (management['activity'] as List? ?? const []))
          if (row is Map) Map<String, dynamic>.from(row),
      ];
  List<String> get qualityTags => [for (final t in (management['quality_tags'] as List? ?? const [])) '$t'];
  String get sellerBranch => '${management['seller_branch'] ?? ''}';
  String get buyerBranch => '${management['buyer_branch'] ?? ''}';

  ContractDetailModel({
    required this.id,
    required this.contractId,
    required this.productTitle,
    required this.productCategory,
    this.productBrand = '',
    required this.buyerName,
    required this.buyerUniqueId,
    required this.sellerName,
    required this.sellerMappedId,
    required this.displaySellerId,
    required this.displayBuyerId,
    required this.quantityQtl,
    required this.bags,
    required this.dealAmount,
    required this.dealQuantity,
    required this.amountUnit,
    required this.quantityUnit,
    required this.bagCount,
    required this.packingWeightKg,
    required this.loadingFrom,
    required this.loadingTo,
    required this.buyerRemark,
    required this.sellerRemark,
    required this.adminRemark,
    required this.status,
    required this.confirmedAt,
    required this.transporterVisibleAt,
    required this.transporterVisibilityReason,
    required this.readyForLoadingAt,
    required this.createdAt,
    required this.updatedAt,
    required this.interestId,
    required this.productId,
    required this.buyerId,
    required this.sellerId,
    required this.confirmedByAdminId,
    required this.confirmedBranchId,
    required this.createdByUserId,
    required this.assignedSubAdminId,
    required this.readyForLoadingById,
    this.truckNumber,
    this.driverName,
    this.driverMobile,
    this.driverLicenseNumber,
    this.transporterName,
    this.transporterMobile,
    this.bidAmount,
    this.confirmedByAdminName = '',
    this.confirmedBranchName = '',
    this.createdByUserName = '',
    this.assignedSubAdminName = '',
    this.buyerEmail,
    this.sellerEmail,
    this.buyerPersonName,
    this.sellerPersonName,
    this.tradeValue,
    this.sellerQuantity,
    this.buyerOfferAmount,
    this.buyerRequiredQuantity,
    this.dealDate,
    this.deliveryDate,
    this.loadingFromDate,
    this.loadingToDate,
    this.buyerGst,
    this.sellerGst,
    this.buyerAddress,
    this.sellerAddress,
    this.editHistory = const [],
    this.buyerCompany,
    this.sellerCompany,
    this.buyerMobile,
    this.sellerMobile,
    this.hasDeliveryChallan = false,
    this.deliveryChallanId,
    this.deliveryChallanNumber,
    this.deliveryPeriod = '',
    this.billCompany = const {},
    this.management = const {},
  });

  factory ContractDetailModel.fromJson(Map<String, dynamic> json) {
    String text(String key) => json[key]?.toString() ?? '';
    int? number(String key) => json[key] is int
        ? json[key] as int
        : int.tryParse(json[key]?.toString() ?? '');

    // Check nested bid or transport objects
    dynamic bidObj = json['accepted_bid'] ??
        json['transport_bid'] ??
        json['accepted_transport_bid'] ??
        json['assigned_transport'] ??
        json['bid'];

    if (bidObj == null && json['bids'] is List && (json['bids'] as List).isNotEmpty) {
      final list = json['bids'] as List;
      bidObj = list.firstWhere(
        (b) => b is Map && (b['status'] == 'accepted' || b['is_accepted'] == true),
        orElse: () => list.first,
      );
    }

    String transName = text('transporter_name_display');
    if (transName.isEmpty) transName = text('transporter_name');
    if (transName.isEmpty && json['transporter'] != null) {
      if (json['transporter'] is Map) {
        transName = json['transporter']['username']?.toString() ?? json['transporter']['name']?.toString() ?? '';
      } else {
        transName = json['transporter'].toString();
      }
    }

    String? truck = text('truck_number').isNotEmpty ? text('truck_number') : (text('vehicle_number').isNotEmpty ? text('vehicle_number') : null);
    String? driver = text('driver_name').isNotEmpty ? text('driver_name') : null;
    String? driverMobile = text('driver_mobile').isNotEmpty ? text('driver_mobile') : (text('driver_phone').isNotEmpty ? text('driver_phone') : null);
    String? license = text('driver_license_number').isNotEmpty ? text('driver_license_number') : (text('driver_license').isNotEmpty ? text('driver_license') : null);
    String? bidAmt = text('bid_amount').isNotEmpty ? text('bid_amount') : (text('accepted_bid_amount').isNotEmpty ? text('accepted_bid_amount') : null);

    // If direct fields were empty, extract from nested bid object
    if (bidObj is Map) {
      if (transName.isEmpty) {
        if (bidObj['transporter'] is Map) {
          transName = bidObj['transporter']['username']?.toString() ?? bidObj['transporter']['name']?.toString() ?? '';
        } else {
          transName = bidObj['transporter_name']?.toString() ?? bidObj['transporter']?.toString() ?? '';
        }
      }
      truck ??= bidObj['truck_number']?.toString() ?? bidObj['vehicle_number']?.toString() ?? (bidObj['vehicle'] is Map ? bidObj['vehicle']['vehicle_number']?.toString() : null);
      driver ??= bidObj['driver_name']?.toString() ?? (bidObj['driver'] is Map ? bidObj['driver']['name']?.toString() : null);
      driverMobile ??= bidObj['driver_mobile']?.toString() ?? bidObj['driver_phone']?.toString() ?? (bidObj['driver'] is Map ? bidObj['driver']['mobile']?.toString() : null);
      license ??= bidObj['driver_license_number']?.toString() ?? bidObj['driver_license']?.toString() ?? (bidObj['driver'] is Map ? bidObj['driver']['license_number']?.toString() : null);
      bidAmt ??= bidObj['bid_amount']?.toString() ?? bidObj['amount']?.toString() ?? bidObj['accepted_bid_amount']?.toString();
    }

    return ContractDetailModel(
      id: number('id') ?? 0,
      contractId: text('contract_id'),
      productTitle: text('product_title'),
      productCategory: text('product_category_path').isNotEmpty
          ? text('product_category_path')
          : text('product_category_name'),
      productBrand: text('product_brand_name').isNotEmpty
          ? text('product_brand_name')
          : text('brand_name'),
      buyerName: text('buyer_name'),
      buyerUniqueId: text('buyer_unique_id'),
      sellerName: text('seller_name'),
      sellerMappedId: text('seller_mapped_id'),
      displaySellerId: text('display_seller_id'),
      displayBuyerId: text('display_buyer_id'),
      quantityQtl: text('quantity_qtl'),
      bags: text('bags'),
      dealAmount: text('deal_amount'),
      dealQuantity: text('deal_quantity'),
      amountUnit: text('amount_unit'),
      quantityUnit: text('quantity_unit'),
      bagCount: number('bag_count') ?? number('bags'),
      packingWeightKg: text('packing_weight_kg'),
      loadingFrom: text('loading_from'),
      loadingTo: text('loading_to'),
      buyerRemark: text('buyer_remark'),
      sellerRemark: text('seller_remark'),
      adminRemark: text('admin_remark'),
      status: text('status'),
      confirmedAt: text('confirmed_at'),
      transporterVisibleAt: text('transporter_visible_at'),
      transporterVisibilityReason: text('transporter_visibility_reason'),
      readyForLoadingAt: text('ready_for_loading_at'),
      createdAt: text('created_at'),
      updatedAt: text('updated_at'),
      interestId: number('interest_id') ?? number('interest'),
      productId: number('product_id') ?? number('product') ?? number('offer_id') ?? number('offer'),
      buyerId: number('buyer_id') ?? number('buyer'),
      sellerId: number('seller_id') ?? number('seller'),
      confirmedByAdminId: number('confirmed_by_admin_id') ?? number('confirmed_by_admin'),
      confirmedBranchId: number('confirmed_branch_id') ?? number('confirmed_branch'),
      createdByUserId: number('created_by_user_id') ?? number('created_by_user'),
      assignedSubAdminId: number('assigned_sub_admin_id') ?? number('assigned_sub_admin'),
      readyForLoadingById: number('ready_for_loading_by_id') ?? number('ready_for_loading_by'),
      truckNumber: truck,
      driverName: driver,
      driverMobile: driverMobile,
      driverLicenseNumber: license,
      transporterName: transName.isNotEmpty ? transName : null,
      transporterMobile: text('transporter_mobile').isNotEmpty ? text('transporter_mobile') : null,
      bidAmount: bidAmt,
      confirmedByAdminName: text('confirmed_by_admin_name'),
      confirmedBranchName: text('confirmed_branch_name'),
      createdByUserName: text('created_by_user_name'),
      assignedSubAdminName: text('assigned_sub_admin_name'),
      tradeValue: _nonEmpty(text('trade_value')),
      sellerQuantity: _nonEmpty(text('seller_quantity')),
      buyerOfferAmount: _nonEmpty(text('buyer_offer_amount')),
      buyerRequiredQuantity: _nonEmpty(text('buyer_required_quantity')),
      dealDate: _nonEmpty(text('deal_date')),
      deliveryDate: _nonEmpty(text('delivery_date')),
      loadingFromDate: _nonEmpty(text('loading_from_date')),
      loadingToDate: _nonEmpty(text('loading_to_date')),
      buyerGst: _nonEmpty(text('buyer_gst')),
      sellerGst: _nonEmpty(text('seller_gst')),
      buyerAddress: _nonEmpty(text('buyer_address')),
      sellerAddress: _nonEmpty(text('seller_address')),
      editHistory: json['contract_edit_history'] is List
          ? (json['contract_edit_history'] as List)
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
          : const [],
      buyerPersonName: _extractField(json, 'buyer', ['person_name']),
      sellerPersonName: _extractField(json, 'seller', ['person_name']),
      buyerEmail: _extractField(json, 'buyer', ['email', 'email_id', 'user_email']),
      sellerEmail: _extractField(json, 'seller', ['email', 'email_id', 'user_email']),
      buyerCompany: _extractField(json, 'buyer', ['company', 'company_name', 'business_name', 'org_name']),
      sellerCompany: _extractField(json, 'seller', ['company', 'company_name', 'business_name', 'org_name']),
      buyerMobile: _extractField(json, 'buyer', ['mobile', 'phone', 'contact', 'mobile_number', 'phone_number', 'username', 'login_username']),
      sellerMobile: _extractField(json, 'seller', ['mobile', 'phone', 'contact', 'mobile_number', 'phone_number', 'username', 'login_username']),
      hasDeliveryChallan: json['has_delivery_challan'] == true ||
          json['has_challan'] == true ||
          number('delivery_challan_id') != null ||
          number('challan_id') != null ||
          (json['delivery_challan'] is Map && json['delivery_challan']['id'] != null) ||
          text('delivery_challan_number').isNotEmpty ||
          text('challan_number').isNotEmpty ||
          (json['delivery_challan'] is Map && (json['delivery_challan']['challan_number']?.toString().isNotEmpty ?? false)),
      deliveryChallanId: number('delivery_challan_id') ??
          number('challan_id') ??
          (json['delivery_challan'] is Map ? int.tryParse(json['delivery_challan']['id']?.toString() ?? '') : null),
      deliveryChallanNumber: text('delivery_challan_number').isNotEmpty
          ? text('delivery_challan_number')
          : (text('challan_number').isNotEmpty
              ? text('challan_number')
              : (json['delivery_challan'] is Map ? json['delivery_challan']['challan_number']?.toString() : null)),
      deliveryPeriod: text('delivery_period').isNotEmpty ? text('delivery_period') : text('delivery_date'),
      billCompany: json['bill_company'] is Map
          ? Map<String, dynamic>.from(json['bill_company'] as Map)
          : const {},
      management: {
        for (final key in const ['timeline', 'activity', 'quality_tags', 'seller_branch', 'buyer_branch'])
          if (json[key] != null) key: json[key],
      },
    );
  }

  static String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty || trimmed == 'null' ? null : trimmed;
  }

  static String? _extractField(Map<String, dynamic> json, String prefix, List<String> fieldKeys) {
    // 1. Direct top-level check: e.g. buyer_email, buyer_company
    for (final k in fieldKeys) {
      final direct = json['${prefix}_$k']?.toString().trim();
      if (direct != null && direct.isNotEmpty) return direct;
    }
    // 2. Nested objects check: json['buyer'], json['buyer_details'], etc.
    final candidates = [
      json[prefix],
      json['${prefix}_details'],
      json['${prefix}_user'],
      json['${prefix}_profile'],
      json['${prefix}_data'],
    ];
    for (final obj in candidates) {
      if (obj is Map) {
        for (final k in fieldKeys) {
          final val = obj[k]?.toString().trim();
          if (val != null && val.isNotEmpty) return val;
        }
      }
    }
    return null;
  }

  factory ContractDetailModel.fromContractModel(dynamic c) {
    return ContractDetailModel(
      id: c.id,
      contractId: c.contractId,
      productTitle: c.productTitle,
      productCategory: c.productCategory,
      productBrand: (c.productBrand ?? '').toString(),
      buyerName: c.buyerName,
      buyerUniqueId: '',
      sellerName: c.sellerName,
      sellerMappedId: '',
      displaySellerId: c.displaySellerId,
      displayBuyerId: c.displayBuyerId,
      quantityQtl: c.dealQuantity,
      bags: c.bags ?? '',
      dealAmount: c.dealAmount,
      dealQuantity: c.dealQuantity,
      amountUnit: c.amountUnit,
      quantityUnit: c.quantityUnit,
      bagCount: c.bagCount,
      packingWeightKg: c.packingWeightKg ?? '',
      loadingFrom: c.loadingFrom,
      loadingTo: c.loadingTo,
      buyerRemark: '',
      sellerRemark: '',
      adminRemark: '',
      status: c.status,
      confirmedAt: c.createdAt,
      transporterVisibleAt: '',
      transporterVisibilityReason: '',
      readyForLoadingAt: '',
      createdAt: c.createdAt,
      updatedAt: c.createdAt,
      interestId: c.interestId,
      productId: c.productId,
      buyerId: null,
      sellerId: null,
      confirmedByAdminId: null,
      confirmedBranchId: null,
      createdByUserId: null,
      assignedSubAdminId: null,
      readyForLoadingById: null,
      truckNumber: c.truckNumber,
      driverName: c.driverName,
      driverMobile: c.driverMobile,
      driverLicenseNumber: c.driverLicenseNumber,
      transporterName: c.transporterName,
      transporterMobile: c.transporterMobile,
      bidAmount: c.bidAmount,
      buyerMobile: c.buyerName,
      sellerMobile: c.sellerName,
      hasDeliveryChallan: false,
      deliveryChallanId: null,
      deliveryChallanNumber: null,
    );
  }
}

/// The person's name for a party; falls back to the display name when the API sent no person.
String contractPersonName(String? person, String? displayName) {
  final p = (person ?? '').trim();
  return p.isNotEmpty ? p : (displayName ?? '').trim();
}

/// The registered company: the company field, else the display name unless that is just the person.
String contractCompanyName(String? company, String? displayName, String? person) {
  final c = (company ?? '').trim();
  if (c.isNotEmpty) return c;
  final d = (displayName ?? '').trim();
  return d == (person ?? '').trim() ? '' : d;
}
