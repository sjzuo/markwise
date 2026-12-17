/** CRC-32/ISO-HDLC over UTF-8 bytes, returned as 8 lowercase hex digits. */
export function crc32Hex(text: string): string {
  const bytes = new TextEncoder().encode(text);
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit += 1) {
      crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
    }
  }
  return ((crc ^ 0xffffffff) >>> 0).toString(16).padStart(8, "0");
}

/** CodeMirror positions are UTF-16 code-unit offsets. */
export function fullTextLength(text: string): number {
  return text.length;
}

/** Build the mandatory integrity fields for a content.change payload. */
export function contentChangeIntegrity(text: string): {
  fullTextLength: number;
  crc32: string;
} {
  return {
    fullTextLength: fullTextLength(text),
    crc32: crc32Hex(text),
  };
}
