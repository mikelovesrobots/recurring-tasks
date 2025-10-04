import 'package:birdo/core/constants/hive_boxes.dart';
import 'package:birdo/model/entities/recurring_task_definition.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

class RecurringTaskDefinitionService {
  static bool _testMode = false;
  static Box<RecurringTaskDefinition>? _testBox;

  static void enableTestMode([Box<RecurringTaskDefinition>? testBox]) {
    _testMode = true;
    _testBox = testBox;
  }

  static void disableTestMode() {
    _testMode = false;
    _testBox = null;
  }

  static Box<RecurringTaskDefinition> _getBox() {
    if (_testMode && _testBox != null) {
      return _testBox!;
    }
    return Hive.box<RecurringTaskDefinition>(recurringTaskDefinitionBox);
  }

  static Future<List<RecurringTaskDefinition>> getAll() async {
    debugPrint(
      'RecurringTaskDefinitionService: Loading all recurring definitions',
    );
    final box = _getBox();
    final definitions = box.values.toList();
    debugPrint(
      'RecurringTaskDefinitionService: Found ${definitions.length} definitions',
    );
    return definitions;
  }

  static Future<void> saveRecurringTaskDefinition(
    RecurringTaskDefinition definition,
  ) async {
    debugPrint(
      'RecurringTaskDefinitionService: Saving recurring task definition: ${definition.title} (${definition.id})',
    );
    final box = _getBox();
    await box.put(definition.id, definition);
  }
}
