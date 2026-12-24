// This entry point configures and exports the deployed Cloud Functions.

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

export {
  createGroupInvitation,
} from "./groups/create_group_invitation";

export {
  createGroupGuest,
} from "./groups/create_group_guest";

export {
  acceptGroupInvitation,
} from "./groups/accept_group_invitation";

export {
  listGroupInvitations,
} from "./groups/list_group_invitations";

export {
  revokeGroupInvitation,
} from "./groups/revoke_group_invitation";

export {
  notifyGroupExpenseCreated,
  notifyGroupSettlementCreated,
} from "./groups/send_group_notifications";
