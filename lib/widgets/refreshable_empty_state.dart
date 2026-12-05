import 'package:flutter/material.dart';

/// An empty state that fills the page and can still be pulled down to reload.
class RefreshableEmptyState extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const RefreshableEmptyState({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
