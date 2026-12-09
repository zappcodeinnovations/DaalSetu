import '../offer_date_defaults.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../services/seller_services.dart';
import '../../common/seller_ui.dart';
import '../controller/seller_media_controller.dart';
import '../model/product_media_model.dart';
import 'offer_form_style.dart';
import 'seller_media_gallery_view.dart' show DynamicVideoPreviewDialog;
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/offer_image_picker.dart';
import 'package:daalsetu/utils/price_unit_rules.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// Edits an offer's details and its media (images / video) on one screen, laid out like Create Offer.
/// Stock (bags / quantity) is changed only from the Stock dialog: sending packing fields here would
/// reset the remaining stock. Media changes are saved as soon as they are made.
class EditOfferView extends StatefulWidget {
  final int productId;
  const EditOfferView({super.key, required this.productId});

  @override
  State<EditOfferView> createState() => _EditOfferViewState();
}

class _EditOfferViewState extends State<EditOfferView> with OfferFormStyle {
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _location = TextEditingController();
  final _remark = TextEditingController();

  Map<String, dynamic>? _offer;
  String _amountUnit = 'qtl';
  // The price unit can never be bigger than the offer's stock unit (sent by the server).
  List<String> _allowedUnits = const ['ton', 'qtl', 'kg'];
  DateTime? _loadingFrom;
  DateTime? _loadingTo;
  DateTime? _deliveryFrom;
  DateTime? _deliveryTo;
  DateTime? _dealExpiry;

  /// Delivery / expiry still equal to the loading dates follow them; dates the seller changed stay.
  final _dateDefaults = OfferDateDefaults();

  late final String _mediaTag = 'offer_edit_media_${widget.productId}';
  late final SellerMediaController _media;
  bool _mediaChanged = false;

