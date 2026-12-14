import Foundation
import UniformTypeIdentifiers

// Run from the repository root on macOS against the actual share extension predicate.
let plist = try Data(contentsOf: URL(fileURLWithPath: "Share/Info.plist"))
let info = try PropertyListSerialization.propertyList(from: plist, format: nil) as! NSDictionary
let rule = info.value(forKeyPath: "NSExtension.NSExtensionAttributes.NSExtensionActivationRule") as! String
let spec = try String(contentsOfFile: "project.yml", encoding: .utf8)
precondition(spec.contains("NSExtensionActivationRule: '" + rule + "'"), "project.yml disagrees with Share/Info.plist")
let predicate = NSPredicate(format: rule)

func check(_ groups: [[[String]]], allowed: Bool) {
    let items = groups.map { group in
        ["attachments": group.map { ["registeredTypeIdentifiers": $0] }]
    }
    let result = predicate.evaluate(with: ["extensionItems": items])
    precondition(result == allowed, "Unexpected activation for \(groups)")
}

let html = [UTType.html.identifier]
let zipFile = [UTType.zip.identifier]
let htmlFile = html + [UTType.fileURL.identifier]
check([[html]], allowed: true)
check([[[UTType.fileURL.identifier, UTType.html.identifier]]], allowed: true)
check([], allowed: false)
check([[]], allowed: false)
check([[zipFile]], allowed: false)
check([[[UTType.folder.identifier]]], allowed: false)
check([[[UTType.fileURL.identifier]]], allowed: false)
check([[html, html]], allowed: false)
check([[html, zipFile]], allowed: false)
check([[html], [html]], allowed: false)
check([[html], [zipFile]], allowed: false)
check([[zipFile], [html]], allowed: false)
// Files on iOS 26.0.1 delivered one item with two providers in both cases.
check([[htmlFile, htmlFile]], allowed: false)
check([[zipFile + [UTType.fileURL.identifier], htmlFile]], allowed: false)
check([[htmlFile]], allowed: true)
print("分享扩展激活规则检查通过")
