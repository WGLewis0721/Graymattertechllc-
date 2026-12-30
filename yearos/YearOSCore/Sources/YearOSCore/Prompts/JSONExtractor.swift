import Foundation

/// Finds JSON inside free text, such as a model reply wrapped in prose or a
/// Markdown code fence.
public enum JSONExtractor {
    /// The first balanced `{ … }` object in `text`, honoring strings and escapes.
    public static func firstObject(in text: String) -> String? {
        balanced(in: text, open: "{", close: "}")
    }

    /// The first balanced `[ … ]` array in `text`.
    public static func firstArray(in text: String) -> String? {
        balanced(in: text, open: "[", close: "]")
    }

    static func balanced(in text: String, open: Character, close: Character) -> String? {
        let chars = Array(text)
        var start: Int?
        var depth = 0
        var inString = false
        var escaped = false
        for (i, ch) in chars.enumerated() {
            if start == nil {
                if ch == open {
                    start = i
                    depth = 1
                }
                continue
            }
            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    inString = false
                }
                continue
            }
            if ch == "\"" {
                inString = true
            } else if ch == open {
                depth += 1
            } else if ch == close {
                depth -= 1
                if depth == 0, let s = start {
                    return String(chars[s...i])
                }
            }
        }
        return nil
    }
}
