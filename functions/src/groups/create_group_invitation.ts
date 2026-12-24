// This callable function creates reusable invitations for authorised group owners.

import {createHash} from "node:crypto";

import {getApps, initializeApp} from "firebase-admin/app";
import {
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

if (getApps().length === 0) {
  initializeApp();
}

interface CreateGroupInvitationRequest {
  groupId: string;
  validityDays: number;
  maximumUses: number;
  operationKey: string;
}

const invitationAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

/**
 * Validates invitation creation data.
 *
 * @param {unknown} value Callable request data.
 * @return {CreateGroupInvitationRequest} Validated request.
 */
function validateRequest(
  value: unknown,
): CreateGroupInvitationRequest {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Valid invitation settings are required.",
    );
  }

  const data = value as Record<string, unknown>;
  const groupId = data.groupId;
  const validityDays = data.validityDays;
  const maximumUses = data.maximumUses;
  const operationKey = data.operationKey;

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
    typeof validityDays !== "number" ||
    !Number.isInteger(validityDays) ||
    validityDays < 1 ||
    validityDays > 30
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Invitation validity must be between 1 and 30 days.",
    );
  }

  if (
    typeof maximumUses !== "number" ||
    !Number.isInteger(maximumUses) ||
    maximumUses < 1 ||
    maximumUses > 25
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Maximum uses must be between 1 and 25.",
    );
  }

  if (
    typeof operationKey !== "string" ||
    !/^[0-9a-fA-F-]{36}$/.test(operationKey)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "A valid operation key is required.",
    );
  }

  return {
    groupId: groupId.trim(),
    validityDays,
    maximumUses,
    operationKey,
  };
}

/**
 * Creates a stable invitation code from one operation.
 *
 * @param {string} operationKey Unique operation key.
 * @param {string} ownerId Group owner identifier.
 * @param {string} groupId Group identifier.
 * @return {string} Human-readable invitation code.
 */
function createInvitationCode(
  operationKey: string,
  ownerId: string,
  groupId: string,
): string {
  const digest = createHash("sha256")
    .update(`${operationKey}:${ownerId}:${groupId}`)
    .digest();

  let value = "";

  for (let index = 0; index < 8; index++) {
    value +=
      invitationAlphabet[
        digest[index] % invitationAlphabet.length
      ];
  }

  return `${value.substring(0, 4)}-${value.substring(4)}`;
}

/**
 * Creates a SHA-256 representation of an invitation code.
 *
 * @param {string} code Plain invitation code.
 * @return {string} Invitation code hash.
 */
function hashInvitationCode(code: string): string {
  return createHash("sha256")
    .update(code)
    .digest("hex");
}

export const createGroupInvitation = onCall(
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
        "You must be signed in to create an invitation.",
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

    const operationReference = firestore
      .collection("operationKeys")
      .doc(data.operationKey);

    const newInvitationReference = firestore
      .collection("invitations")
      .doc();

    const invitationCode = createInvitationCode(
      data.operationKey,
      ownerId,
      data.groupId,
    );

    const codeHash = hashInvitationCode(
      invitationCode,
    );

    const newExpiresAt = Timestamp.fromMillis(
      Date.now() +
        data.validityDays * 24 * 60 * 60 * 1000,
    );

    const result = await firestore.runTransaction(
      async (transaction) => {
        const [
          groupDocument,
          ownerMembershipDocument,
          operationDocument,
        ] = await Promise.all([
          transaction.get(groupReference),
          transaction.get(ownerMembershipReference),
          transaction.get(operationReference),
        ]);

        const group = groupDocument.data();
        const membership =
          ownerMembershipDocument.data();

        if (
          !groupDocument.exists ||
          group?.ownerId !== ownerId ||
          group?.status !== "active" ||
          !ownerMembershipDocument.exists ||
          membership?.role !== "owner" ||
          membership?.status !== "active"
        ) {
          throw new HttpsError(
            "permission-denied",
            "Only the active group owner can create invitations.",
          );
        }

        if (operationDocument.exists) {
          const operation = operationDocument.data();

          if (
            operation?.ownerId !== ownerId ||
            operation?.operationType !==
              "group_invitation_creation" ||
            typeof operation?.resultReference !== "string"
          ) {
            throw new HttpsError(
              "already-exists",
              "The operation key is already in use.",
            );
          }

          const existingInvitationReference =
            firestore.doc(operation.resultReference);

          const existingInvitationDocument =
            await transaction.get(
              existingInvitationReference,
            );

          if (!existingInvitationDocument.exists) {
            throw new HttpsError(
              "data-loss",
              "The previous invitation result is missing.",
            );
          }

          const existingInvitation =
            existingInvitationDocument.data();

          if (
            existingInvitation?.groupId !== data.groupId ||
            !(existingInvitation?.expiresAt instanceof Timestamp)
          ) {
            throw new HttpsError(
              "data-loss",
              "The previous invitation result is invalid.",
            );
          }

          return {
            invitationId:
              existingInvitationDocument.id,
            expiresAt: existingInvitation.expiresAt,
            maximumUses:
              existingInvitation.maximumUses as number,
          };
        }

        const timestamp = Timestamp.now();

        transaction.set(newInvitationReference, {
          invitationId: newInvitationReference.id,
          groupId: data.groupId,
          createdBy: ownerId,
          codeHash,
          codeHint: invitationCode.substring(
            invitationCode.length - 4,
          ),
          status: "active",
          expiresAt: newExpiresAt,
          maximumUses: data.maximumUses,
          useCount: 0,
          createdAt: timestamp,
          updatedAt: timestamp,
        });

        transaction.set(operationReference, {
          operationKey: data.operationKey,
          ownerId,
          operationType: "group_invitation_creation",
          resultReference:
            newInvitationReference.path,
          createdAt: timestamp,
        });

        return {
          invitationId: newInvitationReference.id,
          expiresAt: newExpiresAt,
          maximumUses: data.maximumUses,
        };
      },
    );

    return {
      invitationId: result.invitationId,
      groupId: data.groupId,
      code: invitationCode,
      expiresAt:
        result.expiresAt.toDate().toISOString(),
      maximumUses: result.maximumUses,
    };
  },
);
