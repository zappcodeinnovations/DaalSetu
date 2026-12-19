import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../l10n/app_translations.dart';
import '../theme/app_theme.dart';

class AppTourStep {
  const AppTourStep({
    required this.targetKey,
    required this.titleKey,
    required this.descriptionKey,
    this.padding = 8,
    this.borderRadius = 16,
  });

  final GlobalKey targetKey;
  final String titleKey;
  final String descriptionKey;
  final double padding;
  final double borderRadius;
}

/// Shows a DaalSetu-themed "Take a Tour?" prompt, and if accepted, runs
/// [steps] sequentially with a pulsing spotlight cutout and explanation card.
class AppTourController {
  AppTourController._();

  static OverlayEntry? _activeOverlay;

  /// Changes the app language (saved + applied). Replaceable in tests,
  /// where a full app reassemble cannot run inside a frame pump.
  @visibleForTesting
  static Future<void> Function(String code) setLanguage =
      AppTranslations.setLanguage;

  static void dismiss() {
    _activeOverlay?.remove();
    _activeOverlay = null;
  }

  static Future<void> promptAndStart({
    required BuildContext context,
    required List<AppTourStep> steps,
    required Future<void> Function() onCompleteOrSkip,
    String subtitleKey =
        'Take a quick 30-second tour of the Buyer Dashboard to see where everything lives.',
    bool showLanguageSwitcher = false,
  }) async {
    if (!context.mounted || _activeOverlay != null) return;

    final startTour = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
        final theme = Theme.of(dialogContext);
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: theme.cardColor,
          insetPadding: const EdgeInsets.symmetric(horizontal: 26),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9800), AppTheme.secondaryOrange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.secondaryOrange.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.explore_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Welcome to DaalSetu'.tr,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitleKey.tr,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    height: 1.45,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                if (showLanguageSwitcher) ...[
                  const SizedBox(height: 16),
                  _TourLanguageChips(onChanged: () => setDialogState(() {})),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(dialogContext).pop(false);
                      },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(
                            color: theme.dividerColor.withValues(alpha: 0.6),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Skip'.tr,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(dialogContext).pop(true);
                      },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondaryOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Take a Tour'.tr,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        },
      ),
    );

    if (startTour != true) {
      await onCompleteOrSkip();
      return;
    }

    if (!context.mounted) return;
    start(
      context: context,
      steps: steps,
      onFinish: onCompleteOrSkip,
      showLanguageSwitcher: showLanguageSwitcher,
    );
  }

  static void start({
    required BuildContext context,
    required List<AppTourStep> steps,
    Future<void> Function()? onFinish,
    bool showLanguageSwitcher = false,
  }) {
    dismiss();
    // Skip steps whose target widget is not mounted (e.g. role-gated sections).
    final validSteps =
        steps.where((s) => s.targetKey.currentContext != null).toList();
    if (validSteps.isEmpty) {
      if (onFinish != null) onFinish();
      return;
    }
    final overlay = Overlay.of(context, rootOverlay: true);
    _activeOverlay = OverlayEntry(
      builder: (_) => _AppTourOverlayWidget(
        steps: validSteps,
        showLanguageSwitcher: showLanguageSwitcher,
        onClose: () async {
          dismiss();
          if (onFinish != null) await onFinish();
        },
      ),
    );
    overlay.insert(_activeOverlay!);
  }
}

class _AppTourOverlayWidget extends StatefulWidget {
  const _AppTourOverlayWidget({
    required this.steps,
    required this.onClose,
    this.showLanguageSwitcher = false,
  });

  final List<AppTourStep> steps;
  final VoidCallback onClose;
  final bool showLanguageSwitcher;

  @override
  State<_AppTourOverlayWidget> createState() => _AppTourOverlayWidgetState();
}

