//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

import Foundation

struct Photo: Identifiable {
	let id: Int
	let title: String

	/// The size is in pixels.
	func url(width: Int, height: Int) -> URL? {
		URL(string: "https://picsum.photos/id/\(id)/\(width)/\(height)")
	}
}

extension Photo {
	static let lake = Photo(id: 128, title: "Lake between mountains")
	static let mountains = Photo(id: 29, title: "Snowy mountains")
	static let canal = Photo(id: 164, title: "Boats on a canal")

	/// The server answers 404 for this photo.
	static let missing = Photo(id: 99999, title: "Missing photo")

	static let samples = [
		Photo(id: 10, title: "Forest by the sea"),
		Photo(id: 11, title: "River in a green valley"),
		Photo(id: 12, title: "Dark rocks on a beach"),
		Photo(id: 13, title: "Beach with small stones"),
		Photo(id: 15, title: "Waterfall between rocks"),
		Photo(id: 16, title: "Calm bay"),
		Photo(id: 17, title: "Path through a meadow"),
		Photo(id: 18, title: "Tall grass"),
		Photo(id: 19, title: "Tree covered in moss"),
		Photo(id: 21, title: "White shoes"),
		Photo(id: 24, title: "Open book"),
		Photo(id: 25, title: "Branches at sunrise"),
		Photo(id: 28, title: "Stream in a forest"),
		mountains,
		Photo(id: 37, title: "Coast with red flowers"),
		Photo(id: 40, title: "Nose of a cat"),
		Photo(id: 41, title: "Drops of water"),
		Photo(id: 42, title: "Coffee on a wooden table"),
		Photo(id: 43, title: "Bridge and city at night"),
		Photo(id: 49, title: "White town with a windmill"),
		Photo(id: 54, title: "Hill under white clouds"),
		Photo(id: 57, title: "Empty city street"),
		Photo(id: 58, title: "Lighthouse"),
		Photo(id: 59, title: "Wooden fence"),
		Photo(id: 76, title: "Green bicycle by a shed"),
		Photo(id: 82, title: "Cherry blossoms"),
		Photo(id: 84, title: "Lights on a bridge"),
		Photo(id: 102, title: "Raspberries"),
		Photo(id: 106, title: "Pink flowers"),
		Photo(id: 107, title: "Wheat field"),
		Photo(id: 108, title: "Palm trees"),
		Photo(id: 110, title: "Meadow at sunset"),
		Photo(id: 124, title: "Red boat on green water"),
		lake,
		Photo(id: 142, title: "Castle"),
		Photo(id: 146, title: "Red tricycle"),
		Photo(id: 152, title: "Purple flowers"),
		Photo(id: 159, title: "Drop on a green leaf"),
		canal,
		Photo(id: 167, title: "Autumn leaves"),
		Photo(id: 179, title: "Waves between rocks"),
		Photo(id: 184, title: "Desert at night"),
		Photo(id: 190, title: "Trail through a forest"),
		Photo(id: 191, title: "Mountain road"),
		Photo(id: 197, title: "Railway tracks"),
	]
}
