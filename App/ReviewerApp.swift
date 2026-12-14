import SwiftUI

@main
struct ReviewerApp: App {
    init() { Attachment.purge() }

    var body: some Scene {
        WindowGroup { Landing() }
    }
}

struct Landing: View {
    @State private var result: Result<Attachment, Attachment.Failure>?
    @State private var work: Task<Void, Never>?

    var body: some View {
        Group {
            if let result {
                PreviewRoot(result: result) { self.result = nil }
            } else if work != nil {
                VStack {
                    ProgressView()
                    Button("关闭") { work?.cancel(); work = nil }
                }
            } else {
                VStack(spacing: 18) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 44)).foregroundStyle(.white)
                        .frame(width: 88, height: 88)
                        .background(.blue.gradient, in: RoundedRectangle(cornerRadius: 23))
                        .shadow(color: .blue.opacity(0.2), radius: 12, y: 6)
                    Text("HTML Reviewer").font(.title.bold())
                    Text("在微信或邮件中打开 HTML 附件，点「分享」或「用其他应用打开」，选择 HTML Reviewer。")
                        .foregroundStyle(.secondary).lineSpacing(5)
                        .frame(maxWidth: 288).multilineTextAlignment(.center)
                }.padding()
            }
        }
        .onOpenURL(perform: open)
        #if DEBUG && targetEnvironment(simulator)
        .onAppear {
            if let name = ProcessInfo.processInfo.environment["REVIEW_SAMPLE"],
               let url = Bundle.main.url(forResource: name, withExtension: nil) { open(url) }
        }
        #endif
    }

    private func open(_ url: URL) {
        work?.cancel()
        result = nil
        work = Task {
            let value = await Task.detached { Attachment.read(url) }.value
            if Task.isCancelled {
                if case let .success(file) = value { file.discard() }
                return
            }
            result = value
            work = nil
        }
    }
}

#Preview { Landing() }
