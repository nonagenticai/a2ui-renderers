// The Swift host: the upstream A2UICore processor and Basic Catalog. The
// SwiftUI adapter is a separate, blocked target (see the repo README).
import A2UICore
import BasicCatalog

public enum Host {
  /// A processor loaded with the upstream Basic Catalog for every protocol
  /// version. The fixture is handed to it unchanged.
  @MainActor
  public static func processor() -> MessageProcessor {
    MessageProcessor(catalogs: BasicCatalog.allCatalogs)
  }
}
