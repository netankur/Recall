import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/date_utils_helper.dart';
import '../../data/models/reminder_model.dart';
import '../../data/repositories/app_providers.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/empty_state.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  void _showReminderDialog({ReminderModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    DateTime pickedDate = existing?.dateTime ?? _selectedDay;
    TimeOfDay pickedTime = existing != null
        ? TimeOfDay.fromDateTime(existing.dateTime)
        : TimeOfDay.now();
    bool notify = existing?.notificationEnabled ?? true;
    String? linkedNoteId = existing?.linkedNoteId;
    final notes = ref.read(notesProvider);

    AppBottomSheet.show(
      context,
      title: existing == null ? 'New Reminder' : 'Edit Reminder',
      child: StatefulBuilder(
        builder: (ctx, setDialogState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_today_rounded, size: 16),
                        label: Text(DateUtilsHelper.formatDateOnly(pickedDate)),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: ctx,
                            initialDate: pickedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (date != null) {
                            setDialogState(() => pickedDate = date);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.access_time_rounded, size: 16),
                        label: Text(pickedTime.format(ctx)),
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: ctx,
                            initialTime: pickedTime,
                          );
                          if (time != null) {
                            setDialogState(() => pickedTime = time);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: notes.any((n) => n.id == linkedNoteId)
                        ? linkedNoteId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Link a note (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('None'),
                      ),
                      ...notes.map(
                        (n) => DropdownMenuItem<String?>(
                          value: n.id,
                          child: Text(
                            n.title.isEmpty ? 'Untitled Note' : n.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) => setDialogState(() => linkedNoteId = v),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty) return;
                          final dt = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            pickedTime.hour,
                            pickedTime.minute,
                          );
                          final reminder = ReminderModel(
                            id: existing?.id ?? const Uuid().v4(),
                            notificationId: existing?.notificationId ??
                                DateTime.now()
                                    .millisecondsSinceEpoch
                                    .remainder(1000000),
                            title: title,
                            description: descCtrl.text.trim(),
                            dateTime: dt,
                            linkedNoteId: linkedNoteId,
                            notificationEnabled: true,
                            isCompleted: existing?.isCompleted ?? false,
                          );
                          await ref.read(remindersProvider.notifier).upsert(
                                reminder,
                                globalNotificationsEnabled: ref
                                    .read(settingsProvider)
                                    .notificationsEnabled,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            AppToast.show(
                              context,
                              existing == null
                                  ? 'Reminder scheduled'
                                  : 'Reminder updated',
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(existing == null ? 'Add' : 'Save'),
                      ),
                    ),
                  ],
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reminders = ref.watch(remindersProvider);
    final startMonday = ref.watch(settingsProvider).startWeekMonday;

    final dayReminders = reminders
        .where((r) => DateUtilsHelper.isSameDay(r.dateTime, _selectedDay))
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: TableCalendar<ReminderModel>(
                firstDay: DateTime(2020),
                lastDay: DateTime(2035),
                focusedDay: _focusedDay,
                startingDayOfWeek: startMonday
                    ? StartingDayOfWeek.monday
                    : StartingDayOfWeek.sunday,
                selectedDayPredicate: (day) =>
                    DateUtilsHelper.isSameDay(day, _selectedDay),
                onDaySelected: (selected, focused) {
                  setState(() {
                    _selectedDay = selected;
                    _focusedDay = focused;
                  });
                },
                eventLoader: (day) => reminders
                    .where((r) => DateUtilsHelper.isSameDay(r.dateTime, day))
                    .toList(),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  markerDecoration: const BoxDecoration(
                    color: AppColors.lavender,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Row(
              children: [
                Text(
                  'Reminders • ${DateUtilsHelper.formatDateOnly(_selectedDay)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${dayReminders.length}',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: dayReminders.isEmpty
                ? const EmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'No reminders for this day',
                    subtitle: 'Tap + to schedule a local reminder.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    itemCount: dayReminders.length,
                    itemBuilder: (context, index) {
                      final r = dayReminders[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: IconButton(
                            icon: Icon(
                              r.isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: r.isCompleted
                                  ? AppColors.mint
                                  : theme.colorScheme.primary,
                            ),
                            onPressed: () =>
                                ref.read(remindersProvider.notifier).upsert(
                                      r.copyWith(isCompleted: !r.isCompleted),
                                      globalNotificationsEnabled: ref
                                          .read(settingsProvider)
                                          .notificationsEnabled,
                                    ),
                          ),
                          title: Text(
                            r.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              decoration: r.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            '${DateUtilsHelper.formatTimeOnly(r.dateTime)}'
                            '${r.description.isNotEmpty ? ' • ${r.description}' : ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (r.notificationEnabled)
                                Icon(
                                  Icons.notifications_active_outlined,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 18, color: AppColors.rose),
                                onPressed: () => ref
                                    .read(remindersProvider.notifier)
                                    .delete(r),
                              ),
                            ],
                          ),
                          onTap: () => _showReminderDialog(existing: r),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showReminderDialog(),
        child: const Icon(Icons.add_alert_outlined),
      ),
    );
  }
}
