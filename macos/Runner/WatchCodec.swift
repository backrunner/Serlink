import AppKit
import CoreImage
import CryptoKit

/// Native formats shared with the iPhone camera and Secure Enclave signer.
enum WatchCodec {
  static func invitationPNG(_ text: String) -> Data? {
    guard text.hasPrefix("serlink-watch:1:"), text.utf8.count <= 1400,
      let filter = CIFilter(name: "CIQRCodeGenerator")
    else { return nil }
    filter.setValue(Data(text.utf8), forKey: "inputMessage")
    filter.setValue("M", forKey: "inputCorrectionLevel")
    guard let output = filter.outputImage else { return nil }
    // Reserve four modules for the quiet zone even on a dark background.
    let white = CIImage(color: .white).cropped(to: output.extent.insetBy(dx: -4, dy: -4))
    let scaled = output.composited(over: white).transformed(by: CGAffineTransform(scaleX: 8, y: 8))
    guard let cg = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
    return NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])
  }

  static func verify(message: Data, publicKey: Data, signature: Data) -> Bool {
    guard !message.isEmpty, message.count <= 16384,
      publicKey.count == 65, signature.count == 64,
      let key = try? P256.Signing.PublicKey(x963Representation: publicKey),
      let proof = try? P256.Signing.ECDSASignature(rawRepresentation: signature)
    else { return false }
    return key.isValidSignature(proof, for: message)
  }
}
