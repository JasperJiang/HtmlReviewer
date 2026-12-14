import SwiftUI
import UniformTypeIdentifiers

final class ShareController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        Attachment.purge()
        view.backgroundColor = .systemBackground
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.center = view.center
        spinner.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(spinner)
        spinner.startAnimating()
        // Files can offer the extension even when the selection violates its activation rule.
        guard let items = extensionContext?.inputItems, items.count == 1,
              let item = items.first as? NSExtensionItem,
              let providers = item.attachments, providers.count == 1,
              let provider = providers.first,
              provider.hasItemConformingToTypeIdentifier(UTType.html.identifier) else {
            presentFile(.failure(.format))
            return
        }
        let name = provider.suggestedName
        provider.loadFileRepresentation(forTypeIdentifier: UTType.html.identifier) { [weak self] url, _ in
            let filename = name.flatMap { ["html","htm"].contains(($0 as NSString).pathExtension.lowercased()) ? $0 : nil }
            let result = url.map { Attachment.read($0, name: filename) } ?? .failure(.unreadable)
            DispatchQueue.main.async { self?.presentFile(result) }
        }
    }

    private func presentFile(_ result: Result<Attachment, Attachment.Failure>) {
        let host = UIHostingController(rootView: PreviewRoot(result: result) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}
