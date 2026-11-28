import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../common/app_theme.dart';
import 'bitsave_components.dart';

/// Opens the custom BitSave monthly calendar dialog in Light or Dark mode.
Future<DateTime?> showBitSaveCalendar({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String title = 'Select Date',
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => BitSaveCalendarDialog(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      title: title,
    ),
  );
}

class BitSaveCalendarDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  const BitSaveCalendarDialog({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    this.title = 'Select Date',
  });

  @override
  State<BitSaveCalendarDialog> createState() => _BitSaveCalendarDialogState();
}

class _BitSaveCalendarDialogState extends State<BitSaveCalendarDialog> {
  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _selectedDate = _dateOnly(_clampDate(widget.initialDate));
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _clampDate(DateTime d) {
    final only = _dateOnly(d);
    final minD = _dateOnly(widget.firstDate);
    final maxD = _dateOnly(widget.lastDate);
    if (only.isBefore(minD)) return minD;
    if (only.isAfter(maxD)) return maxD;
    return only;
  }

  bool _isDisabled(DateTime d) {
    final only = _dateOnly(d);
    return only.isBefore(_dateOnly(widget.firstDate)) ||
        only.isAfter(_dateOnly(widget.lastDate));
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool get _canGoPrevMonth {
    final prev = DateTime(_displayedMonth.year, _displayedMonth.month - 1);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    return !prev.isBefore(minMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + 1);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    return !next.isAfter(maxMonth);
  }

  void _changeMonth(int delta) {
    setState(() {
      _displayedMonth =
          DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bs = context.bsTheme;
    final accent = bs.isDark ? AppColors.primaryLight : AppColors.primary;
    final today = _dateOnly(DateTime.now());

    final daysInMonth =
        DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final firstWeekday =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday;
    final leadingEmpty = firstWeekday - 1;

    final years = List<int>.generate(
      widget.lastDate.year - widget.firstDate.year + 1,
      (i) => widget.firstDate.year + i,
    );

    return Dialog(
      backgroundColor: bs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: bs.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: AppTextStyles.caption(color: bs.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('EEE, d MMM y').format(_selectedDate),
              style: AppTextStyles.heading2(color: bs.textPrimary),
            ),
            const SizedBox(height: 16),

            // Month & Year Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButton<int>(
                      value: _displayedMonth.month,
                      dropdownColor: bs.surfaceElevated,
                      underline: const SizedBox.shrink(),
                      style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700),
                      items: List.generate(12, (i) {
                        final m = i + 1;
                        return DropdownMenuItem(
                          value: m,
                          child: Text(DateFormat('MMMM').format(DateTime(2026, m))),
                        );
                      }),
                      onChanged: (m) {
                        if (m == null) return;
                        setState(() {
                          _displayedMonth = DateTime(_displayedMonth.year, m);
                        });
                      },
                    ),
                    const SizedBox(width: 4),
                    DropdownButton<int>(
                      value: years.contains(_displayedMonth.year)
                          ? _displayedMonth.year
                          : years.first,
                      dropdownColor: bs.surfaceElevated,
                      underline: const SizedBox.shrink(),
                      style: AppTextStyles.bodyMedium(color: bs.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700),
                      items: years
                          .map((y) => DropdownMenuItem(
                                value: y,
                                child: Text('$y'),
                              ))
                          .toList(),
                      onChanged: (y) {
                        if (y == null) return;
                        setState(() {
                          _displayedMonth = DateTime(y, _displayedMonth.month);
                        });
                      },
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _canGoPrevMonth ? () => _changeMonth(-1) : null,
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: _canGoPrevMonth ? bs.textPrimary : bs.textMuted,
                      ),
                    ),
                    IconButton(
                      onPressed: _canGoNextMonth ? () => _changeMonth(1) : null,
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: _canGoNextMonth ? bs.textPrimary : bs.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Weekday Headers
            Row(
              children: _weekdays
                  .map(
                    (w) => Expanded(
                      child: Center(
                        child: Text(
                          w,
                          style: AppTextStyles.label(color: bs.textMuted),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),

            // Calendar Grid
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: GridView.builder(
                key: ValueKey('${_displayedMonth.year}-${_displayedMonth.month}'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingEmpty + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (context, index) {
                  if (index < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final day = index - leadingEmpty + 1;
                  final date = DateTime(
                      _displayedMonth.year, _displayedMonth.month, day);
                  final disabled = _isDisabled(date);
                  final selected = _isSameDay(date, _selectedDate);
                  final isToday = _isSameDay(date, today);

                  return InkWell(
                    onTap: disabled
                        ? null
                        : () => setState(() => _selectedDate = date),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? accent : Colors.transparent,
                        shape: BoxShape.circle,
                        border: isToday && !selected
                            ? Border.all(color: accent, width: 1.4)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '$day',
                          style: AppTextStyles.bodyMedium(
                            color: selected
                                ? Colors.white
                                : (disabled ? bs.textMuted : bs.textPrimary),
                          ).copyWith(
                            fontSize: 13,
                            fontWeight: selected || isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Cancel / Confirm
            Row(
              children: [
                Expanded(
                  child: BitSaveSecondaryButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BitSavePrimaryButton(
                    label: 'Confirm',
                    onPressed: () => Navigator.of(context).pop(_selectedDate),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
