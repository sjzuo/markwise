import { BRIDGE_CHANNEL_PATTERN, BRIDGE_REQUEST_ID_PATTERN } from "./protocol.ts";

export type NativeMessage = {
  v: 1;
  type: "request" | "event";
  id?: string;
  channel: string;
  ts: number;
  payload?: Record<string, unknown>;
};

export type NativeMessageHandler = (
  payload: Record<string, unknown>,
) => unknown | Promise<unknown>;

export class NativeBridgeRouter {
  private readonly handlers = new Map<string, NativeMessageHandler>();

  on(channel: string, handler: NativeMessageHandler): () => void {
    if (!BRIDGE_CHANNEL_PATTERN.test(channel)) {
      throw new Error("BAD_REQUEST");
    }
    this.handlers.set(channel, handler);
    return () => {
      if (this.handlers.get(channel) === handler) this.handlers.delete(channel);
    };
  }

  async handle(message: NativeMessage): Promise<unknown> {
    if (
      !message ||
      message.v !== 1 ||
      (message.type !== "request" && message.type !== "event") ||
      !BRIDGE_CHANNEL_PATTERN.test(message.channel) ||
      !Number.isSafeInteger(message.ts) ||
      (message.payload !== undefined &&
        (typeof message.payload !== "object" || message.payload === null || Array.isArray(message.payload))) ||
      (message.type === "request" &&
        (!message.id || !BRIDGE_REQUEST_ID_PATTERN.test(message.id))) ||
      (message.type === "event" && message.id !== undefined)
    ) {
      throw new Error("BAD_REQUEST");
    }

    const handler = this.handlers.get(message.channel);
    if (!handler) throw new Error("UNKNOWN_CHANNEL");
    return await handler(message.payload ?? {});
  }
}

declare global {
  interface Window {
    __bridge?: {
      handle: (message: NativeMessage) => Promise<unknown>;
    };
  }
}

export const nativeBridgeRouter = new NativeBridgeRouter();

export function installNativeBridge(): void {
  window.__bridge = {
    handle: (message) => nativeBridgeRouter.handle(message),
  };
}

export function onNativeMessage(
  channel: string,
  handler: NativeMessageHandler,
): () => void {
  return nativeBridgeRouter.on(channel, handler);
}
