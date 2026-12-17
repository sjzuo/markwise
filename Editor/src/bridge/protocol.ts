export type BridgeMessageType = "request" | "response" | "event";

export type BridgeEnvelope<TPayload extends Record<string, unknown> = Record<string, unknown>> = {
  v: 1;
  type: BridgeMessageType;
  id?: string;
  channel: string;
  ts: number;
  payload?: TPayload;
  error?: {
    code: string;
    message: string;
    detail?: Record<string, unknown>;
  };
};

export const BRIDGE_PROTOCOL_VERSION = 1 as const;
export const MAX_BRIDGE_PAYLOAD_BYTES = 2 * 1024 * 1024;
export const DEFAULT_BRIDGE_TIMEOUT_MS = 3000;
export const DOCUMENT_LOAD_TIMEOUT_MS = 8000;
export const BRIDGE_CHANNEL_PATTERN = /^[a-z]+(?:\.[a-zA-Z]+)+$/;
export const BRIDGE_REQUEST_ID_PATTERN = /^[0-9a-f]{16}$/;

export function serializedPayloadSize(payload: Record<string, unknown>): number {
  return new TextEncoder().encode(JSON.stringify(payload)).byteLength;
}

export function createRequestID(): string {
  const bytes = new Uint8Array(8);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, value => value.toString(16).padStart(2, "0")).join("");
}


/** Content-change integrity metadata shared by Web and Native. */
export type ContentChangeIntegrity = {
  fullTextLength: number;
  crc32: string;
};
