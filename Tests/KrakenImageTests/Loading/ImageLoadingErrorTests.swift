//
//  Copyright © 2026 Jesús Alfredo Hernández Alarcón. All rights reserved.
//

@testable import KrakenImage
import Foundation
import Testing

struct ImageLoadingErrorTests {
	@Test(arguments: [
		(ImageLoadingError.connectionFailed(.notConnectedToInternet), "There is no internet connection."),
		(.connectionFailed(.timedOut), "The server took too long to answer."),
		(.connectionFailed(.cannotFindHost), "The connection to the server failed."),
		(.unexpectedStatusCode(1404), "The server answered with the error 1404."),
		(.emptyData, "The server sent an empty image."),
		(.invalidImageData, "The image is damaged or has an unknown format."),
		(.tooManyPixels, "The image is too large."),
		(.tooManyBytes, "The image is too large."),
	])
	func `Has a text for users`(error: ImageLoadingError, expected: String) {
		#expect(error.localizedDescription == expected)
	}

	@Test(arguments: [
		(ImageLoadingError.connectionFailed(.notConnectedToInternet), "No hay conexión a internet."),
		(.connectionFailed(.timedOut), "El servidor tardó demasiado en responder."),
		(.connectionFailed(.cannotFindHost), "Falló la conexión con el servidor."),
		(.unexpectedStatusCode(1404), "El servidor respondió con el error 1404."),
		(.emptyData, "El servidor envió una imagen vacía."),
		(.invalidImageData, "La imagen está dañada o tiene un formato desconocido."),
		(.tooManyPixels, "La imagen es demasiado grande."),
		(.tooManyBytes, "La imagen es demasiado grande."),
	])
	func `Has the text in Spanish too`(error: ImageLoadingError, expected: String) {
		var text = error.text
		text.locale = Locale(identifier: "es")

		#expect(String(localized: text) == expected)
	}
}
