import Foundation

struct Attachment: Identifiable, Sendable {
    let url: URL
    var id: URL { url }
    private static let root = FileManager.default.temporaryDirectory.appendingPathComponent("HTMLPreviews")

    static func purge() { try? FileManager.default.removeItem(at: root) }
    func discard() { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

    static func read(_ source: URL, name: String? = nil) -> Result<Self, Failure> {
        let filename = (name as NSString?)?.lastPathComponent ?? source.lastPathComponent
        guard source.isFileURL, ["htm", "html"].contains((filename as NSString).pathExtension.lowercased()) else {
            return .failure(.format)
        }
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let file = Self(url: root.appendingPathComponent(UUID().uuidString).appendingPathComponent(filename))
        do {
            let meta = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
            guard meta.isRegularFile == true, meta.isSymbolicLink != true else { return .failure(.format) }
            guard meta.fileSize != 0 else { return .failure(.empty) }
            try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: file.url)
            return .success(file)
        } catch {
            file.discard()
            return .failure(.unreadable)
        }
    }

    enum Failure: String, Error {
        case format = "请每次分享一个 .html 或 .htm 文件。"
        case empty = "文件为空，请检查原文件后重新分享。"
        case unreadable = "无法读取附件，请下载完整文件后重新分享。"
    }
}
