import CoreGraphics
import Foundation

/// Exercises the real handler and replay re-entry, without a tap or system input.
enum SequenceInputProbe {
    static func run() -> Int {
        let fixture = Fixture()
        var failures = 0
        var assertions = 0
        func check(_ condition: Bool, _ message: String) {
            assertions += 1
            print("\(condition ? "PASS" : "FAIL") sequence: \(message)")
            if !condition { failures += 1 }
        }

        fixture.send(3, down: true)
        fixture.advance(0.02)
        fixture.send(3, down: false)
        check(fixture.downCount == 0, "F is initially buffered for the enabled gesture")
        for _ in 0..<3 {
            fixture.advance(0.31)
            fixture.detector.handleTimeout()
            fixture.drainReplays()
        }
        print("OBSERVED sequence: after one F and 950ms, delivered keyDowns=\(fixture.downCount)")
        check(fixture.downCount == 1, "one F is delivered without requiring a second physical key")
        check(fixture.events == ["D3", "U3"], "buffered F preserves down/up order")
        fixture.send(3, down: true)
        fixture.drainReplays()
        fixture.send(3, down: false)
        fixture.advance(0.31)
        fixture.detector.handleTimeout()
        fixture.drainReplays()
        print("OBSERVED sequence: after second F, delivered keyDowns=\(fixture.downCount)")
        check(fixture.downCount == 2, "two physical Fs produce exactly two delivered keyDowns")
        fixture.detector.stop()

        let plain = Fixture()
        plain.send(0, down: true)
        plain.send(0, down: false)
        plain.advance(0.05)
        plain.send(3, down: true)
        plain.send(3, down: false)
        check(plain.events == ["D0", "U0", "D3", "U3"] && plain.queued.isEmpty,
              "F during active typing passes through without buffering")
        plain.detector.stop()

        let other = Fixture()
        other.send(3, down: true)
        other.advance(0.02)
        other.send(3, down: false)
        other.advance(0.03)
        other.send(0, down: true)
        other.drainReplays()
        other.send(0, down: false)
        check(other.events == ["D3", "U3", "D0", "U0"], "F followed by another letter preserves text order")
        other.detector.stop()

        let paused = Fixture()
        paused.send(3, down: true)
        paused.send(3, down: false)
        paused.detector.suspended = true
        paused.advance(0.31)
        paused.detector.handleTimeout()
        check(paused.queued.isEmpty, "opening the overlay cancels a pending timeout replay")
        paused.detector.stop()

        let recording = Fixture()
        recording.send(3, down: true)
        recording.send(3, down: false)
        recording.detector.recordingSuspended = true
        recording.drainReplays()
        check(recording.events == ["D3", "U3"], "recording suspension flushes pending input once in order")
        recording.detector.stop()

        let stopped = Fixture()
        stopped.send(3, down: true)
        stopped.send(3, down: false)
        stopped.detector.stop()
        stopped.drainReplays()
        check(stopped.events == ["D3", "U3"], "stopping flushes pending input once in order")

        let absentTap = Fixture()
        absentTap.send(3, down: true)
        absentTap.send(3, down: false)
        absentTap.detector.stop()
        absentTap.delivered.append(contentsOf: absentTap.queued)
        absentTap.queued.removeAll()
        absentTap.send(0, down: true)
        absentTap.send(0, down: false)
        check(absentTap.events == ["D3", "U3", "D0", "U0"],
              "input delivered while stopped is not redelivered after restarting the handler")
        absentTap.detector.stop()

        let restartedBeforeEcho = Fixture()
        restartedBeforeEcho.send(3, down: true)
        restartedBeforeEcho.send(3, down: false)
        restartedBeforeEcho.detector.stop()
        restartedBeforeEcho.send(0, down: true)
        restartedBeforeEcho.send(0, down: false)
        restartedBeforeEcho.drainReplays()
        check(restartedBeforeEcho.events == ["D0", "U0", "D3", "U3"],
              "echo after immediate restart passes once without being proactively duplicated")
        restartedBeforeEcho.detector.stop()

        for flags: CGEventFlags in [.maskCommand, .maskAlternate, .maskControl, .maskSecondaryFn, .maskNumericPad] {
            let modified = Fixture()
            modified.send(3, down: true, flags: flags)
            modified.send(3, down: false, flags: flags)
            check(modified.events == ["D3", "U3"] && modified.queued.isEmpty,
                  "modified F bypasses the gesture (flags \(flags.rawValue))")
            modified.detector.stop()
        }

        let held = Fixture()
        held.send(3, down: true)
        held.advance(0.31)
        held.detector.handleTimeout()
        held.drainReplays()
        check(held.events == ["D3"], "timeout releases held F without inventing keyUp")
        held.advance(0.2)
        held.send(3, down: true, repeatKey: true)
        held.send(3, down: false)
        check(held.events == ["D3", "D3", "U3"], "held F autorepeat does not re-arm after idle")
        held.detector.stop()

        for releaseBeforeJ in [true, false] {
            let gesture = Fixture()
            gesture.send(3, down: true)
            if releaseBeforeJ { gesture.send(3, down: false) }
            gesture.advance(0.299)
            gesture.send(38, down: true)
            gesture.detector.suspended = true
            gesture.send(38, down: true, repeatKey: true)
            if !releaseBeforeJ { gesture.send(3, down: false) }
            gesture.send(38, down: false)
            gesture.advance(0.31)
            gesture.detector.handleTimeout()
            gesture.drainReplays()
            check(gesture.events.isEmpty, "recognized F/J consumes matched releases and repeats (tap-tap \(releaseBeforeJ))")
            gesture.send(3, down: true)
            gesture.send(3, down: false)
            gesture.send(38, down: true)
            gesture.send(38, down: false)
            check(gesture.events == ["D3", "U3", "D38", "U38"], "fresh F/J still pass through in the overlay")
            gesture.detector.stop()
        }

        let expired = Fixture()
        expired.send(3, down: true)
        expired.send(3, down: false)
        expired.advance(0.301)
        expired.send(38, down: true)
        expired.send(38, down: false)
        check(expired.events == ["D3", "U3", "D38", "U38"], "late J does not trigger even before the timer callback runs")
        expired.detector.stop()

        let lateReplay = Fixture()
        lateReplay.send(3, down: true)
        lateReplay.send(3, down: false)
        lateReplay.advance(0.31)
        lateReplay.detector.handleTimeout()
        lateReplay.advance(5)
        lateReplay.drainReplays()
        lateReplay.detector.handleTimeout()
        check(lateReplay.events == ["D3", "U3"] && lateReplay.queued.isEmpty,
              "delayed owned replay cannot restart a gesture or duplicate input")
        lateReplay.send(38, down: true)
        lateReplay.send(38, down: false)
        check(lateReplay.events == ["D3", "U3", "D38", "U38"], "replay cannot extend the original F/J time window")
        lateReplay.detector.stop()

        let overlapping = Fixture()
        overlapping.detector.suspended = true
        overlapping.detector.recordingSuspended = true
        overlapping.detector.recordingSuspended = false
        overlapping.send(3, down: true)
        overlapping.send(3, down: false)
        check(overlapping.events == ["D3", "U3"], "ending recording does not remove overlay suspension")
        overlapping.detector.stop()

        let immediateFF = Fixture()
        immediateFF.send(3, down: true)
        immediateFF.send(3, down: false)
        immediateFF.advance(0.05)
        immediateFF.send(3, down: true)
        immediateFF.send(3, down: false)
        check(immediateFF.events == ["D3", "U3", "D3", "U3"], "rapid FF has two ordered down/up pairs")
        immediateFF.detector.stop()

        let inFlightRelease = Fixture()
        inFlightRelease.send(3, down: true)
        inFlightRelease.advance(0.31)
        inFlightRelease.detector.handleTimeout()
        inFlightRelease.send(3, down: false)
        inFlightRelease.drainReplays()
        check(inFlightRelease.events == ["D3", "U3"], "physical release cannot overtake an in-flight replay")
        inFlightRelease.detector.stop()

        for alreadyDeliveredDown in [false, true] {
            let cancelled = Fixture()
            cancelled.send(3, down: true)
            cancelled.send(3, down: false)
            cancelled.advance(0.31)
            cancelled.detector.handleTimeout()
            if alreadyDeliveredDown {
                let first = cancelled.queued.removeFirst()
                cancelled.receive(first)
            }
            cancelled.detector.suspended = true
            cancelled.drainReplays()
            check(cancelled.events == (alreadyDeliveredDown ? ["D3", "U3"] : []),
                  "overlay cancels queued presses but pairs already delivered downs (delivered \(alreadyDeliveredDown))")
            cancelled.detector.stop()
        }

        let stoppedGesture = Fixture()
        stoppedGesture.send(3, down: true)
        stoppedGesture.send(38, down: true)
        stoppedGesture.detector.stop()
        // The old releases and a new press can happen while the tap is stopped.
        stoppedGesture.send(38, down: false)
        check(stoppedGesture.events == ["U38"], "stop retires consumed release ownership before a restart")

        let repeatedJ = Fixture()
        repeatedJ.send(38, down: true)
        repeatedJ.advance(0.2)
        repeatedJ.send(3, down: true)
        repeatedJ.send(3, down: false)
        repeatedJ.advance(0.05)
        repeatedJ.send(38, down: true, repeatKey: true)
        repeatedJ.send(38, down: false)
        check(repeatedJ.events == ["D38", "D3", "U3", "D38", "U38"],
              "an already held J cannot complete a new gesture through autorepeat")
        repeatedJ.detector.stop()

        let timed = Fixture(realTime: true)
        timed.send(3, down: true)
        timed.send(3, down: false)
        RunLoop.current.run(until: Date().addingTimeInterval(0.45))
        timed.drainReplays()
        check(timed.events == ["D3", "U3"] && timed.queued.isEmpty,
              "real Dispatch timer releases one F pair without a second key")
        timed.detector.stop()
        print("\(failures == 0 ? "PASS" : "FAIL") sequence: \(assertions) assertions, \(failures) failures; no system events posted")
        return failures == 0 ? 0 : 1
    }

