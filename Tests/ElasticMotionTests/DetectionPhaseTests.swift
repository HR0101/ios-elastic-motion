import Testing
@testable import ElasticMotionCore

@Suite("DetectionPhase and DetectionStateMachine Tests")
struct DetectionPhaseTests {
    @Test("Starts in idle and advances through all phases in order")
    func fullForwardTransition() {
        var machine = DetectionStateMachine()
        #expect(machine.phase == .idle)

        machine.beginUnderline()
        #expect(machine.phase == .drawingUnderline)

        machine.beginCondensing()
        #expect(machine.phase == .condensingOrb)

        machine.beginFlight()
        #expect(machine.phase == .flyingOrb)

        machine.activatePill()
        #expect(machine.phase == .pillActive)
    }

    @Test("Resets cleanly from drawingUnderline")
    func resetFromDrawingUnderline() {
        var machine = DetectionStateMachine()
        machine.beginUnderline()
        #expect(machine.phase == .drawingUnderline)

        machine.reset()
        #expect(machine.phase == .idle)
    }

    @Test("Resets cleanly from condensingOrb")
    func resetFromCondensingOrb() {
        var machine = DetectionStateMachine()
        machine.beginUnderline()
        machine.beginCondensing()
        #expect(machine.phase == .condensingOrb)

        machine.reset()
        #expect(machine.phase == .idle)
    }

    @Test("Resets cleanly from flyingOrb")
    func resetFromFlyingOrb() {
        var machine = DetectionStateMachine()
        machine.beginUnderline()
        machine.beginCondensing()
        machine.beginFlight()
        #expect(machine.phase == .flyingOrb)

        machine.reset()
        #expect(machine.phase == .idle)
    }

    @Test("Resets cleanly from pillActive and supports subsequent full cycle")
    func resetFromPillActiveAndRestart() {
        var machine = DetectionStateMachine()
        machine.beginUnderline()
        machine.beginCondensing()
        machine.beginFlight()
        machine.activatePill()
        #expect(machine.phase == .pillActive)

        machine.reset()
        #expect(machine.phase == .idle)

        // Repeated reset on idle remains idle.
        machine.reset()
        #expect(machine.phase == .idle)

        // Full lifecycle works cleanly after interruption/reset.
        machine.beginUnderline()
        #expect(machine.phase == .drawingUnderline)
        machine.beginCondensing()
        #expect(machine.phase == .condensingOrb)
        machine.beginFlight()
        #expect(machine.phase == .flyingOrb)
        machine.activatePill()
        #expect(machine.phase == .pillActive)
    }
}
