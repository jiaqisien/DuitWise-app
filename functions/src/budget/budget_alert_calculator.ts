// This helper determines whether budget usage requires a threshold alert.

import {BudgetAlertType} from "./budget_alert_types";

export interface BudgetAlertCalculation {
  usagePercentage: number;
  alertType: BudgetAlertType | null;
}

/**
 * Calculates the budget usage and determines whether an alert is required.
 *
 * @param {number} spentMinor Total spending in minor money units.
 * @param {number} limitMinor Budget limit in minor money units.
 * @param {number} alertThreshold Alert threshold percentage.
 * @return {BudgetAlertCalculation} Calculated usage and alert type.
 */
export function calculateBudgetAlert(
  spentMinor: number,
  limitMinor: number,
  alertThreshold: number,
): BudgetAlertCalculation {
  if (!Number.isInteger(spentMinor) || spentMinor < 0) {
    throw new Error("The spending amount must be a non-negative integer.");
  }

  if (!Number.isInteger(limitMinor) || limitMinor <= 0) {
    throw new Error("The budget limit must be a positive integer.");
  }

  if (
    !Number.isInteger(alertThreshold) ||
    alertThreshold < 1 ||
    alertThreshold > 100
  ) {
    throw new Error("The alert threshold must be between 1 and 100.");
  }

  const usagePercentage = (spentMinor / limitMinor) * 100;

  if (spentMinor > limitMinor) {
    return {
      usagePercentage,
      alertType: "budget_exceeded",
    };
  }

  if (usagePercentage >= alertThreshold) {
    return {
      usagePercentage,
      alertType: "budget_threshold",
    };
  }

  return {
    usagePercentage,
    alertType: null,
  };
}
