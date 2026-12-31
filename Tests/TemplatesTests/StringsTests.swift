//
// Templates UnitTests
// Copyright © 2022 SwiftGen
// MIT Licence
//

import PathKit
import Stencil
import StencilSwiftKit
import SwiftGenCLI
import SwiftGenKit
import TestUtils
import XCTest

final class StringsTests: XCTestCase {
  private enum Contexts {
    static let all = [
      "empty",
      "localizable",
      "multiple",
      "plurals",
      "plurals-same-table",
      "plurals-advanced",
      "plurals-unsupported"
    ]
  }

  // generate variations to test customname generation
  // swiftlint:disable:next closure_body_length
  private let variations: VariationGenerator = { name, context in
    guard name == "localizable" else { return [(context: context, suffix: "")] }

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
        context: try StencilContext.enrich(context: context, parameters: ["enumName=XCTLoc"]),
        suffix: "-customName"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["forceFileNameEnum"]),
        suffix: "-forceFileNameEnum"
      ),
      (
        context: try StencilContext.enrich(
          context: context,
          parameters: ["lookupFunction=XCTLocFunc(forKey:table:fallback:)"]
        ),
        suffix: "-lookupFunction"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["noComments"]),
        suffix: "-noComments"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["publicAccess"]),
        suffix: "-publicAccess"
      )
    ]
  }

  private let variationsObjC: VariationGenerator = { name, context in
    guard name == "localizable" else { return [(context: context, suffix: "")] }

    return [
      (
        context: context,
        suffix: ""
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["bundle=[ResourcesBundle bundle]"]),
        suffix: "-customBundle"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["noComments"]),
        suffix: "-noComments"
      ),
      (
        context: try StencilContext.enrich(context: context, parameters: ["headerName=headerName-from-parameter.h"]),
        suffix: "-headerName"
      )
    ]
  }

  func testFlatSwift4() {
    test(
      template: "flat-swift4",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variations
    )
  }

  func testFlatSwift5() {
    test(
      template: "flat-swift5",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variations
    )
  }

  func testStructuredSwift4() {
    test(
      template: "structured-swift4",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variations
    )
  }

  func testStructuredSwift5() {
    test(
      template: "structured-swift5",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variations
    )
  }

  func testObjectiveCHeader() {
    test(
      template: "objc-h",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variationsObjC,
      outputExtension: "h"
    )
  }

  func testObjectiveCSource() {
    test(
      template: "objc-m",
      contextNames: Contexts.all,
      directory: .strings,
      contextVariations: variationsObjC,
      outputExtension: "m"
    )
  }

  func testBackslashEscapingInTemplates() throws {
    let tempDir = try Path.uniqueTemporary()
    defer { try? tempDir.delete() }

    let stringsFile = tempDir + "Backslashes.strings"
    try stringsFile.write(
      #"""
      "symbols" = "Only: [ \\ ]";
      "with_backslash" = "value with \\ double quotes";
      "literal_newline" = "C:\\new\\readme.txt";
      "escaped_quote" = "escaped \\\"quote\\\"";
      "interpolation" = "literal \\(foo) here";
      "real_newline" = "line1\nline2";
      "real_tab_and_literal_t" = "tab\tand\\tliteral";
      """#
    )

    let parser = try Strings.Parser()
    try parser.searchAndParse(path: stringsFile)
    let context = parser.stencilContext()

    let swiftTemplates = ["flat-swift4", "flat-swift5", "structured-swift4", "structured-swift5"]
    for templateName in swiftTemplates {
      let templatePath = Path.bundledTemplates + "strings" + "\(templateName).stencil"
      let template = try Template.load(from: templatePath, modernSpacing: true)
      let output = try template.render(context)

      XCTAssertTrue(output.contains(#"fallback: "Only: [ \\ ]""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "value with \\ double quotes""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "C:\\new\\readme.txt""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "escaped \\\"quote\\\"""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "literal \\(foo) here""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "line1\nline2""#), templateName)
      XCTAssertTrue(output.contains(#"fallback: "tab\tand\\tliteral""#), templateName)
    }

    let objcPath = Path.bundledTemplates + "strings" + "objc-m.stencil"
    let objcTemplate = try Template.load(from: objcPath, modernSpacing: true)
    let objcOutput = try objcTemplate.render(context)
    XCTAssertTrue(objcOutput.contains(#"@"Only: [ \\ ]""#))
    XCTAssertTrue(objcOutput.contains(#"@"value with \\ double quotes""#))
    XCTAssertTrue(objcOutput.contains(#"@"C:\\new\\readme.txt""#))
    XCTAssertTrue(objcOutput.contains(#"@"escaped \\\"quote\\\"""#))
  }
}
