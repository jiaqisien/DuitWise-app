export interface ProcessReceiptRequest {
  imageBase64: string;
  mimeType: string;
}

export interface ReceiptLineItemResult {
  name: string;
  quantity: number;
  unitAmountMinor: number;
  subtotalMinor: number;
  categoryId: string;
  aiSuggested: boolean;
}

export interface ReceiptDraftResult {
  merchantName: string;
  transactionDate: string | null;
  lineItems: ReceiptLineItemResult[];
  subtotalMinor: number;
  discountMinor: number;
  taxMinor: number;
  serviceChargeMinor: number;
  totalMinor: number;
  currency: "MYR";
  categoryId: string;
  aiAssisted: boolean;
}

export interface GeminiReceiptLineItem {
  name: unknown;
  quantity: unknown;
  unitAmountMinor: unknown;
  subtotalMinor: unknown;
  categoryId: unknown;
}

export interface GeminiReceiptResponse {
  merchantName: unknown;
  transactionDate: unknown;
  lineItems: unknown;
  subtotalMinor: unknown;
  discountMinor: unknown;
  taxMinor: unknown;
  serviceChargeMinor: unknown;
  totalMinor: unknown;
  categoryId: unknown;
}
