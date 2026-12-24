// This callable function validates and creates temporary group participants.

import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore, Timestamp} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

if (getApps().length === 0) {
  initializeApp();
}

interface CreateGroupGuestRequest {
  groupId: string;
  displayName: string;
}

const maximumGroupParticipants = 25;

/**
 * Validates guest creation data.
 *
 * @param {unknown} value Callable request data.
 * @return {CreateGroupGuestRequest} Validated guest data.
 */
function validateRequest(value: unknown): CreateGroupGuestRequest {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Valid guest information is required.",
    );
  }

  const data = value as Record<string, unknown>;
  const groupId = data.groupId;
  const displayName = data.displayName;

  if (
    typeof groupId !== "string" ||
    groupId.trim().length === 0 ||
    groupId.length > 128
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid group ID is required.",
    );
  }

  if (
    typeof displayName !== "string" ||
    displayName.trim().length === 0 ||
    displayName.trim().length > 100
  ) {
    throw new HttpsError(
      "invalid-argument",
      "The guest name must contain between 1 and 100 characters.",
    );
  }

  return {
    groupId: groupId.trim(),
    displayName: displayName.trim(),
  };
}

export const createGroupGuest = onCall(
  {
    region: "asia-southeast1",
    timeoutSeconds: 20,
    memory: "256MiB",
    maxInstances: 10,
  },
  async (request) => {
    if (request.auth === undefined) {
      throw new HttpsError(
        "unauthenticated",
        "You must be signed in to add a guest.",
      );
    }

    const data = validateRequest(request.data);
    const userId = request.auth.uid;
    const firestore = getFirestore();
    const groupReference = firestore
      .collection("groups")
      .doc(data.groupId);
    const memberReference = groupReference
      .collection("members")
      .doc(userId);
    const guestReference = groupReference
      .collection("guests")
      .doc();
    const activeMembersQuery = groupReference
      .collection("members")
      .where("status", "==", "active");
    const activeGuestsQuery = groupReference
      .collection("guests")
      .where("active", "==", true);

    await firestore.runTransaction(async (transaction) => {
      const [
        groupDocument,
        memberDocument,
        activeMembersSnapshot,
        activeGuestsSnapshot,
      ] = await Promise.all([
        transaction.get(groupReference),
        transaction.get(memberReference),
        transaction.get(activeMembersQuery),
        transaction.get(activeGuestsQuery),
      ]);

      if (!groupDocument.exists) {
        throw new HttpsError(
          "not-found",
          "The group could not be found.",
        );
      }

      if (groupDocument.data()?.status !== "active") {
        throw new HttpsError(
          "failed-precondition",
          "Guests cannot be added to an archived group.",
        );
      }

      if (
        !memberDocument.exists ||
        memberDocument.data()?.status !== "active"
      ) {
        throw new HttpsError(
          "permission-denied",
          "Only an active group member can add a guest.",
        );
      }

      const participantCount =
        activeMembersSnapshot.size + activeGuestsSnapshot.size;

      if (participantCount >= maximumGroupParticipants) {
        throw new HttpsError(
          "resource-exhausted",
          "The group has reached its maximum of 25 participants.",
        );
      }

      const timestamp = Timestamp.now();

      transaction.create(guestReference, {
        guestId: guestReference.id,
        groupId: data.groupId,
        displayName: data.displayName,
        createdBy: userId,
        active: true,
        linkedUserId: null,
        linkedAt: null,
        createdAt: timestamp,
        updatedAt: timestamp,
      });
    });

    return {guestId: guestReference.id};
  },
);
