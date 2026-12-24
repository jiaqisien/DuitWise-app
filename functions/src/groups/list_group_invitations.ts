// This callable function retrieves invitations for an authorised group owner.

import {getApps, initializeApp} from "firebase-admin/app";
import {
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

if (getApps().length === 0) {
  initializeApp();
}

interface ListGroupInvitationsRequest {
  groupId: string;
}

/**
 * Validates the requested group ID.
 *
 * @param {unknown} value Callable request data.
 * @return {ListGroupInvitationsRequest} Validated request.
 */
function validateRequest(
  value: unknown,
): ListGroupInvitationsRequest {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A group ID is required.",
    );
  }

  const data = value as Record<string, unknown>;
  const groupId = data.groupId;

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

  return {
    groupId: groupId.trim(),
  };
}

export const listGroupInvitations = onCall(
  {
    region: "asia-southeast1",
    timeoutSeconds: 15,
    memory: "256MiB",
    maxInstances: 10,
  },
  async (request) => {
    if (request.auth === undefined) {
      throw new HttpsError(
        "unauthenticated",
        "You must be signed in to view invitations.",
      );
    }

    const data = validateRequest(request.data);
    const ownerId = request.auth.uid;
    const firestore = getFirestore();

    const groupReference = firestore
      .collection("groups")
      .doc(data.groupId);

    const ownerMembershipReference = groupReference
      .collection("members")
      .doc(ownerId);

    const [
      groupDocument,
      ownerMembershipDocument,
    ] = await Promise.all([
      groupReference.get(),
      ownerMembershipReference.get(),
    ]);

    const group = groupDocument.data();
    const membership = ownerMembershipDocument.data();

    if (
      !groupDocument.exists ||
      group?.ownerId !== ownerId ||
      !ownerMembershipDocument.exists ||
      membership?.role !== "owner" ||
      membership?.status !== "active"
    ) {
      throw new HttpsError(
        "permission-denied",
        "Only the group owner can view invitations.",
      );
    }

    const invitationSnapshot = await firestore
      .collection("invitations")
      .where("groupId", "==", data.groupId)
      .get();

    const now = Date.now();

    const invitations = invitationSnapshot.docs
      .map((document) => {
        const invitation = document.data();
        const expiresAt = invitation.expiresAt;
        const createdAt = invitation.createdAt;

        if (
          invitation.status !== "active" ||
          !(expiresAt instanceof Timestamp) ||
          expiresAt.toMillis() <= now
        ) {
          return null;
        }

        return {
          invitationId: document.id,
          groupId: data.groupId,
          createdBy: invitation.createdBy,
          codeHint:
            typeof invitation.codeHint === "string" ?
              invitation.codeHint :
              "----",
          status: "active",
          expiresAt: expiresAt.toDate().toISOString(),
          maximumUses: invitation.maximumUses,
          useCount: invitation.useCount,
          createdAt:
            createdAt instanceof Timestamp ?
              createdAt.toDate().toISOString() :
              null,
        };
      })
      .filter((invitation) => invitation !== null)
      .sort((first, second) => {
        const firstDate = first?.createdAt ?? "";
        const secondDate = second?.createdAt ?? "";

        return secondDate.localeCompare(firstDate);
      });

    return {
      invitations,
    };
  },
);
