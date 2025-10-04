import 'package:birdo/core/services/date_time_service.dart';
import 'package:birdo/model/entities/day.dart';
import 'package:birdo/model/entities/task.dart';
import 'package:birdo/model/entities/recurring_task_definition.dart';
import 'package:birdo/model/services/day_service.dart';
import 'package:birdo/model/services/task_service.dart';
import 'package:birdo/model/services/recurring_task_definition_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import '../helpers/service_locator_test_helper.dart';
import '../helpers/test_helpers.dart';

void main() {
  group('Task Model Persistence Tests', () {
    late Box<Task> taskBox;
    late Box<Day> dayBox;
    late Box<RecurringTaskDefinition> recurringTaskDefBox;
    late DateTimeService dateTimeService;
    late Task testTask;
    late Day testDay;

    setUpAll(() async {
      await ServiceLocatorTestHelper.initialize();

      Hive.init('test_task');
      Hive.registerAdapter(TaskAdapter());
      Hive.registerAdapter(DayAdapter());
      Hive.registerAdapter(TaskCategoryAdapter());
      Hive.registerAdapter(RecurringTaskDefinitionAdapter());

      taskBox = await Hive.openBox<Task>('tasks_test');
      dayBox = await Hive.openBox<Day>('days_test');
      recurringTaskDefBox = await Hive.openBox<RecurringTaskDefinition>(
        'recurring_test',
      );

      DayService.enableTestMode(dayBox);
      TaskService.enableTestMode(taskBox);
      RecurringTaskDefinitionService.enableTestMode(recurringTaskDefBox);
    });

    setUp(() {
      dateTimeService = ServiceLocatorTestHelper.mockDateTimeService;

      testTask = TestFactory.createTestTask(
        id: 'test-task-id',
        title: 'Test Task',
        energyReward: 5,
      );

      testDay = TestFactory.createTestDay(
        id: '2023-01-01',
        date: DateTime(2023, 1, 1),
        dailyTasks: [testTask],
      );
    });

    tearDown(() async {
      await taskBox.clear();
      await dayBox.clear();
      await recurringTaskDefBox.clear();
    });

    tearDownAll(() async {
      // Disable test mode
      DayService.disableTestMode();
      TaskService.disableTestMode();
      RecurringTaskDefinitionService.disableTestMode();

      await Hive.close();
      await Hive.deleteBoxFromDisk('tasks_test');
      await Hive.deleteBoxFromDisk('days_test');
      await Hive.deleteBoxFromDisk('recurring_test');
    });

    // === Core getTasksForDay functionality (without returning tasks) ===
    group('getTasksForDay core functionality', () {
      test('returns tasks for existing day', () async {
        await dayBox.put(testDay.id, testDay);

        final result = await TaskService.getTasksForDay(testDay.date);

        expect(result.length, equals(1));
        expect(result[0].id, equals(testTask.id));
        expect(result[0].title, equals(testTask.title));
      });

      test('returns empty list for day with no tasks', () async {
        final emptyDay = TestFactory.createTestDay(
          id: '2023-01-02',
          date: DateTime(2023, 1, 2),
        );
        await dayBox.put(emptyDay.id, emptyDay);

        final result = await TaskService.getTasksForDay(emptyDay.date);

        expect(result, isEmpty);
      });

      test('creates new day when it does not exist', () async {
        final newDate = DateTime(2023, 1, 3);
        final dayId = '2023-01-03';

        final result = await TaskService.getTasksForDay(newDate);

        expect(result, isEmpty);

        final createdDay = dayBox.get(dayId);
        expect(createdDay, isNotNull);
        expect(createdDay?.id, equals(dayId));
        expect(createdDay?.date, equals(newDate));
        expect(createdDay?.dailyTasks, isEmpty);
      });
    });

    // === getTasksForDay WITH recurring task generation ===
    group('getTasksForDay with recurring task generation', () {
      test('generates recurring tasks from recurring definitions', () async {
        // Create recurring task definition
        final recurringDef = RecurringTaskDefinition.create(
          title: 'Daily Exercise',
          energyReward: 5,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        await recurringTaskDefBox.put(recurringDef.id, recurringDef);

        // Create a day that should have recurring tasks
        final date = DateTime(2023, 1, 1);
        final day = TestFactory.createTestDay(id: '2023-01-01', date: date);
        await dayBox.put(day.id, day);

        // Call getTasksForDay - should generate recurring task
        final tasks = await TaskService.getTasksForDay(date);

        expect(tasks.length, equals(1));
        expect(tasks[0].title, equals('Daily Exercise'));
        expect(tasks[0].recurringTaskDefinitionId, equals(recurringDef.id));
        expect(tasks[0].id, equals('r_${recurringDef.id}_2023-01-01'));

        // Verify task was saved to task box
        final savedTask = taskBox.get(tasks[0].id);
        expect(savedTask, isNotNull);
        expect(savedTask?.title, equals('Daily Exercise'));
      });

      test(
        'respects idempotence - no duplicate tasks on multiple calls',
        () async {
          // Create recurring task definition
          final recurringDef = RecurringTaskDefinition.create(
            title: 'Daily Exercise',
            energyReward: 5,
            category: TaskCategory.exercise,
            rrule: 'RRULE:FREQ=DAILY',
            startDate: DateTime(2023, 1, 1),
          );

          await recurringTaskDefBox.put(recurringDef.id, recurringDef);

          // Create a day
          final date = DateTime(2023, 1, 2);
          final day = TestFactory.createTestDay(id: '2023-01-02', date: date);
          await dayBox.put(day.id, day);

          // Call getTasksForDay multiple times
          final tasks1 = await TaskService.getTasksForDay(date);
          final tasks2 = await TaskService.getTasksForDay(date);
          final tasks3 = await TaskService.getTasksForDay(date);

          expect(tasks1.length, equals(1));
          expect(tasks2.length, equals(1));
          expect(tasks3.length, equals(1));

          // All should be the same task
          expect(tasks1[0].id, equals(tasks2[0].id));
          expect(tasks1[0].id, equals(tasks3[0].id));

          // Verify only one task exists in task box
          final taskCount =
              taskBox.values
                  .where(
                    (task) => task.recurringTaskDefinitionId == recurringDef.id,
                  )
                  .length;
          expect(taskCount, equals(1));
        },
      );

      test('excludes dates that dont match recurring rules', () async {
        // Create weekly recurring task (only Mondays)
        final recurringDef = RecurringTaskDefinition.create(
          title: 'Monday Workouts',
          energyReward: 10,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO',
          startDate: DateTime(2023, 1, 1), // Sunday
        );

        await recurringTaskDefBox.put(recurringDef.id, recurringDef);

        // Test Tuesday (should not match)
        final tuesdayDate = DateTime(2023, 1, 3); // Tuesday
        final tuesdayDay = TestFactory.createTestDay(
          id: '2023-01-03',
          date: tuesdayDate,
        );
        await dayBox.put(tuesdayDay.id, tuesdayDay);

        final tuesdayTasks = await TaskService.getTasksForDay(tuesdayDate);
        expect(tuesdayTasks.length, equals(0)); // No returning tasks on Tuesday

        // Test Monday (should match)
        final mondayDate = DateTime(2023, 1, 2); // Monday
        final mondayDay = TestFactory.createTestDay(
          id: '2023-01-02',
          date: mondayDate,
        );
        await dayBox.put(mondayDay.id, mondayDay);

        final mondayTasks = await TaskService.getTasksForDay(mondayDate);
        expect(mondayTasks.length, equals(1));
        expect(mondayTasks[0].title, equals('Monday Workouts'));
      });

      test('works gracefully when no recurring definitions exist', () async {
        // No recurring definitions in box
        final date = DateTime(2023, 1, 1);
        final day = TestFactory.createTestDay(id: '2023-01-01', date: date);
        await dayBox.put(day.id, day);

        final tasks = await TaskService.getTasksForDay(date);
        expect(tasks.length, equals(0)); // No tasks, no errors
      });

      test('preserves original tasks when adding recurring tasks', () async {
        // Test that existing regular tasks are preserved when adding recurring tasks
        final existingTask = TestFactory.createTestTask(id: 'existing-task');
        final recurringDef = RecurringTaskDefinition.create(
          title: 'New Recurring Task',
          energyReward: 3,
          category: TaskCategory.productivity,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        // Create day with existing task
        final date = DateTime(2023, 1, 1);
        final day = TestFactory.createTestDay(date: date);
        day.dailyTasks.add(existingTask);
        await dayBox.put(day.id, day);

        // Add returning definition
        await recurringTaskDefBox.put(recurringDef.id, recurringDef);

        // Call getTasksForDay - should have both tasks
        final tasks = await TaskService.getTasksForDay(date);

        expect(tasks.length, equals(2));
        expect(tasks.any((task) => task.id == 'existing-task'), isTrue);
        expect(
          tasks.any(
            (task) => task.recurringTaskDefinitionId == recurringDef.id,
          ),
          isTrue,
        );
      });
    });

    // === Task CRUD operations ===
    group('Task CRUD operations', () {
      test('getCurrentDayTasks returns tasks for current day', () async {
        final currentDate = DateTime(2023, 1, 1);
        (dateTimeService as MockDateTimeService).setCurrentDate(currentDate);

        await dayBox.put(testDay.id, testDay);

        final result = await TaskService.getCurrentDayTasks();

        expect(result.length, equals(1));
        expect(result[0].id, equals(testTask.id));
      });

      test('createTask adds task to day and task box', () async {
        final newTask = await TaskService.createTask(
          title: 'New Task',
          energyReward: 10,
          category: TaskCategory.selfCare,
          date: testDay.date,
        );

        final savedTask = taskBox.get(newTask.id);
        expect(savedTask, isNotNull);
        expect(savedTask?.title, equals('New Task'));

        final updatedDay = dayBox.get(testDay.id);
        expect(updatedDay?.dailyTasks.length, equals(1));
        expect(updatedDay?.dailyTasks[0].id, equals(newTask.id));
      });

      test('updateTask updates task in both boxes', () async {
        // Add initial task and day to boxes
        await taskBox.put(testTask.id, testTask);
        await dayBox.put(testDay.id, testDay);

        testTask.title = 'Updated Task';
        testTask.energyReward = 10;
        testTask.category = TaskCategory.selfCare;

        await TaskService.updateTask(testTask, date: testDay.date);

        final savedTask = taskBox.get(testTask.id);
        expect(savedTask?.title, equals('Updated Task'));
        expect(savedTask?.energyReward, equals(10));

        final updatedDay = dayBox.get(testDay.id);
        expect(updatedDay?.dailyTasks[0].title, equals('Updated Task'));
      });

      test('deleteTask removes task from both boxes', () async {
        // Add initial task and day to boxes
        await taskBox.put(testTask.id, testTask);
        await dayBox.put(testDay.id, testDay);

        await TaskService.deleteTask(testTask, date: testDay.date);

        final deletedTask = taskBox.get(testTask.id);
        expect(deletedTask, isNull);

        final updatedDay = dayBox.get(testDay.id);
        expect(updatedDay?.dailyTasks, isEmpty);
      });

      test('completeTask marks task as completed and updates day', () async {
        await dayBox.put(testDay.id, testDay);
        await taskBox.put(testTask.id, testTask);

        await TaskService.completeTask(testTask, date: testDay.date);

        final updatedTask = taskBox.get(testTask.id);
        expect(updatedTask?.isCompleted, isTrue);
        expect(updatedTask?.completedAt, isNotNull);

        final updatedDay = dayBox.get(testDay.id);
        expect(updatedDay?.completedTaskIds, contains(testTask.id));
      });

      test('resetTask resets task completion status', () async {
        final completedTask = TestFactory.createTestTask(
          id: 'completed-task-id',
          title: 'Completed Task',
          isCompleted: true,
          completedAt: DateTime.now(),
        );

        final dayWithCompletedTask = TestFactory.createTestDay(
          id: '2023-01-01',
          date: DateTime(2023, 1, 1),
          dailyTasks: [completedTask],
          completedTaskIds: [completedTask.id],
        );
        await dayBox.put(dayWithCompletedTask.id, dayWithCompletedTask);
        await taskBox.put(completedTask.id, completedTask);

        await TaskService.resetTask(
          completedTask,
          date: dayWithCompletedTask.date,
        );

        final updatedTask = taskBox.get(completedTask.id);
        expect(updatedTask?.isCompleted, isFalse);
        expect(updatedTask?.completedAt, isNull);

        final updatedDay = dayBox.get(dayWithCompletedTask.id);
        expect(updatedDay?.completedTaskIds, isEmpty);
      });

      test('getTask returns task when it exists', () async {
        // Add task to box
        await taskBox.put(testTask.id, testTask);

        final result = await TaskService.getTask(testTask.id);

        expect(result, equals(testTask));
      });

      test('getTask returns null when task does not exist', () async {
        final result = await TaskService.getTask('non-existent-id');

        expect(result, isNull);
      });
    });

    // === Task model field tests ===
    group('Task model field tests', () {
      test('Task model supports recurringTaskDefinitionId field', () {
        final task1 = Task.create(
          title: 'Regular Task',
          energyReward: 5,
          category: TaskCategory.productivity,
        );

        final task2 = Task(
          id: 'test-task',
          title: 'Recurring Task',
          energyReward: 10,
          category: TaskCategory.exercise,
          recurringTaskDefinitionId: 'recurring-def-123',
        );

        // Regular task should have null recurringTaskDefinitionId
        expect(task1.recurringTaskDefinitionId, isNull);

        // Recurring task should have the ID set
        expect(task2.recurringTaskDefinitionId, equals('recurring-def-123'));
        expect(task2.title, equals('Recurring Task'));
      });
    });
  });
}
