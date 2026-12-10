import XCTest
import A2UICore
import BasicCatalog
@testable import Host

final class SurfaceFixtureTests: XCTestCase {
  private func fixtureURL(_ name: String) -> URL {
    URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent() // SurfaceFixtureTests
      .deletingLastPathComponent() // Tests
      .deletingLastPathComponent() // swift
      .deletingLastPathComponent() // repo root
      .appendingPathComponent("fixtures/\(name).json")
  }

  @MainActor
  func testHomeHeroParsesAndResolvesItsText() throws {
    let json = try String(contentsOf: fixtureURL("home-hero"), encoding: .utf8)
    let processor = Host.processor()
    let message = try MessageParser().parse(jsonString: json)
    processor.process(message: message)

    let surface = processor.surfaceGroupModel["home-hero-en"]
    XCTAssertNotNil(surface, "the upstream processor must accept our createSurface")
    let root = surface?.nodeResolver.resolveTree()
    XCTAssertNotNil(root)
    let nodes = [root].compactMap { $0 } + (root?.allChildNodes ?? [])
    let texts = nodes.compactMap { $0.string(for: "text") }
    XCTAssertTrue(texts.contains { $0.contains("AI that finishes the work") }, "resolved text was: \(texts)")
    XCTAssertTrue(nodes.contains { $0.type == "Button" }, "the Button component must survive parsing")
  }

  @MainActor
  func testBookEditionsParses() throws {
    let json = try String(contentsOf: fixtureURL("book-editions"), encoding: .utf8)
    let processor = Host.processor()
    let message = try MessageParser().parse(jsonString: json)
    processor.process(message: message)
    let surface = processor.surfaceGroupModel["book-editions-en"]
    XCTAssertNotNil(surface)
    XCTAssertNotNil(surface?.nodeResolver.resolveTree())
  }
}
