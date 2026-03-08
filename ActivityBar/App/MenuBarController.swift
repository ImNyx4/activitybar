import AppKit
import SwiftUI
import Combine

final class MenuBarController {
    private var statusItem: NSStatusItem
    private var popover: NSPopover
    let viewModel: SystemViewModel
    private var cancellables = Set<AnyCancellable>()

    init() {
        viewModel = SystemViewModel()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        popover = NSPopover()

        popover.contentSize = NSSize(width: 320, height: 480)
        popover.behavior = .transient
        popover.animates = true

        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        if let button = statusItem.button {
            button.font = font
            button.title = "Activity Bar"
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        popover.contentViewController = NSHostingController(
            rootView: PopoverView(viewModel: viewModel)
        )

        // Update menu bar text whenever any metric changes, using a consistent width
        Publishers.CombineLatest3(
            viewModel.$cpu,
            viewModel.$memory,
            viewModel.$gpu
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _, _, _ in
            guard let self else { return }
            self.updateStatusTitle(font: font)
        }
        .store(in: &cancellables)

        viewModel.start()
    }

    private func updateStatusTitle(font: NSFont) {
        let text = viewModel.currentRotationText()
        guard statusItem.button?.title != text else { return }
        statusItem.button?.title = text

        // Set fixed width to the widest rotation text to prevent jitter
        let allTexts = viewModel.allRotationTexts()
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        let maxWidth = allTexts.map { ($0 as NSString).size(withAttributes: attrs).width }.max() ?? 50
        statusItem.length = maxWidth + 20 // padding
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            popover.performClose(sender)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
