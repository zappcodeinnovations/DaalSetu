import '../../../comman/api_url.dart';

class ProductModel {
  ProductModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.rootCategory,
    required this.brand,
    required this.seller,
    required this.amount,
    required this.amountUnit,
    required this.originalQuantity,
    required this.remainingQuantity,
    required this.availableQuantity,
    required this.quantityQtl,
    required this.stockStatus,
    required this.packingWeightKg,
    required this.originalBagCount,
    required this.remainingBagCount,
    required this.quantityUnit,
    required this.loadingFrom,
    required this.loadingTo,
    required this.dealExpiryDatetime,
    required this.loadingLocation,
    required this.remark,
    required this.isExpired,
    required this.isActive,
    required this.status,
    required this.dealStatus,
    required this.createdAt,
    required this.updatedAt,
    required this.interestCount,
    required this.images,
    required this.videos,
  });

  final int id;
  final String title;
  final String description;
  final Category? category;
  final Category? rootCategory;
  final Brand? brand;
  final Seller? seller;
  final String amount;
  final String amountUnit;
  final String originalQuantity;
  final String remainingQuantity;
  final String availableQuantity;
  final String quantityQtl;
  final String stockStatus;
  final String packingWeightKg;
  final int? originalBagCount;
  final int? remainingBagCount;
  final String quantityUnit;
  final String loadingFrom;
  final String loadingTo;
  final String dealExpiryDatetime;
  final String loadingLocation;
  final String remark;
  final bool isExpired;
  final bool isActive;
  final String status;
  final String dealStatus;
  final String createdAt;
  final String updatedAt;
  final int interestCount;
  final List<ProductImage> images;
  final List<ProductVideo> videos;

  ProductModel copyWith({
    int? id,
    String? title,
    String? description,
    Category? category,
    Category? rootCategory,
    Brand? brand,
    Seller? seller,
    String? amount,
    String? amountUnit,
    String? originalQuantity,
    String? remainingQuantity,
    String? availableQuantity,
    String? quantityQtl,
    String? stockStatus,
    String? packingWeightKg,
    int? originalBagCount,
    int? remainingBagCount,
    String? quantityUnit,
    String? loadingFrom,
    String? loadingTo,
    String? dealExpiryDatetime,
    String? loadingLocation,
    String? remark,
    bool? isExpired,
    bool? isActive,
    String? status,
    String? dealStatus,
    String? createdAt,
    String? updatedAt,
    int? interestCount,
    List<ProductImage>? images,
    List<ProductVideo>? videos,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      rootCategory: rootCategory ?? this.rootCategory,
      brand: brand ?? this.brand,
      seller: seller ?? this.seller,
      amount: amount ?? this.amount,
      amountUnit: amountUnit ?? this.amountUnit,
      originalQuantity: originalQuantity ?? this.originalQuantity,
      remainingQuantity: remainingQuantity ?? this.remainingQuantity,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      quantityQtl: quantityQtl ?? this.quantityQtl,
      stockStatus: stockStatus ?? this.stockStatus,
      packingWeightKg: packingWeightKg ?? this.packingWeightKg,
      originalBagCount: originalBagCount ?? this.originalBagCount,
      remainingBagCount: remainingBagCount ?? this.remainingBagCount,
      quantityUnit: quantityUnit ?? this.quantityUnit,
      loadingFrom: loadingFrom ?? this.loadingFrom,
      loadingTo: loadingTo ?? this.loadingTo,
      dealExpiryDatetime: dealExpiryDatetime ?? this.dealExpiryDatetime,
      loadingLocation: loadingLocation ?? this.loadingLocation,
      remark: remark ?? this.remark,
      isExpired: isExpired ?? this.isExpired,
      isActive: isActive ?? this.isActive,
      status: status ?? this.status,
      dealStatus: dealStatus ?? this.dealStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      interestCount: interestCount ?? this.interestCount,
      images: images ?? this.images,
      videos: videos ?? this.videos,
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    String text(String key, [String fallback = ""]) =>
        json[key]?.toString() ?? fallback;
    int? number(String key) => json[key] is int
        ? json[key] as int
        : int.tryParse(json[key]?.toString() ?? "");
    return ProductModel(
      id: number("id") ?? 0,
      title: text("title"),
      description: text("description"),
      category: json["category"] is Map
          ? Category.fromJson(Map<String, dynamic>.from(json["category"]))
          : null,
      rootCategory: json["root_category"] is Map
          ? Category.fromJson(Map<String, dynamic>.from(json["root_category"]))
          : null,
      brand: json["brand"] is Map
          ? Brand.fromJson(Map<String, dynamic>.from(json["brand"]))
          : null,
      seller: json["seller"] is Map
          ? Seller.fromJson(Map<String, dynamic>.from(json["seller"]))
          : null,
      amount: text("amount", "0"),
      amountUnit: text("amount_unit"),
      originalQuantity: text("original_quantity"),
      remainingQuantity: text("remaining_quantity"),
      availableQuantity: () {
        final rawAvail = text("available_quantity");
        final rawQtl = text("quantity_qtl");
        final num? availNum = num.tryParse(rawAvail.replaceAll(RegExp(r'[^\d.]'), ''));
        if (availNum != null && availNum > 0) return rawAvail;
        final num? qtlNum = num.tryParse(rawQtl.replaceAll(RegExp(r'[^\d.]'), ''));
        if (qtlNum != null && qtlNum > 0) return rawQtl;
        final int? bags = number("remaining_bag_count") ?? number("original_bag_count") ?? number("bag_count");
        final num? packing = num.tryParse(text("packing_weight_kg").replaceAll(RegExp(r'[^\d.]'), ''));
        if (bags != null && bags > 0 && packing != null && packing > 0) {
          return ((bags * packing) / 100.0).toStringAsFixed(3);
        }
        return rawAvail.isNotEmpty ? rawAvail : text("remaining_quantity");
      }(),
      quantityQtl: () {
        final rawQtl = text("quantity_qtl");
        final num? qtlNum = num.tryParse(rawQtl.replaceAll(RegExp(r'[^\d.]'), ''));
        if (qtlNum != null && qtlNum > 0) return rawQtl;
        final int? bags = number("remaining_bag_count") ?? number("original_bag_count") ?? number("bag_count");
        final num? packing = num.tryParse(text("packing_weight_kg").replaceAll(RegExp(r'[^\d.]'), ''));
        if (bags != null && bags > 0 && packing != null && packing > 0) {
          return ((bags * packing) / 100.0).toStringAsFixed(3);
        }
        return rawQtl.isNotEmpty ? rawQtl : text("available_quantity");
      }(),
      stockStatus: text("stock_status"),
      packingWeightKg: text("packing_weight_kg"),
      originalBagCount: number("original_bag_count"),
      remainingBagCount: number("remaining_bag_count"),
      quantityUnit: text("quantity_unit"),
      loadingFrom: text("loading_from"),
      loadingTo: text("loading_to"),
      dealExpiryDatetime: text("deal_expiry_datetime"),
      loadingLocation: text("loading_location"),
      remark: text("remark"),
      isExpired: json["is_expired"] == true ||
          text("status").toLowerCase().contains('expire') ||
          text("deal_status").toLowerCase().contains('expire') ||
          (text("deal_expiry_datetime").isNotEmpty &&
              DateTime.tryParse(text("deal_expiry_datetime"))?.toLocal().isBefore(DateTime.now()) == true),
      isActive: json["is_active"] == true,
      status: text("status"),
      dealStatus: text("deal_status"),
      createdAt: text("created_at"),
      updatedAt: text("updated_at"),
      interestCount: number("interest_count") ??
          number("interests_count") ??
          number("interested_buyers_count") ??
          (json["interests"] is List ? (json["interests"] as List).length : 0),
      images: (json["images"] as List? ?? [])
          .map((item) => ProductImage.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      videos: ((json["product_videos"] ?? json["videos"] ?? json["video"])
                  as List? ??
              [])
          .map((item) => ProductVideo.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}

class Category {
  const Category({required this.id, required this.name});
  final int id;
  final String name;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json["id"] as int? ?? 0,
    name: json["name"]?.toString() ?? "",
  );
}

class Brand {
  const Brand({required this.id, required this.name, required this.uniqueId});
  final int id;
  final String name;
  final String uniqueId;

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
    id: json["id"] as int? ?? 0,
    name: json["name"]?.toString() ?? "",
    uniqueId: json["unique_id"]?.toString() ?? "",
  );
}

class Seller {
  const Seller({
    required this.id,
    required this.username,
    required this.fullName,
    required this.loginUsername,
  });
  final int id;
  final String username;
  final String fullName;
  final String loginUsername;

  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (username.trim().isNotEmpty) return username.trim();
    return '-';
  }

  factory Seller.fromJson(Map<String, dynamic> json) => Seller(
    id: json["id"] as int? ?? 0,
    username: json["username"]?.toString() ?? "",
    fullName: json["full_name"]?.toString() ?? "",
    loginUsername: json["login_username"]?.toString() ?? "",
  );
}

String _resolveProductMediaUrl(String? raw) {
  if (raw == null) return '';
  final url = raw.trim();
  if (url.isEmpty) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return url;
  }
  final base = ApiUrls.baseUrl.endsWith('/')
      ? ApiUrls.baseUrl.substring(0, ApiUrls.baseUrl.length - 1)
      : ApiUrls.baseUrl;
  final path = url.startsWith('/') ? url : '/$url';
  return '$base$path';
}

