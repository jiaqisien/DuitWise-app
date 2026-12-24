// These functions create notifications for group expenses, settlements and joins.

import {getApps, initializeApp} from "firebase-admin/app";
import {
  FieldValue,
  getFirestore,
} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {
  sendUserPushNotification,
} from "../notifications/send_user_push_notification";

if (getApps().length === 0) {
  initializeApp();
}

interface GroupNotification {
  ownerId: string;
  notificationId: string;
  type: string;
  title: string;
  message: string;
  referenceType: string;
  referenceId: string;
}

interface GroupReferenceRequest {
  groupId: string;
  expenseId: string;
  settlementId?: string;
}

/**
 * Validates a callable group reference.
 *
 * @param {unknown} value Callable request data.
 * @param {boolean} requireSettlement Whether a settlement ID is required.
 * @return {GroupReferenceRequest} Validated document references.
 */
function validateReferenceRequest(
  value: unknown,
  requireSettlement: boolean,
): GroupReferenceRequest {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new HttpsError(
      "invalid-argument",
      "A valid group expense reference is required.",
    );
  }

  const data = value as Record<string, unknown>;
  const groupId = data.groupId;
  const expenseId = data.expenseId;
  const settlementId = data.settlementId;

  if (
    typeof groupId !== "string" ||
    groupId.length === 0 ||
    typeof expenseId !== "string" ||
    expenseId.length === 0 ||
    (requireSettlement &&
      (typeof settlementId !== "string" || settlementId.length === 0))
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid group expense reference is required.",
    );
  }

  return {
    groupId,
    expenseId,
    settlementId:
      typeof settlementId === "string" ? settlementId : undefined,
  };
}

/**
 * Formats a minor-unit amount for notification text.
 *
 * @param {number} amountMinor Amount in the currency's minor unit.
 * @param {string} currency ISO currency code.
 * @return {string} Display-ready monetary amount.
 */
function formatMoney(amountMinor: number, currency: string): string {
  const amount = (amountMinor / 100).toFixed(2);

  return currency === "MYR" ? `RM ${amount}` : `${currency} ${amount}`;
}

/**
 * Creates one in-app notification and sends its push notification.
 *
 * @param {GroupNotification} notification Notification content.
 * @return {Promise<void>} Completion of the notification operation.
 */
async function createGroupNotification(
  notification: GroupNotification,
): Promise<void> {
  const firestore = getFirestore();
  const notificationReference = firestore
    .collection("users")
    .doc(notification.ownerId)
    .collection("userNotifications")
    .doc(notification.notificationId);

  const notificationCreated = await firestore.runTransaction(
    async (transaction) => {
      const existingNotification = await transaction.get(
        notificationReference,
      );

      if (existingNotification.exists) {
        return false;
      }

      transaction.create(notificationReference, {
        ownerId: notification.ownerId,
        type: notification.type,
        title: notification.title,
        message: notification.message,
        referenceType: notification.referenceType,
        referenceId: notification.referenceId,
        isRead: false,
        createdAt: FieldValue.serverTimestamp(),
      });

      return true;
    },
  );

  if (!notificationCreated) {
    return;
  }

  try {
    await sendUserPushNotification(notification.ownerId, {
      title: notification.title,
      body: notification.message,
      data: {
        ownerId: notification.ownerId,
        type: notification.type,
        referenceType: notification.referenceType,
        referenceId: notification.referenceId,
        notificationId: notification.notificationId,
      },
    });
  } catch (error) {
    logger.error("Group push notification delivery failed.", {
      ownerId: notification.ownerId,
      notificationId: notification.notificationId,
      error,
    });
  }
}

export const notifyGroupExpenseCreated = onCall(
  {
    region: "asia-southeast1",
    timeoutSeconds: 60,
    memory: "256MiB",
    maxInstances: 10,
  },
  async (request) => {
    if (request.auth === undefined) {
      throw new HttpsError(
        "unauthenticated",
        "You must be signed in to send group notifications.",
      );
    }

    const reference = validateReferenceRequest(request.data, false);
    const firestore = getFirestore();
    const groupReference = firestore
      .collection("groups")
      .doc(reference.groupId);
    const expenseReference = groupReference
      .collection("expenses")
      .doc(reference.expenseId);
    const [groupSnapshot, expenseSnapshot, allocationsSnapshot] =
      await Promise.all([
        groupReference.get(),
        expenseReference.get(),
        expenseReference.collection("allocations").get(),
      ]);
    const groupName = groupSnapshot.data()?.name;
    const expense = expenseSnapshot.data();
    const title = expense?.title;
    const currency = expense?.currency;
    const createdBy = expense?.createdBy;

    if (!expenseSnapshot.exists) {
      throw new HttpsError("not-found", "The group expense was not found.");
    }

    if (createdBy !== request.auth.uid) {
      throw new HttpsError(
        "permission-denied",
        "Only the expense creator can send these notifications.",
      );
    }

    if (
      typeof groupName !== "string" ||
      typeof title !== "string" ||
      typeof currency !== "string"
    ) {
      throw new HttpsError(
        "data-loss",
        "The group expense contains invalid notification data.",
      );
    }

    const notifications = allocationsSnapshot.docs.map(
      async (allocationDocument) => {
        const allocation = allocationDocument.data();
        const userId = allocation.userId;
        const shareMinor = allocation.shareMinor;

        if (
          typeof userId !== "string" ||
          userId.length === 0 ||
          userId === request.auth?.uid ||
          typeof shareMinor !== "number" ||
          !Number.isInteger(shareMinor) ||
          shareMinor <= 0
        ) {
          return;
        }

        const memberSnapshot = await groupReference
          .collection("members")
          .doc(userId)
          .get();

        if (memberSnapshot.data()?.status !== "active") {
          return;
        }

        await createGroupNotification({
          ownerId: userId,
          notificationId:
            `group_expense_${reference.groupId}_${reference.expenseId}`,
          type: "group_expense_assigned",
          title: "New group expense",
          message:
            `You were assigned ${formatMoney(shareMinor, currency)} ` +
            `for ${title} in ${groupName}.`,
          referenceType: "group_expense",
          referenceId: `${reference.groupId}/${reference.expenseId}`,
        });
      },
    );

    await Promise.all(notifications);

    return {status: "sent"};
  },
);

