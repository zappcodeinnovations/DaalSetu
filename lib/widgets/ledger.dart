import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

// The pieces of a trade slip: label on the left, figure on the right, a rule above the sum.

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

/// One line of a slip. [total] is the sum the slip leads to.
class LedgerRow extends StatelessWidget {
  const LedgerRow(this.label, this.value, {super.key, this.total = false});

  final String label;
  final String value;
  final bool total;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? AppTheme.textSecondary : AppTheme.textMutedLight;
    final ink = dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final labelText = Text(label.tr, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: muted));
    final valueText = Text(
      AppTranslations.localizeDigits(trMeasure(value)),
      textAlign: TextAlign.right,
      style: total
          ? GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: dark ? AppTheme.primaryGold : const Color(0xFFB34700),
              fontFeatures: _tabular,
            )
          : GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: ink, fontFeatures: _tabular),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      // The figure takes the width it needs (up to two thirds); the label gets the rest.
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(child: labelText),
            const SizedBox(width: 12),
            ConstrainedBox(constraints: BoxConstraints(maxWidth: box.maxWidth * .66), child: valueText),
          ],
        ),
      ),
    );
  }
}

class LedgerRule extends StatelessWidget {
  const LedgerRule({super.key});

  @override
  Widget build(BuildContext context) => Divider(
        height: 18,
        thickness: 1,
        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.borderColor : const Color(0xFFE2E8F0),
      );
}

enum StatusTone { good, waiting, bad, quiet }

/// How a server status reads. Expired and refused are looked for first: "deal expired" is not a good deal.
StatusTone statusTone(String status) {
  final text = status.toLowerCase();
  bool has(List<String> words) => words.any(text.contains);
  if (has(['expire', 'cancel', 'reject', 'declin'])) return StatusTone.bad;
  if (has(['closed', 'inactive'])) return StatusTone.quiet;
  if (has(['confirm', 'complete', 'received', 'deal', 'active', 'open', 'accept', 'approved'])) return StatusTone.good;
  return StatusTone.waiting;
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (base, onLight, onDark) = switch (tone) {
      StatusTone.good => (const Color(0xFF2E7D32), const Color(0xFF1B5E20), const Color(0xFFA5D6A7)),
      StatusTone.waiting => (const Color(0xFFF5B400), const Color(0xFF7A4100), const Color(0xFFFFD98A)),
      StatusTone.bad => (const Color(0xFFD32F2F), const Color(0xFFB71C1C), const Color(0xFFEF9A9A)),
      StatusTone.quiet => (const Color(0xFF64748B), const Color(0xFF334155), const Color(0xFFCBD5E1)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: base.withValues(alpha: .14), borderRadius: BorderRadius.circular(999)),
      child: Text(
        trServer(label),
        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? onDark : onLight),
      ),
    );
  }
}
