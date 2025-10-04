import 'package:flutter/material.dart';
import 'package:birdo/core/theme/app_theme.dart';
import 'package:birdo/view/widgets/common/chunky_button.dart';

enum PromoResult { accepted, declined }

class RepeatingTasksPromoDialog extends StatelessWidget {
  final VoidCallback? onAccepted;

  const RepeatingTasksPromoDialog({super.key, this.onAccepted});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.repeat, size: 48, color: AppTheme.colors.primary),
            const SizedBox(height: 16),
            Text(
              'Build effective habits with repeating tasks',
              style: AppTheme.typography.h5.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.colors.primary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Repeating tasks earn more energy and help reduce stress.',
              style: AppTheme.typography.body1,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed:
                        () => Navigator.of(context).pop(PromoResult.declined),
                    child: const Text('Not now'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChunkyButton(
                    text: 'Sure!',
                    onPressed: () {
                      debugPrint(
                        'RepeatingTasksPromoDialog: User pressed Sure!',
                      );
                      Navigator.of(context).pop(PromoResult.accepted);
                      onAccepted?.call();
                    },
                    type: ButtonType.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
