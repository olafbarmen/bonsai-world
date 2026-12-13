//
//  MainWindowMinSizeBridge.swift
//  Bonsai World
//
//  Stops SwiftUI content from expanding the window past the screen
//  (observed: AX resize to height 700 immediately became 1699).
//  Uses contentMaxSize / maxSize. Does not steal NSWindow.delegate.
//  Never rewrites origin while the grower is dragging.
//

import AppKit
import SwiftUI

enum MainWindowFrameHygiene {
    static func clearLegacyAutosavedFrames() {
        let defaults = UserDefaults.standard
        let doomed = defaults.dictionaryRepresentation().keys.filter { key in
            guard key.hasPrefix("NSWindow Frame") || key.hasPrefix("NSSplitView Subview Frames") else {
                return false
            }
            return key.contains("ContentView") && key.contains("AppWindow")
        }
        for key in doomed {
            defaults.removeObject(forKey: key)
        }
        defaults.removeObject(forKey: "NSWindow Frame BonsaiWorldMain")
        defaults.synchronize()
    }
}

struct MainWindowMinSizeBridge: NSViewRepresentable {
    var minWidth: CGFloat = 960
    var minHeight: CGFloat = 560

    func makeNSView(context: Context) -> NSView {
        let view = PassthroughWindowBridgeView()
        context.coordinator.attach(to: view, minWidth: minWidth, minHeight: minHeight)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.attach(to: nsView, minWidth: minWidth, minHeight: minHeight)
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.tearDown()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        private weak var observedWindow: NSWindow?
        private var minWidth: CGFloat = 960
        private var minHeight: CGFloat = 560
        private let screenSlack: CGFloat = 80
        private var lastEnforceAt: TimeInterval = 0
        private var resizeObserver: NSObjectProtocol?
        private var moveObserver: NSObjectProtocol?
        private var screenObserver: NSObjectProtocol?
        private var watchdog: Timer?

        func attach(to view: NSView, minWidth: CGFloat, minHeight: CGFloat) {
            self.minWidth = minWidth
            self.minHeight = minHeight
            DispatchQueue.main.async { [weak self] in
                self?.bind(to: view.window)
            }
        }

        func tearDown() {
            if let resizeObserver {
                NotificationCenter.default.removeObserver(resizeObserver)
            }
            if let moveObserver {
                NotificationCenter.default.removeObserver(moveObserver)
            }
            if let screenObserver {
                NotificationCenter.default.removeObserver(screenObserver)
            }
            watchdog?.invalidate()
            resizeObserver = nil
            moveObserver = nil
            screenObserver = nil
            watchdog = nil
            observedWindow = nil
        }

        private func bind(to window: NSWindow?) {
            guard let window else { return }
            if window.styleMask.contains(.fullScreen) { return }

            if observedWindow !== window {
                tearDown()
                observedWindow = window
                window.setFrameAutosaveName("BonsaiWorldMain")

                resizeObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didResizeNotification,
                    object: window,
                    queue: .main
                ) { [weak self] _ in
                    self?.enforce(on: window)
                }
                moveObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didEndLiveResizeNotification,
                    object: window,
                    queue: .main
                ) { [weak self] _ in
                    self?.enforce(on: window)
                    window.saveFrame(usingName: "BonsaiWorldMain")
                }
                screenObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didChangeScreenNotification,
                    object: window,
                    queue: .main
                ) { [weak self] _ in
                    self?.applySizeLimits(on: window)
                    self?.enforce(on: window)
                }
                // SwiftUI can grow the frame without a clean didResize — re-assert limits.
                watchdog = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                    guard let self, let window = self.observedWindow else { return }
                    self.applySizeLimits(on: window)
                    self.enforce(on: window)
                }
                if let watchdog {
                    RunLoop.main.add(watchdog, forMode: .common)
                }
            }

            applySizeLimits(on: window)
            enforce(on: window)
        }

        private func maxContentHeight(for window: NSWindow) -> CGFloat {
            let visible = (window.screen ?? NSScreen.main)?.visibleFrame.height ?? 900
            return max(minHeight, visible - screenSlack)
        }

        private func maxContentWidth(for window: NSWindow) -> CGFloat {
            let visible = (window.screen ?? NSScreen.main)?.visibleFrame.width ?? 1400
            return max(minWidth, visible - 16)
        }

        private func applySizeLimits(on window: NSWindow) {
            let maxH = maxContentHeight(for: window)
            let maxW = maxContentWidth(for: window)
            let minSize = NSSize(width: minWidth, height: minHeight)
            let maxSize = NSSize(width: maxW, height: maxH)

            if window.minSize != minSize { window.minSize = minSize }
            if window.maxSize != maxSize { window.maxSize = maxSize }
            // contentMaxSize stops SwiftUI from growing the window to the
            // Dashboard’s intrinsic height (~1700pt observed in testing).
            if window.contentMinSize != minSize { window.contentMinSize = minSize }
            if window.contentMaxSize != maxSize { window.contentMaxSize = maxSize }
        }

        /// Clamp oversized SIZE only. Leave origin alone so drag works.
        private func enforce(on window: NSWindow) {
            if window.styleMask.contains(.fullScreen) { return }
            // Skip while the grower is actively resizing — avoid fighting the drag handle.
            if window.inLiveResize { return }

            let now = ProcessInfo.processInfo.systemUptime
            if now - lastEnforceAt < 0.2 { return }
            lastEnforceAt = now

            applySizeLimits(on: window)

            let maxH = maxContentHeight(for: window)
            let maxW = maxContentWidth(for: window)
            var frame = window.frame
            var changed = false

            if frame.height > maxH + 0.5 {
                let top = frame.maxY
                frame.size.height = maxH
                frame.origin.y = top - maxH
                changed = true
            }
            if frame.width > maxW + 0.5 {
                frame.size.width = maxW
                changed = true
            }
            if frame.height < minHeight {
                frame.size.height = minHeight
                changed = true
            }
            if frame.width < minWidth {
                frame.size.width = minWidth
                changed = true
            }

            guard changed else { return }
            window.setFrame(frame, display: true)
        }
    }
}

private final class PassthroughWindowBridgeView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
