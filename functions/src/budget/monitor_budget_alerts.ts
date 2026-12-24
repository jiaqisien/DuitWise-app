// This function checks budget usage after personal transaction changes.

import {getApps, initializeApp} from "firebase-admin/app";
import {
  DocumentData,
  FieldValue,
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {onDocumentWritten} from "firebase-functions/v2/firestore";

import {calculateBudgetAlert} from "./budget_alert_calculator";
import {createBudgetAlertReference} from "./budget_alert_reference";
import {BudgetAlertType} from "./budget_alert_types";
import {
  sendUserPushNotification,
} from "../notifications/send_user_push_notification";

if (getApps().length === 0) {
  initializeApp();
}

/**
 * Checks whether transaction data represents a confirmed expense.
 *
 * @param {DocumentData|undefined} data Firestore transaction data.
 * @return {boolean} Whether the transaction affects expense spending.
 */
function isConfirmedExpense(
  data: DocumentData | undefined,
): data is DocumentData {
  return (
    data !== undefined &&
    data.type === "expense" &&
    data.status === "confirmed" &&
    typeof data.amountMinor === "number" &&
    Number.isInteger(data.amountMinor) &&
    data.amountMinor > 0 &&
    data.occurredAt instanceof Timestamp
  );
}

/**
 * Checks whether an expense belongs to a budget.
 *
 * @param {DocumentData} expense Personal expense data.
 * @param {DocumentData} budget Budget data.
 * @return {boolean} Whether the expense matches the budget.
 */
function expenseMatchesBudget(
  expense: DocumentData,
  budget: DocumentData,
): boolean {
  if (
    !(budget.startAt instanceof Timestamp) ||
    !(budget.endAt instanceof Timestamp)
  ) {
    return false;
  }

  const occurredAt = expense.occurredAt as Timestamp;
  const categoryId = budget.categoryId;

  const isWithinPeriod =
    occurredAt.toMillis() >= budget.startAt.toMillis() &&
    occurredAt.toMillis() <= budget.endAt.toMillis();

  const matchesCategory =
    categoryId === null ||
    categoryId === expense.categoryId;

  return (
    isWithinPeriod &&
    matchesCategory &&
    expense.currency === budget.currency
  );
}

/**
 * Creates the user-facing message for a budget alert.
 *
 * @param {BudgetAlertType} alertType Type of budget alert.
 * @param {string} budgetName Name of the affected budget.
 * @param {number} usagePercentage Current budget usage percentage.
 * @return {{title: string, message: string}} Alert text.
 */
function createAlertText(
  alertType: BudgetAlertType,
  budgetName: string,
  usagePercentage: number,
): {title: string; message: string} {
  const formattedUsage = usagePercentage.toFixed(1);

  if (alertType === "budget_exceeded") {
    return {
      title: "Budget exceeded",
      message:
        `${budgetName} has reached ${formattedUsage}% of its limit.`,
    };
  }

  return {
    title: "Budget threshold reached",
    message:
      `${budgetName} has reached ${formattedUsage}% of its limit.`,
  };
}

export const monitorBudgetAlerts = onDocumentWritten(
  {
    document: "users/{uid}/personalTransactions/{transactionId}",
    region: "asia-southeast1",
    timeoutSeconds: 60,
    memory: "256MiB",
    maxInstances: 5,
  },
  async (event) => {
    const beforeData = event.data?.before.data();
    const afterData = event.data?.after.data();

    const beforeIsExpense = isConfirmedExpense(beforeData);
    const afterIsExpense = isConfirmedExpense(afterData);

    if (!beforeIsExpense && !afterIsExpense) {
      return;
    }

    const uid = event.params.uid;
    const firestore = getFirestore();
    const userReference = firestore.collection("users").doc(uid);

    const budgetsSnapshot = await userReference
      .collection("budgets")
      .where("active", "==", true)
      .get();

    for (const budgetDocument of budgetsSnapshot.docs) {
      const budget = budgetDocument.data();

      const wasAffected =
        beforeIsExpense &&
        expenseMatchesBudget(beforeData, budget);

      const isAffected =
        afterIsExpense &&
        expenseMatchesBudget(afterData, budget);

      if (!wasAffected && !isAffected) {
        continue;
      }

      if (
        !(budget.startAt instanceof Timestamp) ||
        !(budget.endAt instanceof Timestamp) ||
        typeof budget.limitMinor !== "number" ||
        typeof budget.alertThreshold !== "number" ||
        typeof budget.name !== "string"
      ) {
        logger.warn("Skipped an invalid budget document.", {
          uid,
          budgetId: budgetDocument.id,
        });
        continue;
      }

      const transactionsSnapshot = await userReference
        .collection("personalTransactions")
        .where("occurredAt", ">=", budget.startAt)
        .where("occurredAt", "<=", budget.endAt)
        .get();

      let spentMinor = 0;

      for (const transactionDocument of transactionsSnapshot.docs) {
        const transaction = transactionDocument.data();

        if (
          isConfirmedExpense(transaction) &&
          expenseMatchesBudget(transaction, budget)
        ) {
          spentMinor += transaction.amountMinor as number;
        }
      }

      const calculation = calculateBudgetAlert(
        spentMinor,
        budget.limitMinor as number,
        budget.alertThreshold as number,
      );

      if (calculation.alertType === null) {
        continue;
      }

      const notificationId = createBudgetAlertReference(
        budgetDocument.id,
        calculation.alertType,
        budget.startAt.toMillis(),
        budget.endAt.toMillis(),
      );

      const notificationReference = userReference
        .collection("userNotifications")
        .doc(notificationId);

      const alertText = createAlertText(
        calculation.alertType,
        budget.name,
        calculation.usagePercentage,
      );

      const notificationCreated = await firestore.runTransaction(
        async (transaction) => {
          const existingNotification = await transaction.get(
            notificationReference,
          );

          if (existingNotification.exists) {
            return false;
          }

          transaction.create(notificationReference, {
            ownerId: uid,
            type: calculation.alertType,
            title: alertText.title,
            message: alertText.message,
            referenceType: "budget",
            referenceId: budgetDocument.id,
            isRead: false,
            createdAt: FieldValue.serverTimestamp(),
          });

          return true;
        });

      if (notificationCreated) {
        try {
          await sendUserPushNotification(uid, {
            title: alertText.title,
            body: alertText.message,
            data: {
              type: calculation.alertType,
              referenceType: "budget",
              referenceId: budgetDocument.id,
              notificationId,
            },
          });
        } catch (error) {
          logger.error("Budget push notification delivery failed.", {
            uid,
            budgetId: budgetDocument.id,
            notificationId,
            error,
          });
        }
      }

      logger.info("Budget alert evaluation completed.", {
        uid,
        budgetId: budgetDocument.id,
        alertType: calculation.alertType,
        notificationId,
      });
    }
  },
);
