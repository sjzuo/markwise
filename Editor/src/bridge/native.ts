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
  constructor(
    readonly code: BridgeErrorCode | string,
    message = code,
  ) {
    super(message);
    this.name = "NativeBridgeError";
  }
}

type NativeReply = { ok?: boolean };
type WebKitBridgeHandler = {
  postMessage(message: BridgeRequestEnvelope): Promise<NativeReply>;
};

type BridgeRequestEnvelope = {
  v: 1;
  type: "request";
  id: string;
  channel: string;
  ts: number;
  payload: Record<string, unknown>;
};

const MAX_PAYLOAD_BYTES = 2 * 1024 * 1024;
const DEFAULT_TIMEOUT_MS = 3000;
const CHANNEL_PATTERN = /^[a-z]+(?:\\.[a-zA-Z]+)+$/;

function getNativeHandler(): WebKitBridgeHandler | undefined {
  return (window as any).webkit?.messageHandlers?.bridge as
    | WebKitBridgeHandler
    | undefined;
}

function makeRequestID(): string {
  const bytes = new Uint8Array(8);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, value => value.toString(16).padStart(2, "0")).join("");
}

/**
 * Web -> Native request.
 *
 * WKScriptMessageHandlerWithReply maps the native reply handler to this
 * Promise. Native owns clipboard and other operating-system capabilities.
 */
export async function requestNative<T = unknown>(
  channel: string,
  payload: Record<string, unknown>,
  timeout = DEFAULT_TIMEOUT_MS,
): Promise<T> {
  if (!CHANNEL_PATTERN.test(channel)) {
    throw new NativeBridgeError("BAD_REQUEST", "Invalid bridge channel");
  }
  if (!Number.isFinite(timeout) || timeout <= 0) {
    throw new NativeBridgeError("BAD_REQUEST", "Invalid bridge timeout");
  }

  const handler = getNativeHandler();
  if (!handler) throw new NativeBridgeError("NATIVE_UNAVAILABLE");

  const envelope: BridgeRequestEnvelope = {
    v: 1,
    type: "request",
    id: makeRequestID(),
    channel,
    ts: Date.now(),
    payload,
  };

  let serialized: string;
  try {
    serialized = JSON.stringify(envelope);
  } catch {
    throw new NativeBridgeError("BAD_REQUEST", "Payload is not JSON serializable");
  }
  if (new TextEncoder().encode(serialized).byteLength > MAX_PAYLOAD_BYTES) {
    throw new NativeBridgeError("PAYLOAD_TOO_LARGE");
  }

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
    return reply as unknown as T;
  } catch (error) {
    if (error instanceof NativeBridgeError) throw error;
    // WebKit rejects the Promise when replyHandler returns a native error code.
    const message = error instanceof Error ? error.message : "Native bridge failed";
    throw new NativeBridgeError(message || "INTERNAL", message);
  } finally {
    window.clearTimeout(timer);
  }
}
