//
//  MenuBarController.swift
//  Caffeine
//
//  Created by Dominic Rodemer on 11.11.25.
//

import Cocoa
import Combine
import OSLog
import Sparkle
import SwiftUI

@MainActor
class MenuBarController: NSObject {
    private var statusItem: NSStatusItem?
    private var viewModel: CaffeineViewModel
    private var preferencesWindow: NSWindow?
    private var isPreparingMenu = false
    private var powerObserver: PowerSettingsObserver?
    private var refreshGeneration = 0
    private var pendingStop = false
    private var changingSystemSleep = false
    private var pendingPress: Task<Void, Never>?
    private let logger = Logger(subsystem: "net.domzilla.caffeine", category: "MenuBarInput")
    private var cancellables = Set<AnyCancellable>()
    private let updaterController: SPUStandardUpdaterController

    init(updaterController: SPUStandardUpdaterController) {
        self.updaterController = updaterController
        self.viewModel = CaffeineViewModel()
        super.init()
        self.setupMenuBar()
        self.setupObservers()

        Task { await self.refreshSystemSleep() }
    }

    func cleanup() {
        self.refreshGeneration += 1
        self.powerObserver?.stop()
        self.pendingPress?.cancel()
        self.viewModel.deactivate()
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
        }
    }

    private func setupMenuBar() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        guard let button = statusItem?.button else { return }

        // Set up button actions (icon will be set after observers are configured)
        button.action = #selector(self.statusItemClicked(_:))
        button.target = self
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        button.pressureConfiguration = NSPressureConfiguration(pressureBehavior: .primaryDeepClick)
        if #unavailable(macOS 27) {
            let forceClick = ForceClickGestureRecognizer(target: self, action: #selector(changeSystemSleep(_:)))
            forceClick.pressureConfiguration = NSPressureConfiguration(pressureBehavior: .primaryDeepClick)
            forceClick.delaysPrimaryMouseButtonEvents = true
            button.addGestureRecognizer(forceClick)
        }

        button.setAccessibilityLabel("Caffeine")
        button.setAccessibilityIdentifier("MenuBarController.statusItem.button")
    }

    private func setupObservers() {
        self.powerObserver = PowerSettingsObserver { [weak self] in
            Task { await self?.refreshSystemSleep() }
        }
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in
                Task { @MainActor in await self?.refreshSystemSleep() }
            }
            .store(in: &self.cancellables)

        self.viewModel.onSessionEnd = { [weak self] in
            guard let self else { return }
            if self.changingSystemSleep {
                self.pendingStop = true
            } else {
                self.transition(to: .off, interactive: false)
            }
        }
        self.viewModel.$mode
            .sink { [weak self] mode in self?.updateIcon(for: mode) }
            .store(in: &self.cancellables)

        self.viewModel.$showPreferences
            .sink { [weak self] show in
                if show {
                    self?.showPreferencesWindow()
                }
            }
            .store(in: &self.cancellables)
    }

    private func refreshSystemSleep() async {
        guard !self.changingSystemSleep else { return }
        self.refreshGeneration += 1
        let generation = self.refreshGeneration
        let disabled = await Task.detached { SystemSleep.isDisabled() }.value
        guard let disabled, generation == self.refreshGeneration else { return }
        self.viewModel.apply(self.viewModel.mode.syncingSystemSleep(disabled: disabled), restoring: true)
    }

    private func updateIcon(for mode: CaffeineMode) {
        guard let button = self.statusItem?.button else { return }
        let image = NSImage(named: NSImage.Name(mode.imageName))
        if mode.blocksSystemSleep {
            button.image = image.map { Self.coloredCup($0) }
            let description = String(localized: "System sleep is disabled. Force click or Option-click to allow it. On macOS 27 or later, you can also hold for 0.4 seconds.", table: "SystemSleep")
            button.toolTip = description
            button.setAccessibilityValue(description)
            return
        }
        button.image = image
        button.toolTip = nil

        if mode.isActive {
            button.setAccessibilityValue(NSLocalizedString(
                "Active, sleep prevented",
                tableName: "Accessibility",
                comment: "Accessibility value announced when Caffeine is preventing sleep"
            ))
        } else {
            button.setAccessibilityValue(NSLocalizedString(
                "Inactive, sleep allowed",
                tableName: "Accessibility",
                comment: "Accessibility value announced when Caffeine is not preventing sleep"
            ))
        }
    }

    /// Only the filled cup in combined mode receives a color gradient.
    /// The shared template asset must stay unchanged for normal menu bar use.
    private static func coloredCup(_ template: NSImage) -> NSImage {
        let image = NSImage(size: template.size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            template.draw(in: rect)
            context.setBlendMode(.sourceIn)
            NSGradient(starting: .systemOrange, ending: .systemRed)?.draw(in: rect, angle: -90)
            context.endTransparencyLayer()
            return true
        }
        image.isTemplate = false
        return image
    }

    @objc
    private func statusItemClicked(_ button: NSStatusBarButton) {
        guard self.pendingPress == nil, !self.isPreparingMenu, !self.changingSystemSleep else { return }
        let event = NSApp.currentEvent
        let buttons = NSEvent.pressedMouseButtons
        let modifiers = NSEvent.modifierFlags.union(event?.modifierFlags ?? [])
        if event?.type == .rightMouseUp || buttons & 2 != 0 || modifiers.contains(.control) {
            self.isPreparingMenu = true
            Task {
                await self.refreshSystemSleep()
                self.isPreparingMenu = false
                self.showContextMenu()
            }
        } else if modifiers.contains(.option) {
            self.logger.info("System sleep requested by Option-click")
            self.transition(to: self.viewModel.mode.afterForceClick)
        } else if #available(macOS 27, *), buttons & 1 != 0 {
            // The physical press may have started in the system menu bar
            // before AppKit delivered the action to this button.
            button.pressureConfiguration?.set()
            button.highlight(true)
            self.pendingPress = Task {
                let action = await StatusItemPress().resolve()
                button.highlight(false)
                self.pendingPress = nil
                self.logger.info("Physical press resolved as \(action.rawValue, privacy: .public)")
                switch action {
                case .click:
                    self.transition(to: self.viewModel.mode.afterClick)
                case .forceClick, .hold:
                    if action == .hold {
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    }
                    self.transition(to: self.viewModel.mode.afterForceClick)
                case .cancelled:
                    break
                }
            }
        } else {
            self.logger.info("Click delivered after release")
            self.transition(to: self.viewModel.mode.afterClick)
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        // Status info (only show if active)
        if self.viewModel.isActive, let timeString = viewModel.formattedTimeRemaining() {
            let infoItem = NSMenuItem(title: timeString, action: nil, keyEquivalent: "")
            infoItem.isEnabled = false
            infoItem.setAccessibilityIdentifier("MenuBarController.statusMenuItem")
            menu.addItem(infoItem)
            menu.addItem(NSMenuItem.separator())
        }

        // Duration options in submenu
        let activateForItem = NSMenuItem(
            title: String(localized: "Activate for", comment: "Menu item with a submenu of activation durations"),
            action: nil,
            keyEquivalent: ""
        )
        activateForItem.setAccessibilityIdentifier("MenuBarController.activateForMenuItem")
        let submenu = NSMenu()

        var durations: [(String, Int)] = [
            (String(localized: "Indefinitely", comment: "Activation duration option"), 0),
            (String(localized: "5 minutes", comment: "Activation duration option"), 5),
            (String(localized: "10 minutes", comment: "Activation duration option"), 10),
            (String(localized: "15 minutes", comment: "Activation duration option"), 15),
            (String(localized: "30 minutes", comment: "Activation duration option"), 30),
            (String(localized: "1 hour", comment: "Activation duration option"), 60),
            (String(localized: "2 hours", comment: "Activation duration option"), 120),
            (String(localized: "5 hours", comment: "Activation duration option"), 300),
        ]

        #if DEBUG
        durations.insert(
            (String(localized: "1 minute", comment: "Activation duration option (debug builds only)"), 1),
            at: 1
        )
        #endif

        for (title, minutes) in durations {
            let item = NSMenuItem(
                title: title,
                action: #selector(activateWithDuration(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.tag = minutes
            item.setAccessibilityLabel(String(
                format: NSLocalizedString(
                    "Activate: %@",
                    tableName: "Accessibility",
                    comment: "Accessibility label for a duration menu item, %@ is the duration"
                ),
                title
            ))
            item.setAccessibilityIdentifier("MenuBarController.durationMenuItem.\(minutes)")
            submenu.addItem(item)
        }

        activateForItem.submenu = submenu
        menu.addItem(activateForItem)

        menu.addItem(NSMenuItem.separator())

        let sleepItem = NSMenuItem(
            title: String(localized: "Disable System Sleep…", table: "SystemSleep"),
            action: #selector(changeSystemSleep(_:)),
            keyEquivalent: ""
        )
        sleepItem.target = self
        sleepItem.state = self.viewModel.mode.blocksSystemSleep ? .on : .off
        sleepItem.setAccessibilityIdentifier("MenuBarController.systemSleepMenuItem")
        menu.addItem(sleepItem)

        let accessItem = NSMenuItem(
            title: String(localized: "Manage Sleep Permission…", table: "SystemSleep"),
            action: #selector(manageSleepPermission(_:)),
            keyEquivalent: ""
        )
        accessItem.target = self
        accessItem.setAccessibilityIdentifier("MenuBarController.sleepPermissionMenuItem")
        menu.addItem(accessItem)
        menu.addItem(NSMenuItem.separator())

        // Preferences
        let prefsItem = NSMenuItem(
            title: String(localized: "Settings…", comment: "Menu item that opens the settings window"),
            action: #selector(showPreferences(_:)),
            keyEquivalent: ","
        )
        prefsItem.target = self
        prefsItem.setAccessibilityIdentifier("MenuBarController.preferencesMenuItem")
        menu.addItem(prefsItem)

        // About
        let aboutItem = NSMenuItem(
            title: String(localized: "About Caffeine", comment: "Menu item that opens the About panel"),
            action: #selector(showAbout(_:)),
            keyEquivalent: ""
        )
        aboutItem.target = self
        aboutItem.setAccessibilityIdentifier("MenuBarController.aboutMenuItem")
        menu.addItem(aboutItem)

        // Update
        let updatesItem = NSMenuItem(
            title: String(
                localized: "Check for Updates…",
                comment: "Menu item that checks for a new version of Caffeine"
            ),
            action: #selector(checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updatesItem.target = self
        updatesItem.setAccessibilityIdentifier("MenuBarController.checkForUpdatesMenuItem")
        menu.addItem(updatesItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(
            title: String(localized: "Quit", comment: "Menu item and button that quit Caffeine"),
            action: #selector(quit(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = self
        quitItem.setAccessibilityIdentifier("MenuBarController.quitMenuItem")
        menu.addItem(quitItem)

        self.statusItem?.menu = menu
        self.statusItem?.button?.performClick(nil)
        self.statusItem?.menu = nil
    }

    @objc
    private func activateWithDuration(_ sender: NSMenuItem) {
        let minutes = sender.tag
        let seconds = minutes > 0 ? TimeInterval(minutes * 60) : 0
        self.viewModel.activate(withTimeout: seconds)
    }

    @objc
    private func changeSystemSleep(_: Any) {
        self.transition(to: self.viewModel.mode.afterForceClick)
    }

    @objc
    private func manageSleepPermission(_: NSMenuItem) {
        guard !self.changingSystemSleep else { return }
        self.changingSystemSleep = true
        Task {
            defer { self.finishChange() }
            await self.requestPermission()
        }
    }

    private func transition(to target: CaffeineMode, interactive: Bool = true) {
        guard !self.changingSystemSleep else { return }
        self.refreshGeneration += 1
        guard self.viewModel.mode.blocksSystemSleep != target.blocksSystemSleep else {
            self.viewModel.apply(target)
            return
        }

        self.changingSystemSleep = true
        Task {
            defer { self.finishChange() }
            let disabled = target.blocksSystemSleep
            var result = await SleepSwitchClient.setDisabled(disabled)
            if result == .needsApproval, interactive {
                guard await self.requestPermission() else { return }
                result = await SleepSwitchClient.setDisabled(disabled)
            }
            if result == .changed {
                self.viewModel.apply(target)
            } else if result == .failed || !interactive {
                self.showSleepError(String(
                    localized: "Could not change the system sleep setting. Check administrator access and try again.",
                    table: "SystemSleep"
                ))
            }
        }
    }

    private func finishChange() {
        self.changingSystemSleep = false
        if self.pendingStop {
            self.pendingStop = false
            self.transition(to: .off, interactive: false)
        }
    }

    @discardableResult
    private func requestPermission() async -> Bool {
        do {
            try await self.managePermission()
            return true
        } catch {
            self.showSleepError(
                String(localized: "Could not open Caffeine Sleep Control.", table: "SystemSleep"),
                details: error.localizedDescription
            )
            return false
        }
    }

    private func managePermission() async throws {
        let helper = Bundle.main.bundleURL.appending(path: "Contents/Helpers/Caffeine Sleep Control.app")
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.allowsRunningApplicationSubstitution = false
        let app = try await NSWorkspace.shared.openApplication(at: helper, configuration: configuration)
        while !app.isTerminated {
            try await Task.sleep(for: .milliseconds(250))
        }
    }

    private func showSleepError(_ message: String, details: String = "") {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = message
        alert.informativeText = details
        alert.runModal()
    }

    @objc
    private func showPreferences(_: Any?) {
        self.showPreferencesWindow()
    }

    @objc
    private func checkForUpdates(_ sender: Any?) {
        self.updaterController.checkForUpdates(sender)
    }

    private func showPreferencesWindow() {
        NSApp.activate(ignoringOtherApps: true)

        if self.preferencesWindow == nil {
            let contentView = PreferencesView(viewModel: viewModel)
            let hostingController = NSHostingController(rootView: contentView)

            let window = NSWindow(contentViewController: hostingController)
            window.title = String(localized: "Welcome to Caffeine", comment: "Title of the settings window")
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 640, height: 420))
            window.center()

            self.preferencesWindow = window
        }

        self.preferencesWindow?.makeKeyAndOrderFront(nil)
    }

    @objc
    private func showAbout(_: Any?) {
        NSApp.activate(ignoringOtherApps: true)

        let credits =
            String(
                localized: "© 2006 Tomas Franzén\n© 2018 Michael Jones\n© 2022 Dominic Rodemer\n\nSource code:\nhttps://github.caffeine-app.net",
                comment: "Credits shown in the About panel"
            )

        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(string: credits),
        ])
    }

    @objc
    private func quit(_: Any?) {
        NSApp.terminate(nil)
    }
}
