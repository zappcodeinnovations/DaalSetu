import 'package:flutter/material.dart';

class DialogActionPair extends StatelessWidget {
  const DialogActionPair({
    super.key,
    required this.cancel,
    required this.primary,
    this.spacing = 10,
  });

  final Widget cancel;
  final Widget primary;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: cancel),
            SizedBox(width: spacing),
            Expanded(child: primary),
          ],
        ),
      ),
    );
  }
}