  void _followLoading(String source, DateTime? value) {
    _dateDefaults.follow(source, value).forEach((field, date) {
      if (field == 'delivery_from') _deliveryFrom = date;
      if (field == 'delivery_to') _deliveryTo = date;
      if (field == 'deal_expiry_datetime') _dealExpiry = date;
    });
  }

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _media = Get.isRegistered<SellerMediaController>(tag: _mediaTag)
        ? Get.find<SellerMediaController>(tag: _mediaTag)
        : Get.put(
            SellerMediaController(productId: widget.productId),
            tag: _mediaTag,
          );
    _dateDefaults.load();
    _amount.addListener(() { if (mounted) setState(() {}); });   // keeps the price preview current
    _load();
  }

  @override
  void dispose() {
    for (final c in [_description, _amount, _location, _remark]) {
      c.dispose();
    }
    if (Get.isRegistered<SellerMediaController>(tag: _mediaTag)) {
      Get.delete<SellerMediaController>(tag: _mediaTag);
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final offer = await SellerServices.getOfferDetail(widget.productId);
      if (!mounted) return;
      setState(() {
        _offer = offer;
        _description.text = offer['description']?.toString() ?? '';
        _amount.text = offer['amount']?.toString() ?? '';
        _location.text = offer['loading_location']?.toString() ?? '';
        _remark.text = offer['remark']?.toString() ?? '';
        final unit = (offer['amount_unit'] ?? 'qtl').toString().toLowerCase();
        _amountUnit = const ['kg', 'qtl', 'ton'].contains(unit) ? unit : 'qtl';
        final allowed = (offer['allowed_price_units'] is List)
            ? (offer['allowed_price_units'] as List).map((e) => e.toString()).toList()
            : <String>[];
        if (allowed.isNotEmpty) {
          _allowedUnits = allowed;
          if (!allowed.contains(_amountUnit)) {
            // An older offer whose price unit is bigger than its stock unit: reset to the largest allowed one.
            final converted = PriceUnitRules.convertedText(_amount.text, _amountUnit, allowed.first);
            if (converted == null || converted.contains('.')) {
              _amount.clear();
            } else {
              _amount.text = converted;
            }
            _amountUnit = allowed.first;
          }
        }
        _loadingFrom = DateTime.tryParse(
          offer['loading_from']?.toString() ?? '',
        );
        _loadingTo = DateTime.tryParse(offer['loading_to']?.toString() ?? '');
        _deliveryFrom = DeliveryPeriodPicker.parseUpcoming(
          offer['delivery_from']?.toString(),
        );
        _deliveryTo =
            DeliveryPeriodPicker.parseUpcoming(
              offer['delivery_to']?.toString(),
            ) ??
            _deliveryFrom;
        _dealExpiry = DateTime.tryParse(
          offer['deal_expiry_datetime']?.toString() ?? '',
        )?.toLocal();
        _dateDefaults.initFromValues({
          'loading_from': _loadingFrom,
          'loading_to': _loadingTo,
          'delivery_from': _deliveryFrom,
          'delivery_to': _deliveryTo,
          'deal_expiry_datetime': _dealExpiry,
        }, edit: true);
        _loading = false;
      });
    } catch (e) {
      SellerUi.error(e);
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reload() async {
    await Future.wait([_load(), _media.fetchMedia()]);
  }

  String _ymd(DateTime? d) => d == null
      ? ''
      : "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  Future<void> _pickDate(
    DateTime? current,
    ValueChanged<DateTime> onPicked,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = (current != null && !current.isBefore(today))
        ? current
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => onPicked(picked));
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dealExpiry != null && _dealExpiry!.isAfter(now)
          ? _dealExpiry!
          : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: OfferDateDefaults.expiryStart(_dealExpiry, date),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    if (time != null) {
      final selectedExpiry = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (!selectedExpiry.isAfter(DateTime.now())) {
        SellerUi.error('Deal expiry time must be in the future.');
        return;
      }
      setState(() {
        _dealExpiry = selectedExpiry;
        _dateDefaults.markUserChange('deal_expiry_datetime', selectedExpiry);
      });
    }
  }

  Future<void> _save() async {
    if (_amount.text.trim().isEmpty || _loadingFrom == null) {
      SellerUi.error("Price and loading from date are required.");
      return;
    }
    if (_loadingTo != null && _loadingTo!.isBefore(_loadingFrom!)) {
      SellerUi.error("Loading To cannot be before Loading From.");
      return;
    }
    if (_dealExpiry == null || !_dealExpiry!.isAfter(DateTime.now())) {
      SellerUi.error("Deal expiry time must be in the future.");
      return;
    }
    final offer = _offer!;
    final body = <String, dynamic>{
      "description": _description.text.trim(),
      "category_id": offer['category_id'],
      if (offer['brand_id'] != null) "brand_id": offer['brand_id'],
      "amount": _amount.text.trim(),
      "amount_unit": _amountUnit,
      "loading_from": _ymd(_loadingFrom),
      "loading_to": _ymd(_loadingTo ?? _loadingFrom),
      // Sent only when set, so an offer without a period keeps working.
      if (_deliveryFrom != null) "delivery_from": _ymd(_deliveryFrom),
      if (_deliveryFrom != null)
        "delivery_to": _ymd(_deliveryTo ?? _deliveryFrom),
      "loading_location": _location.text.trim(),
      "remark": _remark.text.trim(),
      "is_active": offer['is_active'] ?? true,
      if (_dealExpiry != null)
        "deal_expiry_datetime":
            "${_ymd(_dealExpiry)}T${_dealExpiry!.hour.toString().padLeft(2, '0')}:${_dealExpiry!.minute.toString().padLeft(2, '0')}",
    };
    setState(() => _saving = true);
    try {
      final result = await SellerServices.updateOffer(widget.productId, body);
      SellerUi.success(result['message']?.toString() ?? "Offer updated");
      Get.back(result: true);
    } catch (e) {
      SellerUi.error(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _close() {
    // Media is saved right away, so the list behind must refresh even without "Save Changes".
    if (_mediaChanged && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      goBackOrHome(context);
    }
  }

  // ---------------------------------------------------------------- media

  void _markMediaChanged() {
    if (!_mediaChanged && mounted) setState(() => _mediaChanged = true);
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            primary: FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(action),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _addImages() async {
    final room = maxOfferImages - _media.imagesList.length;
    if (room <= 0) {
      SellerUi.error(
        'You can upload up to $maxOfferImages images. Remove or replace one first.',
      );
      return;
    }
    final picked = await pickOfferImages(room: room);
    if (picked.isEmpty) return;
    await _media.uploadImages(picked);
    _markMediaChanged();
  }

  Future<void> _replaceImage(ProductImageModel image) async {
    final picked = await pickOfferImages(room: 1);
    if (picked.isEmpty) return;
    await _media.replaceImage(image, picked.first);
    _markMediaChanged();
  }

  Future<void> _removeImage(ProductImageModel image) async {
    if (image.id == null) return;
    if (!await _confirm(
      'Remove image?',
      'This image will be removed from the offer.',
      'Remove',
    )) {
      return;
    }
    await _media.deleteImage(image.id!);
    _markMediaChanged();
  }

  Future<void> _addVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    await _media.uploadVideo(picked.path, "Product Video");
    _markMediaChanged();
  }

  Future<void> _replaceVideo(ProductVideoModel video) async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    if (!await _confirm(
      'Replace video?',
      'An offer has one video, so the current video is removed and the new one is uploaded.',
      'Replace',
    )) {
      return;
    }
    await _media.replaceVideo(video, picked.path);
    _markMediaChanged();
  }

  Future<void> _removeVideo(ProductVideoModel video) async {
    if (video.id == null) return;
    if (!await _confirm(
      'Remove video?',
      'The video will be removed from the offer.',
      'Remove',
    )) {
      return;
    }
    await _media.deleteVideo(video.id!);
    _markMediaChanged();
  }

  void _previewImage(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (dialogContext) => Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(
                    child: AuthenticatedNetworkImage(
                      url: url,
                      fit: BoxFit.contain,
                      fallback: const Icon(
                        Icons.broken_image_outlined,
                        size: 56,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton.filled(
                  key: const Key('edit-offer-image-preview-close'),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.65),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tap on an image: preview, replace or remove it.
  void _imageActions(ProductImageModel image) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.zoom_out_map_rounded),
              title: const Text('Preview'),
              onTap: () {
                Navigator.pop(sheetContext);
                _previewImage(image.imageUrl ?? '');
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded),
              title: const Text('Replace'),
              onTap: () {
                Navigator.pop(sheetContext);
                _replaceImage(image);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.red,
              ),
              title: const Text('Remove', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(sheetContext);
                _removeImage(image);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagesCard() {
    final theme = Theme.of(context);
    return Obx(() {
      final images = _media.imagesList;
      final busy = _media.isUploading.value;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          key: const Key('edit-offer-images'),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(IconlyLight.image, color: offerFormPrimary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      images.isEmpty
                          ? "Offer Images (up to $maxOfferImages)"
                          : "${images.length} of $maxOfferImages images",
                    ),
                  ),
                  TextButton(
                    key: const Key('edit-offer-add-images'),
                    onPressed: busy || images.length >= maxOfferImages
                        ? null
                        : _addImages,
                    child: Text(images.isEmpty ? "Choose" : "Add more"),
                  ),
                ],
              ),
              if (_media.isLoading.value && images.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              if (images.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final image in images) _imageThumb(image)],
                ),
                const SizedBox(height: 8),
                Text(
                  "Tap an image to preview, replace or remove it.",
                  style: TextStyle(fontSize: 12, color: theme.disabledColor),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _imageThumb(ProductImageModel image) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          key: Key('edit-offer-image-${image.id}'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => _imageActions(image),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AuthenticatedNetworkImage(
              url: image.imageUrl ?? '',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              fallback: Container(
                width: 72,
                height: 72,
                color: isDark ? const Color(0xFF1E293B) : Colors.black12,
                child: const Icon(Icons.image_outlined),
              ),
            ),
          ),
        ),
        if (image.isPrimary == true)
          Positioned(
            left: 4,
            bottom: 4,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: offerFormPrimary,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  "PRIMARY",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: -8,
          right: -8,
          child: IconButton(
            key: Key('edit-offer-remove-image-${image.id}'),
            visualDensity: VisualDensity.compact,
            tooltip: "Remove",
            onPressed: _media.isUploading.value
                ? null
                : () => _removeImage(image),
            icon: const CircleAvatar(
              radius: 10,
              backgroundColor: Colors.black54,
              child: Icon(Icons.close, size: 12, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _videoCard() {
    final theme = Theme.of(context);
    return Obx(() {
      final busy = _media.isUploading.value;
      final video = _media.videosList.isEmpty ? null : _media.videosList.first;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          key: const Key('edit-offer-video'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(IconlyLight.video, color: offerFormPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: video == null
                    ? const Text("Offer Video (one per offer)")
                    : InkWell(
                        key: const Key('edit-offer-play-video'),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => DynamicVideoPreviewDialog(
                            url: video.videoUrl ?? '',
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (video.title ?? '').trim().isEmpty
                                  ? "Offer Video"
                                  : video.title!,
                            ),
                            Text(
                              "Tap to play",
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.disabledColor,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              if (video != null)
                IconButton(
                  key: const Key('edit-offer-remove-video'),
                  tooltip: "Remove video",
                  onPressed: busy ? null : () => _removeVideo(video),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                  ),
                ),
              TextButton(
                key: const Key('edit-offer-pick-video'),
                onPressed: busy
                    ? null
                    : (video == null ? _addVideo : () => _replaceVideo(video)),
                child: Text(video == null ? "Choose" : "Replace"),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ---------------------------------------------------------------- layout

  Widget _readOnlyRow(IconData icon, String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: offerFormPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offer = _offer;

    return PopScope(
      canPop: !_mediaChanged,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          title: "Edit Offer",
          subtitle: "Commodity pricing, delivery window & terms",
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            onPressed: _close,
          ),
          trailing: IconButton(
            tooltip: 'Reload',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _reload,
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: SellerUi.primary),
              )
            : offer == null
            ? const Center(child: Text("Offer could not be loaded"))
            : RefreshIndicator(
                color: offerFormPrimary,
                onRefresh: _reload,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      sectionTitle("Category & Brand"),
                      const SizedBox(height: 16),
                      _readOnlyRow(
                        IconlyLight.category,
                        "Category: ${offer['category_name'] ?? '-'}",
                      ),
                      if ((offer['brand_name'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty)
                        _readOnlyRow(
                          IconlyLight.info_square,
                          "Brand: ${offer['brand_name']}",
                        ),
                      const SizedBox(height: 12),
                      sectionTitle("Pricing"),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: buildTextField(
                              _amount,
                              "Price *",
                              IconlyLight.wallet,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: buildDropdown<String>(
                                hint: "Per",
                                label: "Rate Unit",
                                value: _amountUnit,
                                items: [
                                  for (final unit in _allowedUnits)
                                    DropdownMenuItem(
                                      value: unit,
                                      child: Text(
                                        unit == 'kg'
                                            ? 'per KG'
                                            : unit == 'qtl'
                                                ? 'per Quintal'
                                                : 'per Ton',
                                      ),
                                    ),
                                ],
                                onChanged: (value) => setState(() {
                                  final next = value ?? _amountUnit;
                                  final converted = PriceUnitRules.convertedText(_amount.text, _amountUnit, next);
                                  if (converted != null) _amount.text = converted;
                                  _amountUnit = next;
                                }),
                                icon: Icons.scale_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (PriceUnitRules.preview(_amount.text, _amountUnit, _allowedUnits.first).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            PriceUnitRules.preview(_amount.text, _amountUnit, _allowedUnits.first),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: theme.disabledColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              "To change bags / quantity use the Stock button on the offer card.",
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.disabledColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      sectionTitle("Loading & Validity"),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: pickerBox(
                              "Loading From *",
                              _loadingFrom == null
                                  ? ''
                                  : SellerUi.date(_ymd(_loadingFrom)),
                              () => _pickDate(_loadingFrom, (d) {
                                _loadingFrom = d;
                                _followLoading('loading_from', d);
                              }),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: pickerBox(
                              "Loading To",
                              _loadingTo == null
                                  ? ''
                                  : SellerUi.date(_ymd(_loadingTo)),
                              () => _pickDate(_loadingTo, (d) {
                                _loadingTo = d;
                                _followLoading('loading_to', d);
                              }),
                            ),
                          ),
                        ],
                      ),
                      DeliveryPeriodPicker(
                        from: _deliveryFrom,
                        to: _deliveryTo,
                        onChanged: (from, to) => setState(() {
                          _deliveryFrom = from;
                          _deliveryTo = to;
                          _dateDefaults.markUserChange('delivery_from', from);
                          _dateDefaults.markUserChange('delivery_to', to);
                        }),
                      ),
                      const SizedBox(height: 8),
                      pickerBox(
                        "Deal Expiry (date & time) *",
                        _dealExpiry == null
                            ? ''
                            : SellerUi.date(_dealExpiry!.toIso8601String()),
                        _pickExpiry,
                      ),
                      buildTextField(
                        _location,
                        "Enter Loading Location",
                        IconlyLight.location,
                        minLines: 1,
                        maxLines: 2,
                        hintMaxLines: 2,
                      ),
                      buildTextField(
                        _remark,
                        "Add Remark",
                        IconlyLight.edit,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      sectionTitle("Offer Media"),
                      const SizedBox(height: 6),
                      Text(
                        "Media changes are saved right away.",
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.disabledColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _imagesCard(),
                      _videoCard(),
                      const SizedBox(height: 24),
                      sectionTitle("Offer Details"),
                      const SizedBox(height: 16),
                      buildTextField(
                        _description,
                        "Detailed Description",
                        IconlyLight.document,
                        minLines: 3,
                        maxLines: 3,
                        keyboardType: TextInputType.multiline,
                      ),
                      const SizedBox(height: 24),
                      Container(
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFE65100),
                              Color(0xFFF57C00),
                              Color(0xFFFFA000),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFE65100,
                              ).withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          key: const Key('edit-offer-save'),
                          onPressed: _saving ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "SAVE CHANGES",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
