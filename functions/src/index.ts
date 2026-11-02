import {setGlobalOptions} from "firebase-functions";

setGlobalOptions({
  region: "asia-southeast1",
  maxInstances: 10,
});

export {
  suggestExpenseCategory,
} from "./category/suggest_expense_category";

export {
  monitorBudgetAlerts,
} from "./budget/monitor_budget_alerts";

export {
  processReceipt,
} from "./receipt/process_receipt";

export {
  sendRecurringExpenseReminders,
} from "./recurring/send_recurring_expense_reminders";
