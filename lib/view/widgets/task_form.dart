import 'package:birdo/controllers/task_controller.dart';
import 'package:birdo/core/theme/app_theme.dart';
import 'package:birdo/model/entities/task.dart';
import 'package:birdo/model/managers/task_manager.dart';
import 'package:birdo/view/widgets/common/chunky_button.dart';
import 'package:birdo/view/widgets/common/chunky_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum RecurrenceOption { none, daily, weekdays, custom }

class TaskFormDialog extends StatelessWidget {
  const TaskFormDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,

      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer<TaskManager>(
              builder: (context, taskManager, child) {
                String dateText = 'Today';

                final now = DateTime.now();
                final currentDay = taskManager.currentDay;
                if (currentDay.year != now.year ||
                    currentDay.month != now.month ||
                    currentDay.day != now.day) {
                  dateText =
                      '${currentDay.year}-${currentDay.month.toString().padLeft(2, '0')}-${currentDay.day.toString().padLeft(2, '0')}';
                }

                return Text(
                  'Add Task for $dateText',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            TaskForm(
              onTaskAdded: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class TaskForm extends StatefulWidget {
  final VoidCallback? onTaskAdded;

  const TaskForm({super.key, this.onTaskAdded});

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  TaskCategory _selectedCategory = TaskCategory.productivity;
  RecurrenceOption _selectedRecurrence = RecurrenceOption.none;
  Set<int> _selectedDays = <int>{}; // 1=Monday, 2=Tuesday, ..., 7=Sunday

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _getRecurrenceRRule(RecurrenceOption option) {
    switch (option) {
      case RecurrenceOption.none:
        return '';
      case RecurrenceOption.daily:
        return 'RRULE:FREQ=DAILY';
      case RecurrenceOption.weekdays:
        return 'RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR';
      case RecurrenceOption.custom:
        if (_selectedDays.isEmpty) {
          return '';
        }
        final dayNames = _selectedDays.map((day) => _getDayName(day)).join(',');
        return 'RRULE:FREQ=WEEKLY;BYDAY=$dayNames';
    }
  }

  String _getDayName(int day) {
    switch (day) {
      case 1:
        return 'MO';
      case 2:
        return 'TU';
      case 3:
        return 'WE';
      case 4:
        return 'TH';
      case 5:
        return 'FR';
      case 6:
        return 'SA';
      case 7:
        return 'SU';
      default:
        return '';
    }
  }

  String _getRecurrenceDisplayName(RecurrenceOption option) {
    switch (option) {
      case RecurrenceOption.none:
        return 'None';
      case RecurrenceOption.daily:
        return 'Daily';
      case RecurrenceOption.weekdays:
        return 'Weekdays';
      case RecurrenceOption.custom:
        return 'Custom';
    }
  }

  String _getButtonText() {
    if (_selectedRecurrence == RecurrenceOption.none) {
      return 'Create Task';
    } else {
      return 'Create Tasks';
    }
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
          5, // Default energy reward
          _selectedCategory,
          date: targetDate,
        );
      } else {
        // Create recurring task definition
        final taskManager = Provider.of<TaskManager>(context, listen: false);
        final targetDate = taskManager.currentDay;
        final rrule = _getRecurrenceRRule(_selectedRecurrence);
        taskController.createRecurringTaskDefinition(
          title,
          5, // Default energy reward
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
                String dateText = 'Today';

                final now = DateTime.now();
                final currentDay = taskManager.currentDay;
                if (currentDay.year != now.year ||
                    currentDay.month != now.month ||
                    currentDay.day != now.day) {
                  dateText =
                      '${currentDay.year}-${currentDay.month.toString().padLeft(2, '0')}-${currentDay.day.toString().padLeft(2, '0')}';
                }

                return Text(
                  'Add Task for $dateText',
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
                      child: Text(_getCategoryName(category)),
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
                      child: Text(_getRecurrenceDisplayName(option)),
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
              text: _getButtonText(),
              onPressed: _saveTask,
              type: ButtonType.primary,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  String _getCategoryName(TaskCategory category) {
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
                    label: Text(_getDayDisplayName(day)),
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

  String _getDayDisplayName(int day) {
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

void showTaskFormDialog(BuildContext context, {VoidCallback? onTaskAdded}) {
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

            child: TaskForm(onTaskAdded: onTaskAdded),
          ),
        ),
  );
}
