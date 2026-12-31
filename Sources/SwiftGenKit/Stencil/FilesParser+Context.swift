//
// SwiftGenKit
// Copyright © 2022 SwiftGen
// MIT Licence
//

import Foundation
import PathKit

extension Files.Parser {
  public func stencilContext() -> [String: Any] {
    let groups: [[String: Any]] = files
      .sorted { ($0.key.lowercased(), $0.key) < ($1.key.lowercased(), $1.key) }
      .map { name, files in
        var contents = structure(entries: files, usingMapper: map(file:))
        contents["name"] = name
        return contents
      }

    return ["groups": groups]
  }

  private func map(file: Files.File) -> [String: Any] {
    [
      "name": file.name,
      "ext": file.ext ?? "",
      "path": file.path.joined(separator: Path.separator),
      "mimeType": file.mimeType
    ]
  }

  typealias Mapper = (_ file: Files.File) -> [String: Any]
  private func structure(
    entries: [Files.File],
    atKeyPath keyPath: [String] = [],
    usingMapper mapper: @escaping Mapper
  ) -> [String: Any] {
    var structuredFiles: [String: Any] = [:]
    if let name = keyPath.last {
      structuredFiles["name"] = name
    }

    // Collect the files at this level
    let files = entries
      .filter { $0.path == keyPath }
      .sorted { lhs, rhs in
        let lhsName = (lhs.name.lowercased(), lhs.name)
        let rhsName = (rhs.name.lowercased(), rhs.name)
        if lhsName != rhsName {
          return lhsName < rhsName
        }
        let lhsExt = lhs.ext ?? ""
        let rhsExt = rhs.ext ?? ""
        return (lhsExt.lowercased(), lhsExt) < (rhsExt.lowercased(), rhsExt)
      }
      .map { mapper($0) }

    if !files.isEmpty {
      structuredFiles["files"] = files
    }

    // Collect files deeper in the hierarchy, group them by directory name,
    // sort and structure those files
    let childEntries = entries.filter { $0.path.count > keyPath.count }
    let children = Dictionary(grouping: childEntries) { $0.path[keyPath.count] }
      .sorted { ($0.key.lowercased(), $0.key) < ($1.key.lowercased(), $1.key) }
      .map { name, entries in
        structure(entries: entries, atKeyPath: keyPath + [name], usingMapper: mapper)
      }

    if !children.isEmpty {
      structuredFiles["directories"] = children
    }

    return structuredFiles
  }
}
