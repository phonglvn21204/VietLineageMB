import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/status_badge.dart';

StatusBadge restorationStatusBadge(String status) => StatusBadge(
      AppStrings.restorationStatus(status),
      tone: switch (status) {
        'PENDING' || 'PROCESSING' || 'SAVING' => StatusTone.pending,
        'DONE' => StatusTone.success,
        'FAILED' || 'REJECTED' => StatusTone.failure,
        _ => StatusTone.neutral,
      },
    );
