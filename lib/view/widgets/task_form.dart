import 'package:birdo/controllers/task_controller.dart';
import 'package:birdo/core/theme/app_theme.dart';
import 'package:birdo/model/entities/task.dart';
import 'package:birdo/model/managers/task_manager.dart';
import 'package:birdo/view/widgets/common/chunky_button.dart';
import 'package:birdo/view/widgets/common/chunky_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rrule/rrule.dart';

enum RecurrenceOption { none, daily, weekdays, weekly, custom }

class _TaskFormConstants {
  static const int defaultEnergyReward = 5;
  static const int recurringTaskDefaultEnergyReward = 7;
}

class _RecurrenceUtils {
  static String getRRule(
    RecurrenceOption option,
    Set<int> selectedDays,
    DateTime? currentDay,
  ) {
    switch (option) {
      case RecurrenceOption.none:
        return '';
      case RecurrenceOption.daily:
        return RecurrenceRule(frequency: Frequency.daily).toString();
      case RecurrenceOption.weekdays:
        return RecurrenceRule(
          frequency: Frequency.weekly,
          byWeekDays: [
            ByWeekDayEntry(DateTime.monday),
            ByWeekDayEntry(DateTime.tuesday),
            ByWeekDayEntry(DateTime.wednesday),
            ByWeekDayEntry(DateTime.thursday),
            ByWeekDayEntry(DateTime.friday),
          ],
        ).toString();
      case RecurrenceOption.weekly:
        if (currentDay == null) {
          return '';
        }
        return RecurrenceRule(
          frequency: Frequency.weekly,
          byWeekDays: [ByWeekDayEntry(currentDay.weekday)],
        ).toString();
      case RecurrenceOption.custom:
        if (selectedDays.isEmpty) {
          return '';
        }
        return RecurrenceRule(
          frequency: Frequency.weekly,
          byWeekDays: selectedDays.map((day) => ByWeekDayEntry(day)).toList(),
        ).toString();
    }
  }

  static String getDisplayName(RecurrenceOption option) {
    switch (option) {
      case RecurrenceOption.none:
        return 'None';
      case RecurrenceOption.daily:
        return 'Daily';
      case RecurrenceOption.weekdays:
        return 'Weekdays';
      case RecurrenceOption.weekly:
        return 'Weekly';
      case RecurrenceOption.custom:
        return 'Custom';
    }
  }

  static String getHeaderText(RecurrenceOption option, String? dateText) {
    switch (option) {
      case RecurrenceOption.none:
        return 'Add Task for $dateText';
      case RecurrenceOption.daily:
        return 'Add Daily Task';
      case RecurrenceOption.weekdays:
        return 'Add Weekday Task';
      case RecurrenceOption.weekly:
        return 'Add Weekly Task';
      case RecurrenceOption.custom:
        return 'Add Custom Repeating Task';
    }
  }

  static String getDayDisplayName(int day) {
    switch (day) {
      case 1:
        return 'Mon';
      case 2:
        return 'Tue';
      case 3:
        return 'Wed';
      case 4:
        return 'Thu';
      case 5:
        return 'Fri';
      case 6:
        return 'Sat';
      case 7:
        return 'Sun';
      default:
        return '';
    }
  }
}

class _TaskUtils {
  static String getCategoryName(TaskCategory category) {
    switch (category) {
      case TaskCategory.selfCare:
        return 'Self Care';
      case TaskCategory.productivity:
        return 'Productivity';
      case TaskCategory.exercise:
        return 'Exercise';
      case TaskCategory.mindfulness:
        return 'Mindfulness';
    }
  }
}

class TaskFormDialog extends StatelessWidget {
  const TaskFormDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,

      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: TaskForm(
          onTaskAdded: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }
}

class TaskForm extends StatefulWidget {
  final VoidCallback? onTaskAdded;
  final RecurrenceOption? initialRecurrence;

  const TaskForm({super.key, this.onTaskAdded, this.initialRecurrence});

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  TaskCategory _selectedCategory = TaskCategory.productivity;
  late RecurrenceOption _selectedRecurrence;
  Set<int> _selectedDays = <int>{}; // 1=Monday, 2=Tuesday, ..., 7=Sunday

