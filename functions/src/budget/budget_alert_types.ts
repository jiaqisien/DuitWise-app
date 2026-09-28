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
  budgetId: string;
  referenceId: string;
  usagePercentage: number;
  read: boolean;
}
