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

final class YamlTests: XCTestCase {
  private enum Contexts {
    static let all = ["empty", "all"]
  }

  // generate variations to test customname generation
  private let variations: VariationGenerator = { name, context in
    guard name == "all" else { return [(context: context, suffix: "")] }

    return [
      (
        context: context,
        suffix: ""
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["enumName=CustomYAML"]),
        suffix: "-customName"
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
      directory: .yaml,
      contextVariations: variations
    )
  }

  func testInlineSwift5() {
    test(
      template: "inline-swift5",
      contextNames: Contexts.all,
      directory: .yaml,
      contextVariations: variations
    )
  }

  func testEscapedStringsInInlineTemplates() throws {
    let yaml = #"""
    newline: "line1\nline2"
    crlf: "line1\r\nline2"
    cr: "line1\rline2"
    tab: "col1\tcol2"
    nul: "a\0b"
    quote: "say \"hello\""
    backslash: "a\\b"
    escapedNewline: "a\\nb"
    interpolation: "hello \\(foo)"
    empty: ""
    unicode: "héllo 🚀 日本語"
    nestedArray:
      - "x\ny"
      - "a\"b"
      - "c\\d"
    mixed:
      - "one\ntwo"
      - 2
      - true
    nestedDict:
      "key\nline": "val\nline"
      "key\"quote": "val\t\"\\(x)"
    arrayOfDicts:
      - k: "v1\nv2"
        q: "\"quoted\""
    """#

    let tempDir = try Path.uniqueTemporary()
    defer { try? tempDir.delete() }
    let dictFile = tempDir + "escaped.yaml"
    try dictFile.write(yaml)

    let parser = try Yaml.Parser()
    try parser.parse(path: dictFile, relativeTo: tempDir)
    let context = parser.stencilContext()
    let templatesDir = Path(#filePath).parent().parent().parent() + "Sources/SwiftGenCLI/templates/yaml"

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

  func testEscapedRootScalarInInlineTemplates() throws {
    let tempDir = try Path.uniqueTemporary()
    defer { try? tempDir.delete() }
    let rootFile = tempDir + "root.yaml"
    try rootFile.write(#""root\nstring\twith \"quote\" and \\slash""#)

    let rootParser = try Yaml.Parser()
    try rootParser.parse(path: rootFile, relativeTo: tempDir)
    let rootContext = rootParser.stencilContext()
    let templatesDir = Path(#filePath).parent().parent().parent() + "Sources/SwiftGenCLI/templates/yaml"

    for templateName in ["inline-swift4.stencil", "inline-swift5.stencil"] {
      let templatePath = templatesDir + templateName
      let template = try Template(
        templateString: templatePath.read(),
        environment: stencilSwiftEnvironment(templatePaths: [templatesDir])
      )
      let rootOutput = try template.render(rootContext)
      XCTAssertTrue(
        rootOutput.contains(#"static let value: String = "root\nstring\twith \"quote\" and \\slash""#),
        rootOutput
      )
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
