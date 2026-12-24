// This scheduled function sends reminders for recurring expenses.
// It does not create personal transaction records.

import {getApps, initializeApp} from "firebase-admin/app";
import {
  FieldValue,
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {onSchedule} from "firebase-functions/v2/scheduler";

import {
  sendUserPushNotification,
} from "../notifications/send_user_push_notification";

if (getApps().length === 0) {
  initializeApp();
}

type RecurringFrequency = "daily" | "weekly" | "monthly" | "yearly";

interface MalaysiaDateParts {
  year: number;
  month: number;
  day: number;
}

const reminderTimeZone = "Asia/Kuala_Lumpur";
const malaysiaOffsetMilliseconds = 8 * 60 * 60 * 1000;
const millisecondsPerDay = 24 * 60 * 60 * 1000;
const maximumScheduleAdvances = 10000;

/**
 * Checks whether a value is a supported recurring frequency.
 *
 * @param {unknown} value Frequency value.
 * @return {boolean} Whether the value is supported.
 */
function isRecurringFrequency(
  value: unknown,
): value is RecurringFrequency {
  return (
    value === "daily" ||
    value === "weekly" ||
    value === "monthly" ||
    value === "yearly"
  );
}

/**
 * Gets the Malaysia calendar components for a date.
 *
 * @param {Date} date Date to inspect.
 * @return {MalaysiaDateParts} Malaysia calendar components.
 */
function getMalaysiaDateParts(date: Date): MalaysiaDateParts {
  const parts = new Intl.DateTimeFormat("en-GB", {
    timeZone: reminderTimeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(date);

  const year = parts.find((part) => part.type === "year")?.value;
  const month = parts.find((part) => part.type === "month")?.value;
  const day = parts.find((part) => part.type === "day")?.value;

  if (!year || !month || !day) {
    throw new Error("The Malaysia date could not be formatted.");
  }

  return {
    year: Number(year),
    month: Number(month),
    day: Number(day),
  };
}

/**
 * Creates a Date representing midnight in Malaysia.
 *
 * @param {number} year Calendar year.
 * @param {number} month Calendar month from 1 to 12.
 * @param {number} day Calendar day.
 * @return {Date} Date at Malaysia midnight.
 */
function createMalaysiaDate(
  year: number,
  month: number,
  day: number,
): Date {
  const utcMilliseconds = Date.UTC(
    year,
    month - 1,
    day,
  );

  return new Date(
    utcMilliseconds - malaysiaOffsetMilliseconds,
  );
}

/**
 * Converts a date into a YYYY-MM-DD key using Malaysia time.
 *
 * @param {Date} date Date to format.
 * @return {string} Malaysia date key.
 */
function createMalaysiaDateKey(date: Date): string {
  const parts = getMalaysiaDateParts(date);

  const year = parts.year.toString();
  const month = parts.month.toString().padStart(2, "0");
  const day = parts.day.toString().padStart(2, "0");

  return `${year}-${month}-${day}`;
}

/**
 * Formats a date for the reminder message.
 *
 * @param {Date} date Due date.
 * @return {string} User-facing date.
 */
function formatDueDate(date: Date): string {
  return new Intl.DateTimeFormat("en-GB", {
    timeZone: reminderTimeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(date);
}

/**
 * Adds calendar months while keeping the date valid.
 *
 * @param {Date} date Current due date.
 * @param {number} months Number of months to add.
 * @return {Date} Calculated due date.
 */
function addMonths(date: Date, months: number): Date {
  const parts = getMalaysiaDateParts(date);

  const totalMonths =
    parts.year * 12 +
    parts.month -
    1 +
    months;

  const targetYear = Math.floor(totalMonths / 12);
  const targetMonthIndex = totalMonths % 12;
  const targetMonth = targetMonthIndex + 1;

  const lastDayOfTargetMonth = new Date(
    Date.UTC(
      targetYear,
      targetMonthIndex + 1,
      0,
    ),
  ).getUTCDate();

  const targetDay = Math.min(
    parts.day,
    lastDayOfTargetMonth,
  );

  return createMalaysiaDate(
    targetYear,
    targetMonth,
    targetDay,
  );
}

/**
 * Calculates the next due date for a recurring expense.
 *
 * @param {Date} currentDueDate Current due date.
 * @param {RecurringFrequency} frequency Repeat frequency.
 * @param {number} interval Repeat interval.
 * @return {Date} Next due date.
 */
function calculateNextDueDate(
  currentDueDate: Date,
  frequency: RecurringFrequency,
  interval: number,
): Date {
  switch (frequency) {
  case "daily":
    return new Date(
      currentDueDate.getTime() +
        interval * millisecondsPerDay,
    );

  case "weekly":
    return new Date(
      currentDueDate.getTime() +
        interval * 7 * millisecondsPerDay,
    );

  case "monthly":
    return addMonths(
      currentDueDate,
      interval,
    );

  case "yearly":
    return addMonths(
      currentDueDate,
      interval * 12,
    );
  }
}

/**
 * Creates the reminder message.
 *
 * @param {string} title Recurring expense title.
 * @param {Date} dueDate Recurring expense due date.
 * @param {string} todayKey Current Malaysia date key.
 * @return {{title: string, message: string}} Notification content.
 */
function createReminderText(
  title: string,
  dueDate: Date,
  todayKey: string,
): {title: string; message: string} {
  const dueDateKey = createMalaysiaDateKey(dueDate);

  if (dueDateKey === todayKey) {
    return {
      title: "Recurring expense due today",
      message: `${title} is due today.`,
    };
  }

  return {
    title: "Upcoming recurring expense",
    message: `${title} is due on ${formatDueDate(dueDate)}.`,
  };
}

/**
 * Checks recurring expenses and creates reminders that are currently due.
 *
 * @return {Promise<void>} Completion of the reminder processing.
 */
async function processRecurringExpenseReminders(): Promise<void> {
  const firestore = getFirestore();
  const todayKey = createMalaysiaDateKey(new Date());

  const recurringExpensesSnapshot = await firestore
    .collectionGroup("recurringExpenses")
    .where("active", "==", true)
    .get();

  for (const recurringExpenseDocument of recurringExpensesSnapshot.docs) {
    const recurringExpense = recurringExpenseDocument.data();

    const ownerId = recurringExpense.ownerId;
    const title = recurringExpense.title;
    const nextDueAt = recurringExpense.nextDueAt;
    const endAt = recurringExpense.endAt;
    const reminderDaysBefore = recurringExpense.reminderDaysBefore;
    const frequency = recurringExpense.frequency;
    const interval = recurringExpense.interval;

    if (
      typeof ownerId !== "string" ||
      ownerId.length === 0 ||
      typeof title !== "string" ||
      title.length === 0 ||
      !(nextDueAt instanceof Timestamp) ||
      !Number.isInteger(reminderDaysBefore) ||
      reminderDaysBefore < 0 ||
      !isRecurringFrequency(frequency) ||
      !Number.isInteger(interval) ||
      interval < 1
    ) {
      logger.warn("Skipped an invalid recurring expense.", {
        recurringExpenseId: recurringExpenseDocument.id,
      });
      continue;
    }

    const userReference =
      recurringExpenseDocument.ref.parent.parent;

    if (
      userReference == null ||
      userReference.id !== ownerId
    ) {
      logger.warn(
        "Skipped a recurring expense with an invalid owner.",
        {
          ownerId,
          recurringExpenseId: recurringExpenseDocument.id,
        },
      );
      continue;
    }

    const endDateKey = endAt instanceof Timestamp ?
      createMalaysiaDateKey(endAt.toDate()) :
      null;

    let dueDate = nextDueAt.toDate();
    let dueDateKey = createMalaysiaDateKey(dueDate);
    let dueDateChanged = false;
    let scheduleEnded = false;
    let advanceCount = 0;

    if (
      endDateKey != null &&
      dueDateKey > endDateKey
    ) {
      scheduleEnded = true;
    }

    while (
      !scheduleEnded &&
      dueDateKey < todayKey &&
      advanceCount < maximumScheduleAdvances
    ) {
      const followingDueDate = calculateNextDueDate(
        dueDate,
        frequency,
        interval,
      );

      const followingDueDateKey =
        createMalaysiaDateKey(followingDueDate);

      if (
        endDateKey != null &&
        followingDueDateKey > endDateKey
      ) {
        scheduleEnded = true;
        break;
      }

      dueDate = followingDueDate;
      dueDateKey = followingDueDateKey;
      dueDateChanged = true;
      advanceCount += 1;
    }

    if (advanceCount >= maximumScheduleAdvances) {
      logger.error(
        "The recurring schedule exceeded the advance limit.",
        {
          ownerId,
          recurringExpenseId: recurringExpenseDocument.id,
        },
      );
      continue;
    }

    if (scheduleEnded) {
      await recurringExpenseDocument.ref.update({
        active: false,
        updatedAt: FieldValue.serverTimestamp(),
      });

      logger.info("Recurring expense schedule ended.", {
        ownerId,
        recurringExpenseId: recurringExpenseDocument.id,
      });
      continue;
    }

    if (dueDateChanged) {
      await recurringExpenseDocument.ref.update({
        nextDueAt: Timestamp.fromDate(dueDate),
        updatedAt: FieldValue.serverTimestamp(),
      });

      logger.info("Recurring expense due date advanced.", {
        ownerId,
        recurringExpenseId: recurringExpenseDocument.id,
        nextDueAt: dueDateKey,
      });
    }

    const reminderDate = new Date(
      dueDate.getTime() -
      reminderDaysBefore * millisecondsPerDay,
    );

    const reminderDateKey =
      createMalaysiaDateKey(reminderDate);

    if (
      todayKey < reminderDateKey ||
      todayKey > dueDateKey
    ) {
      continue;
    }

    const notificationId =
      `recurring_${recurringExpenseDocument.id}_${dueDateKey}`;

    const notificationReference = userReference
      .collection("userNotifications")
      .doc(notificationId);

    const reminderText = createReminderText(
      title,
      dueDate,
      todayKey,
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
          ownerId,
          type: "recurring_expense_reminder",
          title: reminderText.title,
          message: reminderText.message,
          referenceType: "recurring_expense",
          referenceId: recurringExpenseDocument.id,
          isRead: false,
          createdAt: FieldValue.serverTimestamp(),
        });

        return true;
      },
    );

    if (!notificationCreated) {
      continue;
    }

    try {
      await sendUserPushNotification(ownerId, {
        title: reminderText.title,
        body: reminderText.message,
        data: {
          type: "recurring_expense_reminder",
          referenceType: "recurring_expense",
          referenceId: recurringExpenseDocument.id,
          notificationId,
        },
      });
    } catch (error) {
      logger.error(
        "Recurring expense push delivery failed.",
        {
          ownerId,
          recurringExpenseId: recurringExpenseDocument.id,
          notificationId,
          error,
        },
      );
    }

    logger.info("Recurring expense reminder created.", {
      ownerId,
      recurringExpenseId: recurringExpenseDocument.id,
      notificationId,
    });
  }
}

export const sendRecurringExpenseReminders = onSchedule(
  {
    schedule: "0 9 * * *",
    timeZone: reminderTimeZone,
    region: "asia-southeast1",
    timeoutSeconds: 120,
    memory: "256MiB",
    maxInstances: 1,
  },
  processRecurringExpenseReminders,
);
