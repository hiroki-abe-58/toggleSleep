import Foundation
import Testing
@testable import ToggleSleep

struct L10nTests {
    private static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources")

    /// Every language that ships, found on disk so a new one is checked without listing it here.
    static let languages = (try? FileManager.default.contentsOfDirectory(atPath: resources.path))?
        .filter { $0.hasSuffix(".lproj") }
        .map { String($0.dropLast(".lproj".count)) }
        .sorted() ?? []

    private static func table(_ language: String) throws -> [String: String] {
        let file = resources.appendingPathComponent("\(language).lproj/Localizable.strings")
        return try #require(NSDictionary(contentsOf: file) as? [String: String])
    }

    /// The format specifiers in `text`, e.g. ["%1$@", "%2$ld"], in an order that ignores
    /// where a translation puts them.
    private static func placeholders(in text: String) throws -> [String] {
        let pattern = try NSRegularExpression(pattern: #"%(\d+\$)?(@|ld)"#)
        let range = NSRange(text.startIndex..., in: text)
        return pattern.matches(in: text, range: range)
            .compactMap { Range($0.range, in: text).map { String(text[$0]) } }
            .sorted()
    }

    @Test func shipsTheDocumentedLanguages() {
        #expect(Self.languages == ["en", "ja", "ko", "zh-Hans"])
    }

    @Test(arguments: languages)
    func hasExactlyTheKeysUsedInCode(language: String) throws {
        let keys = Set(try Self.table(language).keys)
        #expect(keys == Set(L10n.allCases.map(\.rawValue)))
    }

    @Test(arguments: languages)
    func keepsThePlaceholdersOfTheEnglishText(language: String) throws {
        let translated = try Self.table(language)
        for (key, english) in try Self.table("en") {
            let expected = try Self.placeholders(in: english)
            let actual = try Self.placeholders(in: translated[key] ?? "")
            #expect(actual == expected, "\(language): \(key)")
        }
    }
}
