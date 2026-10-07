import AppKit
import AppSwitcherCore
import AppSwitcherKit

/// Owns one application-only keyboard snapshot per presentation.
@MainActor
final class OverlayController {
    private let provider: RunningAppsProvider
    private let usage: UsageStore
    private let mappingStore: KeyMappingStore
    private let panel: OverlayPanel
    private let quitService = AppQuitService()
    private let quitNotice = QuitNoticePanel()
    private var appCandidates: [Candidate] = []
    private var isActivating = false
    private var isQuitting = false
    private var quitObservationTask: Task<Void, Never>?
    private var pendingMessage: String?
    var onSettings: (() -> Void)?
    var canBeginSwitch: (() -> Bool)?

    init(provider: RunningAppsProvider, usage: UsageStore) {
        self.provider = provider
        self.usage = usage
        let store = KeyMappingStore()
        mappingStore = store
        panel = OverlayPanel(mappingStore: store)
        panel.onKey = { [weak self] key in self?.activate(key) }
        panel.onCancel = { [weak self] restore in self?.dismiss(restore: restore) }
        panel.onSettings = { [weak self] in self?.onSettings?() }
        panel.onQuit = { [weak self] key in self?.quitApplication(at: key) }
        panel.onRemap = { [weak self] from, to, id in self?.remap(from: from, to: to, candidateID: id) ?? false }
        panel.onResetBindings = { [weak self] group in self?.resetBindings(for: group) }
    }

    func toggle() {
        guard !isActivating else { return }
        if panel.isVisible { dismiss(restore: true) }
        else if canBeginSwitch?() ?? true { show() }
    }

    func dismissForSettings() {
        if panel.isVisible { dismiss(restore: false) }
    }

    private func dismiss(restore: Bool) {
        SequenceHotKey.shared.suspended = false
        panel.hide(restorePrevious: restore)
        appCandidates = []
    }

    private func show(message: String? = nil, rememberPrevious: Bool = true) {
        quitNotice.hide()
        SequenceHotKey.shared.suspended = true
        appCandidates = provider.candidates(excluding: Int(ProcessInfo.processInfo.processIdentifier), usage: usage.load())
        let feedback = message ?? pendingMessage
        pendingMessage = nil
        panel.show(keyMap: mapping(appCandidates), message: combinedMessage(feedback, candidates: appCandidates), rememberPrevious: rememberPrevious)
    }

    private func combinedMessage(_ message: String?, candidates: [Candidate]) -> String? {
        var messages = [message].compactMap { $0 }
        if candidates.count > Key.all.count {
            messages.append("当前显示前 38 个应用，共 \(candidates.count) 个。关闭暂不需要的应用可减少目标。")
        }
        return messages.isEmpty ? nil : messages.joined(separator: " ")
    }

    private func mapping(_ candidates: [Candidate]) -> [Key: Candidate] {
        KeyAssigner.assign(AppRanker.rank(candidates), preferredKeys: mappingStore.preferences.preferredKeys)
    }

    private func remap(from source: Key, to destination: Key, candidateID: String) -> Bool {
        guard panel.isVisible, !isActivating,
              panel.keyMap[source]?.id == candidateID else { return false }
        guard let change = KeyRemapping.moving(from: source, to: destination, in: panel.keyMap,
                                               candidates: appCandidates, preferences: mappingStore.preferences) else {
            panel.update(keyMap: panel.keyMap, message: "同一应用有多个实例或目标已变化，暂不能更改键位。")
            return false
        }
        guard mappingStore.save(change.preferences) else {
            panel.update(keyMap: panel.keyMap)
            return false
        }
        let swapped = panel.keyMap[destination] != nil
        panel.update(keyMap: change.map,
                     message: "已\(swapped ? "交换" : "移动到") \(destination.label) · 下次唤醒仍保留", isSuccess: true)
        return true
    }

    private func resetBindings(for group: String?) {
        guard panel.isVisible, !isActivating else { return }
        var next = mappingStore.preferences
        if let group { next.bindings.removeValue(forKey: group) }
        else { next.bindings.removeAll() }
        guard mappingStore.save(next) else {
            panel.update(keyMap: panel.keyMap)
            return
        }
        panel.update(keyMap: mapping(appCandidates), message: "已恢复自动分配", isSuccess: true)
    }

    private func activate(_ key: Key) {
        guard !isActivating, !isQuitting, let candidate = panel.keyMap[key] else { return }
        guard canBeginSwitch?() ?? true else {
            dismiss(restore: false)
            return
        }
        isActivating = true
        panel.hide(restorePrevious: false)
        // Keep the F/J detector suspended until the focus operation is complete.
        Task { [weak self] in
            guard let self else { return }
            let result = await provider.activate(candidate)
            isActivating = false
            switch result {
            case .success:
                appCandidates = []
                SequenceHotKey.shared.suspended = false
            case .failure(let reason):
                let frontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier
                if frontmost == ProcessInfo.processInfo.processIdentifier || frontmost.map(Int.init) == candidate.target.pid {
                    show(message: reason, rememberPrevious: false)
                } else {
                    // A failed operation must not steal focus after the user has moved elsewhere.
                    pendingMessage = reason
                    appCandidates = []
                    SequenceHotKey.shared.suspended = false
                }
            }
        }
    }

    private func quitApplication(at key: Key) {
        guard panel.isVisible, !isActivating, !isQuitting,
              let candidate = panel.keyMap[key], !candidate.isWindow else { return }
        isQuitting = true
        quitObservationTask?.cancel()
        dismiss(restore: false)
        Task { [weak self] in
            guard let self else { return }
            let result = await quitService.request(candidate)
            isQuitting = false
            SequenceHotKey.shared.suspended = false
            switch result {
            case .invalid(let message):
                let frontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier
                if frontmost == ProcessInfo.processInfo.processIdentifier || frontmost.map(Int.init) == candidate.target.pid {
                    show(message: message, rememberPrevious: false)
                } else {
                    quitNotice.show(message)
                    pendingMessage = message
                }
            case .requested(let app):
                let name = candidate.displayName
                quitNotice.show("已请求退出「\(name)」。如出现保存提示，请在应用中处理。")
                quitObservationTask = Task { [weak self] in
                    guard let self else { return }
                    let waitingDeadline = ContinuousClock.now.advanced(by: .seconds(5))
                    let finalDeadline = ContinuousClock.now.advanced(by: .seconds(30))
                    var warned = false
                    while !Task.isCancelled && ContinuousClock.now < finalDeadline {
                        if app.isTerminated {
                            quitNotice.show("已退出「\(name)」。", duration: .seconds(4))
                            pendingMessage = nil
                            return
                        }
                        if !warned && ContinuousClock.now >= waitingDeadline {
                            warned = true
                            let message = "「\(name)」尚未退出。请检查该应用的保存或退出提示。"
                            quitNotice.show(message, onViewApplication: { [weak app] in
                                guard let app, !app.isTerminated else { return }
                                NSApp.yieldActivation(to: app)
                                _ = app.activate(options: [])
                            }, duration: .seconds(10))
                            pendingMessage = message
                        }
                        try? await Task.sleep(for: .milliseconds(150))
                    }
                }
            }
        }
    }
}
