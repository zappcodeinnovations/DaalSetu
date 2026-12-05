import 'package:daalsetu/widgets/hero_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../controller/transporter_vehicle_controller.dart';
import '../model/vehicle_model.dart';
import '../../drivers/model/driver_model.dart';
import 'create_driver_sheet.dart';
import '../../../../routes/app_routes.dart';
import '../../../nav_bar/controller/nav_controller.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/utils/app_date.dart';

/// Same fields as the web "Register Vehicle" form. Dropdown values are the backend choices,
/// so editing a vehicle never hits a value the dropdown does not know.
class TransporterVehicleForm extends StatefulWidget {
  final VehicleModel? vehicle; // Null for create, provided for edit

  const TransporterVehicleForm({super.key, this.vehicle});

  @override
  State<TransporterVehicleForm> createState() => _TransporterVehicleFormState();
}

class _TransporterVehicleFormState extends State<TransporterVehicleForm> {
  static const _brands = {
    'tata': 'Tata', 'mahindra': 'Mahindra', 'ashok_leyland': 'Ashok Leyland', 'eicher': 'Eicher',
    'bharatbenz': 'BharatBenz', 'isuzu': 'Isuzu', 'other': 'Other',
  };
  static const _fuels = {'diesel': 'Diesel', 'petrol': 'Petrol', 'cng': 'CNG', 'electric': 'Electric'};
  static const _bodies = {
    'open_body': 'Open Body', 'closed_body': 'Closed Body', 'container': 'Container', 'flatbed': 'Flatbed',
    'refrigerated': 'Refrigerated', 'tanker': 'Tanker', 'other': 'Other',
  };
  static const _permits = {'national_permit': 'National Permit', 'state_permit': 'State Permit', 'other': 'Other'};

  final _formKey = GlobalKey<FormState>();
  final TransporterVehicleController controller = Get.find<TransporterVehicleController>();
  bool _isSubmitting = false;

  late final TextEditingController _numberCtrl;
  late final TextEditingController _typeCtrl;
  late final TextEditingController _modelNameCtrl;
  late final TextEditingController _loadCapacityCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _widthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _rcNumberCtrl;
  late final TextEditingController _insuranceNumberCtrl;
  late final TextEditingController _brandOtherCtrl;
  late final TextEditingController _bodyOtherCtrl;
  late final TextEditingController _permitOtherCtrl;

