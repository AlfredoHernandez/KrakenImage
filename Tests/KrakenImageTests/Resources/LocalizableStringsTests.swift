//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

struct LocalizableStringsTests {
	@Test
	func `Every English text has a Spanish translation`() throws {
		let english = try strings(for: "en")
		let spanish = try strings(for: "es")

		#expect(!english.isEmpty)
		#expect(spanish.keys.sorted() == english.keys.sorted())
		for (key, text) in spanish {
			#expect(!text.isEmpty && text != english[key], "\(key) is not translated")
		}
	}

	private func strings(for language: String) throws -> [String: String] {
		let url = try #require(Bundle.module.url(
			forResource: "Localizable",
			withExtension: "strings",
			subdirectory: nil,
			localization: language,
		))
		return try #require(NSDictionary(contentsOf: url) as? [String: String])
	}
}