class ProductImage {
  const ProductImage({
    required this.id,
    required this.imageUrl,
    required this.downloadUrl,
    required this.isPrimary,
  });
  final int id;
  final String imageUrl;
  final String downloadUrl;
  final bool isPrimary;

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    final rawUrl = json["image_url"]?.toString() ??
        json["image"]?.toString() ??
        json["file"]?.toString() ??
        json["url"]?.toString() ??
        "";
    final rawDownload = json["download_url"]?.toString() ?? "";
    return ProductImage(
      id: json["id"] as int? ?? 0,
      imageUrl: _resolveProductMediaUrl(rawUrl),
      downloadUrl: _resolveProductMediaUrl(rawDownload),
      isPrimary: json["is_primary"] == true ||
          json["is_primary"] == 'true' ||
          json["is_primary"] == 1,
    );
  }
}

class ProductVideo {
  const ProductVideo({
    required this.id,
    required this.title,
    required this.videoUrl,
    required this.downloadUrl,
    required this.isPrimary,
    this.thumbnailUrl,
  });
  final int id;
  final String title;
  final String videoUrl;
  final String downloadUrl;
  final bool isPrimary;
  final String? thumbnailUrl;

  factory ProductVideo.fromJson(Map<String, dynamic> json) {
    final rawUrl = json["video_url"]?.toString() ??
        json["video"]?.toString() ??
        json["url"]?.toString() ??
        json["file"]?.toString() ??
        "";
    final rawDownload = json["download_url"]?.toString() ?? "";
    final rawThumbnail = json["thumbnail"]?.toString() ??
        json["thumbnail_url"]?.toString() ??
        json["poster"]?.toString() ??
        json["poster_url"]?.toString() ??
        json["video_thumbnail"]?.toString() ??
        json["thumbnail_image"]?.toString() ??
        json["preview_image"]?.toString() ??
        json["preview"]?.toString();
    return ProductVideo(
      id: json["id"] as int? ?? 0,
      title: json["title"]?.toString() ?? "Product video",
      videoUrl: _resolveProductMediaUrl(rawUrl),
      downloadUrl: _resolveProductMediaUrl(rawDownload),
      isPrimary: json["is_primary"] == true ||
          json["is_primary"] == 'true' ||
          json["is_primary"] == 1,
      thumbnailUrl: rawThumbnail != null && rawThumbnail.trim().isNotEmpty
          ? _resolveProductMediaUrl(rawThumbnail)
          : null,
    );
  }
}
