// This file defines the supported budget alert types and data structures.

export const budgetAlertTypes = [
  "budget_threshold",
  "budget_exceeded",
] as const;

export type BudgetAlertType =
  (typeof budgetAlertTypes)[number];

export interface BudgetAlert {
  ownerId: string;
  type: BudgetAlertType;
  title: string;
  message: string;
  referenceType: "budget";
  referenceId: string;
  isRead: boolean;
}
