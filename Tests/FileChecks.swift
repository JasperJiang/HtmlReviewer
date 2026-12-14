import Foundation

@main
struct FileChecks {
    static func main() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        for name in ["报告.html", "报告.htm", "报告.HTML", "报告.zip", "空文件.htm"] {
            let source = dir.appendingPathComponent(name)
            let data = Data((name == "空文件.htm" ? "" : "<b>你好</b>").utf8)
            try data.write(to: source)
            switch Attachment.read(source) {
            case .success(let copy):
                let cloned = try Data(contentsOf: copy.url)
                precondition(!data.isEmpty && !name.hasSuffix(".zip") && copy.url.lastPathComponent == name && cloned == data)
                copy.discard()
                precondition(!fm.fileExists(atPath: copy.url.path))
                let original = try Data(contentsOf: source)
                precondition(original == data)
            case .failure(.format): precondition(name.hasSuffix(".zip"))
            case .failure(.empty): precondition(data.isEmpty)
            default: fatalError(name)
            }
            print("通过", name)
        }
    }
}
