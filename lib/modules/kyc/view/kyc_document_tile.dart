import 'dart:io';

import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/media_url.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../model/my_kyc_model.dart';

/// Opens a KYC document: an image full screen (pinch to zoom), a PDF in the browser / viewer.
/// The documents are private, so the request carries the login token.
Future<void> openKycDocument(BuildContext context, KycDocument document) async {
  if (!document.uploaded || document.url.isEmpty) return;
  if (document.isPdf) {
    final token = await AppPreferences.getAccessToken() ?? '';
    final uri = resolveMediaUri(document.url);
    final withToken = uri.replace(queryParameters: {...uri.queryParameters, if (token.isNotEmpty) 'token': token});
    await launchUrl(withToken, mode: LaunchMode.externalApplication);
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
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
                    url: document.url,
                    fit: BoxFit.contain,
                    fallback: const Icon(Icons.broken_image_outlined, size: 56, color: Colors.white70),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton.filled(
                tooltip: 'Close',
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A document box: label, Mandatory / Optional, the stored document or the newly picked file, and actions.
class KycDocumentTile extends StatelessWidget {
  const KycDocumentTile({
    super.key,
    required this.label,
    required this.required,
    this.stored,
    this.pickedPath,
    this.flagged = false,
    this.removed = false,
    this.editable = false,
    this.onPick,
    this.onClearPicked,
    this.onToggleRemove,
    this.onCrop,
    this.busy = false,
    this.error,
  });

  final String label;
  final bool required;
  final KycDocument? stored;
  final String? pickedPath;
  final bool flagged;
  final bool removed;
  final bool editable;
  final VoidCallback? onPick;
  final VoidCallback? onClearPicked;
  final VoidCallback? onToggleRemove;

  /// Crop the picked image before submitting.
  final VoidCallback? onCrop;

  /// A photo is being brought in: a spinner shows at once.
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasStored = stored?.uploaded == true && !removed;
    final picked = pickedPath;
    final borderColor = error != null
        ? theme.colorScheme.error
        : flagged
            ? const Color(0xFFF59E0B)
            : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    Widget preview;
    if (busy) {
      preview = const SizedBox(
        height: 70,
        child: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5))),
      );
    } else if (picked != null) {
      // Tap the picked image to see it large (pinch to zoom) before it is submitted.
      preview = picked.toLowerCase().endsWith('.pdf')
          ? _pdfBox(context, picked.split(Platform.pathSeparator).last)
          : InkWell(
              onTap: () => _openPicked(context, picked),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(File(picked), height: 120, width: double.infinity, fit: BoxFit.contain),
              ),
            );
    } else if (hasStored) {
      preview = InkWell(
        onTap: () => openKycDocument(context, stored!),
        child: stored!.isPdf
            ? _pdfBox(context, 'Open PDF')
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AuthenticatedNetworkImage(
                  url: stored!.url,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  fallback: const SizedBox(height: 120, child: Center(child: Icon(Icons.broken_image_outlined))),
                ),
              ),
      );
    } else {
      preview = SizedBox(
        height: 36,
        child: Center(child: Text('Not uploaded', style: TextStyle(color: theme.disabledColor))),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: flagged ? const Color(0xFFF59E0B).withValues(alpha: 0.08) : theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
              _chip(required ? 'Mandatory' : 'Optional', required ? Colors.red : Colors.blueGrey),
            ],
          ),
          const SizedBox(height: 8),
          preview,
          if (flagged)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('The admin asked for a new document here.',
                  style: TextStyle(fontSize: 12, color: Color(0xFFB45309))),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(error!, style: TextStyle(fontSize: 12, color: theme.colorScheme.error)),
            ),
          if (editable) ...[
            const SizedBox(height: 8),
            // One balanced row of 44 px buttons; Upload is a real button (filled), the others are outlined.
            Row(
              children: [
                Expanded(
                  child: picked != null || hasStored
                      ? OutlinedButton.icon(
                          key: Key('kyc-pick-${label.toLowerCase().split(' ').first}'),
                          onPressed: busy ? null : onPick,
                          style: _buttonStyle,
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Replace'),
                        )
                      : FilledButton.icon(
                          key: Key('kyc-pick-${label.toLowerCase().split(' ').first}'),
                          onPressed: busy ? null : onPick,
                          style: _buttonStyle,
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Upload'),
                        ),
                ),
                if (picked != null && !picked.toLowerCase().endsWith('.pdf') && onCrop != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : onCrop,
                      style: _buttonStyle,
                      icon: const Icon(Icons.crop_rounded, size: 18),
                      label: const Text('Crop'),
                    ),
                  ),
                ],
                if (picked != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onClearPicked,
                      style: _buttonStyle,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Undo'),
                    ),
                  ),
                ],
                if (!required && stored?.uploaded == true && picked == null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onToggleRemove,
                      style: _buttonStyle,
                      child: Text(removed ? 'Keep' : 'Remove'),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text('JPG, PNG or PDF, up to 2 MB.', style: TextStyle(fontSize: 11, color: theme.disabledColor)),
          ],
        ],
      ),
    );
  }

  static final ButtonStyle _buttonStyle = ButtonStyle(
    minimumSize: WidgetStateProperty.all(const Size(0, 44)),
    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 10)),
    shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
  );

  /// A newly picked photo, full screen with pinch zoom.
  static Future<void> _openPicked(BuildContext context, String path) => showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.92),
        builder: (dialogContext) => Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(maxScale: 6, child: Center(child: Image.file(File(path), fit: BoxFit.contain))),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: IconButton.filled(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _pdfBox(BuildContext context, String text) => SizedBox(
        height: 70,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
              const SizedBox(width: 6),
              Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      );

  Widget _chip(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      );
}
