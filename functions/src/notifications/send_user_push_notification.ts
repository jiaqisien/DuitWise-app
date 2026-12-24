// This helper sends FCM notifications to a user's registered devices.

import {getFirestore, FieldValue} from "firebase-admin/firestore";
import {getMessaging} from "firebase-admin/messaging";
import {logger} from "firebase-functions";

export interface UserPushNotification {
  title: string;
  body: string;
  data: Record<string, string>;
}

/**
 * Sends a push notification to a user's enabled devices.
 *
 * @param {string} uid ID of the notification owner.
 * @param {UserPushNotification} notification Notification content.
 * @return {Promise<number>} Number of successful deliveries.
 */
export async function sendUserPushNotification(
  uid: string,
  notification: UserPushNotification,
): Promise<number> {
  const firestore = getFirestore();

  const devicesSnapshot = await firestore
    .collection("users")
    .doc(uid)
    .collection("deviceTokens")
    .where("enabled", "==", true)
    .limit(500)
    .get();

  const validDeviceDocuments = devicesSnapshot.docs.filter((document) => {
    const token = document.data().fcmToken;

    return typeof token === "string" && token.length > 0;
  });

  if (validDeviceDocuments.length === 0) {
    logger.info("No enabled device tokens were found.", {
      uid,
    });

    return 0;
  }

  const result = await getMessaging().sendEachForMulticast({
    tokens: validDeviceDocuments.map(
      (document) => document.data().fcmToken as string,
    ),
    notification: {
      title: notification.title,
      body: notification.body,
    },
    data: notification.data,
  });

  const invalidTokenCodes = new Set([
    "messaging/invalid-registration-token",
    "messaging/registration-token-not-registered",
  ]);

  const disableOperations = result.responses.map(
    async (response, index) => {
      if (
        response.success ||
        !response.error ||
        !invalidTokenCodes.has(response.error.code)
      ) {
        return;
      }

      await validDeviceDocuments[index].ref.update({
        enabled: false,
        updatedAt: FieldValue.serverTimestamp(),
      });
    },
  );

  await Promise.all(disableOperations);

  logger.info("User push notification delivery completed.", {
    uid,
    successCount: result.successCount,
    failureCount: result.failureCount,
  });

  return result.successCount;
}
