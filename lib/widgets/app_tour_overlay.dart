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
    this.leadsToKey,
  });

  final GlobalKey targetKey;
  final String titleKey;
  final String descriptionKey;
  final double padding;
  final double borderRadius;

  /// Button text when the tour ends on this step but goes on elsewhere; null = "Finish".
  final String? leadsToKey;

  AppTourStep leadingTo(String key) => AppTourStep(
        targetKey: targetKey,
        titleKey: titleKey,
        descriptionKey: descriptionKey,
        padding: padding,
        borderRadius: borderRadius,
        leadsToKey: key,
      );
}

/// How a tour ended: the last step was confirmed, the user left it (Skip / back button), or it could not go
/// on (no step on screen, or another page or dialog opened over it).
enum TourEnd { finished, skipped, interrupted }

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
    void Function(TourEnd end)? onEnd,
    String skipKey = 'Skip',
  }) async {
    if (!context.mounted || _activeOverlay != null) return;

    final startTour = await ask(
      context: context,
      subtitleKey: subtitleKey,
      skipKey: skipKey,
      showLanguageSwitcher: showLanguageSwitcher,
    );

    if (!startTour) {
      await onCompleteOrSkip();
      return;
    }

    if (!context.mounted) return;
    start(
      context: context,
      steps: steps,
      onFinish: onCompleteOrSkip,
      onEnd: onEnd,
      skipKey: skipKey,
      showLanguageSwitcher: showLanguageSwitcher,
    );
  }

  /// The question before a tour; true when the user wants it.
  static Future<bool> ask({
    required BuildContext context,
    required String subtitleKey,
    String titleKey = 'Welcome to DaalSetu',
    String startKey = 'Take a Tour',
    String skipKey = 'Skip',
    bool showLanguageSwitcher = false,
  }) async {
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
                  titleKey.tr,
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
                          skipKey.tr,
                          textAlign: TextAlign.center,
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
                          startKey.tr,
                          textAlign: TextAlign.center,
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

    return startTour == true;
  }

  /// [onFinish] runs when the user went through the tour or left it, not when it was interrupted: a tour
  /// nobody saw is not done. [onEnd] always runs, with how it ended.
  static void start({
    required BuildContext context,
    required List<AppTourStep> steps,
    Future<void> Function()? onFinish,
    void Function(TourEnd end)? onEnd,
    bool showLanguageSwitcher = false,
    String skipKey = 'Skip',
  }) {
    dismiss();
    // Skip steps whose target widget is not mounted (e.g. role-gated sections).
    final validSteps =
        steps.where((s) => s.targetKey.currentContext != null).toList();
    if (validSteps.isEmpty) {
      onEnd?.call(TourEnd.interrupted);
      return;
    }
    final overlay = Overlay.of(context, rootOverlay: true);
    _activeOverlay = OverlayEntry(
      builder: (_) => _AppTourOverlayWidget(
        steps: validSteps,
        showLanguageSwitcher: showLanguageSwitcher,
        skipKey: skipKey,
        route: ModalRoute.of(context),
        onClose: (end) async {
          dismiss();
          onEnd?.call(end);
          if (end != TourEnd.interrupted && onFinish != null) await onFinish();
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
    this.route,
    this.showLanguageSwitcher = false,
    this.skipKey = 'Skip',
  });

  final List<AppTourStep> steps;
  final void Function(TourEnd end) onClose;

  /// The page the tour explains: when it is no longer on top, the tour closes.
  final ModalRoute<Object?>? route;
  final bool showLanguageSwitcher;

  /// Text of the button that leaves the tour.
  final String skipKey;

  @override
  State<_AppTourOverlayWidget> createState() => _AppTourOverlayWidgetState();
}

class _AppTourOverlayWidgetState extends State<_AppTourOverlayWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseController;
  int _index = 0;
  bool _showLanguages = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )
      ..addListener(_closeIfPageLeft)
      ..repeat(reverse: true);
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
    _close(TourEnd.skipped);
    return true;
  }

  void _close(TourEnd end) {
    if (_closed) return;
    _closed = true;
    widget.onClose(end);
  }

  void _closeIfPageLeft() {
    if (widget.route?.isCurrent == false) _close(TourEnd.interrupted);
  }

  Future<void> _ensureVisible() async {
    if (!mounted || _index >= widget.steps.length) return;
    final targetCtx = widget.steps[_index].targetKey.currentContext;
    if (targetCtx != null) {
      // A target too tall to centre starts at the top, so its first lines are always seen.
      final box = targetCtx.findRenderObject() as RenderBox?;
      final tall = box != null &&
          box.hasSize &&
          box.size.height > MediaQuery.sizeOf(context).height * 0.4;
      await Scrollable.ensureVisible(
        targetCtx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: tall ? 0 : 0.35,
      );
      // The highlight is measured once the page has stopped where it scrolled to.
      await WidgetsBinding.instance.endOfFrame;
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
      _close(TourEnd.finished);
      return;
    }
    setState(() => _index++);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureVisible());
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[_index];
    final rect = _targetRect(step);
    final isLast = _index == widget.steps.length - 1;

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
          CustomSingleChildLayout(
            delegate: _TourCardLayout(
              target: rect,
              safeArea: MediaQuery.paddingOf(context),
            ),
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
              child: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Shrinks when a long "Close" or a large system font leaves it too little room.
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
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
                        ),
                      ),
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
                        onPressed: () => _close(TourEnd.skipped),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          widget.skipKey.tr,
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
                        isLast && step.leadsToKey == null ? Icons.check_rounded : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        (isLast ? step.leadsToKey ?? 'Finish' : 'Next').tr,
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
          ),
        ],
      ),
    );
  }
}

/// Puts the card under the target, else above it, else at the bottom of the screen; always whole on the
/// screen, however long the text is in the chosen language.
class _TourCardLayout extends SingleChildLayoutDelegate {
  _TourCardLayout({required this.target, required this.safeArea});

  final Rect? target;
  final EdgeInsets safeArea;

  static const double _side = 18;
  static const double _gap = 16;
  static const double _edge = 12;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints(
        minWidth: constraints.maxWidth - _side * 2,
        maxWidth: constraints.maxWidth - _side * 2,
        maxHeight: constraints.maxHeight - safeArea.vertical - _edge * 2,
      );

  @override
  Offset getPositionForChild(Size size, Size card) {
    final highest = safeArea.top + _edge;
    final lowest = size.height - safeArea.bottom - _edge - card.height;
    final rect = target;
    double y;
    if (rect == null) {
      y = (size.height - card.height) / 2;
    } else if (rect.bottom + _gap <= lowest) {
      y = rect.bottom + _gap;
    } else if (rect.top - _gap - card.height >= highest) {
      y = rect.top - _gap - card.height;
    } else {
      y = lowest;
    }
    return Offset(_side, y < highest ? highest : y);
  }

  @override
  bool shouldRelayout(_TourCardLayout old) => old.target != target || old.safeArea != safeArea;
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
