/** 评论氛围条的文字截断和表情分段，仅用于界面展示。 */
export class PLVLWCommentAtmosphereText {
  static shorten(text: string): string {
    let end = 0
    let points = 0
    while (end < text.length && points < 20) {
      const value = text.charCodeAt(end++)
      if (value >= 0xD800 && value <= 0xDBFF && end < text.length) {
        const low = text.charCodeAt(end)
        if (low >= 0xDC00 && low <= 0xDFFF) { end++ }
      }
      points++
    }
    return text.substring(0, end) + (end < text.length ? '…' : '')
  }

  static splitFaces(text: string): string[] {
    const regex = /\[([^\[\]]{1,5})\]/g
    const parts: string[] = []
    let match: RegExpExecArray | null
    let start = 0
    while ((match = regex.exec(text)) !== null) {
      if (match.index > start) { parts.push(text.substring(start, match.index)) }
      parts.push(match[0])
      start = regex.lastIndex
    }
    if (start < text.length) { parts.push(text.substring(start)) }
    return parts
  }
}
