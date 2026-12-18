export type EditorMetrics = {
  words: number;
  chars: number;
  lines: number;
  readingMinutes: number;
  cursorLine: number;
};

/**
 * Matches v1.1.2: count CJK ideographs/kana/hangul as individual characters,
 * then count remaining Latin/digit tokens with the specified word expression.
 */
export function calculateEditorMetrics(text: string, cursorLine = 1): EditorMetrics {
  const cjkMatches = text.match(/[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]/gu) ?? [];
  const latinWords = text.match(/\b[\w'-]+\b/g) ?? [];
  const words = cjkMatches.length + latinWords.length;
  return {
    words,
    chars: Array.from(text).length,
    lines: text.length === 0 ? 1 : text.split(/\r\n|\r|\n/).length,
    readingMinutes: words === 0 ? 0 : Math.ceil(words / 250),
    cursorLine: Math.max(1, Math.floor(cursorLine)),
  };
}
