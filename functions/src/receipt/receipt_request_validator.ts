// This validator checks receipt image requests before AI processing.

import {HttpsError} from "firebase-functions/v2/https";

import {ProcessReceiptRequest} from "./receipt_types";

export interface ValidatedReceiptImage {
  imageBytes: Buffer;
  mimeType: "image/jpeg";
}

const maximumImageBytes = 4 * 1024 * 1024;
const maximumBase64Characters = 6 * 1024 * 1024;

/**
 * Validates the receipt image sent by the Flutter application.
 *
 * @param {unknown} value Callable request data.
 * @return {ValidatedReceiptImage} Validated receipt image.
 */
export function validateReceiptRequest(
  value: unknown,
): ValidatedReceiptImage {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    throw new HttpsError(
      "invalid-argument",
      "Valid receipt image data is required.",
    );
  }

  const request = value as Partial<ProcessReceiptRequest>;
  const imageBase64 = request.imageBase64;
  const mimeType = request.mimeType;

  if (
    typeof imageBase64 !== "string" ||
    imageBase64.length === 0
  ) {
    throw new HttpsError(
      "invalid-argument",
      "The receipt image is required.",
    );
  }

  if (imageBase64.length > maximumBase64Characters) {
    throw new HttpsError(
      "invalid-argument",
      "The encoded receipt image is too large.",
    );
  }

  if (mimeType !== "image/jpeg") {
    throw new HttpsError(
      "invalid-argument",
      "Only prepared JPEG receipt images are supported.",
    );
  }

  const isValidBase64 =
    imageBase64.length % 4 === 0 &&
    /^[A-Za-z0-9+/]+={0,2}$/.test(imageBase64);

  if (!isValidBase64) {
    throw new HttpsError(
      "invalid-argument",
      "The receipt image contains invalid encoded data.",
    );
  }

  const imageBytes = Buffer.from(imageBase64, "base64");

  if (
    imageBytes.length === 0 ||
    imageBytes.length > maximumImageBytes
  ) {
    throw new HttpsError(
      "invalid-argument",
      "The prepared receipt image must not exceed 4 MB.",
    );
  }

  const isJpeg =
    imageBytes.length >= 3 &&
    imageBytes[0] === 0xff &&
    imageBytes[1] === 0xd8 &&
    imageBytes[2] === 0xff;

  if (!isJpeg) {
    throw new HttpsError(
      "invalid-argument",
      "The uploaded data is not a valid JPEG image.",
    );
  }

  return {
    imageBytes,
    mimeType,
  };
}
