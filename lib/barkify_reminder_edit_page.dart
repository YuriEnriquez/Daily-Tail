import 'dart:async';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'main.dart';
import 'reminder_notifications.dart';

/// Full-page reminder editor styled cleanly like a modern alarm app.
class BarkifyReminderEditPage extends StatefulWidget {
  final BarkKind kind;
  final BarkItem? existing;

  const BarkifyReminderEditPage({
    super.key,
    required this.kind,
    this.existing,
  });

  @override
  State<BarkifyReminderEditPage> createState() =>
      _BarkifyReminderEditPageState();
}

class _BarkifyReminderEditPageState extends State<BarkifyReminderEditPage> {
  late BarkKind _kind = widget.kind;
  final _title = TextEditingController();
  final _notes = TextEditingController();
  late String _pet = appState.active.name;
  String _appointmentType = 'Grooming';
  String _appointmentReason = '';
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  late TimeOfDay _time = _defaultTime(widget.kind);
  late int _repeat = repeatOptions[widget.kind]!.first.$2;
  bool _alarm = true;
  late String _mode = appState.defaultReminderMode;
  late String _sound = appState.defaultAlertSound;
  late double _volumeLevel = 0.75; // 0.0 to 1.0
  late bool _vibrate = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    if (item == null) {
      _volumeLevel = _parseVolume(appState.defaultAlertVolume);
      return;
    }
    _kind = item.kind;
    _appointmentType = item.appointmentType;
    _appointmentReason = item.appointmentReason;
    _title.text = item.title;
    _notes.text = item.notes;
    _pet = item.pet;
    _date = DateUtils.dateOnly(
      item.kind == BarkKind.fleaTick
          ? item.lastDone ??
              item.due.subtract(Duration(minutes: item.repeatMinutes))
          : item.due,
    );
    _time = TimeOfDay.fromDateTime(item.due);
    _repeat = item.repeatMinutes;
    _alarm = item.alarm;
    _mode = item.reminderMode;
    _sound = item.soundName;
    _volumeLevel = _parseVolume(item.volumeLevel);
    _vibrate = item.vibrate;
  }

  double _parseVolume(String val) {
    final d = double.tryParse(val);
    if (d != null) return d.clamp(0.0, 1.0);
    return switch (val) {
      'quiet' => 0.35,
      'loud' => 1.0,
      _ => 0.72,
    };
  }

  String get _volumeString => _volumeLevel.toStringAsFixed(2);

  static TimeOfDay _defaultTime(BarkKind k) => switch (k) {
        BarkKind.activity => const TimeOfDay(hour: 7, minute: 0),
        BarkKind.feeding => const TimeOfDay(hour: 7, minute: 30),
        BarkKind.water => const TimeOfDay(hour: 8, minute: 0),
        BarkKind.medicine => const TimeOfDay(hour: 8, minute: 0),
        BarkKind.fleaTick => const TimeOfDay(hour: 9, minute: 0),
        BarkKind.grooming => const TimeOfDay(hour: 10, minute: 0),
        BarkKind.appointment => const TimeOfDay(hour: 10, minute: 0),
      };

  List<String> get _ideas => switch (_kind) {
        BarkKind.activity => const [
            'Morning walk',
            'Dog park visit',
            'Agility session',
            'Evening jog',
            'Ball fetch',
          ],
        BarkKind.feeding => const [
            'Morning Kibble',
            'Evening Dinner',
            'Wet Food Topper',
            'Midday Snack',
            'Special Diet Formula',
          ],
        BarkKind.water => const [
            'Morning Fresh Water Refill',
            'Afternoon Bowl Check',
            'Fountain Filter Rinse',
            'Night Hydration Top-up',
          ],
        BarkKind.medicine => const [
            'Vitamins',
            'Supplement',
            'Heartworm prevention',
            'Ear drops',
            'Eye drops',
          ],
        BarkKind.fleaTick => const [
            'Spot-on treatment',
            'Chewable tablet',
            'Flea collar',
          ],
        BarkKind.grooming => const [
            'Bath',
            'Haircut',
            'Nail trim',
            'Ear cleaning',
            'Teeth brushing',
          ],
        BarkKind.appointment => const <String>[],
      };

  String get _titleLabel => switch (_kind) {
        BarkKind.activity => 'Activity title',
        BarkKind.feeding => 'Meal / Feeding title',
        BarkKind.water => 'Water check title',
        BarkKind.medicine => 'Medicine name',
        BarkKind.fleaTick => 'Treatment',
        BarkKind.grooming => 'Grooming type',
        BarkKind.appointment => 'Appointment type',
      };

  bool get _isAppointment => _kind == BarkKind.appointment;

  int _calendarMonthsForRepeat(int minutes) => switch (minutes) {
        43200 => 1,
        129600 => 3,
        259200 => 6,
        525600 => 12,
        _ => 0,
      };

  List<String> get _appointmentReasons => _appointmentType == 'Grooming'
      ? const ['Bath', 'Haircut / trim', 'Nail trimming', 'Ear cleaning', 'Teeth cleaning', 'Full grooming', 'Other']
      : const ['Wellness checkup', 'Vaccination', 'Deworming', 'Dental checkup', 'Follow-up visit', 'Other'];

  void _setKind(BarkKind k) {
    setState(() {
      _kind = k;
      _title.clear();
      _error = null;
      _date = DateUtils.dateOnly(DateTime.now());
      _time = _defaultTime(k);
      _repeat = repeatOptions[k]!.first.$2;
      _appointmentType = 'Grooming';
      _appointmentReason = '';
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    unawaited(ReminderNotifications.instance.stopSoundPreview());
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final isFlea = _kind == BarkKind.fleaTick;
    final isAppointment = _isAppointment;
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: isFlea ? now.subtract(const Duration(days: 365)) : DateUtils.dateOnly(now),
      lastDate: isFlea ? now : now.add(Duration(days: isAppointment ? 365 * 5 : 730)),
      helpText: isFlea ? 'Last treated date' : isAppointment ? 'Appointment date' : 'Reminder date',
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  String _formatRingsIn() {
    if (!_alarm) return 'Reminder alert is off';
    final isFlea = _kind == BarkKind.fleaTick;
    final now = DateTime.now();

    if (isFlea) {
      final target = _date.add(Duration(minutes: _repeat));
      final days = target.difference(now).inDays;
      if (days <= 0) return 'Treatment due today';
      return 'Next treatment in $days ${days == 1 ? "day" : "days"}';
    }

    if (_isAppointment) {
      final scheduled = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
      return 'Appointment · ${fmtDate(scheduled)} at ${fmtTime(context, scheduled)}';
    }

    final isSameMinuteAsNow = DateUtils.isSameDay(_date, now) &&
        _time.hour == now.hour &&
        _time.minute == now.minute;
    if (isSameMinuteAsNow) {
      return 'Rings now';
    }

    var ringTarget = DateTime(
      now.year,
      now.month,
      now.day,
      _time.hour,
      _time.minute,
    );
    if (ringTarget.isBefore(now)) {
      ringTarget = ringTarget.add(const Duration(days: 1));
    }

    final diff = ringTarget.difference(now);
    final hours = diff.inHours;
    final minutes = diff.inMinutes % 60;

    if (hours == 0 && minutes == 0) {
      return 'Rings in less than a min';
    } else if (hours == 0) {
      return 'Rings in $minutes ${minutes == 1 ? "min" : "mins"}';
    } else if (minutes == 0) {
      return 'Rings in $hours ${hours == 1 ? "hr" : "hrs"}';
    }
    return 'Rings in $hours ${hours == 1 ? "hr" : "hrs"}, $minutes ${minutes == 1 ? "min" : "mins"}';
  }

  void _showRepeatPicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2530) : Colors.white;
    final textFg = isDark ? Colors.white : AppColors.ink;

    final available = repeatOptions[_kind] ?? repeatOptions[BarkKind.activity]!;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        _kind == BarkKind.fleaTick
                            ? 'Next treatment repeat'
                            : 'Repeat frequency',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: textFg,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                for (final opt in available)
                  ListTile(
                    title: Text(
                      opt.$1,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: _repeat == opt.$2
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _repeat == opt.$2
                            ? AppColors.goalDot
                            : textFg,
                      ),
                    ),
                    trailing: _repeat == opt.$2
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.goalDot,
                          )
                        : null,
                    onTap: () {
                      setState(() => _repeat = opt.$2);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSoundPicker() async {
    final chosen = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => AlarmSoundPickerPage(
          currentSound: _sound,
          volume: _volumeString,
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _sound = chosen);
    }
  }

  void _save() {
    final title = _isAppointment
        ? '${_appointmentType}: $_appointmentReason'
        : _title.text.trim();
    if (_isAppointment && _appointmentReason.isEmpty) {
      setState(() => _error = 'Choose an appointment service');
      return;
    }
    if (!_isAppointment && title.isEmpty) {
      setState(() => _error = 'Please fill this in');
      return;
    }
    final isFlea = _kind == BarkKind.fleaTick;
    final repeatMonths = _isAppointment ? _calendarMonthsForRepeat(_repeat) : 0;
    final now = DateTime.now();

    DateTime due;
    if (_isAppointment) {
      due = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
      if (due.isBefore(now)) {
        if (_repeat <= 0) {
          showToast(context, 'Choose a future appointment date and time.');
          return;
        }
        while (due.isBefore(now)) {
          due = repeatMonths > 0
              ? addCalendarMonths(due, repeatMonths)
              : due.add(Duration(minutes: _repeat));
        }
      }
    } else if (isFlea) {
      due = DateTime(
        _date.year,
        _date.month,
        _date.day,
        9,
        0,
      ).add(Duration(minutes: _repeat));
    } else {
      final isSameMinuteAsNow = DateUtils.isSameDay(_date, now) &&
          _time.hour == now.hour &&
          _time.minute == now.minute;

      if (isSameMinuteAsNow) {
        // Due right now in the current minute
        due = now;
      } else {
        due = DateTime(
          _date.year,
          _date.month,
          _date.day,
          _time.hour,
          _time.minute,
        );
        if (due.isBefore(now)) {
          if (_repeat <= 0) {
            if (DateUtils.isSameDay(_date, now)) {
              due = due.add(const Duration(days: 1));
            } else {
              showToast(context, 'Choose a future time for a one-time reminder.');
              return;
            }
          } else {
            while (due.isBefore(now)) {
              due = due.add(Duration(minutes: _repeat));
            }
          }
        }
      }
    }

    Navigator.pop(
      context,
      BarkItem(
        id: widget.existing?.id,
        kind: _kind,
        title: title,
        pet: _pet,
        due: due,
        repeatDays: _repeat ~/ 1440,
        repeatMinutes: _repeat,
        repeatMonths: repeatMonths,
        appointmentType: _appointmentType,
        appointmentReason: _appointmentReason,
        alarm: _alarm,
        reminderMode: _mode,
        soundName: _sound,
        volumeLevel: _volumeString,
        vibrate: _vibrate,
        notes: _notes.text.trim(),
        lastDone: isFlea ? _date : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFlea = _kind == BarkKind.fleaTick;

    // Palette inspired by user's alarm app
    final pageBg = isDark ? const Color(0xFF101820) : AppColors.blueSoft;
    final cardBg = isDark ? const Color(0xFF1B2630) : AppColors.sandSoft;
    final textFg = isDark ? Colors.white : AppColors.ink;
    final textMuted = isDark ? const Color(0xFF8E9BB0) : AppColors.muted;
    const accentPurple = AppColors.goalDot;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: textFg,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _formatRingsIn(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: textFg,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Sleek Time Display Card
              if (_isAppointment) ...[
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      const Icon(Icons.calendar_month_rounded, size: 20, color: accentPurple),
                      const SizedBox(width: 12),
                      Text('Appointment date', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textFg)),
                      const Spacer(),
                      Text(fmtDate(_date), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: accentPurple)),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, size: 20, color: textMuted),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (!isFlea && !_isAppointment) ...[
                Container(
                  height: 184,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334354) : AppColors.line,
                    ),
                  ),
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: isDark ? Brightness.dark : Brightness.light,
                      primaryColor: accentPurple,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyle(
                          color: textFg,
                          fontSize: 26,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      use24hFormat: false,
                      minuteInterval: 1,
                      initialDateTime: DateTime(
                        2020, 1, 1, _time.hour, _time.minute,
                      ),
                      onDateTimeChanged: (value) => setState(() {
                        _time = TimeOfDay.fromDateTime(value);
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (isFlea) ...[
                // Flea & tick last treated date
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded, size: 20, color: accentPurple),
                        const SizedBox(width: 12),
                        Text(
                          'Last treatment date',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textFg),
                        ),
                        const Spacer(),
                        Text(
                          fmtDate(_date),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: accentPurple),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.chevron_right_rounded, size: 20, color: textMuted),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 2. Concise Repeat Row (matching alarm app)
              InkWell(
                onTap: _showRepeatPicker,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(isDark ? 30 : 10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text(
                        isFlea ? 'Next treatment' : 'Repeat',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textFg,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        repeatMinutesText(_repeat),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: accentPurple,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, size: 20, color: textMuted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              if (_isAppointment) ...[
                Container(
                  height: 184,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(24), border: Border.all(color: isDark ? const Color(0xFF334354) : AppColors.line)),
                  child: CupertinoTheme(
                    data: CupertinoThemeData(brightness: isDark ? Brightness.dark : Brightness.light, primaryColor: accentPurple, textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: TextStyle(color: textFg, fontSize: 26))),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      use24hFormat: false,
                      minuteInterval: 1,
                      initialDateTime: DateTime(2020, 1, 1, _time.hour, _time.minute),
                      onDateTimeChanged: (value) => setState(() => _time = TimeOfDay.fromDateTime(value)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 3. Pet, Type, Title & Suggestions Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 30 : 10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Reminder type dropdown
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: barkColor(_kind).withAlpha(45),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(barkIcon(_kind), color: barkColor(_kind), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<BarkKind>(
                              value: _kind,
                              isExpanded: true,
                              dropdownColor: cardBg,
                              icon: Icon(Icons.arrow_drop_down_rounded, color: textMuted),
                              items: [
                                for (final kind in BarkKind.values.where((kind) => kind != BarkKind.grooming))
                                  DropdownMenuItem(
                                    value: kind,
                                    child: Text(
                                      barkLabel(kind),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: textFg,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: (val) {
                                if (val != null) _setKind(val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (_isAppointment) ...[
                      DropdownButtonFormField<String>(
                        value: _appointmentType,
                        decoration: const InputDecoration(labelText: 'Appointment category'),
                        items: const [
                          DropdownMenuItem(value: 'Grooming', child: Text('Grooming')),
                          DropdownMenuItem(value: 'Vet', child: Text('Vet')),
                        ],
                        onChanged: (value) => setState(() {
                          if (value == null) return;
                          _appointmentType = value;
                          _appointmentReason = '';
                          _title.clear();
                        }),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _appointmentReasons.contains(_appointmentReason)
                            ? _appointmentReason
                            : null,
                        decoration: InputDecoration(
                          labelText: _appointmentType == 'Grooming'
                              ? 'Grooming service'
                              : 'Veterinary appointment',
                          errorText: _error,
                        ),
                        items: [
                          for (final reason in _appointmentReasons)
                            DropdownMenuItem(value: reason, child: Text(reason)),
                        ],
                        onChanged: (value) => setState(() {
                          _appointmentReason = value ?? '';
                          _title.text = value ?? '';
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 14),
                    ],
                    // For which pet dropdown
                    Row(
                      children: [
                        const Icon(Icons.pets_rounded, size: 20, color: accentPurple),
                        const SizedBox(width: 12),
                        Text(
                          'Pet:',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: textMuted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: appState.pets.any((pet) => pet.name == _pet)
                                  ? _pet
                                  : appState.active.name,
                              isExpanded: true,
                              dropdownColor: cardBg,
                              icon: Icon(Icons.arrow_drop_down_rounded, color: textMuted),
                              items: [
                                for (final pet in appState.pets)
                                  DropdownMenuItem(
                                    value: pet.name,
                                    child: Text(
                                      pet.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: textFg,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _pet = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Quick suggestions
                    if (!_isAppointment && _ideas.isNotEmpty) ...[
                      Text(
                        'Suggestions',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: textMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _ideas.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final idea = _ideas[index];
                            final isSel = _title.text == idea;
                            return ChoiceChip(
                              label: Text(idea),
                              selected: isSel,
                              onSelected: (_) => setState(() {
                                _title.text = idea;
                                _error = null;
                              }),
                              labelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel ? Colors.white : textFg,
                              ),
                              selectedColor: accentPurple,
                              backgroundColor: isDark
                                  ? const Color(0xFF263040)
                                  : const Color(0xFFEEF2F8),
                              side: BorderSide.none,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Title input
                    if (!_isAppointment) TextField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(color: textFg, fontSize: 15, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: _titleLabel,
                        errorText: _error,
                        labelStyle: TextStyle(color: textMuted),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF242C3A) : const Color(0xFFF4F6FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onChanged: (_) => setState(() => _error = null),
                    ),
                    const SizedBox(height: 12),
                    // Notes input
                    TextField(
                      controller: _notes,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(color: textFg, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Notes (optional)',
                        labelStyle: TextStyle(color: textMuted),
                        filled: true,
                        fillColor: isDark ? const Color(0xFF242C3A) : const Color(0xFFF4F6FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. Reminder Alert Switch Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 30 : 10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reminder alert',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textFg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Get notified when it’s time',
                            style: TextStyle(fontSize: 12, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _alarm,
                      activeColor: accentPurple,
                      onChanged: (val) => setState(() => _alarm = val),
                    ),
                  ],
                ),
              ),

              // Minimized when reminder alert is off!
              if (_alarm) ...[
                const SizedBox(height: 14),
                // Alert style selection
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(isDark ? 30 : 10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Alert style',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: textFg,
                          ),
                        ),
                      ),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'alarm',
                            label: Text('Alarm'),
                            icon: Icon(Icons.alarm_rounded, size: 18),
                          ),
                          ButtonSegment(
                            value: 'notification',
                            label: Text('Notification'),
                            icon: Icon(Icons.notifications_none_rounded, size: 18),
                          ),
                        ],
                        selected: {_mode},
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return accentPurple.withAlpha(isDark ? 70 : 45);
                            }
                            return Colors.transparent;
                          }),
                          foregroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return accentPurple;
                            }
                            return textMuted;
                          }),
                          shape: WidgetStateProperty.all(
                            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                        showSelectedIcon: false,
                        onSelectionChanged: (values) =>
                            setState(() => _mode = values.first),
                      ),
                    ],
                  ),
                ),

                // Sound choices only show up if ALARM is picked!
                if (_mode == 'alarm') ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(isDark ? 30 : 10),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Sound level bar (slider)
                        Row(
                          children: [
                            Icon(
                              Icons.volume_down_rounded,
                              size: 22,
                              color: textMuted,
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: accentPurple,
                                  inactiveTrackColor: isDark
                                      ? const Color(0xFF2C3647)
                                      : const Color(0xFFE2E7F0),
                                  thumbColor: Colors.white,
                                  trackHeight: 4,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 9,
                                    elevation: 3,
                                  ),
                                ),
                                child: Slider(
                                  value: _volumeLevel,
                                  min: 0.0,
                                  max: 1.0,
                                  onChanged: (val) {
                                    setState(() => _volumeLevel = val);
                                  },
                                ),
                              ),
                            ),
                            Icon(
                              Icons.volume_up_rounded,
                              size: 24,
                              color: textFg,
                            ),
                          ],
                        ),
                        const Divider(height: 18),

                        // Vibration Switch
                        Row(
                          children: [
                            Text(
                              'Vibration',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: textFg,
                              ),
                            ),
                            const Spacer(),
                            Switch.adaptive(
                              value: _vibrate,
                              activeColor: accentPurple,
                              onChanged: (val) => setState(() => _vibrate = val),
                            ),
                          ],
                        ),
                        const Divider(height: 18),

                        // Sound Choice row
                        InkWell(
                          onTap: _openSoundPicker,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Text(
                                  'Sound',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: textFg,
                                  ),
                                ),
                                const Spacer(),
                                Flexible(
                                  child: Text(
                                    barkifySoundLabel(_sound),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: accentPurple,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 20,
                                  color: textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 28),

              // 5. Full-width Save Button (matching Image 3's purple button)
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    elevation: 4,
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

/// The Sound Selection Page matching Image 4
class AlarmSoundPickerPage extends StatefulWidget {
  final String currentSound;
  final String volume;

  const AlarmSoundPickerPage({
    super.key,
    required this.currentSound,
    required this.volume,
  });

  @override
  State<AlarmSoundPickerPage> createState() => _AlarmSoundPickerPageState();
}

class _AlarmSoundPickerPageState extends State<AlarmSoundPickerPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late String _selectedSound;
  String? _previewingSound;
  bool _hasMicPermission = false;
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _selectedSound = widget.currentSound;
    _tabController = TabController(length: 4, vsync: this);
    _checkInitialTab();
    _checkMicPermission();
  }

  void _checkInitialTab() {
    if (_selectedSound.startsWith('custom:')) {
      _tabController.index = 0;
    } else if (_selectedSound == 'default' || _selectedSound == 'silent' || _selectedSound.startsWith('content://')) {
      // If content:// or default, could be device
      if (_selectedSound.startsWith('content://')) {
        _tabController.index = 1;
      } else {
        _tabController.index = 0;
      }
    } else if (appState.customUploadedSounds.any((s) => s['uri'] == _selectedSound)) {
      _tabController.index = 2;
    } else if (appState.customRecordedSounds.any((s) => s['uri'] == _selectedSound)) {
      _tabController.index = 3;
    }
  }

  Future<void> _checkMicPermission() async {
    final hasPerm = await ReminderNotifications.instance.hasRecordPermission();
    if (mounted) setState(() => _hasMicPermission = hasPerm);
  }

  Future<void> _requestMicPermission() async {
    final granted =
        await ReminderNotifications.instance.requestRecordPermission();
    if (mounted) {
      setState(() => _hasMicPermission = granted);
      if (!granted) {
        showToast(context, 'Microphone permission was denied.');
      }
    }
  }

  Future<void> _playPreview(String sound) async {
    if (_previewingSound == sound) {
      await ReminderNotifications.instance.stopSoundPreview();
      if (mounted) setState(() => _previewingSound = null);
      return;
    }

    final played = await ReminderNotifications.instance.previewSound(
      sound: sound,
      intensity: widget.volume,
    );

    if (mounted) {
      if (played) {
        setState(() => _previewingSound = sound);
      } else {
        setState(() => _previewingSound = null);
        showToast(context, 'Preview is available on Android devices.');
      }
    }
  }

  void _selectSound(String sound) {
    setState(() => _selectedSound = sound);
    _playPreview(sound);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _recordTimer?.cancel();
    unawaited(ReminderNotifications.instance.stopSoundPreview());
    super.dispose();
  }

  // Pick audio file from device storage
  Future<void> _pickAudioFile() async {
    final result = await ReminderNotifications.instance.pickAudioFile();
    if (result != null && mounted) {
      final name = result['name']?.toString() ?? 'Uploaded audio';
      final uri = result['uri']?.toString() ?? result['path']?.toString() ?? '';
      if (uri.isNotEmpty) {
        appState.addCustomUploadedSound(name, uri);
        _selectSound(uri);
      }
    }
  }

  // Device ringtone picker
  Future<void> _pickDeviceRingtone() async {
    final ringtone = await ReminderNotifications.instance.pickRingtone();
    if (ringtone != null && mounted) {
      _selectSound(ringtone);
    }
  }

  // Recording methods
  Future<void> _startRecording() async {
    if (!_hasMicPermission) {
      await _requestMicPermission();
      if (!_hasMicPermission) return;
    }
    await ReminderNotifications.instance.stopSoundPreview();
    final path = await ReminderNotifications.instance.startRecording();
    if (path != null && mounted) {
      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } else if (mounted) {
      showToast(context, 'Unable to start recording on this device.');
    }
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    final path = await ReminderNotifications.instance.stopRecording();
    if (mounted) {
      setState(() => _isRecording = false);
      if (path != null && path.isNotEmpty) {
        _promptRecordingName(path);
      }
    }
  }

  void _promptRecordingName(String path) {
    final defaultName =
        'Recording ${appState.customRecordedSounds.length + 1}';
    final ctrl = TextEditingController(text: defaultName);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name your recording'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Alarm name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = ctrl.text.trim().isEmpty ? defaultName : ctrl.text.trim();
              Navigator.pop(ctx);
              appState.addCustomRecordedSound(name, path);
              _selectSound(path);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildRadioItem({
    required String title,
    required String value,
    Widget? trailing,
  }) {
    final isSelected = _selectedSound == value;
    final isPlaying = _previewingSound == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textFg = isDark ? Colors.white : AppColors.ink;
    const accentPurple = AppColors.goalDot;

    return InkWell(
      onTap: () => _selectSound(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            // Radio circle matching Image 4
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? accentPurple : textFg.withAlpha(90),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: accentPurple,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? accentPurple : textFg,
                ),
              ),
            ),
            if (value != 'silent')
              IconButton(
                icon: Icon(
                  isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_outline_rounded,
                  color: isPlaying ? accentPurple : textFg.withAlpha(120),
                  size: 24,
                ),
                onPressed: () => _playPreview(value),
              ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: isDark ? const Color(0xFF8E9BB0) : AppColors.muted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF10141D) : const Color(0xFFF3F5F9);
    final textFg = isDark ? Colors.white : AppColors.ink;
    const accentPurple = AppColors.goalDot;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(ReminderNotifications.instance.stopSoundPreview());
        Navigator.pop(context, _selectedSound);
      },
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(
          backgroundColor: pageBg,
          elevation: 0,
          centerTitle: false,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            color: textFg,
            onPressed: () {
              unawaited(ReminderNotifications.instance.stopSoundPreview());
              Navigator.pop(context, _selectedSound);
            },
          ),
        title: Text(
          'Alarm Sound',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textFg,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: accentPurple,
          indicatorWeight: 3,
          labelColor: textFg,
          unselectedLabelColor: isDark ? const Color(0xFF7E8B9E) : AppColors.muted,
          labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          tabs: const [
            Tab(text: 'Alarm'),
            Tab(text: 'Device'),
            Tab(text: 'Media'),
            Tab(text: 'Recorded'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Alarm Tab (with 2 categories: Alarm sound & Funny Alarm Sound)
          ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              _buildSectionHeader('Alarm Sound'),
              for (final s in standardAlarmSounds)
                _buildRadioItem(
                  title: s.$2,
                  value: s.$1 == 'default' || s.$1 == 'silent'
                      ? s.$1
                      : 'custom:${s.$1}',
                ),
              const Divider(height: 24),
              _buildSectionHeader('Funny Alarm Sound'),
              for (final s in funnyAlarmSounds)
                _buildRadioItem(
                  title: s.$2,
                  value: 'custom:${s.$1}',
                ),
              const SizedBox(height: 20),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E2532) : const Color(0xFFE6EBF4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'More alarm sounds coming soon',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: accentPurple.withAlpha(200),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),

          // 2. Device Tab
          ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              _buildSectionHeader('Device Alarms'),
              _buildRadioItem(
                title: 'Default system alarm',
                value: 'default',
              ),
              if (_selectedSound.startsWith('content://'))
                _buildRadioItem(
                  title: 'Device Ringtone',
                  value: _selectedSound,
                ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: OutlinedButton.icon(
                  onPressed: _pickDeviceRingtone,
                  icon: const Icon(Icons.phonelink_ring_rounded, size: 20),
                  label: const Text('Browse device ringtones'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accentPurple,
                    side: const BorderSide(color: accentPurple),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),

          // 3. Media Tab (Upload audio files)
          ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: FilledButton.icon(
                  onPressed: _pickAudioFile,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Upload audio file'),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              if (appState.customUploadedSounds.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
                  child: Column(
                    children: [
                      Icon(Icons.music_note_rounded, size: 48, color: textFg.withAlpha(60)),
                      const SizedBox(height: 12),
                      Text(
                        'No uploaded audio yet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textFg,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tap "Upload audio file" above to select MP3, M4A, or WAV audio from your device files.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: textFg.withAlpha(140)),
                      ),
                    ],
                  ),
                )
              else ...[
                _buildSectionHeader('Uploaded Audio'),
                for (final item in appState.customUploadedSounds)
                  _buildRadioItem(
                    title: item['name'] ?? 'Custom audio',
                    value: item['uri'] ?? '',
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      color: Colors.redAccent,
                      onPressed: () {
                        final uri = item['uri'] ?? '';
                        appState.removeCustomUploadedSound(uri);
                        if (_selectedSound == uri) {
                          setState(() => _selectedSound = 'default');
                        }
                      },
                    ),
                  ),
              ],
            ],
          ),

          // 4. Recorded Tab (In-app voice/audio recording)
          ListView(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            children: [
              if (!_hasMicPermission)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1B222E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.mic_off_rounded, size: 40, color: Colors.amber),
                      const SizedBox(height: 10),
                      Text(
                        'Microphone permission needed',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textFg,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Allow Daily Tail microphone access to record your voice or pet sounds for custom alarms.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: textFg.withAlpha(150)),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _requestMicPermission,
                        style: FilledButton.styleFrom(
                          backgroundColor: accentPurple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Allow microphone'),
                      ),
                    ],
                  ),
                )
              else ...[
                // Recorder Card
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1B222E) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _isRecording ? _stopRecording : _startRecording,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isRecording ? Colors.redAccent : accentPurple,
                            boxShadow: [
                              BoxShadow(
                                color: (_isRecording ? Colors.redAccent : accentPurple)
                                    .withAlpha(110),
                                blurRadius: _isRecording ? 18 : 8,
                                spreadRadius: _isRecording ? 4 : 0,
                              ),
                            ],
                          ),
                          child: Icon(
                            _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _isRecording
                            ? 'Recording... ${(_recordSeconds ~/ 60).toString().padLeft(2, '0')}:${(_recordSeconds % 60).toString().padLeft(2, '0')}'
                            : 'Tap to record sound',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _isRecording ? Colors.redAccent : textFg,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isRecording ? 'Tap the red button to finish' : 'Record a command or pet sound',
                        style: TextStyle(fontSize: 12, color: textFg.withAlpha(140)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                _buildSectionHeader('Recorded Sounds'),
                if (appState.customRecordedSounds.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Center(
                      child: Text(
                        'No recordings yet.',
                        style: TextStyle(color: textFg.withAlpha(120), fontSize: 14),
                      ),
                    ),
                  )
                else
                  for (final item in appState.customRecordedSounds)
                    _buildRadioItem(
                      title: item['name'] ?? 'Voice Memo',
                      value: item['uri'] ?? '',
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                        color: Colors.redAccent,
                        onPressed: () {
                          final uri = item['uri'] ?? '';
                          appState.removeCustomRecordedSound(uri);
                          if (_selectedSound == uri) {
                            setState(() => _selectedSound = 'default');
                          }
                        },
                      ),
                    ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
}
