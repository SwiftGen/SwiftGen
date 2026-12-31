//
// SwiftGenKit UnitTests
// Copyright © 2022 SwiftGen
// MIT Licence
//

import PathKit
@testable import SwiftGenKit
import TestUtils
import XCTest

final class FilesTests: XCTestCase {
  func testEmpty() throws {
    let parser = try Files.Parser()

    let result = parser.stencilContext()
    XCTDiffContexts(result, expected: "empty", sub: .files)
  }

  func testDefaults() throws {
    let parser = try Files.Parser()
    try parser.searchAndParse(path: Fixtures.resourceDirectory(sub: .files))

    let result = parser.stencilContext()
    XCTDiffContexts(result, expected: "defaults", sub: .files)
  }

  func testMp4s() throws {
    let parser = try Files.Parser()
    try parser.searchAndParse(path: Fixtures.resourceDirectory(sub: .files), filter: try Filter(pattern: ".mp4"))

    let result = parser.stencilContext()
    XCTDiffContexts(result, expected: "mp4s", sub: .files)
  }

  // MARK: - Custom options

  func testUnknownOption() throws {
    do {
      _ = try Files.Parser(options: ["SomeOptionThatDoesntExist": "foo"])
      XCTFail("Parser successfully created with an invalid option")
    } catch ParserOptionList.Error.unknownOption(let key, _) {
      // That's the expected exception we want to happen
      XCTAssertEqual(key, "SomeOptionThatDoesntExist", "Failed for unexpected option \(key)")
    } catch let error {
      XCTFail("Unexpected error occured: \(error)")
    }
  }

  // MARK: - Deterministic sorting

  func testDeterministicSortingForCaseVariantEntries() throws {
    let tempDir = try Path.uniqueTemporary()
    defer { try? tempDir.delete() }

    let dirA = tempDir + "a"
    let dirB = tempDir + "b"
    let groupUpper = tempDir + "g1" + "Assets"
    let groupLower = tempDir + "g2" + "assets"
    try (dirA + "Sub").mkpath()
    try (dirB + "sub").mkpath()
    try groupUpper.mkpath()
    try groupLower.mkpath()

    let fileInputs: [(path: Path, relativeTo: Path)] = [
      (dirA + "Doc", dirA),
      (dirA + "Doc.json", dirA),
      (dirA + "Doc.txt", dirA),
      (dirA + "File.txt", dirA),
      (dirB + "file.txt", dirB),
      (dirA + "Sub" + "item.txt", dirA),
      (dirB + "sub" + "item.txt", dirB),
      (groupUpper + "one.txt", groupUpper),
      (groupLower + "two.txt", groupLower)
    ]

    for input in fileInputs {
      try input.path.write("x")
    }

    let expectedGroupNames = ["Assets", "assets", "Files"]
    let expectedRootFiles = ["Doc:", "Doc:json", "Doc:txt", "File:txt", "file:txt"]
    let expectedDirNames = ["Sub", "sub"]

    for _ in 0..<10 {
      for orderedInputs in [fileInputs, fileInputs.reversed()] {
        let parser = try Files.Parser()
        for input in orderedInputs {
          if input.relativeTo == groupUpper || input.relativeTo == groupLower {
            try parser.parse(path: input.path, relativeTo: input.relativeTo)
          } else {
            let file = try Files.File(path: input.path, relativeTo: input.relativeTo)
            parser.files["Files", default: []].append(file)
          }
        }

        let context = parser.stencilContext()
        let groups = try XCTUnwrap(context["groups"] as? [[String: Any]])
        XCTAssertEqual(groups.compactMap { $0["name"] as? String }, expectedGroupNames)

        let filesGroup = try XCTUnwrap(groups.first { $0["name"] as? String == "Files" })
        let files = try XCTUnwrap(filesGroup["files"] as? [[String: Any]])
        let fileKeys = files.map { "\($0["name"] as? String ?? ""):\($0["ext"] as? String ?? "")" }
        XCTAssertEqual(fileKeys, expectedRootFiles)

        let directories = try XCTUnwrap(filesGroup["directories"] as? [[String: Any]])
        XCTAssertEqual(directories.compactMap { $0["name"] as? String }, expectedDirNames)
      }
    }
  }
}
