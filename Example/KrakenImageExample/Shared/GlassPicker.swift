//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import SwiftUI

struct GlassPicker<Value: Hashable>: View {
	private let title: String
	@Binding private var selection: Value
	private let options: [(value: Value, name: String)]

	init(_ title: String, selection: Binding<Value>, options: [(value: Value, name: String)]) {
		self.title = title
		_selection = selection
		self.options = options
	}

	var body: some View {
		Picker(title, selection: $selection) {
			ForEach(options, id: \.value) { option in
				Text(option.name).tag(option.value)
			}
		}
		.pickerStyle(.segmented)
		.labelsHidden()
		#if os(macOS)
		.fixedSize()
		#else
		.frame(maxWidth: 320)
		#endif
		.padding(6)
		.glassCapsule()
	}
}

#Preview {
	@Previewable @State var selection = 1
	GlassPicker("Number", selection: $selection, options: [(1, "One"), (2, "Two")])
		.padding()
		.oceanTheme()
}