    private final class Fixture {
        var now = 10.0
        var queued: [CGEvent] = []
        var delivered: [CGEvent] = []
        let realTime: Bool
        init(realTime: Bool = false) { self.realTime = realTime }
        lazy var detector = SequenceHotKey(clock: { [unowned self] in
            self.realTime ? Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000_000 : self.now
        }, replay: { [unowned self] in
            self.queued.append($0)
        })
        var downCount: Int { delivered.filter { $0.type == .keyDown }.count }
        var events: [String] {
            delivered.map { "\($0.type == .keyDown ? "D" : "U")\($0.getIntegerValueField(.keyboardEventKeycode))" }
        }

        func advance(_ interval: Double) { now += interval }

        func send(_ code: CGKeyCode, down: Bool, flags: CGEventFlags = [], repeatKey: Bool = false) {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
            event.flags = flags
            event.setIntegerValueField(.keyboardEventAutorepeat, value: repeatKey ? 1 : 0)
            receive(event)
        }

        func receive(_ event: CGEvent) {
            if detector.handle(type: event.type, event: event, replayBeforeCurrent: { self.delivered.append($0) }) != nil {
                delivered.append(event)
            }
        }

        func drainReplays() {
            let batch = queued
            queued.removeAll()
            for event in batch { receive(event) }
        }
    }
}