export const notifyGroupSettlementCreated = onCall(
  {
    region: "asia-southeast1",
    timeoutSeconds: 60,
    memory: "256MiB",
    maxInstances: 10,
  },
  async (request) => {
    if (request.auth === undefined) {
      throw new HttpsError(
        "unauthenticated",
        "You must be signed in to send group notifications.",
      );
    }

    const reference = validateReferenceRequest(request.data, true);
    const settlementId = reference.settlementId as string;
    const firestore = getFirestore();
    const groupReference = firestore
      .collection("groups")
      .doc(reference.groupId);
    const expenseReference = groupReference
      .collection("expenses")
      .doc(reference.expenseId);
    const settlementReference = expenseReference
      .collection("settlements")
      .doc(settlementId);
    const [groupSnapshot, expenseSnapshot, settlementSnapshot] =
      await Promise.all([
        groupReference.get(),
        expenseReference.get(),
        settlementReference.get(),
      ]);
    const groupName = groupSnapshot.data()?.name;
    const expenseTitle = expenseSnapshot.data()?.title;
    const settlement = settlementSnapshot.data();
    const participantId = settlement?.participantId;
    const recordedBy = settlement?.recordedBy;
    const amountMinor = settlement?.amountMinor;
    const currency = settlement?.currency;

    if (!settlementSnapshot.exists) {
      throw new HttpsError("not-found", "The settlement was not found.");
    }

    if (recordedBy !== request.auth.uid) {
      throw new HttpsError(
        "permission-denied",
        "Only the payment recorder can send this notification.",
      );
    }

    if (
      typeof groupName !== "string" ||
      typeof expenseTitle !== "string" ||
      typeof participantId !== "string" ||
      typeof amountMinor !== "number" ||
      !Number.isInteger(amountMinor) ||
      amountMinor <= 0 ||
      typeof currency !== "string"
    ) {
      throw new HttpsError(
        "data-loss",
        "The settlement contains invalid notification data.",
      );
    }

    const memberSnapshot = await groupReference
      .collection("members")
      .doc(participantId)
      .get();
    let notificationOwnerId: string | undefined;

    if (memberSnapshot.data()?.status === "active") {
      notificationOwnerId = participantId;
    } else {
      const guestSnapshot = await groupReference
        .collection("guests")
        .doc(participantId)
        .get();
      const linkedUserId = guestSnapshot.data()?.linkedUserId;

      if (typeof linkedUserId === "string" && linkedUserId.length > 0) {
        notificationOwnerId = linkedUserId;
      }
    }

    if (
      notificationOwnerId !== undefined &&
      notificationOwnerId !== request.auth.uid
    ) {
      await createGroupNotification({
        ownerId: notificationOwnerId,
        notificationId:
          `group_settlement_${reference.groupId}_${settlementId}`,
        type: "group_settlement_recorded",
        title: "Group payment recorded",
        message:
          `Your ${formatMoney(amountMinor, currency)} payment for ` +
          `${expenseTitle} was recorded in ${groupName}.`,
        referenceType: "group_expense",
        referenceId: `${reference.groupId}/${reference.expenseId}`,
      });
    }

    return {status: "sent"};
  },
);

/**
 * Notifies a group owner after a user accepts an invitation.
 *
 * @param {string} groupId Joined group ID.
 * @param {string} userId Joined user ID.
 * @return {Promise<void>} Completion of the notification operation.
 */
export async function createGroupMemberJoinedNotification(
  groupId: string,
  userId: string,
): Promise<void> {
  const firestore = getFirestore();
  const [groupSnapshot, userSnapshot] = await Promise.all([
    firestore.collection("groups").doc(groupId).get(),
    firestore.collection("users").doc(userId).get(),
  ]);
  const group = groupSnapshot.data();
  const groupOwnerId = group?.ownerId;
  const groupName = group?.name;
  const displayName = userSnapshot.data()?.displayName;

  if (
    typeof groupOwnerId !== "string" ||
    typeof groupName !== "string" ||
    typeof displayName !== "string" ||
    groupOwnerId === userId
  ) {
    logger.warn("A member-joined notification has invalid data.", {
      groupId,
      userId,
    });
    return;
  }

  await createGroupNotification({
    ownerId: groupOwnerId,
    notificationId: `group_member_joined_${groupId}_${userId}`,
    type: "group_member_joined",
    title: "New group member",
    message: `${displayName} joined ${groupName}.`,
    referenceType: "group",
    referenceId: groupId,
  });
}
