//
// Templates UnitTests
// Copyright © 2022 SwiftGen
// MIT Licence
//

import PathKit
import Stencil
import StencilSwiftKit
import SwiftGenKit
import TestUtils
import XCTest

final class PlistTests: XCTestCase {
  private enum Contexts {
    static let all = ["empty", "all"]
  }

  // generate variations to test customname generation
  private let inlineVariations: VariationGenerator = { name, context in
    guard name == "all" else { return [(context: context, suffix: "")] }

    return [
      (
        context: context,
        suffix: ""
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["enumName=CustomPlist"]),
        suffix: "-customname"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["forceFileNameEnum"]),
        suffix: "-forceFileNameEnum"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["publicAccess"]),
        suffix: "-publicAccess"
      )
    ]
  }

  func testInlineSwift4() {
    test(
      template: "inline-swift4",
      contextNames: Contexts.all,
      directory: .plist,
      contextVariations: inlineVariations
    )
  }

  func testInlineSwift5() {
    test(
      template: "inline-swift5",
      contextNames: Contexts.all,
      directory: .plist,
      contextVariations: inlineVariations
    )
  }

  // generate variations to test customname generation
  // swiftlint:disable:next closure_body_length
  private let runtimeVariations: VariationGenerator = { name, context in
    guard name == "all" else { return [(context: context, suffix: "")] }

    return [
      (
        context: context,
        suffix: ""
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["bundle=ResourcesBundle.bundle"]),
        suffix: "-customBundle"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["enumName=CustomPlist"]),
        suffix: "-customName"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["forceFileNameEnum"]),
        suffix: "-forceFileNameEnum"
      ),
      (
        context: try StencilContext.enrich(
          context: context,
          parameters: ["lookupFunction=myPlistFinder(path:)"]
        ),
        suffix: "-lookupFunction"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["preservePath"]),
        suffix: "-preservePath"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["publicAccess"]),
        suffix: "-publicAccess"
      )
    ]
  }

  func testRuntimeSwift4() {
    test(
      template: "runtime-swift4",
      contextNames: Contexts.all,
      directory: .plist,
      contextVariations: runtimeVariations
    )
  }

  func testRuntimeSwift5() {
    test(
      template: "runtime-swift5",
      contextNames: Contexts.all,
      directory: .plist,
      contextVariations: runtimeVariations
    )
  }

  func testEscapedStringsInInlineTemplates() throws {
    let dictionary: [String: Any] = [
      "newline": "line1\nline2",
      "crlf": "line1\r\nline2",
      "cr": "line1\rline2",
      "tab": "col1\tcol2",
      "nul": "a\u{0000}b",
      "quote": "say \"hello\"",
      "backslash": "a\\b",
      "escapedNewline": "a\\nb",
      "interpolation": "hello \\(foo)",
      "empty": "",
      "unicode": "héllo 🚀 日本語",
      "nestedArray": ["x\ny", "a\"b", "c\\d"],
      "mixed": ["one\ntwo", 2, true],
      "nestedDict": [
        "key\nline": "val\nline",
        "key\"quote": "val\t\"\\(x)"
      ],
      "arrayOfDicts": [
        ["k": "v1\nv2", "q": "\"quoted\""]
      ]
    ]
    let data = try PropertyListSerialization.data(fromPropertyList: dictionary, format: .binary, options: 0)
    let tempDir = try Path.uniqueTemporary()
    defer { try? tempDir.delete() }
    let tempFile = tempDir + "escaped.plist"
    try tempFile.write(data)

    let parser = try Plist.Parser()
    try parser.parse(path: tempFile, relativeTo: tempDir)
    let context = parser.stencilContext()
    let templatesDir = Path(#filePath).parent().parent().parent() + "Sources/SwiftGenCLI/templates/plist"

    for templateName in ["inline-swift4.stencil", "inline-swift5.stencil"] {
      let templatePath = templatesDir + templateName
      let template = try Template(
        templateString: templatePath.read(),
        environment: stencilSwiftEnvironment(templatePaths: [templatesDir])
      )
      let output = try template.render(context)
      assertEscapedStrings(in: output)
    }
  }

  private func assertEscapedStrings(in output: String, file: StaticString = #file, line: UInt = #line) {
    let expectedLines = [
      #"static let newline: String = "line1\nline2""#,
      #"static let crlf: String = "line1\r\nline2""#,
      #"static let cr: String = "line1\rline2""#,
      #"static let tab: String = "col1\tcol2""#,
      #"static let nul: String = "a\0b""#,
      #"static let quote: String = "say \"hello\"""#,
      #"static let backslash: String = "a\\b""#,
      #"static let escapedNewline: String = "a\\nb""#,
      #"static let interpolation: String = "hello \\(foo)""#,
      #"static let empty: String = """#,
      #"static let unicode: String = "héllo 🚀 日本語""#,
      #"static let nestedArray: [String] = ["x\ny", "a\"b", "c\\d"]"#,
      #"static let mixed: [Any] = ["one\ntwo", 2, true]"#,
      #""key\nline": "val\nline""#,
      #""key\"quote": "val\t\"\\(x)""#,
      #"[["k": "v1\nv2", "q": "\"quoted\""]]"#
    ]
    for expected in expectedLines {
      XCTAssertTrue(output.contains(expected), "Missing \(expected) in:\n\(output)", file: file, line: line)
    }
  }
}
