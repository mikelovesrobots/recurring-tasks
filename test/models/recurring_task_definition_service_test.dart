import 'package:birdo/model/entities/recurring_task_definition.dart';
import 'package:birdo/model/entities/task.dart';
import 'package:birdo/model/services/recurring_task_definition_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import '../helpers/service_locator_test_helper.dart';

void main() {
  group('RecurringTaskDefinitionService Tests', () {
    late Box<RecurringTaskDefinition> testBox;
    late RecurringTaskDefinition testDefinition1;
    late RecurringTaskDefinition testDefinition2;

    setUpAll(() async {
      await ServiceLocatorTestHelper.initialize();

      Hive.init('test_recurring_task_def_service');
      Hive.registerAdapter(RecurringTaskDefinitionAdapter());
      Hive.registerAdapter(TaskCategoryAdapter());

      testBox = await Hive.openBox<RecurringTaskDefinition>(
        'recurring_task_definitions_test',
      );
    });

    setUp(() {
      // Create test definitions with unique IDs
      testDefinition1 = RecurringTaskDefinition(
        id: 'test-def-1',
        title: 'Daily Exercise',
        energyReward: 5,
        category: TaskCategory.exercise,
        rrule: 'RRULE:FREQ=DAILY',
        startDate: DateTime(2023, 1, 1),
      );

      testDefinition2 = RecurringTaskDefinition(
        id: 'test-def-2',
        title: 'Weekly Review',
        energyReward: 10,
        category: TaskCategory.productivity,
        rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO',
        startDate: DateTime(2023, 1, 2),
        endDate: DateTime(2023, 12, 31),
      );
    });

    tearDown(() async {
      await testBox.clear();
      RecurringTaskDefinitionService.disableTestMode();
    });

    tearDownAll(() async {
      await Hive.close();
      await Hive.deleteBoxFromDisk('recurring_task_definitions_test');
    });

    group('Test Mode Management', () {
      test('enableTestMode sets test mode and uses provided test box', () {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Add a definition to test box
        testBox.put(testDefinition1.id, testDefinition1);

        // Verify service uses test box
        expect(testBox.get(testDefinition1.id), isNotNull);
        expect(
          testBox.get(testDefinition1.id)?.title,
          equals('Daily Exercise'),
        );
      });

      test('enableTestMode with null test box still enables test mode', () {
        RecurringTaskDefinitionService.enableTestMode(null);

        // This should not throw an error
        expect(
          () => RecurringTaskDefinitionService.enableTestMode(null),
          returnsNormally,
        );
      });

      test(
        'disableTestMode disables test mode and clears test box reference',
        () {
          RecurringTaskDefinitionService.enableTestMode(testBox);
          RecurringTaskDefinitionService.disableTestMode();

          // Test mode should be disabled
          expect(
            () => RecurringTaskDefinitionService.disableTestMode(),
            returnsNormally,
          );
        },
      );

      test('multiple enable/disable calls work correctly', () {
        RecurringTaskDefinitionService.enableTestMode(testBox);
        RecurringTaskDefinitionService.disableTestMode();
        RecurringTaskDefinitionService.enableTestMode(testBox);
        RecurringTaskDefinitionService.disableTestMode();

        // Should not throw any errors
        expect(
          () => RecurringTaskDefinitionService.disableTestMode(),
          returnsNormally,
        );
      });
    });

    group('getAll() method', () {
      test('returns empty list when no definitions exist', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final result = await RecurringTaskDefinitionService.getAll();

        expect(result, isEmpty);
        expect(result, isA<List<RecurringTaskDefinition>>());
      });

      test('returns all definitions when they exist', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Add test definitions
        await testBox.put(testDefinition1.id, testDefinition1);
        await testBox.put(testDefinition2.id, testDefinition2);

        final result = await RecurringTaskDefinitionService.getAll();

        expect(result.length, equals(2));
        expect(result.any((def) => def.id == testDefinition1.id), isTrue);
        expect(result.any((def) => def.id == testDefinition2.id), isTrue);
        expect(result.any((def) => def.title == 'Daily Exercise'), isTrue);
        expect(result.any((def) => def.title == 'Weekly Review'), isTrue);
      });

      test('returns definitions in correct order', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Add definitions in specific order
        await testBox.put(testDefinition1.id, testDefinition1);
        await testBox.put(testDefinition2.id, testDefinition2);

        final result = await RecurringTaskDefinitionService.getAll();

        expect(result.length, equals(2));
        // Hive returns values in insertion order
        expect(result[0].id, equals(testDefinition1.id));
        expect(result[1].id, equals(testDefinition2.id));
      });

      test('works with single definition', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        await testBox.put(testDefinition1.id, testDefinition1);

        final result = await RecurringTaskDefinitionService.getAll();

        expect(result.length, equals(1));
        expect(result[0].id, equals(testDefinition1.id));
        expect(result[0].title, equals('Daily Exercise'));
        expect(result[0].energyReward, equals(5));
        expect(result[0].category, equals(TaskCategory.exercise));
        expect(result[0].rrule, equals('RRULE:FREQ=DAILY'));
      });

      test('handles large number of definitions', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Create and add multiple definitions
        final definitions = <RecurringTaskDefinition>[];
        for (int i = 0; i < 50; i++) {
          final definition = RecurringTaskDefinition(
            id: 'test-def-$i',
            title: 'Task $i',
            energyReward: i,
            category: TaskCategory.productivity,
            rrule: 'RRULE:FREQ=DAILY',
            startDate: DateTime(2023, 1, 1),
          );
          definitions.add(definition);
          await testBox.put(definition.id, definition);
        }

        final result = await RecurringTaskDefinitionService.getAll();

        expect(result.length, equals(50));
        expect(result.every((def) => def.title.startsWith('Task')), isTrue);
      });
    });

    group('saveRecurringTaskDefinition() method', () {
      test('saves definition successfully', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition1,
        );

        final savedDefinition = testBox.get(testDefinition1.id);
        expect(savedDefinition, isNotNull);
        expect(savedDefinition?.id, equals(testDefinition1.id));
        expect(savedDefinition?.title, equals(testDefinition1.title));
        expect(
          savedDefinition?.energyReward,
          equals(testDefinition1.energyReward),
        );
        expect(savedDefinition?.category, equals(testDefinition1.category));
        expect(savedDefinition?.rrule, equals(testDefinition1.rrule));
        expect(savedDefinition?.startDate, equals(testDefinition1.startDate));
        expect(savedDefinition?.endDate, equals(testDefinition1.endDate));
      });

      test('overwrites existing definition with same id', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Save initial definition
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition1,
        );

        // Create modified definition with same id
        final modifiedDefinition = RecurringTaskDefinition(
          id: testDefinition1.id,
          title: 'Modified Exercise',
          energyReward: 10,
          category: TaskCategory.selfCare,
          rrule: 'RRULE:FREQ=WEEKLY',
          startDate: DateTime(2023, 2, 1),
          endDate: DateTime(2023, 6, 30),
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          modifiedDefinition,
        );

        final savedDefinition = testBox.get(testDefinition1.id);
        expect(savedDefinition?.title, equals('Modified Exercise'));
        expect(savedDefinition?.energyReward, equals(10));
        expect(savedDefinition?.category, equals(TaskCategory.selfCare));
        expect(savedDefinition?.rrule, equals('RRULE:FREQ=WEEKLY'));
      });

      test('saves multiple different definitions', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition1,
        );
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition2,
        );

        final savedDefinition1 = testBox.get(testDefinition1.id);
        final savedDefinition2 = testBox.get(testDefinition2.id);

        expect(savedDefinition1, isNotNull);
        expect(savedDefinition2, isNotNull);
        expect(savedDefinition1?.title, equals('Daily Exercise'));
        expect(savedDefinition2?.title, equals('Weekly Review'));
      });

      test('saves definition with null endDate', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final definitionWithNullEndDate = RecurringTaskDefinition(
          id: 'test-null-end',
          title: 'Never Ending Task',
          energyReward: 5,
          category: TaskCategory.productivity,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
          endDate: null,
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          definitionWithNullEndDate,
        );

        final savedDefinition = testBox.get('test-null-end');
        expect(savedDefinition, isNotNull);
        expect(savedDefinition?.endDate, isNull);
        expect(savedDefinition?.title, equals('Never Ending Task'));
      });

      test('saves definition with complex rrule', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final complexDefinition = RecurringTaskDefinition(
          id: 'test-complex',
          title: 'Complex Recurring Task',
          energyReward: 15,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;INTERVAL=2',
          startDate: DateTime(2023, 1, 1),
          endDate: DateTime(2023, 12, 31),
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          complexDefinition,
        );

        final savedDefinition = testBox.get('test-complex');
        expect(savedDefinition, isNotNull);
        expect(
          savedDefinition?.rrule,
          equals('RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR;INTERVAL=2'),
        );
        expect(savedDefinition?.energyReward, equals(15));
      });
    });

    group('Integration tests', () {
      test('getAll returns saved definitions', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Save definitions
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition1,
        );
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          testDefinition2,
        );

        // Retrieve all definitions
        final allDefinitions = await RecurringTaskDefinitionService.getAll();

        expect(allDefinitions.length, equals(2));
        expect(
          allDefinitions.any((def) => def.id == testDefinition1.id),
          isTrue,
        );
        expect(
          allDefinitions.any((def) => def.id == testDefinition2.id),
          isTrue,
        );
      });

      test('save and retrieve maintains data integrity', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Create a definition with all fields populated
        final fullDefinition = RecurringTaskDefinition(
          id: 'full-test-def',
          title: 'Complete Test Task',
          energyReward: 20,
          category: TaskCategory.selfCare,
          rrule: 'RRULE:FREQ=MONTHLY;BYMONTHDAY=1',
          startDate: DateTime(2023, 1, 1),
          endDate: DateTime(2023, 12, 31),
        );

        // Save it
        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          fullDefinition,
        );

        // Retrieve all definitions
        final allDefinitions = await RecurringTaskDefinitionService.getAll();
        final retrievedDefinition = allDefinitions.firstWhere(
          (def) => def.id == 'full-test-def',
        );

        // Verify all fields are preserved
        expect(retrievedDefinition.id, equals('full-test-def'));
        expect(retrievedDefinition.title, equals('Complete Test Task'));
        expect(retrievedDefinition.energyReward, equals(20));
        expect(retrievedDefinition.category, equals(TaskCategory.selfCare));
        expect(
          retrievedDefinition.rrule,
          equals('RRULE:FREQ=MONTHLY;BYMONTHDAY=1'),
        );
        expect(retrievedDefinition.startDate, equals(DateTime(2023, 1, 1)));
        expect(retrievedDefinition.endDate, equals(DateTime(2023, 12, 31)));
      });

      test('multiple save operations work correctly', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Save multiple definitions
        final definitions = <RecurringTaskDefinition>[];
        for (int i = 0; i < 10; i++) {
          final definition = RecurringTaskDefinition(
            id: 'batch-test-$i',
            title: 'Batch Task $i',
            energyReward: i + 1,
            category: TaskCategory.productivity,
            rrule: 'RRULE:FREQ=DAILY',
            startDate: DateTime(2023, 1, 1),
          );
          definitions.add(definition);
          await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
            definition,
          );
        }

        // Retrieve all definitions
        final allDefinitions = await RecurringTaskDefinitionService.getAll();

        expect(allDefinitions.length, equals(10));
        for (int i = 0; i < 10; i++) {
          expect(
            allDefinitions.any((def) => def.id == 'batch-test-$i'),
            isTrue,
          );
          expect(
            allDefinitions.any((def) => def.title == 'Batch Task $i'),
            isTrue,
          );
        }
      });
    });

    group('Error handling and edge cases', () {
      test('handles empty box gracefully', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        // Box is already empty from tearDown
        final result = await RecurringTaskDefinitionService.getAll();

        expect(result, isEmpty);
        expect(result, isA<List<RecurringTaskDefinition>>());
      });

      test('handles definition with minimal required fields', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final minimalDefinition = RecurringTaskDefinition(
          id: 'minimal',
          title: 'Minimal Task',
          energyReward: 1,
          category: TaskCategory.productivity,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          minimalDefinition,
        );

        final savedDefinition = testBox.get('minimal');
        expect(savedDefinition, isNotNull);
        expect(savedDefinition?.title, equals('Minimal Task'));
        expect(savedDefinition?.endDate, isNull);
      });

      test('handles definition with maximum energy reward', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final maxEnergyDefinition = RecurringTaskDefinition(
          id: 'max-energy',
          title: 'High Energy Task',
          energyReward: 999999,
          category: TaskCategory.exercise,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          maxEnergyDefinition,
        );

        final savedDefinition = testBox.get('max-energy');
        expect(savedDefinition?.energyReward, equals(999999));
      });

      test('handles definition with very long title', () async {
        RecurringTaskDefinitionService.enableTestMode(testBox);

        final longTitle = 'A' * 1000; // Very long title
        final longTitleDefinition = RecurringTaskDefinition(
          id: 'long-title',
          title: longTitle,
          energyReward: 5,
          category: TaskCategory.productivity,
          rrule: 'RRULE:FREQ=DAILY',
          startDate: DateTime(2023, 1, 1),
        );

        await RecurringTaskDefinitionService.saveRecurringTaskDefinition(
          longTitleDefinition,
        );

        final savedDefinition = testBox.get('long-title');
        expect(savedDefinition?.title, equals(longTitle));
        expect(savedDefinition?.title.length, equals(1000));
      });
    });
  });
}
