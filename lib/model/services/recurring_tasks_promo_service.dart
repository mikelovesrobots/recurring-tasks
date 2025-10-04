import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:birdo/core/constants/hive_boxes.dart';
import 'package:birdo/model/services/recurring_task_definition_service.dart';
import 'package:birdo/view/widgets/recurring_tasks_promo_dialog.dart';
import 'package:birdo/view/widgets/task_form.dart';

class RecurringTasksPromoService {
  static const String _dismissedPromoKey = 'dismissedRecurringPromo';

  /// Shows the recurring tasks promo dialog if conditions are met
  static Future<void> showPromoIfNeeded(BuildContext context) async {
    try {
      // Check if user has any recurring task definitions
      final recurringDefs = await RecurringTaskDefinitionService.getAll();

      // Check if user has dismissed the promo before
      final settings = Hive.box(settingsBox);
      final hasDismissedPromo =
          settings.get(_dismissedPromoKey, defaultValue: false) as bool;

      debugPrint(
        'RecurringTasksPromoService: Checking promo conditions - recurringDefs: ${recurringDefs.length}, hasDismissedPromo: $hasDismissedPromo',
      );

      // Show promo if no recurring definitions and not dismissed
      if (recurringDefs.isEmpty && !hasDismissedPromo) {
        debugPrint('RecurringTasksPromoService: Showing promo dialog');

        // Check if context is still mounted after async operations
        if (!context.mounted) return;

        final result = await showDialog<PromoResult>(
          context: context,
          builder:
              (dialogContext) => RepeatingTasksPromoDialog(
                onAccepted: () {
                  // Show task form with Daily preselected using dialog context
                  debugPrint(
                    'RecurringTasksPromoService: User accepted promo, showing task form',
                  );
                  showTaskFormDialog(
                    dialogContext,
                    initialRecurrence: RecurrenceOption.daily,
                  );
                },
              ),
        );

        debugPrint('RecurringTasksPromoService: Dialog result: $result');

        if (result == PromoResult.declined) {
          // Save dismissal flag
          await settings.put(_dismissedPromoKey, true);
          debugPrint(
            'RecurringTasksPromoService: User declined promo, flag saved',
          );
        }
      } else {
        debugPrint(
          'RecurringTasksPromoService: Promo conditions not met, skipping',
        );
      }
    } catch (e) {
      // Silently fail - promo is not critical
      debugPrint('RecurringTasksPromoService: Error showing promo: $e');
    }
  }

  /// Checks if the user has dismissed the promo
  static Future<bool> hasDismissedPromo() async {
    try {
      final settings = Hive.box(settingsBox);
      return settings.get(_dismissedPromoKey, defaultValue: false) as bool;
    } catch (e) {
      debugPrint(
        'RecurringTasksPromoService: Error checking dismissal status: $e',
      );
      return false;
    }
  }

  /// Resets the dismissal flag (useful for testing)
  static Future<void> resetDismissalFlag() async {
    try {
      final settings = Hive.box(settingsBox);
      await settings.delete(_dismissedPromoKey);
      debugPrint('RecurringTasksPromoService: Dismissal flag reset');
    } catch (e) {
      debugPrint(
        'RecurringTasksPromoService: Error resetting dismissal flag: $e',
      );
    }
  }
}
