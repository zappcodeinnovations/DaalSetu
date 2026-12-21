import 'package:get/get.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// For a list that loads a page at a time: asks for the next page when it is scrolled near its end.
class LoadMoreOnScroll extends StatelessWidget {
  const LoadMoreOnScroll({super.key, required this.onLoadMore, required this.child});

  final VoidCallback onLoadMore;
  final Widget child;

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical && notification.metrics.extentAfter < 300) onLoadMore();
          return false;
        },
        child: child,
      );
}

/// The last row of such a list: a spinner while the next page loads, else a button (a short list does not
/// scroll, so it needs one).
class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({super.key, required this.loading, required this.onLoadMore});

  final bool loading;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primaryGold),
                )
              : OutlinedButton(onPressed: onLoadMore, child: Text('Load more'.tr)),
        ),
      );
}
