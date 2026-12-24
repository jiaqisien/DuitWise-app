// This callable function validates invitations and joins users to groups.

import {createHash} from "node:crypto";

import {getApps, initializeApp} from "firebase-admin/app";
import {
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {logger} from "firebase-functions";

import {
  createGroupMemberJoinedNotification,
} from "./send_group_notifications";

if (getApps().length === 0) {
  initializeApp();
}

interface AcceptGroupInvitationRequest {
  code: string;
}

const defaultMaximumMembers = 25;

/**
 * Normalises and validates an invitation code.
 *
 * @param {unknown} value Callable request data.
 * @return {AcceptGroupInvitationRequest} Validated invitation code.
 */
function validateRequest(
  value: unknown,
): AcceptGroupInvitationRequest {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "An invitation code is required.",
    );
  }

  const data = value as Record<string, unknown>;
  const rawCode = data.code;

  if (typeof rawCode !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "Enter a valid invitation code.",
    );
  }

  const compactCode = rawCode
    .trim()
    .toUpperCase()
    .replace(/[\s-]/g, "");

  if (
    compactCode.length !== 8 ||
    !/^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}$/.test(
      compactCode,
    )
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Enter a valid eight-character invitation code.",
    );
  }

  return {
    code:
      `${compactCode.substring(0, 4)}-` +
      compactCode.substring(4),
  };
}

/**
 * Creates a SHA-256 representation of an invitation code.
 *
 * @param {string} code Normalised invitation code.
 * @return {string} Invitation code hash.
 */
function hashInvitationCode(code: string): string {
  return createHash("sha256")
    .update(code)
    .digest("hex");
}

export const acceptGroupInvitation = onCall(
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
        "You must be signed in to join a group.",
      );
    }

    const data = validateRequest(request.data);
    const userId = request.auth.uid;
    const codeHash = hashInvitationCode(data.code);
    const firestore = getFirestore();

    const invitationQuery = firestore
      .collection("invitations")
      .where("codeHash", "==", codeHash)
      .limit(1);

    const result = await firestore.runTransaction(
      async (transaction) => {
        const invitationSnapshot =
          await transaction.get(invitationQuery);

        if (invitationSnapshot.empty) {
          throw new HttpsError(
            "not-found",
            "The invitation code is invalid.",
          );
        }

        const invitationDocument =
          invitationSnapshot.docs[0];

        const invitation = invitationDocument.data();
        const invitationId = invitationDocument.id;
        const invitationGroupId = invitation.groupId;

        if (
          typeof invitationGroupId !== "string" ||
          invitationGroupId.length === 0
        ) {
          throw new HttpsError(
            "data-loss",
            "The invitation contains invalid group information.",
          );
        }

        const groupReference = firestore
          .collection("groups")
          .doc(invitationGroupId);

        const memberReference = groupReference
          .collection("members")
          .doc(userId);

        const activeMembersQuery = groupReference
          .collection("members")
          .where("status", "==", "active");

        const activeGuestsQuery = groupReference
          .collection("guests")
          .where("active", "==", true);

        const userReference = firestore
          .collection("users")
          .doc(userId);

        const acceptanceReference =
          invitationDocument.ref
            .collection("acceptances")
            .doc(userId);

        const [
          groupDocument,
          memberDocument,
          activeMembersSnapshot,
          activeGuestsSnapshot,
          userDocument,
          acceptanceDocument,
        ] = await Promise.all([
          transaction.get(groupReference),
          transaction.get(memberReference),
          transaction.get(activeMembersQuery),
          transaction.get(activeGuestsQuery),
          transaction.get(userReference),
          transaction.get(acceptanceReference),
        ]);

        if (acceptanceDocument.exists) {
          return {
            groupId: invitationGroupId,
            alreadyMember: true,
          };
        }

        if (
          memberDocument.exists &&
          memberDocument.data()?.status === "active"
        ) {
          return {
            groupId: invitationGroupId,
            alreadyMember: true,
          };
        }

        if (!groupDocument.exists) {
          throw new HttpsError(
            "not-found",
            "The invited group no longer exists.",
          );
        }

        const group = groupDocument.data();

        if (group?.status !== "active") {
          throw new HttpsError(
            "failed-precondition",
            "The invited group is not active.",
          );
        }

        if (
          memberDocument.exists &&
          memberDocument.data()?.status === "removed"
        ) {
          throw new HttpsError(
            "permission-denied",
            "You cannot rejoin this group with this invitation.",
          );
        }

        if (invitation.status !== "active") {
          throw new HttpsError(
            "failed-precondition",
            "The invitation is no longer active.",
          );
        }

        if (!(invitation.expiresAt instanceof Timestamp)) {
          throw new HttpsError(
            "data-loss",
            "The invitation expiry date is invalid.",
          );
        }

        if (invitation.expiresAt.toMillis() <= Date.now()) {
          throw new HttpsError(
            "deadline-exceeded",
            "The invitation has expired.",
          );
        }

        const maximumUses = invitation.maximumUses;
        const useCount = invitation.useCount;

        if (
          typeof maximumUses !== "number" ||
          !Number.isInteger(maximumUses) ||
          typeof useCount !== "number" ||
          !Number.isInteger(useCount)
        ) {
          throw new HttpsError(
            "data-loss",
            "The invitation usage information is invalid.",
          );
        }

        if (useCount >= maximumUses) {
          throw new HttpsError(
            "resource-exhausted",
            "The invitation has reached its maximum number of uses.",
          );
        }

        const maximumMembers =
          typeof group.maximumMembers === "number" &&
          Number.isInteger(group.maximumMembers) ?
            group.maximumMembers :
            defaultMaximumMembers;

        const currentMemberCount =
          activeMembersSnapshot.size;

        const currentParticipantCount =
          currentMemberCount + activeGuestsSnapshot.size;

        if (currentParticipantCount >= maximumMembers) {
          throw new HttpsError(
            "resource-exhausted",
            "The group has reached its maximum of 25 participants.",
          );
        }

        if (!userDocument.exists) {
          throw new HttpsError(
            "failed-precondition",
            "Your user profile could not be found.",
          );
        }

        const displayName =
          userDocument.data()?.displayName;

        if (
          typeof displayName !== "string" ||
          displayName.trim().length === 0
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Your profile requires a display name.",
          );
        }

        const timestamp = Timestamp.now();

        transaction.set(
          memberReference,
          {
            groupId: invitationGroupId,
            userId,
            displayNameSnapshot: displayName.trim(),
            role: "member",
            status: "active",
            joinedAt: timestamp,
          },
          {
            merge: true,
          },
        );

        transaction.set(acceptanceReference, {
          invitationId,
          userId,
          acceptedAt: timestamp,
        });

        transaction.update(invitationDocument.ref, {
          useCount: useCount + 1,
          updatedAt: timestamp,
        });

        transaction.update(groupReference, {
          memberCount: currentMemberCount + 1,
          maximumMembers,
          updatedAt: timestamp,
        });

        return {
          groupId: invitationGroupId,
          alreadyMember: false,
        };
      },
    );

    if (!result.alreadyMember) {
      try {
        await createGroupMemberJoinedNotification(result.groupId, userId);
      } catch (error) {
        logger.error("Member-joined notification creation failed.", {
          groupId: result.groupId,
          userId,
          error,
        });
      }
    }

    return result;
  },
);
