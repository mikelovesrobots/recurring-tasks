import 'package:birdo/model/entities/recurring_task_definition.dart';
import 'package:birdo/model/entities/task.dart';
import 'package:birdo/model/services/recurring_task_definition_service.dart';
import 'package:birdo/model/services/task_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import '../helpers/service_locator_test_helper.dart';
import '../helpers/test_helpers.dart';

void main() {
  group('Recurring task generation helper tests', () {
    late Box<RecurringTaskDefinition> recurringTaskDefBox;

    setUpAll(() async {
      await ServiceLocatorTestHelper.initialize();

      Hive.init('test_recurring_helpers');
      Hive.registerAdapter(TaskAdapter());
      Hive.registerAdapter(TaskCategoryAdapter());
      Hive.registerAdapter(RecurringTaskDefinitionAdapter());

      recurringTaskDefBox = await Hive.openBox<RecurringTaskDefinition>(
        'recurring_helpers_test',
      );

      RecurringTaskDefinitionService.enableTestMode(recurringTaskDefBox);
    });

    setUp(() {
      // Clean up test boxes
    });

    tearDown(() async {
      await recurringTaskDefBox.clear();
    });

    tearDownAll(() async {
      RecurringTaskDefinitionService.disableTestMode();

      await Hive.close();
      await Hive.deleteBoxFromDisk('recurring_helpers_test');
    });

    // === RRULE helper method tests ===
    group('RRULE helper methods', () {
      test('occursOnDate handles DAILY correctly', () {
        final dailyDef = RecurringTaskDefinition.create(
          title: 'Daily Task',
          energyReward: 5,
          category: TaskCategory.selfCare,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        final baseDate = DateTime(2023, 1, 1);

        // Should occur every day
        expect(TaskService.occursOnDate(dailyDef, baseDate), isTrue);
        expect(
          TaskService.occursOnDate(dailyDef, DateTime(2023, 1, 2)),
          isTrue,
        );
        expect(
          TaskService.occursOnDate(dailyDef, DateTime(2023, 1, 10)),
          isTrue,
        );
      });

      test('occursOnDate handles WEEKLY BYDAY correctly', () {
        final weeklyDef = RecurringTaskDefinition.create(
          title: 'Weekly MWF',
          energyReward: 3,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR',
          startDate: DateTime(2023, 1, 1), // Sunday
        );

        // Monday 1/2, Wednesday 1/4, Friday 1/6 should match
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 2)),
          isTrue,
        );
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 4)),
          isTrue,
        );
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 6)),
          isTrue,
        );

        // Tuesday 1/3, Thursday 1/5 should not match
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 3)),
          isFalse,
        );
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 5)),
          isFalse,
        );

        // the week after should also work
        expect(
          TaskService.occursOnDate(weeklyDef, DateTime(2023, 1, 9)),
          isTrue,
        ); // 1/9 Mon
      });

      test('occursOnDate respects endDate', () {
        final finiteDef = RecurringTaskDefinition.create(
          title: 'Finite Daily',
          energyReward: 2,
          category: TaskCategory.mindfulness,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
          endDate: DateTime(2023, 1, 3),
        );

        expect(
          TaskService.occursOnDate(finiteDef, DateTime(2023, 1, 1)),
          isTrue,
        );
        expect(
          TaskService.occursOnDate(finiteDef, DateTime(2023, 1, 3)),
          isTrue,
        );
        expect(
          TaskService.occursOnDate(finiteDef, DateTime(2023, 1, 4)),
          isFalse,
        );
      });

      test('recurringTaskIdFor produces deterministic id', () {
        final def = RecurringTaskDefinition.create(
          title: 'Test Task',
          energyReward: 7,
          category: TaskCategory.productivity,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        final date = DateTime(2023, 5, 7);
        final id = TaskService.recurringTaskIdFor(def, date);
        final expected = 'r_${def.id}_2023-05-07';
        expect(id, equals(expected));

        // Same date always produces same id
        expect(TaskService.recurringTaskIdFor(def, date), equals(expected));
      });

      test('buildTaskFromRecurring creates Task with correct fields', () {
        final def = RecurringTaskDefinition.create(
          title: 'Builder Test',
          energyReward: 11,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        final date = DateTime(2023, 3, 15);

        final task = TaskService.buildTaskFromRecurring(def, date);
        expect(task.id, equals(TaskService.recurringTaskIdFor(def, date)));
        expect(task.title, equals(def.title));
        expect(task.energyReward, equals(def.energyReward));
        expect(task.category, equals(def.category));
        expect(task.createdDate, equals(date));
        expect(task.recurringTaskDefinitionId, equals(def.id));
      });
    });

    // === Service layer tests ===
    group('RecurringTaskDefinitionService', () {
      test('can save and retrieve definitions', () async {
        final def = TestFactory.createTestRecurringTaskDefinition(
          title: 'Service Test Task',
          energyReward: 7,
          category: TaskCategory.mindfulness,
        );

        // Save definition
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(def);

        // Retrieve all definitions
        final allDefs = await RecurringTaskDefinitionService.getAll();

        expect(allDefs.length, equals(1));
        expect(allDefs[0].title, equals('Service Test Task'));
        expect(allDefs[0].energyReward, equals(7));
        expect(allDefs[0].category, equals(TaskCategory.mindfulness));
      });
    });
  });
}