  String? _brand;
  String? _fuel;
  String? _body;
  String? _permit;
  int? _year;
  int? _axles;
  String _status = 'available';
  String? _insuranceExpiry;
  String? _permitExpiry;
  String? _rcFilePath;
  // Driver Assignment (web form section 4).
  int? _driverId;
  List<DriverModel> _drivers = [];

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    TextEditingController ctrl(String? text) => TextEditingController(text: text ?? '');
    _numberCtrl = ctrl(v?.vehicleNumber);
    _typeCtrl = ctrl(v?.vehicleType);
    _modelNameCtrl = ctrl(v?.modelName);
    _loadCapacityCtrl = ctrl(v?.loadCapacityTons);
    _lengthCtrl = ctrl(v?.lengthFt);
    _widthCtrl = ctrl(v?.widthFt);
    _heightCtrl = ctrl(v?.heightFt);
    _rcNumberCtrl = ctrl(v?.rcNumber);
    _insuranceNumberCtrl = ctrl(v?.insuranceNumber);
    _brandOtherCtrl = ctrl(v?.vehicleBrandOther);
    _bodyOtherCtrl = ctrl(v?.bodyTypeOther);
    _permitOtherCtrl = ctrl(v?.permitTypeOther);
    // Only keep values the dropdowns know; anything else starts empty instead of crashing.
    _brand = _brands.containsKey(v?.vehicleBrand) ? v!.vehicleBrand : null;
    _fuel = _fuels.containsKey(v?.fuelType) ? v!.fuelType : null;
    _body = _bodies.containsKey(v?.bodyType) ? v!.bodyType : null;
    _permit = _permits.containsKey(v?.permitType) ? v!.permitType : null;
    _year = v?.manufacturingYear;
    _axles = v?.numberOfAxles;
    if (TransporterVehicleController.statusLabels.containsKey(v?.vehicleStatus)) _status = v!.vehicleStatus;
    _insuranceExpiry = v?.insuranceExpiryDate;
    _permitExpiry = v?.permitExpiryDate;
    _driverId = v?.assignedDriverProfileId;
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
    final drivers = await controller.fetchAssignableDrivers(widget.vehicle, quiet: true);
    if (mounted) setState(() => _drivers = [...drivers, ..._drivers.where((d) => drivers.every((x) => x.id != d.id))]);
  }

  DriverModel? get _selectedDriver => _drivers.where((d) => d.id == _driverId).firstOrNull;

  Future<void> _createDriver() async {
    final created = await showCreateDriverSheet(context, onCreate: controller.createDriver);
    if (created == null || !mounted) return;
    setState(() {
      _drivers = [..._drivers, created];
      _driverId = created.id;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _numberCtrl, _typeCtrl, _modelNameCtrl, _loadCapacityCtrl, _lengthCtrl, _widthCtrl, _heightCtrl,
      _rcNumberCtrl, _insuranceNumberCtrl, _brandOtherCtrl, _bodyOtherCtrl, _permitOtherCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(String? current, ValueChanged<String> onPicked) async {
    // Backend rejects past expiry dates.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = DateTime.tryParse(current ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: existing != null && !existing.isBefore(today) ? existing : today,
      firstDate: today,
      lastDate: DateTime(now.year + 15),
    );
    if (picked != null) {
      setState(() => onPicked("${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}"));
    }
  }

  Future<void> _pickRc() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file != null) setState(() => _rcFilePath = file.path);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    String? text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final data = <String, dynamic>{
      "vehicle_number": _numberCtrl.text.trim().toUpperCase().replaceAll(' ', ''),
      "vehicle_type": _typeCtrl.text.trim(),
      "vehicle_brand": _brand,
      "vehicle_brand_other": _brand == 'other' ? text(_brandOtherCtrl) : '',
      "model_name": _modelNameCtrl.text.trim(),
      "manufacturing_year": _year,
      "fuel_type": _fuel,
      "load_capacity_tons": _loadCapacityCtrl.text.trim(),
      "body_type": _body,
      "body_type_other": _body == 'other' ? text(_bodyOtherCtrl) : '',
      "length_ft": text(_lengthCtrl),
      "width_ft": text(_widthCtrl),
      "height_ft": text(_heightCtrl),
      "number_of_axles": _axles,
      "rc_number": _rcNumberCtrl.text.trim(),
      "insurance_number": _insuranceNumberCtrl.text.trim(),
      "insurance_expiry_date": _insuranceExpiry,
      // The web form submits an empty string for its optional Permit Type.
      // Sending null makes DRF reject the non-nullable model field.
      "permit_type": _permit ?? '',
      "permit_type_other": _permit == 'other' ? text(_permitOtherCtrl) : '',
      "permit_expiry_date": _permitExpiry,
      "vehicle_status": _status,
      // Sent only when the driver was changed here; null takes the driver off the vehicle.
      if (_driverId != widget.vehicle?.assignedDriverProfileId) "driver_profile_id": _driverId,
    };

    final success = await controller.saveVehicle(id: widget.vehicle?.id, data: data, rcFilePath: _rcFilePath);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (success) {
      if (Get.isRegistered<BottomNavController>()) {
        Get.find<BottomNavController>().changeIndex(3);
      }
      Get.until((route) => route.settings.name == AppRoutes.transporterVehicles || route.settings.name == AppRoutes.mainNav || route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEdit = widget.vehicle != null;
    final years = [for (var y = DateTime.now().year; y >= 1990; y--) y];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: isEdit ? "Edit Vehicle" : "Register Vehicle",
        subtitle: isEdit
            ? (widget.vehicle?.vehicleNumber ?? "Update vehicle details")
            : "Enter transport specifications & documents",
        leading: AppBarLeading(
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sectionTitle("Basic Information"),
                _vehicleNumberField(),
                _textField("Vehicle Type * (e.g. Truck, Trailer)", _typeCtrl, required: true),
                _dropdown<String>("Brand *", _brand, _brands, (v) => setState(() => _brand = v), required: true),
                if (_brand == 'other') _textField("Brand Name *", _brandOtherCtrl, required: true),
                _textField("Model Name", _modelNameCtrl),
                Row(
                  children: [
                    Expanded(
                      child: _dropdown<int>("Mfg Year *", _year, {for (final y in years) y: '$y'},
                          (v) => setState(() => _year = v), required: true),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _dropdown<String>("Fuel *", _fuel, _fuels, (v) => setState(() => _fuel = v), required: true)),
                  ],
                ),

                _sectionTitle("Specifications"),
                Row(
                  children: [
                    Expanded(child: _textField("Capacity (Tons) *", _loadCapacityCtrl, required: true, number: true, positive: true)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dropdown<int>("Axles *", _axles, {for (var a = 1; a <= 6; a++) a: '$a'},
                          (v) => setState(() => _axles = v), required: true),
                    ),
                  ],
                ),
                _dropdown<String>("Body Type *", _body, _bodies, (v) => setState(() => _body = v), required: true),
                if (_body == 'other') _textField("Body Type Name *", _bodyOtherCtrl, required: true),
                Row(
                  children: [
                    Expanded(child: _textField("Length (ft)", _lengthCtrl, number: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _textField("Width (ft)", _widthCtrl, number: true)),
                    const SizedBox(width: 8),
                    Expanded(child: _textField("Height (ft)", _heightCtrl, number: true)),
                  ],
                ),

                _sectionTitle("Documents"),
                _textField("RC Number", _rcNumberCtrl),
                _fileTile(
                  _rcFilePath != null
                      ? "RC selected: ${_rcFilePath!.split(RegExp(r'[\\/]')).last}"
                      : (widget.vehicle?.rcUploadUrl != null ? "RC already uploaded (tap to replace)" : "Upload RC document"),
                  _pickRc,
                ),
                _textField("Insurance Number", _insuranceNumberCtrl),
                _dateTile("Insurance Expiry", _insuranceExpiry, (v) => _insuranceExpiry = v),
                _dropdown<String>("Permit Type", _permit, _permits, (v) => setState(() => _permit = v)),
                if (_permit == 'other') _textField("Permit Name", _permitOtherCtrl),
                _dateTile("Permit Expiry", _permitExpiry, (v) => _permitExpiry = v),

                _sectionTitle("Driver Assignment"),
                _driverPicker(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('vehicle-form-create-driver'),
                    onPressed: _createDriver,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Create Driver'),
                  ),
                ),
                const SizedBox(height: 8),
                _readOnlyField("Driver Phone Number", _driverDetail((d) => d.phoneNumber, widget.vehicle?.driverPhoneNumber)),
                _readOnlyField("Driver License Number", _driverDetail((d) => d.licenseNumber, widget.vehicle?.driverLicenseNumber)),

                _sectionTitle("Status"),
                _dropdown<String>("Vehicle Status", _status, TransporterVehicleController.statusLabels,
                    (v) => setState(() => _status = v ?? 'available')),

                const SizedBox(height: 24),
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9800), Color(0xFFE65100)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE65100).withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            isEdit ? "Save Changes" : "Register Vehicle",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
      counterText: "",
      filled: true,
      fillColor: isDark ? const Color(0xFF252525) : const Color(0xFFFFF8E1).withValues(alpha: 0.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFFB300), width: 1.5),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 14, top: 8),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 14,
              decoration: BoxDecoration(
                color: const Color(0xFFFFB300),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFE65100),
              ),
            ),
          ],
        ),
      );

  /// Capacity and dimensions are saved with up to 5 digits before the decimal point and 2 after.
  static String? _numberError(String text, {required bool positive}) {
    final number = double.tryParse(text);
    if (number == null || number < 0 || (positive && number == 0)) return "Enter a valid number";
    if (!RegExp(r'^\d{0,5}(\.\d{0,2})?$').hasMatch(text)) return "Maximum 99999.99";
    return null;
  }

  Widget _textField(String label, TextEditingController controller,
      {bool required = false, bool number = false, bool positive = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        maxLength: number ? 10 : null,
        buildCounter:
            (_, {required currentLength, required isFocused, maxLength}) =>
                null,
        decoration: _decoration(label).copyWith(errorMaxLines: 2),
        validator: (value) {
          final text = (value ?? '').trim();
          if (text.isEmpty) return required ? "Required" : null;
          return number ? _numberError(text, positive: positive) : null;
        },
      ),
    );
  }

  /// A registration number such as MH31AB1234: at most 10 letters and digits (the backend's format).
  Widget _vehicleNumberField() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: _numberCtrl,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
            LengthLimitingTextInputFormatter(10),
            TextInputFormatter.withFunction((_, value) => value.copyWith(text: value.text.toUpperCase())),
          ],
          decoration: _decoration("Vehicle Number * (e.g. MH31AB1234)").copyWith(errorMaxLines: 2),
          validator: (value) {
            final text = (value ?? '').replaceAll(' ', '').toUpperCase();
            if (text.isEmpty) return "Required";
            return RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{1,2}\d{4}$').hasMatch(text) ? null : "Use the format MH31AB1234";
          },
        ),
      );

  Widget _driverPicker() {
    final options = <int, String>{
      0: 'No driver',
      for (final d in _drivers) d.id: d.driverName,
    };
    // The vehicle's own driver is listed even before (or without) the list from the server.
    final current = _driverId;
    if (current != null && !options.containsKey(current)) {
      options[current] = widget.vehicle?.assignedDriverName ?? 'Assigned driver';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: DropdownButtonFormField<int>(
        key: ValueKey('vehicle-driver-$current-${options.length}'),
        initialValue: current ?? 0,
        isExpanded: true,
        decoration: _decoration("Assign Driver"),
        items: options.entries
            .map((e) => DropdownMenuItem<int>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
            .toList(),
        onChanged: (v) => setState(() => _driverId = v == 0 ? null : v),
      ),
    );
  }

  /// Phone / licence of the picked driver; the vehicle's saved ones while its driver is unchanged.
  String _driverDetail(String Function(DriverModel) read, String? saved) {
    final driver = _selectedDriver;
    if (driver != null) return read(driver);
    final unchanged = _driverId == widget.vehicle?.assignedDriverProfileId;
    return unchanged ? (saved ?? '') : '';
  }

  Widget _readOnlyField(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: InputDecorator(
          decoration: _decoration(label),
          child: Text(value.isEmpty ? '-' : value, style: GoogleFonts.inter(fontSize: 13)),
        ),
      );

  Widget _dropdown<T>(String label, T? value, Map<T, String> options, ValueChanged<T?> onChanged, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<T>(
        initialValue: options.containsKey(value) ? value : null,
        isExpanded: true,
        decoration: _decoration(label),
        items: options.entries.map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: onChanged,
        validator: (v) => required && v == null ? "Required" : null,
      ),
    );
  }

  Widget _dateTile(String label, String? value, ValueChanged<String> onPicked) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _pickDate(value, onPicked),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: _decoration(label).copyWith(
            suffixIcon: const Icon(Icons.calendar_month, color: Color(0xFFE65100)),
          ),
          child: Text(
            AppDate.date(value, empty: 'Select date'),
            style: GoogleFonts.inter(fontSize: 13),
          ),
        ),
      ),
    );
  }

  Widget _fileTile(String text, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.upload_file, color: Color(0xFFE65100)),
        label: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFE65100), fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          side: const BorderSide(color: Color(0xFFFFB300), width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
