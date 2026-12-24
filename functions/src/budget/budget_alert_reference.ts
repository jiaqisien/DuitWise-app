// This helper creates a stable reference to identify a budget alert.

import {BudgetAlertType} from "./budget_alert_types";

/**
 * Creates a deterministic reference for one budget alert.
 *
 * @param {string} budgetId Firestore budget document ID.
 * @param {BudgetAlertType} alertType Type of budget alert.
 * @param {number} periodStartMilliseconds Budget period start time.
 * @param {number} periodEndMilliseconds Budget period end time.
 * @return {string} Unique budget-alert reference.
 */
export function createBudgetAlertReference(
  budgetId: string,
  alertType: BudgetAlertType,
  periodStartMilliseconds: number,
  periodEndMilliseconds: number,
): string {
  return [
    "budget",
    budgetId,
    alertType,
    periodStartMilliseconds,
    periodEndMilliseconds,
  ].join("_");
}
