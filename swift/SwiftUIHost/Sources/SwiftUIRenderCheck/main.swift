// The decisive render proof, as an executable because the Command Line Tools
// toolchain ships neither XCTest nor Swift Testing. Build/run with the shim:
//   swift run SwiftUIRenderCheck -Xswiftc -load-plugin-library -Xswiftc <shim>/libSwiftUIMacros.dylib -- <repo>/fixtures/home-hero.json
import Foundation
import SwiftUI
import A2UICore
import BasicCatalog
import SwiftUIHost

@main
struct RenderCheck {
  @MainActor
  static func main() {
    do {
      let args = CommandLine.arguments
      let path = args.count > 1 ? args[1] : "fixtures/home-hero.json"
      let json = try String(contentsOfFile: path, encoding: .utf8)
      let processor = MessageProcessor(catalogs: BasicCatalog.allCatalogs)
      processor.process(message: try MessageParser().parse(jsonString: json))
      guard let surface = processor.surfaceGroupModel["home-hero-en"] else {
        print("FAIL surface home-hero-en missing after processing"); exit(1)
      }
      let renderer = ImageRenderer(content: SurfaceHost(surface: surface).frame(width: 600, height: 800))
      renderer.scale = 1
      guard let image = renderer.nsImage,
            let tiff = image.tiffRepresentation,
            let rep = NSBitmapImageRep(data: tiff),
            let png = rep.representation(using: .png, properties: [:]) else {
        print("FAIL A2UISwiftUI did not produce an image"); exit(1)
      }
      guard image.size.width > 0, image.size.height > 0, png.count > 1000 else {
        print("FAIL empty image (\(image.size.width)x\(image.size.height), \(png.count) bytes)"); exit(1)
      }
      let out = "/tmp/home-hero-swiftui.png"
      try png.write(to: URL(fileURLWithPath: out))
      print("PASS rendered home-hero via A2UISwiftUI: \(Int(image.size.width))x\(Int(image.size.height)), \(png.count) bytes -> \(out)")
    } catch {
      print("FAIL \(error)"); exit(1)
    }
  }
}
