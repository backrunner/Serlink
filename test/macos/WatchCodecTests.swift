import CoreImage
import CryptoKit
import XCTest

final class WatchCodecTests: XCTestCase {
  func testInvitationSurvivesRenderingAndDecoding() throws {
    let detector = try XCTUnwrap(CIDetector(
      ofType: CIDetectorTypeQRCode, context: nil,
      options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
    for size in [192, 360, 820] {
      let text = "serlink-watch:1:" + String(repeating: "aB_6-Z8", count: size / 7)
      let png = try XCTUnwrap(WatchCodec.invitationPNG(text))
      let image = try XCTUnwrap(CIImage(data: png))
      let qr = try XCTUnwrap(detector.features(in: image).first as? CIQRCodeFeature)
      XCTAssertEqual(qr.messageString, text)
    }
    XCTAssertNil(WatchCodec.invitationPNG("https://example.org/"))
    XCTAssertNil(WatchCodec.invitationPNG("serlink-watch:1:" + String(repeating: "x", count: 1400)))
  }

  func testRawPhoneSignaturesVerifyOnlyForPairedKeyAndExactBytes() throws {
    // Ephemeral software keys exercise the same CryptoKit wire formats.
    let signer = P256.Signing.PrivateKey()
    let key = signer.publicKey.x963Representation
    let other = P256.Signing.PrivateKey().publicKey.x963Representation
    let message = Data("serlink-watch-action/v1\n核对任务".utf8)
    let proof = try signer.signature(for: message)
    let raw = proof.rawRepresentation
    XCTAssertTrue(WatchCodec.verify(message: message, publicKey: key, signature: raw))
    XCTAssertFalse(WatchCodec.verify(message: message + Data([0]), publicKey: key, signature: raw))
    XCTAssertFalse(WatchCodec.verify(message: message, publicKey: other, signature: raw))
    XCTAssertFalse(WatchCodec.verify(message: message, publicKey: key, signature: proof.derRepresentation))
    XCTAssertFalse(WatchCodec.verify(message: message, publicKey: key, signature: raw.dropLast()))
    let large = Data(repeating: 1, count: 16385)
    let tooLong = try signer.signature(for: large).rawRepresentation
    XCTAssertFalse(WatchCodec.verify(message: large, publicKey: key, signature: tooLong))
  }
}