class _AppTourOverlayWidgetState extends State<_AppTourOverlayWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  int _index = 0;
  bool _showLanguages = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureVisible());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    // Dismiss the active tour overlay instead of popping the route behind it.
    widget.onClose();
    return true;
  }

  Future<void> _ensureVisible() async {
    if (!mounted || _index >= widget.steps.length) return;
    final targetCtx = widget.steps[_index].targetKey.currentContext;
    if (targetCtx != null) {
      await Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.35,
      );
      if (mounted) setState(() {});
    }
  }

  Rect? _targetRect(AppTourStep step) {
    final ctx = step.targetKey.currentContext;
    if (ctx == null) return null;
    final renderBox = ctx.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;
    final offset = renderBox.localToGlobal(Offset.zero);
    return (offset & renderBox.size).inflate(step.padding);
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_index + 1 >= widget.steps.length) {
      widget.onClose();
      return;
    }
    setState(() => _index++);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureVisible());
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final rect = _targetRect(step);
    final size = MediaQuery.sizeOf(context);
    final isLast = _index == widget.steps.length - 1;

    // Place card below target if there is room, otherwise above.
    final bool showBelow =
        rect == null || (size.height - rect.bottom) > 210 || rect.top < 200;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dimmed backdrop with spotlight cutout + animated pulse ring
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) => CustomPaint(
                painter: _SpotlightPainter(
                  targetRect: rect,
                  borderRadius: step.borderRadius,
                  pulse: _pulseController.value,
                ),
              ),
            ),
          ),

          // Explanation card
          Positioned(
            left: 18,
            right: 18,
            top: showBelow && rect != null
                ? (rect.bottom + 16).clamp(80.0, size.height - 230)
                : null,
            bottom: !showBelow && rect != null
                ? (size.height - rect.top + 16).clamp(90.0, size.height - 230)
                : (rect == null ? size.height * 0.3 : null),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.secondaryOrange.withValues(alpha: 0.35),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryOrange.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Step @current of @total'.trParams({
                            'current': AppTranslations.localizeDigits('${_index + 1}'),
                            'total': AppTranslations.localizeDigits('${widget.steps.length}'),
                          }),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryOrange,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (widget.showLanguageSwitcher)
                        IconButton(
                          key: const ValueKey('tour-language-toggle'),
                          tooltip: 'App Language'.tr,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.translate_rounded,
                            size: 18,
                            color: _showLanguages
                                ? AppTheme.secondaryOrange
                                : Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          onPressed: () => setState(() => _showLanguages = !_showLanguages),
                        ),
                      TextButton(
                        onPressed: widget.onClose,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Skip'.tr,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (widget.showLanguageSwitcher && _showLanguages) ...[
                    const SizedBox(height: 8),
                    _TourLanguageChips(onChanged: () {
                      if (mounted) setState(() {});
                    }),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    step.titleKey.tr,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.descriptionKey.tr,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _next,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.secondaryOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        isLast ? 'Finish'.tr : 'Next'.tr,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Language chips shown inside the tour (each name in its own script, so a
/// user who cannot read English can still find their language). Saves the
/// choice like the app language picker, then asks the tour to rebuild.
class _TourLanguageChips extends StatelessWidget {
  const _TourLanguageChips({required this.onChanged});

  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final current = AppTranslations.currentCode();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final lang in AppTranslations.supportedLanguages)
          ChoiceChip(
            label: Text(lang.nativeName),
            selected: lang.code == current,
            visualDensity: VisualDensity.compact,
            selectedColor: AppTheme.secondaryOrange.withValues(alpha: 0.18),
            labelStyle: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: lang.code == current ? FontWeight.w700 : FontWeight.w500,
              color: lang.code == current
                  ? AppTheme.secondaryOrange
                  : Theme.of(context).textTheme.bodyMedium?.color,
            ),
            onSelected: (_) async {
              if (lang.code == current) return;
              HapticFeedback.selectionClick();
              await AppTourController.setLanguage(lang.code);
              onChanged();
            },
          ),
      ],
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.pulse,
  });

  final Rect? targetRect;
  final double borderRadius;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final backdropPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.68)
      ..style = PaintingStyle.fill;

    if (targetRect == null) {
      canvas.drawRect(Offset.zero & size, backdropPaint);
      return;
    }

    final cutout = RRect.fromRectAndRadius(
      targetRect!,
      Radius.circular(borderRadius),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(cutout);
    canvas.drawPath(path, backdropPaint);

    // Inner bright ring
    final ringPaint = Paint()
      ..color = AppTheme.secondaryOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(cutout, ringPaint);

    // Outer animated pulse ring
    final pulseRect = targetRect!.inflate(4 + pulse * 8);
    final pulsePaint = Paint()
      ..color = AppTheme.secondaryOrange.withValues(alpha: (1.0 - pulse) * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(pulseRect, Radius.circular(borderRadius + 4)),
      pulsePaint,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      oldDelegate.targetRect != targetRect ||
      oldDelegate.pulse != pulse ||
      oldDelegate.borderRadius != borderRadius;
}
