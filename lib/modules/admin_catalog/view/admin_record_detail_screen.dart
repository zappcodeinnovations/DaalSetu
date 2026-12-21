import 'package:daalsetu/l10n/server_text.dart';
import 'dart:convert';
import 'dart:io';

import 'package:daalsetu/comman/api_url.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_actions.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_detail_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/repository/admin_catalog_repository.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/authenticated_video_player.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/modules/downloads/service/downloads_service.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/ledger.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_offer_details_view.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/back_navigation.dart';

class AdminRecordDetailScreen extends StatefulWidget {
  const AdminRecordDetailScreen({
    super.key,
    required this.config,
    required this.record,
  });

  final AdminModuleConfig config;
  final AdminRecord record;

  @override
  State<AdminRecordDetailScreen> createState() =>
      _AdminRecordDetailScreenState();
}

class _AdminRecordDetailScreenState extends State<AdminRecordDetailScreen> {
  late Future<AdminRecord> detail;
  AdminRecord? _currentRecord;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  void _loadDetail() {
    detail = AdminCatalogRepository(widget.config).detail(widget.record).then((rec) {
      if (mounted) {
        setState(() {
          _currentRecord = rec;
        });
      }
      return rec;
    });
  }

  dynamic _resolveValue(Map<String, dynamic> data, String keyPath) {
    // A category request whose categories were deleted from Category Master (same text as the web).
    if (keyPath == 'categories' &&
        widget.config.key == 'category_requests' &&
        data['categories'] is List &&
        (data['categories'] as List).isEmpty) {
      return 'Category removed from Category Master'.tr;
    }
    for (final altKey in keyPath.split('|')) {
      final parts = altKey.trim().split('.');
      dynamic current = data;
      bool found = true;
      for (final part in parts) {
        if (current is Map && current.containsKey(part)) {
          current = current[part];
        } else {
          found = false;
          break;
        }
      }
      if (found && current != null && current.toString().trim().isNotEmpty) {
        if (altKey == 'is_active' && current is bool) {
          return current ? 'active' : 'inactive';
        }
        // If this is a name field, but the value is pure digits (e.g. phone number like "1234567892")
        // and first_name / last_name exist, prioritize full name over phone digits!
        final strVal = current.toString().trim();
        final isDigits = RegExp(r'^\d+$').hasMatch(strVal);
        final isNameField = (altKey == 'name' || altKey == 'username' || altKey == 'full_name') &&
            (keyPath.startsWith('name') || keyPath == 'username' || keyPath == 'full_name');
        if (isNameField && isDigits) {
          final first = (data['first_name'] ?? (data['user'] is Map ? data['user']['first_name'] : null) ?? '').toString().trim();
          final last = (data['last_name'] ?? (data['user'] is Map ? data['user']['last_name'] : null) ?? '').toString().trim();
          final combined = '$first $last'.trim();
          if (combined.isNotEmpty) {
            return combined;
          }
        }
        return current;
      }
    }

    // Smart fallback derivation for user names
    if (keyPath.contains('first_name')) {
      final nestedFirst = data['user'] is Map ? data['user']['first_name'] : null;
      if (nestedFirst != null && nestedFirst.toString().trim().isNotEmpty) {
        return nestedFirst.toString().trim();
      }
      final fullName = (data['name'] ?? data['username'] ?? '')
          .toString()
          .trim();
      if (fullName.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fullName)) {
        return fullName.split(' ').first;
      }
    }
    if (keyPath.contains('last_name')) {
      final nestedLast = data['user'] is Map ? data['user']['last_name'] : null;
      if (nestedLast != null && nestedLast.toString().trim().isNotEmpty) {
        return nestedLast.toString().trim();
      }
      final fullName = (data['name'] ?? data['username'] ?? '')
          .toString()
          .trim();
      if (fullName.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fullName)) {
        final words = fullName.split(' ');
        if (words.length > 1) {
          return words.sublist(1).join(' ');
        }
      }
    }
    if (keyPath == 'name' || keyPath == 'full_name' || keyPath.startsWith('name|')) {
      final first = (data['first_name'] ?? (data['user'] is Map ? data['user']['first_name'] : null) ?? '').toString().trim();
      final last = (data['last_name'] ?? (data['user'] is Map ? data['user']['last_name'] : null) ?? '').toString().trim();
      final combined = '$first $last'.trim();
      if (combined.isNotEmpty) {
        return combined;
      }
    }

    // Smart fallback derivation for image and media fields
    if (keyPath.contains('image') ||
        keyPath.contains('photo') ||
        keyPath.contains('thumbnail') ||
        keyPath.contains('logo')) {
      for (final candidate in const [
        'brand_image',
        'logo',
        'brand_logo',
        'image_url',
        'image',
        'category_image',
        'image_path',
        'thumbnail',
        'file',
        'media',
        'photo',
        'url',
      ]) {
        if (data.containsKey(candidate) &&
            data[candidate] != null &&
            data[candidate].toString().trim().isNotEmpty &&
            data[candidate].toString().trim().toLowerCase() != 'null') {
          return data[candidate];
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        title: '@title Details'.trParams({'title': widget.config.title.tr}),
      ),
      body: FutureBuilder<AdminRecord>(
        future: detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _buildSkeleton();
          }
          if (snapshot.hasError) {
            return _buildError(snapshot.error.toString());
          }
          final data = snapshot.data!.data;
          if (widget.config.key == 'category_requests') return _buildCategoryRequest(data);

          // If detailSections are provided, use the new layout engine
          if (widget.config.detailSections.isNotEmpty) {
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: widget.config.detailSections.length,
              itemBuilder: (context, index) {
                return _buildSection(widget.config.detailSections[index], data);
              },
            );
          }

          // Fallback to generic view if no detailSections are provided: only the fields that hold something.
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: data.entries
                .where((entry) => !_isBlank(entry.value))
                .map((entry) => _fallbackValueCard(entry.key, entry.value))
                .toList(),
          );
        },
      ),
      bottomNavigationBar: _buildBottomActionBar(theme, isDark),
    );
  }

  Widget? _buildBottomActionBar(ThemeData theme, bool isDark) {
    if (widget.config.customActions.isEmpty) return null;
    final currentData = {
      ...widget.record.data,
      ...?_currentRecord?.data,
    };
    final visibleActions = widget.config.customActions
        .where((action) => action.isVisible?.call(currentData) ?? true)
        .toList();
    if (visibleActions.isEmpty) return null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < visibleActions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: _buildDetailActionButton(visibleActions[i], currentData),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailActionButton(
    AdminCustomAction action,
    Map<String, dynamic> currentData,
  ) {
    // Refusing / removing actions are red, approving / activating ones green (white text keeps 4.5:1 on both);
    // anything else (Permissions, Change Status, ...) is an outlined button so the decision stands out.
    final lower = action.title.toLowerCase();
    final Color? solid = RegExp(r'reject|delete|cancel|suspend|deactivat|block').hasMatch(lower)
        ? const Color(0xFFB91C1C)
        : RegExp(r'approve|received|deliver|activate').hasMatch(lower)
            ? const Color(0xFF15803D)
            : null;

    Future<void> run() async {
      final success = await action.onPressed(context, currentData);
      if (success && mounted) {
        setState(() {
          _loadDetail();
        });
      }
    }

    final label = Text(
      action.title.tr,
      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    if (solid == null) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      return OutlinedButton.icon(
        onPressed: run,
        icon: Icon(action.icon, size: 18),
        label: label,
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? AppTheme.primaryGold : const Color(0xFFB34700),
          side: const BorderSide(color: AppTheme.secondaryOrange, width: 1.2),
          minimumSize: const Size(0, 48),
          shape: shape,
        ),
      );
    }
    return ElevatedButton.icon(
      onPressed: run,
      icon: Icon(action.icon, size: 18),
      label: label,
      style: ElevatedButton.styleFrom(
        backgroundColor: solid,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 48),
        shape: shape,
      ),
    );
  }

  /// Nothing to show: null, an empty text / list / map, or "null".
  static bool _isBlank(dynamic value) {
    if (value == null) return true;
    if (value is bool || value is num) return false;
    if (value is List) return value.isEmpty;
    if (value is Map) return value.isEmpty;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null';
  }

  /// A detail row is left out when its value holds nothing to read (a yes / no field shows whenever it was sent).
  static bool _fieldIsBlank(AdminDetailField field, dynamic value) {
    if (field.type == AdminDetailFieldType.boolean) return value == null;
    if (_isBlank(value)) return true;
    return field.type == AdminDetailFieldType.text && adminDisplayValue(value).trim().isEmpty;
  }


  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (context, index) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 20,
                width: 120,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              const SizedBox(height: 16),
              Container(
                height: 16,
                width: double.infinity,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.05),
              ),
              const SizedBox(height: 8),
              Container(
                height: 16,
                width: 200,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.05),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            "Failed to load details".tr,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              setState(() {
                detail = AdminCatalogRepository(
                  widget.config,
                ).detail(widget.record);
              });
            },
            icon: const Icon(Icons.refresh),
            label: Text('Retry'.tr),
          ),
        ],
      ),
    );
  }

  /// Category Requests Details: one card with each field in its own box (the QA layout). Only this module uses
  /// it; the others keep the rows of [_buildSection].
  Widget _buildCategoryRequest(Map<String, dynamic> data) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final line = isDark ? AppTheme.borderColor : const Color(0xFFE2E8F0);
    final ink = isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final labelStyle = GoogleFonts.inter(
      fontSize: 12,
      height: 1.4,
      fontWeight: FontWeight.w500,
      color: isDark ? AppTheme.textSecondary : const Color(0xFF7A5C2E),
    );
    final valueStyle = GoogleFonts.inter(fontSize: 14, height: 1.5, fontWeight: FontWeight.w600, color: ink);

    Widget value(AdminDetailField field) {
      final raw = _resolveValue(data, field.key);
      switch (field.type) {
        case AdminDetailFieldType.status:
          return _buildStatusBadge('$raw');
        case AdminDetailFieldType.date:
          return Text(_formatDate('$raw'), style: valueStyle);
        case AdminDetailFieldType.phone:
          final link = isDark ? AppTheme.primaryGold : const Color(0xFFB34700);
          return InkWell(
            onTap: () => _launchUrl('tel:$raw'),
            borderRadius: BorderRadius.circular(6),
            child: Text(
              '$raw',
              style: valueStyle.copyWith(color: link, decoration: TextDecoration.underline, decorationColor: link),
            ),
          );
        default:
          // Several categories: one on each line.
          final lines = raw is List ? raw.map(adminDisplayValue).where((text) => text.isNotEmpty) : [adminDisplayValue(raw)];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final text in lines) SelectableText(trValue(text), style: valueStyle)],
          );
      }
    }

    Widget labelled(AdminDetailField field) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(field.label.tr, style: labelStyle), const SizedBox(height: 4), value(field)],
        );

    Widget box(String key, Widget child) => Container(
          key: Key('request-box-$key'),
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.primaryGold.withValues(alpha: 0.08) : const Color(0xFFFFF4DC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        );

    List<Widget> boxes(AdminDetailSection section, List<AdminDetailField> fields) {
      // The buyer and the review: one box, a line between the fields.
      if (!fields.any((field) => field.key == 'status')) {
        return [
          box(
            section.title,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, field) in fields.indexed) ...[
                  if (i > 0) Divider(height: 20, color: line),
                  labelled(field),
                ],
              ],
            ),
          ),
        ];
      }
      // The request: the status and the date side by side, the rest full width.
      final short = fields.where((field) => const {'status', 'requested_at'}.contains(field.key)).toList();
      return [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, field) in short.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: box(field.key, labelled(field))),
              ],
            ],
          ),
        ),
        for (final field in fields)
          if (!short.contains(field)) ...[const SizedBox(height: 10), box(field.key, labelled(field))],
      ];
    }

    final sections = [
      for (final section in widget.config.detailSections)
        (
          section,
          section.fields.where((field) => !_fieldIsBlank(field, _resolveValue(data, field.key))).toList(),
        ),
    ].where((entry) => entry.$2.isNotEmpty);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line),
          ),
          // Its own Material, so a tap on the mobile number shows on the box.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, (section, fields)) in sections.indexed) ...[
                  if (i > 0) Divider(height: 32, color: line),
                  Text(
                    section.title.tr,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppTheme.primaryGold : const Color(0xFFB34700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...boxes(section, fields),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSection(AdminDetailSection section, Map<String, dynamic> data) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    // Only the fields that hold something; a section with none of them is left out.
    final rows = <Widget>[
      for (final field in section.fields)
        if (!_fieldIsBlank(field, _resolveValue(data, field.key)))
          _buildField(field, _resolveValue(data, field.key)),
    ];
    final quotations = section.title.toLowerCase().contains('quotation') &&
            widget.config.key == 'buyer_requirements'
        ? _buildBuyerRequirementQuotations(data)
        : null;
    if (rows.isEmpty && (quotations == null || quotations is SizedBox)) {
      return const SizedBox.shrink();
    }
    return Container(
      key: Key('detail-section-${section.title}'),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.borderColor : const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title.tr,
            style: GoogleFonts.poppins(
              fontSize: 16,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: isDark ? AppTheme.primaryGold : const Color(0xFFB34700),
            ),
          ),
          const LedgerRule(),
          ...rows,
          if (quotations != null) quotations,
        ],
      ),
    );
  }

  Widget _buildBuyerRequirementQuotations(Map<String, dynamic> data) {
    final rawQuotes = data['quotations'] ?? data['submitted_quotations'] ?? data['quotes'];
    final List<dynamic> quotations = (rawQuotes is List) ? rawQuotes : [];
    if (quotations.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final numericId = int.tryParse((data['id'] ?? '').toString()) ??
        int.tryParse(RegExp(r'\d+$').firstMatch((data['rfq_id'] ?? '').toString())?.group(0) ?? '') ??
        0;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Submitted Quotations (@count)'.trParams({'count': '${quotations.length}'}),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
              if (numericId > 0)
                TextButton.icon(
                  onPressed: () => Get.to(
                    () => BuyerOfferDetailsView(
                      offerId: numericId,
                      preferBuyerRequirement: true,
                    ),
                  ),
                  icon: const Icon(Icons.forum_outlined, size: 16),
                  label: Text('All Chats'.tr, style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (final q in quotations)
            if (q is Map) _buildQuotationItemCard(q, numericId, isDark),
        ],
      ),
    );
  }

  Widget _buildQuotationItemCard(Map q, int numericId, bool isDark) {
    final sellerName = q['seller_name'] ??
        (q['seller'] is Map ? q['seller']['name'] : null) ??
        'Seller'.tr;
    final branch = q['branch_name'] ?? q['branch'] ?? q['seller_branch'] ?? '';
    final sellerTitle = branch.toString().trim().isNotEmpty
        ? '$sellerName / $branch'
        : sellerName.toString();

    final price = q['offered_price'] ?? q['price'] ?? q['rate'] ?? '-';
    final priceUnit = q['price_unit'] ?? q['unit'] ?? 'QTL';
    final qty = q['offered_quantity'] ?? q['quantity'] ?? '-';
    final qtyUnit = q['quantity_unit'] ?? q['unit'] ?? 'QTL';
    final status = (q['status'] ?? 'pending').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  sellerTitle,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Price'.tr,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹$price / ${trUnits('$priceUnit')}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFF05A28),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quantity'.tr,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$qty ${trUnits('$qtyUnit')}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  if (numericId > 0) {
                    Get.to(
                      () => BuyerOfferDetailsView(
                        offerId: numericId,
                        preferBuyerRequirement: true,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.chat_bubble_outline, size: 14),
                label: Text(
                  'Chat / Details'.tr,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF05A28),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One detail row. Only called for a field that holds something (see [_fieldIsBlank]).
  Widget _buildField(AdminDetailField field, dynamic value) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppTheme.textSecondary : AppTheme.textMutedLight;
    final ink = isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final link = isDark ? AppTheme.primaryGold : const Color(0xFFB34700);
    final valueStyle = GoogleFonts.inter(fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: ink);
    final labelStyle = GoogleFonts.inter(fontSize: 13, height: 1.4, fontWeight: FontWeight.w500, color: muted);
    final bool isNullOrEmpty = _fieldIsBlank(field, value);

    Widget content;

    if (isNullOrEmpty) {
      content = const SizedBox.shrink();
    } else {
      switch (field.type) {
        case AdminDetailFieldType.date:
          content = Text(_formatDate(value.toString()), style: valueStyle);
          break;
        case AdminDetailFieldType.status:
          content = _buildStatusBadge(value.toString());
          break;
        case AdminDetailFieldType.boolean:
          // _resolveValue hands is_active over as "active" / "inactive", the server may send true / 1 / "yes".
          final boolVal = value == true ||
              const {'true', 'active', 'yes', '1'}.contains(value.toString().trim().toLowerCase());
          final isStatusField =
              field.label.toLowerCase().contains('status') ||
              field.label.toLowerCase().contains('active');
          final labelText = isStatusField
              ? (boolVal ? 'Active'.tr : 'Inactive'.tr)
              : (boolVal ? 'Yes'.tr : 'No'.tr);
          content = isStatusField
              ? StatusPill(labelText, tone: boolVal ? StatusTone.good : StatusTone.bad)
              : Text(labelText, style: valueStyle);
          break;
        case AdminDetailFieldType.phone:
          content = InkWell(
            onTap: () => _launchUrl('tel:${value.toString()}'),
            borderRadius: BorderRadius.circular(6),
            child: Text(
              value.toString(),
              style: valueStyle.copyWith(color: link, decoration: TextDecoration.underline, decorationColor: link),
            ),
          );
          break;
        case AdminDetailFieldType.email:
          content = InkWell(
            onTap: () => _launchUrl('mailto:${value.toString()}'),
            borderRadius: BorderRadius.circular(6),
            child: Text(
              value.toString(),
              style: valueStyle.copyWith(color: link, decoration: TextDecoration.underline, decorationColor: link),
            ),
          );
          break;
        case AdminDetailFieldType.image:
          content = _buildImagePreview(value.toString());
          break;
        case AdminDetailFieldType.video:
          content = _buildVideoPreview(value.toString());
          break;
        case AdminDetailFieldType.download:
          content = FilledButton.tonalIcon(
            onPressed: () => _download(_absoluteUrl(value.toString())),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text('Download Document'.tr),
          );
          break;
        case AdminDetailFieldType.text:
          content = SelectableText(trValue(adminDisplayValue(value)), style: valueStyle);
          break;
      }
    }

    Widget? copyButton;
    if (field.copyable && !isNullOrEmpty) {
      copyButton = IconButton(
        tooltip: 'Copy @label'.trParams({'label': field.label.tr}),
        visualDensity: VisualDensity.compact,
        iconSize: 18,
        color: link,
        icon: const Icon(Icons.copy_rounded),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value.toString()));
          AppSnackbar.showSnackBar(context,
            const SnackBar(
              content: Text('Copied to clipboard'),
              duration: Duration(seconds: 1),
            ),
          );
        },
      );
    }

    final isLongText =
        !isNullOrEmpty &&
        field.type == AdminDetailFieldType.text &&
        (value.toString().trim().length > 60 ||
            value.toString().contains('\n'));

    // Long text and media go under their label, full width.
    if (isLongText || field.type == AdminDetailFieldType.video || field.type == AdminDetailFieldType.image) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(field.label.tr, style: labelStyle)),
                if (copyButton != null) copyButton,
              ],
            ),
            const SizedBox(height: 6),
            content,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(field.label.tr, style: labelStyle),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: content),
                ),
                if (copyButton != null) copyButton,
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "12 Oct 2026, 2:22 PM" on one line.
  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final month = months[date.month - 1];
      final hour = date.hour == 0
          ? 12
          : (date.hour > 12 ? date.hour - 12 : date.hour);
      final amPm = date.hour >= 12 ? 'PM' : 'AM';
      final min = date.minute.toString().padLeft(2, '0');
      return trMonths('${date.day} $month ${date.year}, $hour:$min $amPm');
    } catch (e) {
      return isoString;
    }
  }

  /// A server status as a pill: refused / stopped ones are looked for first ("inactive" is not "active").
  Widget _buildStatusBadge(String status) {
    final lower = status.toLowerCase();
    bool has(List<String> words) => words.any(lower.contains);
    final tone = has(['inactive', 'deactivat', 'suspend', 'reject', 'fail', 'cancel', 'expire', 'block'])
        ? StatusTone.bad
        : has(['pending', 'unassigned', 'maintenance', 'review', 'progress'])
            ? StatusTone.waiting
            : has(['active', 'approved', 'success', 'complete', 'assigned', 'available', 'verified'])
                ? StatusTone.good
                : StatusTone.quiet;

    final displayStatus = status
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');

    return StatusPill(displayStatus, tone: tone);
  }

  Widget _buildImagePreview(String path) {
    final url = _absoluteUrl(path);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  _FullScreenImage(url: url, onDownload: () => _download(url)),
            ),
          ),
          child: Container(
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: AuthenticatedNetworkImage(
              url: url,
              fit: BoxFit.cover,
              fallback: const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: () => _download(url),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text('Download Image'.tr),
        ),
      ],
    );
  }

  Widget _buildVideoPreview(String path) {
    final url = _absoluteUrl(path);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
        color: Colors.black,
      ),
      clipBehavior: Clip.antiAlias,
      child: AuthenticatedVideoPlayer(url: url),
    );
  }

  Future<void> _launchUrl(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (mounted) {
        AppSnackbar.showSnackBar(context, SnackBar(content: Text('Could not launch @urlString'.trParams({'urlString': urlString}))));
      }
    } catch (e) {
      debugPrint("Error launching $urlString: $e");
    }
  }

  // --- Fallback renderer for undefined modules ---
  Widget _fallbackValueCard(String key, dynamic value) {
    if (value is List || value is Map) {
      return _fallbackTextCard(
        _label(key),
        const JsonEncoder.withIndent('  ').convert(value),
      );
    }
    final text = value.toString();
    final url = _absoluteUrl(text);
    if (_isImage(key, text)) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _label(key),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _FullScreenImage(
                      url: url,
                      onDownload: () => _download(url),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AuthenticatedNetworkImage(
                    url: url,
                    height: 220,
                    width: double.infinity,
                    fallback: const SizedBox(
                      height: 100,
                      child: Center(child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () => _download(url),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text('Download Image'.tr),
              ),
            ],
          ),
        ),
      );
    }
    if (_isVideo(key, text)) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _label(key),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              AuthenticatedVideoPlayer(url: url),
            ],
          ),
        ),
      );
    }
    return _fallbackTextCard(_label(key), trValue(text));
  }

  Widget _fallbackTextCard(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppTheme.borderColor : const Color(0xFFFFE0B2),
          width: 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 5),
            SelectableText(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  String _label(String key) => key
      .split('_')
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');

  String _absoluteUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '${ApiUrls.baseUrl}${trimmed.startsWith('/') ? '' : '/'}$trimmed';
  }

  bool _isImage(String key, String value) {
    final text = '$key $value'.toLowerCase();
    return text.contains('image') ||
        text.endsWith('.jpg') ||
        text.endsWith('.jpeg') ||
        text.endsWith('.png') ||
        text.endsWith('.webp');
  }

  bool _isVideo(String key, String value) {
    final text = '$key $value'.toLowerCase();
    return text.contains('video') ||
        text.endsWith('.mp4') ||
        text.endsWith('.mov') ||
        text.endsWith('.webm');
  }

  Future<void> _download(String url) async {
    try {
      final token = await AppPreferences.getAccessToken();
      final response = await http.get(
        Uri.parse(url),
        headers: token == null || token.isEmpty
            ? const {}
            : {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Download failed (${response.statusCode})');
      }
      final uri = Uri.parse(url);
      var fileName = uri.pathSegments.isEmpty
          ? 'download'
          : uri.pathSegments.last;
      if (fileName.isEmpty || fileName == 'download') {
        fileName = 'download_${DateTime.now().millisecondsSinceEpoch}';
      }
      final file = File('${Directory.systemTemp.path}/$fileName');
      await file.writeAsBytes(response.bodyBytes);
      await DownloadsService.saveBytes(
        fileName: fileName,
        bytes: response.bodyBytes,
        mimeType: response.headers['content-type'],
      );
      if (!mounted) return;
      AppSnackbar.showSnackBar(context, 
        const SnackBar(content: Text('Saved to Downloads.')),
      );
    } catch (error) {
      if (!mounted) return;
      AppSnackbar.showSnackBar(context, 
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

class _FullScreenImage extends StatelessWidget {
  const _FullScreenImage({required this.url, this.onDownload});
  final String url;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      actions: [
        if (onDownload != null)
          IconButton(
            tooltip: 'Download'.tr,
            icon: const Icon(Icons.download_rounded),
            onPressed: onDownload,
          ),
      ],
    ),
    body: InteractiveViewer(
      minScale: .5,
      maxScale: 5,
      child: Center(
        child: AuthenticatedNetworkImage(
          url: url,
          fit: BoxFit.contain,
          fallback: const Icon(
            Icons.broken_image_outlined,
            color: Colors.white,
            size: 60,
          ),
        ),
      ),
    ),
  );
}
