import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

/// Grain monochrome équivalent au filtre SVG du design
/// (`feTurbulence` → désaturation → contraste), généré une fois.
enum NoiseTexture {

    static let image: Image = {
        // 768 px affichés sur 256 pt (échelle 3) : grain fin, comme le design
        let pixels = CGSize(width: 768, height: 768)
        let random = CIFilter.randomGenerator().outputImage ?? CIImage(color: .gray)

        let controls = CIFilter.colorControls()
        controls.inputImage = random
        controls.saturation = 0
        controls.contrast = 2

        let output = (controls.outputImage ?? random).cropped(to: CGRect(origin: .zero, size: pixels))
        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cg = context.createCGImage(output, from: output.extent) else {
            return Image(uiImage: UIImage())
        }
        return Image(uiImage: UIImage(cgImage: cg, scale: 3, orientation: .up))
    }()
}
