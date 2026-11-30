import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shows a Figma-styled clean calendar date range picker dialog.
Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  DateTime? initialStartDate,
  DateTime? initialEndDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  return showDialog<DateTimeRange>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _AppDateRangePickerDialog(
      initialStartDate: initialStartDate,
      initialEndDate: initialEndDate,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: lastDate ?? DateTime(2050),
    ),
  );
}

class _AppDateRangePickerDialog extends StatefulWidget {
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const _AppDateRangePickerDialog({
    this.initialStartDate,
    this.initialEndDate,
    required this.firstDate,
    required this.lastDate,
  });

  @override
  State<_AppDateRangePickerDialog> createState() =>
      _AppDateRangePickerDialogState();
}

enum _ActiveSelectionTarget { start, end }

class _AppDateRangePickerDialogState extends State<_AppDateRangePickerDialog> {
  late DateTime _currentMonth;
  DateTime? _startDate;
  DateTime? _endDate;
  _ActiveSelectionTarget _activeTarget = _ActiveSelectionTarget.start;
  bool _isSelectingYearMonth = false;

  final List<String> _weekdays = const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  final List<String> _monthNames = const [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;
    if (_startDate != null && _endDate == null) {
      _activeTarget = _ActiveSelectionTarget.end;
    }
    final now = DateTime.now();
    final anchor = _startDate ?? _endDate ?? now;
    _currentMonth = DateTime(anchor.year, anchor.month, 1);
  }

