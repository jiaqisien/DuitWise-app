import '../../domain/entities/expense_category_suggestion.dart';

class ExpenseCategorySuggestionModel {
  const ExpenseCategorySuggestionModel({
    required this.categoryId,
    required this.reason,
  });

  final String categoryId;
  final String reason;

  factory ExpenseCategorySuggestionModel.fromMap(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'The category suggestion response is invalid.',
      );
    }

    final data = Map<String, dynamic>.from(value);
    final categoryId = data['categoryId'];
    final reason = data['reason'];

    if (categoryId is! String || categoryId.trim().isEmpty) {
      throw const FormatException('The suggested category is invalid.');
    }

    if (reason is! String || reason.trim().isEmpty) {
      throw const FormatException('The category suggestion reason is invalid.');
    }

    return ExpenseCategorySuggestionModel(
      categoryId: categoryId.trim(),
      reason: reason.trim(),
    );
  }

  ExpenseCategorySuggestion toDomain() {
    return ExpenseCategorySuggestion(categoryId: categoryId, reason: reason);
  }
}
