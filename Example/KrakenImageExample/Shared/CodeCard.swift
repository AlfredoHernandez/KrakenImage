//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct CodeCard: View {
	let code: String
	@State private var copyCount = 0
	@State private var isCopied = false

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			HStack {
				Text("Code")
					.font(.headline)
				Spacer()
				Button(isCopied ? "Copied" : "Copy", systemImage: isCopied ? "checkmark" : "doc.on.doc") {
					copy()
				}
				.glassButton()
			}
			.padding()
			Divider()
			ScrollView(.horizontal) {
				Text(verbatim: code)
					.font(.callout.monospaced())
					.textSelection(.enabled)
					.fixedSize()
					.padding()
			}
		}
		.background(.background.opacity(0.6), in: .rect(cornerRadius: 16))
		.task(id: copyCount) {
			guard isCopied else { return }
			try? await Task.sleep(for: .seconds(2))
			if !Task.isCancelled {
				isCopied = false
			}
		}
	}

	private func copy() {
		#if os(macOS)
		NSPasteboard.general.clearContents()
		NSPasteboard.general.setString(code, forType: .string)
		#else
		UIPasteboard.general.string = code
		#endif
		isCopied = true
		copyCount += 1
	}
}

#Preview {
	CodeCard(code: "RemoteImage(url: url)\n\t.frame(height: 200)")
		.padding()
}
