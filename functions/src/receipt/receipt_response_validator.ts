// This validator checks and normalises receipt details returned by Gemini.

import {isExpenseCategoryId} from "../category/expense_categories";
import {
  GeminiReceiptResponse,
  ReceiptDraftResult,
  ReceiptLineItemResult,
} from "./receipt_types";

/**
 * Returns safe text from an unknown value.
 *
 * @param {unknown} value Untrusted value.
 * @param {number} maximumLength Maximum accepted text length.
 * @return {string} Safe trimmed text.
 */
function toSafeText(
  value: unknown,
  maximumLength: number,
): string {
  if (typeof value !== "string") {
    return "";
  }

  return value.trim().slice(0, maximumLength);
}

/**
 * Returns a non-negative integer or zero.
 *
 * @param {unknown} value Untrusted numeric value.
 * @return {number} Safe non-negative integer.
 */
function toNonNegativeInteger(value: unknown): number {
  if (
    typeof value !== "number" ||
    !Number.isInteger(value) ||
    value < 0
  ) {
    return 0;
  }

  return value;
}

/**
 * Returns a positive integer or zero.
 *
 * @param {unknown} value Untrusted quantity value.
 * @return {number} Safe quantity.
 */
function toPositiveInteger(value: unknown): number {
  const integer = toNonNegativeInteger(value);

  return integer > 0 ? integer : 0;
}

/**
 * Returns a supported category or the fallback expense category.
 *
 * @param {unknown} value Untrusted category value.
 * @return {string} Supported expense category ID.
 */
function toExpenseCategory(value: unknown): string {
  return isExpenseCategoryId(value) ?
    value :
    "expense_other";
}

/**
 * Validates a date represented as YYYY-MM-DD.
 *
 * @param {unknown} value Untrusted date value.
 * @return {string|null} Valid date or null.
 */
function toDateString(value: unknown): string | null {
  if (
    typeof value !== "string" ||
    !/^\d{4}-\d{2}-\d{2}$/.test(value)
  ) {
    return null;
  }

  const parts = value.split("-").map(Number);
  const year = parts[0];
  const month = parts[1];
  const day = parts[2];

  const date = new Date(Date.UTC(year, month - 1, day));

  const isValid =
    date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day;

  return isValid ? value : null;
}

/**
 * Converts one untrusted Gemini line item into an editable item.
 *
 * @param {unknown} value Untrusted line-item value.
 * @return {ReceiptLineItemResult|null} Safe line item or null.
 */
function toReceiptLineItem(
  value: unknown,
): ReceiptLineItemResult | null {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    return null;
  }

  const item = value as Record<string, unknown>;

  return {
    name: toSafeText(item.name, 100),
    quantity: toPositiveInteger(item.quantity),
    unitAmountMinor: toNonNegativeInteger(item.unitAmountMinor),
    subtotalMinor: toNonNegativeInteger(item.subtotalMinor),
    categoryId: toExpenseCategory(item.categoryId),
    aiSuggested: true,
  };
}

/**
 * Parses and normalises Gemini's structured receipt response.
 *
 * @param {string} responseText Gemini JSON response.
 * @return {ReceiptDraftResult} Editable receipt draft.
 */
export function validateGeminiReceiptResponse(
  responseText: string,
): ReceiptDraftResult {
  let parsedValue: unknown;

  try {
    parsedValue = JSON.parse(responseText);
  } catch {
    throw new Error("Gemini returned invalid receipt JSON.");
  }

  if (
    typeof parsedValue !== "object" ||
    parsedValue === null ||
    Array.isArray(parsedValue)
  ) {
    throw new Error("Gemini returned an invalid receipt response.");
  }

  const response = parsedValue as unknown as GeminiReceiptResponse;

  const rawLineItems = Array.isArray(response.lineItems) ?
    response.lineItems.slice(0, 100) :
    [];

  const lineItems = rawLineItems
    .map(toReceiptLineItem)
    .filter(
      (item): item is ReceiptLineItemResult => item !== null,
    );

  return {
    merchantName: toSafeText(response.merchantName, 100),
    transactionDate: toDateString(response.transactionDate),
    lineItems,
    subtotalMinor: toNonNegativeInteger(response.subtotalMinor),
    discountMinor: toNonNegativeInteger(response.discountMinor),
    taxMinor: toNonNegativeInteger(response.taxMinor),
    serviceChargeMinor: toNonNegativeInteger(
      response.serviceChargeMinor,
    ),
    totalMinor: toNonNegativeInteger(response.totalMinor),
    currency: "MYR",
    categoryId: toExpenseCategory(response.categoryId),
    aiAssisted: true,
  };
}
