import SwiftUI
import WebKit

struct PreviewRoot: View {
    let result: Result<Attachment, Attachment.Failure>
    let close: () -> Void

    var body: some View {
        switch result {
        case .success(let file):
            Reader(file: file, close: close).id(file.id)
        case .failure(let error):
            ContentUnavailableView {
                Label("无法打开文件", systemImage: "doc.badge.ellipsis")
            } description: {
                Text(error.rawValue)
            } actions: {
                Button("关闭", action: close)
            }
        }
    }
}

struct Reader: View {
    @StateObject private var browser: Browser
    @State private var fullscreen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let close: () -> Void

    init(file: Attachment, close: @escaping () -> Void) {
        _browser = StateObject(wrappedValue: Browser(file: file))
        self.close = close
    }

    private var showing: Bool { !fullscreen && !browser.hidden }

    var body: some View {
        Page(browser: browser)
            .padding(.vertical, showing ? 64 : 0)
            .overlay(alignment: .top) {
                VStack(spacing: 6) {
                    if fullscreen {
                        HStack {
                            Spacer()
                            control("退出全屏", "arrow.down.right.and.arrow.up.left") {
                                fullscreen = false
                                browser.hidden = false
                            }.glassBar()
                        }
                    } else if showing {
                        header.transition(.move(edge: .top).combined(with: .opacity))
                    }
                    if let text = browser.notice {
                        HStack {
                            Text(text).font(.footnote)
                            control("忽略提示", "xmark") { browser.notice = nil }
                        }.padding(.leading, 15).glassBar()
                    }
                }.padding(.horizontal, 12).padding(.top, 6)
            }
            .overlay(alignment: .bottom) {
                if showing {
                    footer.padding(.bottom, 6).transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: showing)
            .sheet(item: $browser.link) { Website(link: $0).ignoresSafeArea() }
            .onDisappear { browser.stop() }
    }

    private var header: some View {
        HStack(spacing: 4) {
            control("关闭", "xmark", close)
            Text(browser.file.url.lastPathComponent)
                .font(.subheadline.weight(.semibold)).lineLimit(1).truncationMode(.middle)
                .frame(maxWidth: .infinity)
            if browser.loading { ProgressView().controlSize(.small) }
            control("全屏", "arrow.up.left.and.arrow.down.right") { fullscreen = true }
        }.glassBar()
    }

    private var footer: some View {
        HStack(spacing: 0) {
            control("后退", "chevron.left") { browser.web.goBack() }.disabled(!browser.back)
            Spacer(minLength: 0)
            control("前进", "chevron.right") { browser.web.goForward() }.disabled(!browser.forward)
            Spacer(minLength: 0)
            control("刷新", "arrow.clockwise") {
                browser.notice = nil
                browser.web.reload()
            }.disabled(browser.loading)
            Spacer(minLength: 0)
            control("搜索", "magnifyingglass") {
                browser.web.findInteraction?.presentFindNavigator(showingReplace: false)
            }
            Spacer(minLength: 0)
            ShareLink(item: browser.file.url) {
                Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44)
            }.accessibilityLabel("分享")
        }
        .font(.system(size: 19))
        .padding(.horizontal, 8).padding(.vertical, 3)
        .frame(maxWidth: 430).glassBar().padding(.horizontal, 22)
    }

    private func control(_ title: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 19)).frame(width: 44, height: 44).contentShape(Circle())
        }.accessibilityLabel(Text(title)).accessibilityIdentifier(title)
    }
}

private extension View {
    func glassBar() -> some View {
        tint(.primary)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().stroke(.quaternary, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.11), radius: 9, y: 3)
    }
}
