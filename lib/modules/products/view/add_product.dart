import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/offer_date_defaults.dart';
import 'dart:io';

import 'package:daalsetu/modules/admin_guide/admin_task_guide.dart';
import 'package:daalsetu/modules/products/controller/product_controller.dart';
import 'package:daalsetu/modules/products/model/offer_option_model.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/realtime_notification_service.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/offer_image_picker.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/utils/price_unit_rules.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  static const _offerErrorFallback = 'Offer could not be created. Please verify all fields.';
  static const _offerTimeoutText =
      'The server took too long to respond. The offer may already be created: check the Offers list before trying again.';

  /// What the Admin sees when creating fails: the server's own reason (the API client has already
  /// made it readable), not always the general message (ClickUp 14yjutqjcrp).
  static String offerErrorText(Object error) {
    if (error is ApiRequestException) {
      final message = error.message.trim();
      // The server may have finished after the app stopped waiting: trying again would make the offer twice.
      if (message.contains('took too long to respond')) return _offerTimeoutText;
      return message.isEmpty ? _offerErrorFallback : message;
    }
    final match = RegExp(r'"([^"]+)":\s*\["([^"]+)"\]').firstMatch(error.toString());
    return match == null ? _offerErrorFallback : '${match.group(1)}: ${match.group(2)}';
  }

  /// Why the server would refuse the price or quantity: both are whole numbers and the bags must be full
  /// (never rounded silently). Null when they are fine.
  static String? amountsProblem({
    required String price,
    required String quantity,
    required String unit,
    required String packing,
  }) {
    bool wholeAndPositive(double? value) =>
        value != null && value > 0 && SellerProductController.isWholeNumber(value);
    if (!wholeAndPositive(double.tryParse(price.trim()))) {
      return 'The price must be a whole number greater than zero.'.tr;
    }
    final amount = double.tryParse(quantity.trim());
    if (!wholeAndPositive(amount)) return 'The quantity must be a whole number greater than zero.'.tr;
    final packingKg = double.tryParse(packing.trim()) ?? 0;
    if (packingKg <= 0) return 'The packing weight must be greater than zero.'.tr;
    if (SellerProductController.wholeBags(quantity: amount!, unit: unit, packingKg: packingKg) == null) {
      return '@quantity @unit is not a whole number of @packing KG bags.'.trParams({
        'quantity': '${amount.round()}',
        'unit': trUnits(PriceUnitRules.labels[unit] ?? unit),
        'packing': packing.trim(),
      });
    }
    return null;
  }

  /// The new offer's id: at the top of the answer, or under "data" / "product".
  static int? offerIdFrom(Object? response) {
    if (response is! Map) return null;
    for (final source in [response, response['data'], response['product']]) {
      if (source is Map && source['id'] != null) {
        final id = int.tryParse('${source['id']}');
        if (id != null) return id;
      }
    }
    return null;
  }

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _productController = Get.put(ProductController());

  final _rate = TextEditingController();
  final _quantity = TextEditingController();
  final _bags = TextEditingController();
  final _packingWeight = TextEditingController(text: '30');
  final _location = TextEditingController();
  final _description = TextEditingController();
  final _remark = TextEditingController();

  List<OfferOption> categories = [];
  List<OfferOption> brands = [];
  List<OfferOption> sellers = [];
  List<OfferOption> companies = [];
  List<OfferBranch> branches = [];
  OfferOption? category;
  OfferOption? brand;
  OfferOption? seller;
  OfferOption? company;
  final Set<int> selectedBranchIds = {};
  DateTime? loadingFrom;
  DateTime? loadingTo;
  // Delivery Period offered to buyers (MoM point 8).
  DateTime? deliveryFrom;
  DateTime? deliveryTo;
  DateTime? expiry;
  File? image;
  /// Offer images chosen with multi-select (max 10).
  final List<File> images = [];
  File? video;
  String rateUnit = 'ton';
  String quantityUnit = 'ton';
  bool loading = true;
  bool saving = false;
  late final Future<void> _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = _loadInitial();
  }

  Future<void> _loadInitial() async {
    try {
      final result = await Future.wait([
        ProductService.getParentCategories(),
        ProductService.getSellers(),
      ]);
      categories = result[0];
      sellers = result[1];
    } catch (_) {
      _message('Unable to load offer options'.tr, error: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _selectCategory(OfferOption? value) async {
    setState(() {
      category = value;
      brand = null;
      brands = [];
    });
    if (value == null) return;
    final result = await ProductService.getCategoryBrands(value.id);
    if (mounted) setState(() => brands = result);
  }

  Future<void> _selectSeller(OfferOption? value) async {
    setState(() {
      seller = value;
      company = null;
      companies = [];
      branches = [];
      selectedBranchIds.clear();
    });
    if (value == null) return;
    final result = await Future.wait([
      ProductService.getSellerCompanies(value.id),
      ProductService.getSellerBranches(value.id),
    ]);
    if (!mounted) return;
    setState(() {
      companies = result[0];
      if (companies.length == 1) {
        company = companies.first;
      } else {
        company = null;
      }
      branches = result[1] as List<OfferBranch>;
      selectedBranchIds.addAll(branches.map((item) => item.id));
    });
  }

  void _syncFromQuantity(String value) {
    final quantity = double.tryParse(value);
    final weight = double.tryParse(_packingWeight.text);
    if (quantity == null || weight == null || weight <= 0) {
      _bags.clear();
      return;
    }
    final bags = SellerProductController.wholeBags(quantity: quantity, unit: quantityUnit, packingKg: weight);
    _bags.text = bags == null ? '' : '$bags';
  }

  Future<void> _pickDate(String type) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = type == 'from' ? loadingFrom : loadingTo;
    final initial = (current != null && !current.isBefore(today)) ? current : today;
    final value = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      initialDate: initial,
    );
    if (value == null) return;
    setState(() {
      if (type == 'from') loadingFrom = value;
      if (type == 'to') loadingTo = value;
    });
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
      initialDate: expiry != null && expiry!.isAfter(now)
          ? expiry!
          : now,
    );
    if (date == null || !mounted) return;
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: OfferDateDefaults.expiryStart(expiry, date),
    );
    if (selectedTime == null) return;
    final selectedExpiry = DateTime(
      date.year,
      date.month,
      date.day,
      selectedTime.hour,
      selectedTime.minute,
    );
    if (!selectedExpiry.isAfter(DateTime.now())) {
      _message('Deal expiry time must be in the future.'.tr, error: true);
      return;
    }
    setState(() => expiry = selectedExpiry);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (category == null || seller == null || company == null) {
      if (seller != null && companies.isEmpty) {
        _message('No registered company found for the selected seller.'.tr, error: true);
        return;
      }
      _message('Category, seller and company are required.'.tr, error: true);
      return;
    }
    final amounts = AddProductScreen.amountsProblem(
      price: _rate.text,
      quantity: _quantity.text,
      unit: quantityUnit,
      packing: _packingWeight.text,
    );
    if (amounts != null) {
      _message(amounts, error: true);
      return;
    }
    if (loadingFrom == null || loadingTo == null || expiry == null) {
      _message('Select all loading and expiry dates.'.tr, error: true);
      return;
    }
    if (loadingTo!.isBefore(loadingFrom!)) {
      _message('Loading To date cannot be before Loading From.'.tr, error: true);
      return;
    }
    if (deliveryFrom == null || deliveryTo == null) {
      _message('Select the delivery period.'.tr, error: true);
      return;
    }
    if (!expiry!.isAfter(DateTime.now())) {
      _message('Deal expiry time must be in the future.'.tr, error: true);
      return;
    }
    if (branches.isEmpty) {
      _message('The selected seller is not in any branch yet. Add the seller to a branch first.'.tr, error: true);
      return;
    }
    if (selectedBranchIds.isEmpty) {
      _message('Select at least one visible branch.'.tr, error: true);
      return;
    }

    setState(() => saving = true);
    try {
      final response = await ProductService.createOffer({
        'description': _description.text.trim(),
        'category_id': category!.id,
        if (brand != null) 'brand_id': brand!.id,
        'seller_id': seller!.id,
        'seller_company_id': company!.id,
        // The server reads visible_branch_ids; visible_branches (the old key) was ignored, so every branch got the offer.
        'visible_branch_ids': selectedBranchIds.toList(),
        'amount': '${double.parse(_rate.text.trim()).round()}',
        'amount_unit': rateUnit,
        // The server counts the bags itself from the quantity and the packing weight.
        'quantity': '${double.parse(_quantity.text.trim()).round()}',
        'packing_weight_kg': _packingWeight.text.trim(),
        'quantity_unit': quantityUnit,
        'loading_from': _apiDate(loadingFrom!),
        'loading_to': _apiDate(loadingTo!),
        'delivery_from': _apiDate(deliveryFrom!),
        'delivery_to': _apiDate(deliveryTo!),
        'deal_expiry_datetime': _apiDateTime(expiry!),
        'loading_location': _location.text.trim(),
        'remark': _remark.text.trim(),
      }, imagePaths: [for (final file in images) file.path], videoPath: video?.path);
      if (response['success'] != true && AddProductScreen.offerIdFrom(response) == null) {
        throw ApiRequestException('${response['message'] ?? ''}');
      }
      await _productController.fetchProducts();
      if (mounted) Navigator.pop(context);
      _message('Offer created successfully.'.tr);
      if (Get.isRegistered<RealtimeNotificationService>()) {
        RealtimeNotificationService.to.refreshNow();
      }
    } catch (error) {
      _message(_friendlyError(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AdminTaskTourHost(
        task: AdminTask.createOffer,
        whenReady: () => _loaded,
        builder: _buildPage,
      );

  Widget _buildPage(BuildContext context, AdminTaskTour tour) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(leading: const AppBarLeading(), leadingWidth: AppBarLeading.widthFor(context), title: Text('Create offer'.tr), actions: [tour.helpButton()]),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          // The list builds only what is near the screen; the tour needs every part of the form.
          cacheExtent: tour.running ? 5000 : null,
          children: [
            _section('Offer information'.tr, [
              _dropdown(
                'Parent category'.tr,
                category,
                categories,
                _selectCategory,
              ),
              _dropdown(
                'Brand'.tr,
                brand,
                brands,
                (value) => setState(() => brand = value),
                enabled: category != null,
                required: false,
              ),
              _dropdown('Seller'.tr, seller, sellers, _selectSeller),
              _dropdown(
                'Company name'.tr,
                company,
                companies,
                (value) => setState(() => company = value),
                enabled: seller != null && companies.isNotEmpty,
                helperText: seller != null && companies.isEmpty
                    ? 'No registered company found for the selected seller.'.tr
                    : null,
              ),
              KeyedSubtree(key: tour.key('branches'), child: _branches()),
            ], key: tour.key('goods')),
            _section('Quantity & pricing'.tr, [
              Row(
                children: [
                  Expanded(
                    child: _text(
                      _quantity,
                      'Offer quantity'.tr,
                      number: true,
                      required: true,
                      onChanged: _syncFromQuantity,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _unit('Quantity unit'.tr, quantityUnit, (v) {
                      setState(() {
                        quantityUnit = v!;
                        _keepRateUnitAllowed();
                      });
                      _syncFromQuantity(_quantity.text);
                    }),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _text(
                      _rate,
                      'Price'.tr,
                      number: true,
                      required: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    // The price unit can never be bigger than the quantity unit.
                    child: _unit(
                      'Price unit'.tr,
                      rateUnit,
                      (v) => setState(() => _changeRateUnit(v!)),
                      units: PriceUnitRules.allowed(quantityUnit),
                    ),
                  ),
                ],
              ),
              if (PriceUnitRules.preview(_rate.text, rateUnit, quantityUnit).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    PriceUnitRules.preview(_rate.text, rateUnit, quantityUnit),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
            ], key: tour.key('quantity')),
            _section('Loading & delivery'.tr, [
              _dateTile(
                'Loading from date'.tr,
                loadingFrom,
                () => _pickDate('from'),
              ),
              _dateTile('Loading to date'.tr, loadingTo, () => _pickDate('to')),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DeliveryPeriodPicker(
                  from: deliveryFrom,
                  to: deliveryTo,
                  onChanged: (from, to) => setState(() {
                    deliveryFrom = from;
                    deliveryTo = to;
                  }),
                ),
              ),
              _dateTile(
                'Deal expiry date & time'.tr,
                expiry,
                _pickExpiry,
                showTime: true,
              ),
              Row(
                children: [
                  Expanded(
                    child: _text(_bags, 'Bags'.tr, number: true, readOnly: true),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _text(
                      _packingWeight,
                      'Packing weight (kg)'.tr,
                      number: true,
                      required: true,
                      onChanged: (_) => _syncFromQuantity(_quantity.text),
                    ),
                  ),
                ],
              ),
              _text(_location, 'Enter Loading Location'.tr, required: true),
            ], key: tour.key('loading')),
            _section('Offer media (optional)'.tr, [
              _mediaTile(
                images.isEmpty ? 'Offer images (up to @maxOfferImages)'.trParams({'maxOfferImages': '$maxOfferImages'}) : 'Offer images'.tr,
                images.isEmpty ? null : '@count of @maxOfferImages images selected'.trParams({'count': '${images.length}', 'maxOfferImages': '$maxOfferImages'}),
                Icons.image_outlined,
                () async {
                  final paths = await pickOfferImages(room: maxOfferImages - images.length);
                  if (paths.isNotEmpty) {
                    setState(() {
                      images.addAll(paths.map(File.new));
                      image = images.first;
                    });
                  }
                },
              ),
              _mediaTile(
                'Offer video'.tr,
                video?.path,
                Icons.video_library_outlined,
                () async {
                  final file = await _picker.pickVideo(
                    source: ImageSource.gallery,
                  );
                  if (file != null) setState(() => video = File(file.path));
                },
              ),
            ]),
            _section('Notes'.tr, [
              _text(_description, 'Description'.tr, maxLines: 3),
              _text(_remark, 'Add Remark'.tr, maxLines: 3),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              key: tour.key('submit'),
              height: 54,
              child: FilledButton.icon(
                onPressed: saving ? null : _submit,
                icon: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_business_rounded),
                label: Text(saving ? 'Creating offer'.tr : 'Create offer'.tr),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children, {Key? key}) => Card(
    key: key,
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Divider(height: 24),
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: child,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _text(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool number = false,
    bool readOnly = false,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) => TextFormField(
    controller: controller,
    readOnly: readOnly,
    maxLines: maxLines,
    keyboardType: number
        ? const TextInputType.numberWithOptions(decimal: true)
        : null,
    maxLength: null,
    buildCounter:
        (_, {required currentLength, required isFocused, maxLength}) => null,
    inputFormatters: number
        ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'))]
        : null,
    onChanged: onChanged,
    validator: required
        ? (value) =>
              (value?.trim().isEmpty ?? true) ? '@label is required'.trParams({'label': label}) : null
        : null,
    decoration: InputDecoration(
      labelText: '$label${required ? ' *' : ''}',
      counterText: "",
      alignLabelWithHint: maxLines > 1,
    ),
  );

  Widget _dropdown(
    String label,
    OfferOption? value,
    List<OfferOption> items,
    ValueChanged<OfferOption?> onChanged, {
    bool enabled = true,
    bool required = true,
    String? helperText,
  }) => DropdownButtonFormField<OfferOption>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: required ? '$label *' : label,
      helperText: helperText,
      helperStyle: helperText != null
          ? const TextStyle(color: Color(0xFFE65100), fontSize: 12)
          : null,
    ),
    items: items
        .map(
          (item) => DropdownMenuItem(
            value: item,
            child: Text(
              item.subtitle.isEmpty
                  ? item.name
                  : '${item.name} • ${item.subtitle}',
            ),
          ),
        )
        .toList(),
    onChanged: enabled ? onChanged : null,
    validator: (selected) => required && selected == null ? 'Select @label'.trParams({'label': label}) : null,
  );

  Widget _unit(
    String label,
    String value,
    ValueChanged<String?> onChanged, {
    List<String> units = const ['ton', 'qtl', 'kg'],
  }) => DropdownButtonFormField<String>(
    key: ValueKey('$label-${units.join()}-$value'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final unit in units)
        DropdownMenuItem(value: unit, child: Text(trUnits(PriceUnitRules.labels[unit]!))),
    ],
    onChanged: onChanged,
  );

  /// A new price unit converts the price so the offer stays the same (whole rupees only).
  void _changeRateUnit(String unit) {
    final converted = PriceUnitRules.convertedText(_rate.text, rateUnit, unit);
    if (converted == null || converted.contains('.')) {
      AppSnackbar.snackbar('Whole rupees only', 'This unit would give a decimal price. Change the price first.');
      return;
    }
    _rate.text = converted;
    rateUnit = unit;
  }

  /// After the quantity unit changed: a price unit that is no longer allowed is reset to the quantity unit.
  void _keepRateUnitAllowed() {
    if (PriceUnitRules.isAllowed(rateUnit, quantityUnit)) return;
    final fallback = PriceUnitRules.fallback(quantityUnit);
    final converted = PriceUnitRules.convertedText(_rate.text, rateUnit, fallback);
    if (converted == null || converted.contains('.')) {
      _rate.clear();
    } else {
      _rate.text = converted;
    }
    rateUnit = fallback;
    AppSnackbar.snackbar('Price unit changed', 'Price unit set to @value, the largest unit allowed for this quantity unit.'.trParams({'value': trUnits('${PriceUnitRules.labels[fallback]}')}));
  }

  Widget _branches() {
    if (seller == null) {
      return Text('Select seller to load visible branches.'.tr);
    }
    if (branches.isEmpty) {
      return Text('No branch available for this seller: add the seller to a branch before creating an offer.'.tr);
    }
    return InputDecorator(
      decoration: InputDecoration(labelText: 'Visible branches *'.tr),
      child: Wrap(
        spacing: 8,
        children: branches
            .map(
              (branch) => FilterChip(
                selected: selectedBranchIds.contains(branch.id),
                label: Text('${branch.name} (${branch.code})'),
                onSelected: (selected) => setState(() {
                  selected
                      ? selectedBranchIds.add(branch.id)
                      : selectedBranchIds.remove(branch.id);
                }),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _dateTile(
    String label,
    DateTime? date,
    VoidCallback onTap, {
    bool showTime = false,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(
          date == null
              ? (showTime ? 'Select date and time' : 'Select date').tr
              : showTime
                  ? AppDate.dateTime(_apiDateTime(date))
                  : AppDate.fromDateTime(date),
        ),
        trailing: const Icon(Icons.calendar_month_outlined),
        onTap: onTap,
      );

  Widget _mediaTile(
    String label,
    String? path,
    IconData icon,
    VoidCallback onTap,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(
      path == null
          ? 'No file selected'.tr
          : path.split(Platform.pathSeparator).last,
    ),
    trailing: const Icon(Icons.upload_file_rounded),
    onTap: onTap,
  );

  String _apiDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _apiDateTime(DateTime value) =>
      '${_apiDate(value)}T${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  String _friendlyError(Object error) => AddProductScreen.offerErrorText(error);

  void _message(String message, {bool error = false}) {
    AppSnackbar.snackbar(
      error ? 'Error' : 'Success',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: error ? AppTheme.errorRed : AppTheme.successGreen,
      colorText: Colors.white,
    );
  }

  @override
  void dispose() {
    for (final controller in [
      _rate,
      _quantity,
      _bags,
      _packingWeight,
      _location,
      _description,
      _remark,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
}
