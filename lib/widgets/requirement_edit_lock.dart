import 'dart:async';

import 'package:flutter/material.dart';

/// Shown while Edit is locked: it stays locked for a short while after the latest offer of a
/// running negotiation (the server sends the seconds left and refuses an early edit).
const requirementEditLockMessage = 'Please wait. You can make changes after the deal is done.';

final Expando<DateTime> _lockEnds = Expando<DateTime>();

/// Seconds still left of the lock in a requirement's `permissions`. The end time is fixed the first
/// time that record is seen, so scrolling or rebuilding never restarts the count.
int requirementEditLockLeft(Map permissions) {
  final seconds = int.tryParse('${permissions['edit_lock_seconds'] ?? 0}') ?? 0;
  if (seconds <= 0) return 0;
  final ends = _lockEnds[permissions] ??= DateTime.now().add(Duration(seconds: seconds));
  final left = ends.difference(DateTime.now()).inMilliseconds;
  return left <= 0 ? 0 : (left / 1000).ceil();
}

/// "Edit" while unlocked, "Edit 1:45" while the lock runs.
String requirementEditLabel(String label, int secondsLeft) => secondsLeft <= 0
    ? label
    : '$label ${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')}';

/// Rebuilds once a second while the lock runs; [builder] gets 0 as soon as Edit is allowed.
class RequirementEditLock extends StatefulWidget {
  const RequirementEditLock({super.key, required this.permissions, required this.builder});

  final Map permissions;
  final Widget Function(BuildContext context, int secondsLeft) builder;

  @override
  State<RequirementEditLock> createState() => _RequirementEditLockState();
}

class _RequirementEditLockState extends State<RequirementEditLock> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = requirementEditLockLeft(widget.permissions);
    _tick?.cancel();
    _tick = left > 0
        ? Timer(const Duration(seconds: 1), () {
            if (mounted) setState(() {});
          })
        : null;
    return widget.builder(context, left);
  }
}
