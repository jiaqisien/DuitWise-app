// This callable function revokes invitations for an authorised group owner.

import {getApps, initializeApp} from "firebase-admin/app";
import {
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

if (getApps().length === 0) {
  initializeApp();
}

interface RevokeGroupInvitationRequest {
  invitationId: string;
}

/**
 * Validates the invitation ID.
 *
 * @param {unknown} value Callable request data.
 * @return {RevokeGroupInvitationRequest} Validated request.
 */
function validateRequest(
  value: unknown,
): RevokeGroupInvitationRequest {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "An invitation ID is required.",
    );
  }

  const data = value as Record<string, unknown>;
  const invitationId = data.invitationId;

  if (
    typeof invitationId !== "string" ||
    invitationId.trim().length === 0 ||
    invitationId.length > 128
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid invitation ID is required.",
    );
  }

  return {
    invitationId: invitationId.trim(),
  };
}

export const revokeGroupInvitation = onCall(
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
        "You must be signed in to revoke an invitation.",
      );
    }

    const data = validateRequest(request.data);
    const ownerId = request.auth.uid;
    const firestore = getFirestore();

    const invitationReference = firestore
      .collection("invitations")
      .doc(data.invitationId);

    await firestore.runTransaction(async (transaction) => {
      const invitationDocument = await transaction.get(
        invitationReference,
      );

      if (!invitationDocument.exists) {
        throw new HttpsError(
          "not-found",
          "The invitation could not be found.",
        );
      }

      const invitation = invitationDocument.data();
      const groupId = invitation?.groupId;

      if (
        typeof groupId !== "string" ||
        groupId.length === 0
      ) {
        throw new HttpsError(
          "data-loss",
          "The invitation contains invalid group information.",
        );
      }

      const groupReference = firestore
        .collection("groups")
        .doc(groupId);

      const ownerMembershipReference = groupReference
        .collection("members")
        .doc(ownerId);

      const [
        groupDocument,
        ownerMembershipDocument,
      ] = await Promise.all([
        transaction.get(groupReference),
        transaction.get(ownerMembershipReference),
      ]);

      const group = groupDocument.data();
      const membership = ownerMembershipDocument.data();

      if (
        !groupDocument.exists ||
        group?.ownerId !== ownerId ||
        invitation?.createdBy !== ownerId ||
        !ownerMembershipDocument.exists ||
        membership?.role !== "owner" ||
        membership?.status !== "active"
      ) {
        throw new HttpsError(
          "permission-denied",
          "Only the group owner can revoke this invitation.",
        );
      }

      if (invitation?.status === "revoked") {
        return;
      }

      transaction.update(invitationReference, {
        status: "revoked",
        updatedAt: Timestamp.now(),
      });
    });

    return {
      invitationId: data.invitationId,
      status: "revoked",
    };
  },
);
