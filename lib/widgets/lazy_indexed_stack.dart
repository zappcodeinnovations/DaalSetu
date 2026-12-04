import 'package:flutter/material.dart';

/// An [IndexedStack] that builds a page only when it is first shown (so a tab nobody opened loads nothing from
/// the server) and keeps it afterwards. Pages that are not on screen have their tickers off, which also pauses
/// their auto refresh.
class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({super.key, required this.index, required this.builders});

  final int index;

  /// One per page. A function, not a widget: some pages start loading as soon as they are constructed.
  final List<Widget Function()> builders;

  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final Set<int> _opened = {};

  @override
  Widget build(BuildContext context) {
    _opened.add(widget.index);
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.builders.length; i++)
          TickerMode(
            enabled: i == widget.index,
            child: _opened.contains(i) ? widget.builders[i]() : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
