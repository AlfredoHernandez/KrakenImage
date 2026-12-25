//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct CodeCard: View {
	let code: String
	@State private var copyCount = 0
	@State private var isCopied = false

	var body: some View {
		ScrollView(.horizontal) {
			Text(verbatim: code)
				.font(.callout.monospaced())
				.textSelection(.enabled)
				.fixedSize()
				.padding(20)
				.padding(.trailing, 44)
		}
		.scrollIndicators(.hidden)
		.background(.fill.quaternary, in: .rect(cornerRadius: 20))
		.clipShape(.rect(cornerRadius: 20))
		.overlay(alignment: .topTrailing) {
			Button(isCopied ? "Copied" : "Copy Code", systemImage: isCopied ? "checkmark" : "doc.on.doc", action: copy)
				.labelStyle(.iconOnly)
				.contentTransition(.symbolEffect(.replace))
				.glassButton()
				.buttonBorderShape(.circle)
				.help("Copy Code")
				.padding(10)
		}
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
