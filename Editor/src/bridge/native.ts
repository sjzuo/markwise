import {
  BRIDGE_CHANNEL_PATTERN,
  DEFAULT_BRIDGE_TIMEOUT_MS,
  MAX_BRIDGE_PAYLOAD_BYTES,
  createRequestID,
  serializedPayloadSize,
  type BridgeEnvelope,
} from "./protocol.ts";

export type BridgeErrorCode =
  | "BAD_REQUEST"
  | "UNKNOWN_CHANNEL"
  | "NOT_READY"
  | "TIMEOUT"
  | "CONFLICT"
  | "IO_ERROR"
  | "PAYLOAD_TOO_LARGE"
  | "INTERNAL"
  | "NATIVE_UNAVAILABLE";

export class NativeBridgeError extends Error {
  readonly code: BridgeErrorCode | string;

  constructor(code: BridgeErrorCode | string, message = code) {
    super(message);
    this.name = "NativeBridgeError";
    this.code = code;
  }
}

export type NativeReply = { ok: true; contentRevision?: number };
type WebKitBridgeHandler = {
  postMessage(message: BridgeEnvelope): Promise<NativeReply>;
};

function getNativeHandler(): WebKitBridgeHandler | undefined {
  return (window as any).webkit?.messageHandlers?.bridge as
    | WebKitBridgeHandler
    | undefined;
}

/** Web -> Native request through WKScriptMessageHandlerWithReply. */
export async function requestNative<T = NativeReply>(
  channel: string,
  payload: Record<string, unknown>,
  timeout = DEFAULT_BRIDGE_TIMEOUT_MS,
): Promise<T> {
  if (!BRIDGE_CHANNEL_PATTERN.test(channel)) {
    throw new NativeBridgeError("BAD_REQUEST", "Invalid bridge channel");
  }
  if (!Number.isFinite(timeout) || timeout <= 0) {
    throw new NativeBridgeError("BAD_REQUEST", "Invalid bridge timeout");
  }

  let payloadBytes: number;
  try {
    payloadBytes = serializedPayloadSize(payload);
  } catch {
    throw new NativeBridgeError("BAD_REQUEST", "Payload is not JSON serializable");
  }
  if (payloadBytes > MAX_BRIDGE_PAYLOAD_BYTES) {
    throw new NativeBridgeError("PAYLOAD_TOO_LARGE");
  }

  const handler = getNativeHandler();
  if (!handler) throw new NativeBridgeError("NATIVE_UNAVAILABLE");

  const envelope: BridgeEnvelope = {
    v: 1,
    type: "request",
    id: createRequestID(),
    channel,
    ts: Date.now(),
    payload,
  };

  let timer = 0;
  try {
    const reply = await Promise.race([
      handler.postMessage(envelope),
      new Promise<never>((_, reject) => {
        timer = window.setTimeout(
          () => reject(new NativeBridgeError("TIMEOUT")),
          timeout,
        );
      }),
    ]);

    if (!reply || reply.ok !== true) {
      throw new NativeBridgeError("INTERNAL", "Native request was not acknowledged");
    }
    return reply as T;
  } catch (error) {
    if (error instanceof NativeBridgeError) throw error;
    const message = error instanceof Error ? error.message : "Native bridge failed";
    const knownCode = [
      "BAD_REQUEST", "UNKNOWN_CHANNEL", "NOT_READY", "TIMEOUT",
      "CONFLICT", "IO_ERROR", "PAYLOAD_TOO_LARGE", "INTERNAL",
    ].find(code => message.includes(code));
    throw new NativeBridgeError(knownCode ?? "INTERNAL", message);
  } finally {
    if (timer) window.clearTimeout(timer);
  }
}

/** Web -> Native one-way event. The transport still acknowledges receipt. */
export async function sendNativeEvent(
  channel: string,
  payload: Record<string, unknown> = {},
): Promise<NativeReply> {
  if (!BRIDGE_CHANNEL_PATTERN.test(channel)) {
    throw new NativeBridgeError("BAD_REQUEST", "Invalid bridge channel");
  }
  let payloadBytes: number;
  try {
    payloadBytes = serializedPayloadSize(payload);
  } catch {
    throw new NativeBridgeError("BAD_REQUEST", "Payload is not JSON serializable");
  }
  if (payloadBytes > MAX_BRIDGE_PAYLOAD_BYTES) {
    throw new NativeBridgeError("PAYLOAD_TOO_LARGE");
  }
  const handler = getNativeHandler();
  if (!handler) throw new NativeBridgeError("NATIVE_UNAVAILABLE");

  const envelope: BridgeEnvelope = {
    v: 1,
    type: "event",
    channel,
    ts: Date.now(),
    payload,
  };
  const reply = await handler.postMessage(envelope);
  if (!reply || reply.ok !== true) {
    throw new NativeBridgeError("INTERNAL", "Native event was not acknowledged");
  }
  return reply;
}
