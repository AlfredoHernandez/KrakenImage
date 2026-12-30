//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct CodeCard: View {
	let code: String
	@State private var copyCount = 0
	@State private var isCopied = false

	var body: some View {
		VStack(spacing: 0) {
			HStack {
				Text("Swift")
					.font(.footnote)
					.foregroundStyle(Color.secondaryText)
				Spacer()
				Button(isCopied ? "Copied" : "Copy Code", systemImage: isCopied ? "checkmark" : "doc.on.doc", action: copy)
					.labelStyle(.iconOnly)
					.contentTransition(.symbolEffect(.replace))
					.glassButton()
					.buttonBorderShape(.circle)
					.help("Copy Code")
			}
			.padding(.leading, 20)
			.padding([.top, .trailing], 10)
			ScrollView(.horizontal) {
				Text(verbatim: code)
					.font(.callout.monospaced())
					.textSelection(.enabled)
					.fixedSize()
					.padding(.horizontal, 20)
					.padding(.top, 8)
					.padding(.bottom, 20)
			}
			.scrollIndicators(.hidden)
		}
		.background(Color.card, in: .rect(cornerRadius: 20))
		.clipShape(.rect(cornerRadius: 20))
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
		.oceanTheme()
}
