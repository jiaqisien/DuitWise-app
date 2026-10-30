import 'package:flutter/material.dart';

import '../../../app/app_colours.dart';
import '../../personal_transactions/domain/entities/transaction_category.dart';

abstract final class ReportCategoryColours {
  static Color forCategory(String categoryId) {
    final categoryIndex = PredefinedTransactionCategories.expenses.indexWhere(
      (category) => category.id == categoryId,
    );

    if (categoryIndex < 0) {
      return AppColours.mutedText;
    }

    return AppColours.reportCategoryPalette[categoryIndex %
        AppColours.reportCategoryPalette.length];
  }
}
