//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

struct PixelLimits {
	/// An image with more is an error. The largest phone cameras make photos of 200 million.
	var stored = 200_000_000
	/// ImageIO needs about 8 bytes for each stored pixel of a GIF, also to make a small image.
	var storedInGIF = 50_000_000
	/// An image with more gets smaller. 50 million take 200 MB with 8 bits for each color, and a photo of 48 megapixels
	/// keeps every pixel.
	var decoded = 50_000_000
	/// An image with more in each frame shows only the first one. ImageIO reads all of them for each new frame, also to make
	/// a small one.
	var storedInAnimation = 10_000_000
}
