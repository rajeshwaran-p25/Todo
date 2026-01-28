import 'package:flutter/material.dart';
import '../models/todo.dart';
import '../utils/constants.dart';

class RecurringSettingsDialog extends StatefulWidget {
  final RecurrenceType initialRecurrenceType;
  final int initialInterval;
  final DateTime? initialEndDate;
  final List<WeekDay>? initialWeekDays;
  final int? initialDayOfMonth;
  final Function(RecurrenceType, int, DateTime?, List<WeekDay>?, int?) onSave;

  const RecurringSettingsDialog({
    super.key,
    required this.initialRecurrenceType,
    required this.initialInterval,
    this.initialEndDate,
    this.initialWeekDays,
    this.initialDayOfMonth,
    required this.onSave,
  });

  @override
  State<RecurringSettingsDialog> createState() => _RecurringSettingsDialogState();
}

class _RecurringSettingsDialogState extends State<RecurringSettingsDialog> {
  late RecurrenceType _recurrenceType;
  late int _interval;
  DateTime? _endDate;
  List<WeekDay> _selectedWeekDays = [];
  int? _dayOfMonth;

  @override
  void initState() {
    super.initState();
    _recurrenceType = widget.initialRecurrenceType;
    _interval = widget.initialInterval;
    _endDate = widget.initialEndDate;
    _selectedWeekDays = widget.initialWeekDays ?? [];
    _dayOfMonth = widget.initialDayOfMonth;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Recurring Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recurrence Type
            const Text('Repeat', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: AppConstants.smallPadding),
            DropdownButtonFormField<RecurrenceType>(
              value: _recurrenceType,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                const DropdownMenuItem(
                  value: RecurrenceType.none,
                  child: Text('No recurrence'),
                ),
                const DropdownMenuItem(
                  value: RecurrenceType.daily,
                  child: Text('Daily'),
                ),
                const DropdownMenuItem(
                  value: RecurrenceType.weekly,
                  child: Text('Weekly'),
                ),
                const DropdownMenuItem(
                  value: RecurrenceType.monthly,
                  child: Text('Monthly'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _recurrenceType = value;
                    // Reset specific settings when changing type
                    if (value == RecurrenceType.weekly) {
                      _selectedWeekDays = [WeekDay.monday]; // Default to Monday
                    } else if (value == RecurrenceType.monthly) {
                      _dayOfMonth = 1; // Default to 1st of month
                    }
                  });
                }
              },
            ),

            // Interval (only show if recurrence is enabled)
            if (_recurrenceType != RecurrenceType.none) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              const Text('Every', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _interval.toString(),
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        suffixText: _getIntervalSuffix(),
                      ),
                      onChanged: (value) {
                        final intValue = int.tryParse(value);
                        if (intValue != null && intValue > 0) {
                          setState(() => _interval = intValue);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppConstants.smallPadding),
                  Text(_getIntervalSuffix()),
                ],
              ),
            ],

            // Weekly settings
            if (_recurrenceType == RecurrenceType.weekly) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              const Text('On these days', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              Wrap(
                spacing: AppConstants.smallPadding,
                children: WeekDay.values.map((day) {
                  final isSelected = _selectedWeekDays.contains(day);
                  return FilterChip(
                    label: Text(_getDayAbbrev(day)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedWeekDays.add(day);
                        } else {
                          _selectedWeekDays.remove(day);
                          // Ensure at least one day is selected
                          if (_selectedWeekDays.isEmpty) {
                            _selectedWeekDays.add(day);
                          }
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],

            // Monthly settings
            if (_recurrenceType == RecurrenceType.monthly) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              const Text('On day', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              DropdownButtonFormField<int>(
                value: _dayOfMonth,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: List.generate(31, (index) {
                  final day = index + 1;
                  return DropdownMenuItem(
                    value: day,
                    child: Text('$day${_getOrdinalSuffix(day)}'),
                  );
                }),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _dayOfMonth = value);
                  }
                },
              ),
            ],

            // End date
            if (_recurrenceType != RecurrenceType.none) ...[
              const SizedBox(height: AppConstants.defaultPadding),
              const Text('End date (optional)', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: AppConstants.smallPadding),
              InkWell(
                onTap: _selectEndDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _endDate != null
                        ? '${_endDate!.month}/${_endDate!.day}/${_endDate!.year}'
                        : 'No end date',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _endDate = null),
                child: const Text('Clear end date'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveSettings,
          child: const Text('Save'),
        ),
      ],
    );
  }

  String _getIntervalSuffix() {
    switch (_recurrenceType) {
      case RecurrenceType.daily:
        return _interval == 1 ? 'day' : 'days';
      case RecurrenceType.weekly:
        return _interval == 1 ? 'week' : 'weeks';
      case RecurrenceType.monthly:
        return _interval == 1 ? 'month' : 'months';
      default:
        return '';
    }
  }

  String _getDayAbbrev(WeekDay day) {
    const abbrevs = {
      WeekDay.monday: 'Mon',
      WeekDay.tuesday: 'Tue',
      WeekDay.wednesday: 'Wed',
      WeekDay.thursday: 'Thu',
      WeekDay.friday: 'Fri',
      WeekDay.saturday: 'Sat',
      WeekDay.sunday: 'Sun',
    };
    return abbrevs[day] ?? '';
  }

  String _getOrdinalSuffix(int day) {
    if (day >= 11 && day <= 13) return 'th';
    switch (day % 10) {
      case 1: return 'st';
      case 2: return 'nd';
      case 3: return 'rd';
      default: return 'th';
    }
  }

  Future<void> _selectEndDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)), // 2 years ahead
    );

    if (pickedDate != null) {
      setState(() => _endDate = pickedDate);
    }
  }

  void _saveSettings() {
    widget.onSave(
      _recurrenceType,
      _interval,
      _endDate,
      _recurrenceType == RecurrenceType.weekly ? _selectedWeekDays : null,
      _recurrenceType == RecurrenceType.monthly ? _dayOfMonth : null,
    );
    Navigator.of(context).pop();
  }
}