  void _onDayTapped(DateTime day) {
    if (day.isAfter(widget.lastDate) || day.isBefore(widget.firstDate)) return;

    setState(() {
      if (_activeTarget == _ActiveSelectionTarget.start) {
        _startDate = day;
        // If end date is already picked and is before this new start date, reset end date
        if (_endDate != null && _endDate!.isBefore(day)) {
          _endDate = null;
        }
        // Seamlessly switch active target to "To" date
        _activeTarget = _ActiveSelectionTarget.end;
      } else {
        // Active target is end date
        if (_startDate == null) {
          _startDate = day;
          _activeTarget = _ActiveSelectionTarget.end;
        } else if (day.isBefore(_startDate!)) {
          // If tapped day is before start date, user is indicating an earlier start date
          _startDate = day;
          _endDate = null;
          _activeTarget = _ActiveSelectionTarget.end;
        } else {
          _endDate = day;
          // Both dates are set!
        }
      }
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isInRange(DateTime day) {
    if (_startDate == null || _endDate == null) return false;
    return day.isAfter(_startDate!) && day.isBefore(_endDate!);
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    final next = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
    if (!next.isAfter(DateTime(widget.lastDate.year, widget.lastDate.month, 1))) {
      setState(() {
        _currentMonth = next;
      });
    }
  }

  String _formatDisplayDate(DateTime? date, String placeholder) {
    if (date == null) return placeholder;
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year;
    return "$d/$m/$y";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final canGoNext = !DateTime(_currentMonth.year, _currentMonth.month + 1, 1)
        .isAfter(DateTime(widget.lastDate.year, widget.lastDate.month, 1));
    final canGoPrev = !DateTime(_currentMonth.year, _currentMonth.month - 1, 1)
        .isBefore(DateTime(widget.firstDate.year, widget.firstDate.month, 1));

    // Calculate calendar grid days
    final daysInMonth = DateUtils.getDaysInMonth(_currentMonth.year, _currentMonth.month);
    final firstDayWeekday = _currentMonth.weekday; // 1 = Mon, 7 = Sun

    final prevMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
    final daysInPrevMonth = DateUtils.getDaysInMonth(prevMonth.year, prevMonth.month);

    final totalGridCells = (firstDayWeekday - 1) + daysInMonth;
    final trailingCount = (totalGridCells % 7 == 0) ? 0 : 7 - (totalGridCells % 7);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        side: BorderSide.none,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: Container(
          width: 340,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.10),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 0. From - To Date Selection Tabs
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _activeTarget = _ActiveSelectionTarget.start;
                            _isSelectingYearMonth = false;
                            if (_startDate != null) {
                              _currentMonth = DateTime(_startDate!.year, _startDate!.month, 1);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTarget == _ActiveSelectionTarget.start
                                ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _activeTarget == _ActiveSelectionTarget.start
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "FROM DATE",
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: _activeTarget == _ActiveSelectionTarget.start
                                      ? const Color(0xFFF57C00)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDisplayDate(_startDate, "Select date"),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _startDate != null
                                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _activeTarget = _ActiveSelectionTarget.end;
                            _isSelectingYearMonth = false;
                            if (_endDate != null) {
                              _currentMonth = DateTime(_endDate!.year, _endDate!.month, 1);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTarget == _ActiveSelectionTarget.end
                                ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _activeTarget == _ActiveSelectionTarget.end
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "TO DATE",
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: _activeTarget == _ActiveSelectionTarget.end
                                      ? const Color(0xFFF57C00)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatDisplayDate(_endDate, "Select date"),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _endDate != null
                                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 1. Header: < Month Year ▾ >
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CircleArrowButton(
                    icon: Icons.chevron_left_rounded,
                    onPressed: (!_isSelectingYearMonth && canGoPrev) ? _prevMonth : null,
                    isDark: isDark,
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setState(() {
                        _isSelectingYearMonth = !_isSelectingYearMonth;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "${_monthNames[_currentMonth.month - 1]} ${_currentMonth.year}",
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _isSelectingYearMonth
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: const Color(0xFFF57C00),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _CircleArrowButton(
                    icon: Icons.chevron_right_rounded,
                    onPressed: (!_isSelectingYearMonth && canGoNext) ? _nextMonth : null,
                    isDark: isDark,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_isSelectingYearMonth)
                _buildYearMonthPicker(isDark)
              else ...[
                // 2. Weekdays Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final wd in _weekdays)
                      SizedBox(
                        width: 36,
                        child: Text(
                          wd,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // 3. Days Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: (firstDayWeekday - 1) + daysInMonth + trailingCount,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 4,
                    childAspectRatio: 1.0,
                  ),
                  itemBuilder: (context, index) {
                    final leadingCount = firstDayWeekday - 1;
                    if (index < leadingCount) {
                      final dayNum = daysInPrevMonth - leadingCount + index + 1;
                      return Center(
                        child: Text(
                          "$dayNum",
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                          ),
                        ),
                      );
                    }

                    final monthDayIndex = index - leadingCount;
                    if (monthDayIndex < daysInMonth) {
                      final dayNum = monthDayIndex + 1;
                      final dayDate = DateTime(_currentMonth.year, _currentMonth.month, dayNum);

                      final isStart = _startDate != null && _isSameDay(dayDate, _startDate!);
                      final isEnd = _endDate != null && _isSameDay(dayDate, _endDate!);
                      final inRange = _isInRange(dayDate);
                      final isDisabled = dayDate.isAfter(widget.lastDate) || dayDate.isBefore(widget.firstDate);

                      return GestureDetector(
                        onTap: isDisabled ? null : () => _onDayTapped(dayDate),
                        child: Container(
                          decoration: BoxDecoration(
                            color: (isStart || isEnd)
                                ? const Color(0xFFF57C00) // Solid vibrant orange
                                : (inRange
                                    ? const Color(0xFFFFF7ED)
                                    : Colors.transparent),
                            borderRadius: BorderRadius.circular(
                              (isStart || isEnd) ? 10 : (inRange ? 6 : 8),
                            ),
                            border: inRange
                                ? Border.all(color: const Color(0xFFFFD8A8), width: 0.8)
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              "$dayNum",
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: (isStart || isEnd) ? FontWeight.bold : FontWeight.w500,
                                color: (isStart || isEnd)
                                    ? Colors.white
                                    : (inRange
                                        ? const Color(0xFFEA580C)
                                        : (isDisabled
                                            ? (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1))
                                            : (isDark ? Colors.white : const Color(0xFF0F172A)))),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    // Trailing days from next month
                    final nextDayNum = monthDayIndex - daysInMonth + 1;
                    return Center(
                      child: Text(
                        "$nextDayNum",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 18),

              // 4. Action Buttons (Cancel and Done)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: (_startDate != null)
                        ? () {
                            final start = _startDate!;
                            final end = _endDate ?? _startDate!;
                            Navigator.pop(
                              context,
                              DateTimeRange(
                                start: DateTime(start.year, start.month, start.day),
                                end: DateTime(end.year, end.month, end.day, 23, 59, 59),
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF57C00),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFCBD5E1),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "Done",
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYearMonthPicker(bool isDark) {
    final startYear = widget.firstDate.year;
    final endYear = widget.lastDate.year;
    final years = [for (int y = endYear; y >= startYear; y--) y];

    return SizedBox(
      height: 260,
      child: Column(
        children: [
          // Year Selector Row
          SizedBox(
            height: 42,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: years.length,
              itemBuilder: (context, index) {
                final year = years[index];
                final isSelected = year == _currentMonth.year;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text("$year"),
                    selected: isSelected,
                    selectedColor: const Color(0xFFF57C00),
                    labelStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : (isDark ? Colors.white : const Color(0xFF0F172A)),
                    ),
                    backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFFF57C00)
                            : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    onSelected: (_) {
                      setState(() {
                        _currentMonth = DateTime(year, _currentMonth.month, 1);
                      });
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // Month Selector Grid (3x4)
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.2,
              ),
              itemBuilder: (context, index) {
                final monthNum = index + 1;
                final isSelected = monthNum == _currentMonth.month;
                final monthName = _monthNames[index].substring(0, 3);

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _currentMonth = DateTime(_currentMonth.year, monthNum, 1);
                      _isSelectingYearMonth = false;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFF57C00)
                          : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFF57C00)
                            : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        monthName,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white : const Color(0xFF0F172A)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isDark;

  const _CircleArrowButton({
    required this.icon,
    required this.onPressed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1,
            ),
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isEnabled
                ? (isDark ? Colors.white : const Color(0xFF0F172A))
                : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
          ),
        ),
      ),
    );
  }
}
