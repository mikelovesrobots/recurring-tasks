import 'package:hive_ce/hive.dart';
import 'task.dart';

part 'recurring_task_definition.g.dart';

@HiveType(typeId: 9)
class RecurringTaskDefinition extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  int energyReward;

  @HiveField(3)
  TaskCategory category;

  @HiveField(4)
  String rrule; // "FREQ=WEEKLY;BYDAY=MO,WE,FR"

  @HiveField(5)
  DateTime startDate;

  @HiveField(6)
  DateTime? endDate; // null = never ends

  RecurringTaskDefinition({
    required this.id,
    required this.title,
    required this.energyReward,
    required this.category,
    required this.rrule,
    required this.startDate,
    this.endDate,
  });

  factory RecurringTaskDefinition.create({
    required String title,
    required int energyReward,
    required TaskCategory category,
    required String rrule,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final now = DateTime.now();
    return RecurringTaskDefinition(
      id: now.millisecondsSinceEpoch.toString(),
      title: title,
      energyReward: energyReward,
      category: category,
      rrule: rrule,
      startDate: startDate ?? now,
      endDate: endDate,
    );
  }
}
