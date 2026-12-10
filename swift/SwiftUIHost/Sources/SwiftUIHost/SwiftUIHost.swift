// The SwiftUI host: the upstream `Surface` view over a processed surface.
import SwiftUI
import A2UICore
import A2UISwiftUI
import BasicCatalogSwiftUI

public struct SurfaceHost: View {
  public let surface: SurfaceViewModel

  public init(surface: SurfaceViewModel) {
    self.surface = surface
  }

  public var body: some View {
    Surface(viewModel: surface, catalogs: BasicCatalogImplementation.allCatalogs)
  }
}
