// This file defines and validates the supported expense category identifiers.

export const expenseCategoryIds = [
  "expense_food",
  "expense_groceries",
  "expense_transport",
  "expense_shopping",
  "expense_bills",
  "expense_mobile_internet",
  "expense_housing",
  "expense_healthcare",
  "expense_sports_fitness",
  "expense_education",
  "expense_entertainment",
  "expense_travel",
  "expense_personal_care",
  "expense_insurance",
  "expense_debt_repayment",
  "expense_gifts_donations",
  "expense_other",
] as const;

export type ExpenseCategoryId =
  (typeof expenseCategoryIds)[number];

/**
 * Checks whether a value is a supported DuitWise expense category ID.
 *
 * @param {unknown} value Value returned by the Gemini API.
 * @return {boolean} Whether the value is a supported expense category ID.
 */
export function isExpenseCategoryId(
  value: unknown,
): value is ExpenseCategoryId {
  return (
    typeof value === "string" &&
    expenseCategoryIds.includes(value as ExpenseCategoryId)
  );
}
