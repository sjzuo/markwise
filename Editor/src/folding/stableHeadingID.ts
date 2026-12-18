/** Shared heading normalization and stable identity rules (v1.1.2 §2.4). */

export function normalizeHeadingText(text: string): string {
  return text
    .replace(/[*_`~\[\]()]/g, "")
    .replace(/\s+/g, " ")
    .trim()
    .toLowerCase();
}

function rotateLeft(value: number, bits: number): number {
  return (value << bits) | (value >>> (32 - bits));
}

/** Synchronous SHA-1 so heading identities can be rebuilt inside CM6 transactions. */
function sha1Hex(value: string): string {
  const source = new TextEncoder().encode(value);
  const bitLength = source.length * 8;
  const paddedLength = Math.ceil((source.length + 9) / 64) * 64;
  const bytes = new Uint8Array(paddedLength);
  bytes.set(source);
  bytes[source.length] = 0x80;

  const view = new DataView(bytes.buffer);
  view.setUint32(paddedLength - 8, Math.floor(bitLength / 0x100000000), false);
  view.setUint32(paddedLength - 4, bitLength >>> 0, false);

  let h0 = 0x67452301;
  let h1 = 0xefcdab89;
  let h2 = 0x98badcfe;
  let h3 = 0x10325476;
  let h4 = 0xc3d2e1f0;
  const words = new Uint32Array(80);

  for (let offset = 0; offset < paddedLength; offset += 64) {
    for (let index = 0; index < 16; index += 1) {
      words[index] = view.getUint32(offset + index * 4, false);
    }
    for (let index = 16; index < 80; index += 1) {
      words[index] = rotateLeft(
        words[index - 3] ^ words[index - 8] ^ words[index - 14] ^ words[index - 16],
        1,
      );
    }

    let a = h0;
    let b = h1;
    let c = h2;
    let d = h3;
    let e = h4;

    for (let index = 0; index < 80; index += 1) {
      let f: number;
      let k: number;
      if (index < 20) {
        f = (b & c) | (~b & d);
        k = 0x5a827999;
      } else if (index < 40) {
        f = b ^ c ^ d;
        k = 0x6ed9eba1;
      } else if (index < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8f1bbcdc;
      } else {
        f = b ^ c ^ d;
        k = 0xca62c1d6;
      }

      const temp = (rotateLeft(a, 5) + f + e + k + words[index]) >>> 0;
      e = d;
      d = c;
      c = rotateLeft(b, 30) >>> 0;
      b = a;
      a = temp;
    }

    h0 = (h0 + a) >>> 0;
    h1 = (h1 + b) >>> 0;
    h2 = (h2 + c) >>> 0;
    h3 = (h3 + d) >>> 0;
    h4 = (h4 + e) >>> 0;
  }

  return [h0, h1, h2, h3, h4]
    .map(part => part.toString(16).padStart(8, "0"))
    .join("");
}

/** Twelve-character SHA-1 prefix; the level is deliberately excluded. */
export function stableHeadingID(text: string, occurrenceIndex: number): string {
  return sha1Hex(`${normalizeHeadingText(text)}#${occurrenceIndex}`).slice(0, 12);
}

/** Assigns occurrence indexes across the entire document, not per heading level. */
export function buildHeadingStableIDs(
  headings: readonly { text: string; level: number }[],
): Array<{ stableID: string; level: number; text: string }> {
  const occurrences = new Map<string, number>();
  return headings.map(heading => {
    const normalized = normalizeHeadingText(heading.text);
    const occurrenceIndex = occurrences.get(normalized) ?? 0;
    occurrences.set(normalized, occurrenceIndex + 1);
    return {
      stableID: stableHeadingID(heading.text, occurrenceIndex),
      level: heading.level,
      text: heading.text,
    };
  });
}