  @override
  void initState() {
    super.initState();
    _selectedRecurrence = widget.initialRecurrence ?? RecurrenceOption.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _showCustomDaySelection() async {
    final result = await showDialog<Set<int>>(
      context: context,
      builder:
          (context) =>
              CustomDaySelectionDialog(selectedDays: Set.from(_selectedDays)),
    );

    if (result != null) {
      setState(() {
        _selectedDays = result;

        // If no days are selected, change back to "None"
        if (result.isEmpty) {
          _selectedRecurrence = RecurrenceOption.none;
        }
      });
    }
  }

  void _saveTask() {
    if (_formKey.currentState!.validate()) {
      final title = _titleController.text.trim();
      final taskController = Provider.of<TaskController>(
        context,
        listen: false,
      );

      if (_selectedRecurrence == RecurrenceOption.none) {
        // Create regular task
        final taskManager = Provider.of<TaskManager>(context, listen: false);
        final targetDate = taskManager.currentDay;

        taskController.createTask(
          title,
          _TaskFormConstants.defaultEnergyReward, // Default energy reward
          _selectedCategory,
          date: targetDate,
        );
      } else {
        // Create recurring task definition
        final taskManager = Provider.of<TaskManager>(context, listen: false);
        final targetDate = taskManager.currentDay;
        final rrule = _RecurrenceUtils.getRRule(
          _selectedRecurrence,
          _selectedDays,
          targetDate,
        );
        taskController.createRecurringTaskDefinition(
          title,
          _TaskFormConstants
              .recurringTaskDefaultEnergyReward, // Default energy reward
          _selectedCategory,
          rrule,
          startDate: targetDate,
        );
      }

      _titleController.clear();

      if (widget.onTaskAdded != null) {
        widget.onTaskAdded!();
      }

      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppTheme.spacing.medium),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Consumer<TaskManager>(
              builder: (context, taskManager, child) {
                String headerText;

                if (_selectedRecurrence == RecurrenceOption.none) {
                  // Show date for single tasks
                  String dateText = 'Today';
                  final now = DateTime.now();
                  final currentDay = taskManager.currentDay;
                  if (currentDay.year != now.year ||
                      currentDay.month != now.month ||
                      currentDay.day != now.day) {
                    dateText =
                        '${currentDay.year}-${currentDay.month.toString().padLeft(2, '0')}-${currentDay.day.toString().padLeft(2, '0')}';
                  }
                  headerText = _RecurrenceUtils.getHeaderText(
                    _selectedRecurrence,
                    dateText,
                  );
                } else {
                  // Show specific text for recurring tasks
                  headerText = _RecurrenceUtils.getHeaderText(
                    _selectedRecurrence,
                    null,
                  );
                }

                return Text(
                  headerText,
                  style: AppTheme.typography.h5.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.colors.primary,
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
            SizedBox(height: AppTheme.spacing.large),

            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Task Title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius.medium),
                ),
                filled: true,
                fillColor: AppTheme.colors.surface,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a task title';
                }
                return null;
              },
            ),
            SizedBox(height: AppTheme.spacing.medium),

            DropdownButtonFormField<TaskCategory>(
              initialValue: _selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius.medium),
                ),
                filled: true,
                fillColor: AppTheme.colors.surface,
              ),
              items:
                  TaskCategory.values.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(_TaskUtils.getCategoryName(category)),
                    );
                  }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedCategory = value;
                  });
                }
              },
            ),
            SizedBox(height: AppTheme.spacing.medium),

            DropdownButtonFormField<RecurrenceOption>(
              initialValue: _selectedRecurrence,
              decoration: InputDecoration(
                labelText: 'Repeat',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius.medium),
                ),
                filled: true,
                fillColor: AppTheme.colors.surface,
              ),
              items:
                  RecurrenceOption.values.map((option) {
                    return DropdownMenuItem(
                      value: option,
                      child: Text(_RecurrenceUtils.getDisplayName(option)),
                    );
                  }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRecurrence = value;
                  });

                  // Show custom day selection dialog when custom is selected
                  if (value == RecurrenceOption.custom) {
                    _showCustomDaySelection();
                  }
                }
              },
            ),
            SizedBox(height: AppTheme.spacing.medium),

            ChunkyButton(
              text: 'Create Task',
              onPressed: _saveTask,
              type: ButtonType.primary,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

class CustomDaySelectionDialog extends StatefulWidget {
  final Set<int> selectedDays;

  const CustomDaySelectionDialog({super.key, required this.selectedDays});

  @override
  State<CustomDaySelectionDialog> createState() =>
      _CustomDaySelectionDialogState();
}

class _CustomDaySelectionDialogState extends State<CustomDaySelectionDialog> {
  late Set<int> _selectedDays;

  @override
  void initState() {
    super.initState();
    _selectedDays = Set.from(widget.selectedDays);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Days',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int day = 1; day <= 7; day++)
                  FilterChip(
                    label: Text(_RecurrenceUtils.getDayDisplayName(day)),
                    selected: _selectedDays.contains(day),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(_selectedDays),
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showTaskFormDialog(
  BuildContext context, {
  VoidCallback? onTaskAdded,
  RecurrenceOption? initialRecurrence,
}) {
  debugPrint(
    'showTaskFormDialog: Called with initialRecurrence: $initialRecurrence',
  );
  showDialog(
    context: context,
    builder:
        (context) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,

          insetPadding: EdgeInsets.symmetric(
            horizontal: AppTheme.spacing.large,
            vertical: AppTheme.spacing.xlarge,
          ),
          child: ChunkyCard(
            color: AppTheme.colors.surface,
            borderRadius: AppTheme.radius.large,

            child: TaskForm(
              onTaskAdded: onTaskAdded,
              initialRecurrence: initialRecurrence,
            ),
          ),
        ),
  );
}
