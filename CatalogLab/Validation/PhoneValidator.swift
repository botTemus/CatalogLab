import Foundation

enum PhoneValidator {
    static func isValid(_ phone: String) -> Bool {
        // Accept +7 or the domestic prefix 8, with common visual separators.
        // Russian national numbers use the 3, 4, 8 and 9 numbering zones;
        // a structural check cannot prove that a particular number exists.
        let normalized = phone.filter { !" ()-".contains($0) }
        let pattern = #"^(?:\+7|8)[3489][0-9]{9}$"#
        return normalized.range(of: pattern, options: .regularExpression)
            == normalized.startIndex..<normalized.endIndex
    }
}
