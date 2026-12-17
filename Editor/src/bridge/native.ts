type NativeReply = { ok?: boolean; errorCode?: string };
type WebKitBridgeHandler = { postMessage(message: unknown): Promise<NativeReply> };

function getNativeHandler(): WebKitBridgeHandler | undefined {
  return (window as any).webkit?.messageHandlers?.bridge as WebKitBridgeHandler | undefined;
}

/** Web -> Native request; native code owns all system clipboard access. */
export async function requestNative<T = unknown>(
  channel: string,
  payload: Record<string, unknown>,
  timeout = 3000,
): Promise<T> {
  const handler = getNativeHandler();
  if (!handler) throw new Error("NATIVE_UNAVAILABLE");
  const bytes = new TextEncoder().encode(JSON.stringify(payload)).byteLength;
  if (bytes > 2 * 1024 * 1024) throw new Error("PAYLOAD_TOO_LARGE");

  const idBytes = new Uint8Array(8);
  crypto.getRandomValues(idBytes);
  const id = Array.from(idBytes, value => value.toString(16).padStart(2, "0")).join("");
  const envelope = { v: 1, type: "request", id, channel, ts: Date.now(), payload };
  let timer = 0;
  try {
    const reply = await Promise.race([
      handler.postMessage(envelope),
      new Promise<never>((_, reject) => {
        timer = window.setTimeout(() => reject(new Error("TIMEOUT")), timeout);
      }),
    ]);
    if (reply?.errorCode) throw new Error(reply.errorCode);
    if (!reply || reply.ok !== true) throw new Error("NATIVE_REQUEST_FAILED");
    return reply as T;
  } finally {
    window.clearTimeout(timer);
  }
}
