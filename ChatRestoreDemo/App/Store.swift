import SwiftUI

@available(iOS 17, *)
@MainActor final class CRStore: ObservableObject {
    enum Page: Int { case chats, contacts, thread }
    enum Modal: String, Identifiable {
        case delete, ask, review, pending, demo
        var id: String { rawValue }
    }
    enum Action: String {
        case story, suggest, deletionDemo, jump, remove, onlyMe, both, undo, contacts, chats, open, back, ask, request, pending, cancel, switchPhone, review, approve, decline, close, send, reset, demo, expire, revoke, block, earlier
    }
    @Published private(set) var service = CRService()
    @Published var person: CRPerson = .alice
    @Published var page: Page = .chats
    @Published var modal: Modal?
    @Published var jump = 0
    @Published var review: CRReview?
    @Published var windowSize = 26
    // Keep only the presentation phase stable while the system dismisses a sheet.
    // Authorization and service mutations always consult the live state.
    @Published private var previousPhase: CRState?
    var displayedState: CRState { previousPhase ?? state }
    var displayedPrompt: Bool { mayAsk || (person == .alice && previousPhase == .deleted) }
    @Published private(set) var cardLeaving = false
    @Published private var foldingCard = false
    var cardExpanded: Bool { recipientCard && !foldingCard }
    func didDismissSheet() {
        guard modal == nil else { return }
        review = nil
        guard previousPhase == .pending, person == .jane, state != .pending else {
            withAnimation(moving) { previousPhase = nil }
            return
        }
        // Keep the messages stationary until the sheet and the card have gone.
        // Changes to the presentation never delay or repeat the service decision.
        let token = generation
        withAnimation(.easeOut(duration:reduced ? 0.09 : 0.125),completionCriteria:.removed) {
            cardLeaving = true
        } completion: { [weak self] in
            guard let self, self.generation == token, self.cardLeaving else { return }
            self.trace("card-hidden")
            withAnimation(.timingCurve(0.25,0.78,0.23,1,duration:self.reduced ? 0.1 : 0.235),completionCriteria:.removed) {
                self.foldingCard = true
            } completion: { [weak self] in
                guard let self, self.generation == token, self.foldingCard else { return }
                self.trace("receipt")
                withAnimation(self.moving) { self.previousPhase = nil }
                self.cardLeaving = false
                self.foldingCard = false
            }
        }
    }
    @Published private(set) var rebuildProgress: CGFloat = 0
    private var phoneTransition = UUID()
    @Published var loopTyping = false
    @Published var folder = 0
    @Published var drafts: [CRPerson:String] = [:]
    @Published var status: String?
    @Published var query = ""
    @Published var showCard = true
    @Published var reveal = true
    @Published var deadline: Date?
    @Published var sentCount = 0
    @Published private(set) var arrivingID: Int?
    func revealMessage(_ id:Int) {
        guard arrivingID == id else { return }
        // Commit the collapsed position first. A single animation then moves all rows.
        later(0.016) {
            guard self.arrivingID == id else { return }
            let rise:Animation = self.reduced ? .easeOut(duration:0.14)
                : .timingCurve(0.22,0.50,0.22,1,duration:0.33)
            withAnimation(rise) { self.arrivingID = nil }
            self.trace("bubble")
        }
    }
    @Published var reduced = false
    @Published var filming = false
    private var generation = UUID()
    private var started = false
    private static let logWriter = DispatchQueue(label:"design.local.restore-timing",qos:.utility)
    private var events = [String]()
    private var start = Date()
    private var origin: Page = .chats
    static let panics = ["I DELETED OUR CHAT!!!","OMG","HOW DID I DO THAT?!"]
    static let reply = "You can request a chat restore."
    static let thanks = "THANK YOU!!!"
    @Published var storyMode = false
    @Published var unread = 0
    @Published var received = 0
    @Published var showBanner = false
    @Published var hasReply = false
    @Published var loading = false
    @Published var resultAnchor: Int?
    var suggestion: String? {
        guard storyMode, draft.isEmpty, !filming else { return nil }
        if person == .jane && received == 3 && !hasReply && state == .deleted { return Self.reply }
        if person == .alice && reveal && !service.restoredIDs.isEmpty && rows.last?.text != Self.thanks && resultAnchor == rows.last?.id { return Self.thanks }
        return nil
    }
    var state: CRState { service.state }
    var peer: CRPerson { person.other }
    var rows: [CRMessage] { service.history(person) }
    var draft: String {
        get { drafts[person] ?? "" }
        set {
            if filming && newValue.count != draft.count && !newValue.isEmpty {
                // Capture timing only, never the entered text.
                trace("key-\(newValue.count)")
            }
            drafts[person] = newValue
        }
    }
    var moving: Animation { reduced ? .easeOut(duration:0.16) : .snappy(duration:0.255,extraBounce:0.01) }
    var showRow: Bool { !rows.isEmpty || state == .pending }
    var recipientCard: Bool { displayedState == .pending && person == .jane && showCard }
    var mayAsk: Bool { service.canAsk && person == .alice }

    func recordFocus() { trace("typing") }
    func recordBlur() { trace("blur") }
    private func trace(_ value: String) {
        guard filming, let dir = FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask).first else { return }
        events.append(String(format:"%.3f ",Date().timeIntervalSince(start)) + value)
        if value.hasPrefix("key-") { return }
        let log = events.joined(separator:"\n")
        Self.logWriter.async {
            try? log.write(to:dir.appendingPathComponent("restore-timing.txt"),atomically:true,encoding:.utf8)
        }
    }
    func reset() {
        generation = UUID()
        service = CRService()
        phoneTransition = UUID(); rebuildProgress = 0; loopTyping = false; folder = 0
        previousPhase = nil
        cardLeaving = false; foldingCard = false
        page = .chats; origin = .chats; person = .alice; modal = nil
        jump = 0; review = nil; windowSize = 26; drafts = [:]
        deadline = nil; status = nil; showCard = true; reveal = true; query = ""
        storyMode = false; unread = 0; received = 0; hasReply = false; showBanner = false
        sentCount = 0; arrivingID = nil; loading = false; resultAnchor = nil
    }
    func startStory() {
        reset()
        service = CRService(messages:CRService.longHistory())
        storyMode = true
        person = .jane
        do {
            try service.deleteForMe(by:.alice,now:Date().addingTimeInterval(-8))
            service.tick(.now)
        } catch { status = "Couldn’t open the demo"; return }
        if filming { later(1.58) { self.trace("ready") } }
        for (index,line) in Self.panics.enumerated() {
            later((filming ? 3.40 : 1.07) + 1.23 * Double(index)) {
                self.service.send(line,by:.alice)
                if self.page == .thread { self.arrivingID = self.rows.last?.id }
                self.received += 1
                if self.person == .jane && self.page == .chats { self.unread += 1 }
                self.sentCount += 1
                self.trace("incoming-\(index+1)")
            }
        }
    }
    private func scheduleBanner() {
        guard mayAsk, !showBanner else { return }
        // Eligibility is based on the deletion marker, never on message content.
        later(storyMode ? 1.96 : 0.35) {
            guard self.person == .alice, self.page == .thread, self.mayAsk else { return }
            self.trace("banner")
            withAnimation(self.moving) { self.showBanner = true }
        }
    }
    private func later(_ seconds: Double, _ action: @escaping @MainActor () -> Void) {
        let version = generation
        Task { [weak self] in
            try? await Task.sleep(for:.seconds(seconds),tolerance:.milliseconds(5))
            guard let self, self.generation == version, !Task.isCancelled else { return }
            action()
        }
    }
    func refresh() {
        let previous = state
        service.tick(.now)
        if previous != state {
            deadline = nil
            if previous == .pending { closeReview() }
            if state == .deleted { scheduleBanner() }
        }
    }
    private func closeReview() {
        modal = nil
        // The onDismiss callback releases the summary after the last visible frame.
    }
    private func changePhone() {
        closeReview()
        previousPhase = nil
        cardLeaving = false; foldingCard = false
        review = nil
        query = ""
        windowSize = 26
        arrivingID = nil
        let to = peer
        let arrival = to == .jane && state == .pending
        let restored = to == .alice && !service.restoredIDs.isEmpty && loading
        showCard = !arrival
        rebuildProgress = 0
        reveal = !restored
        person = to
        page = .thread
        origin = .chats
        unread = 0
        scheduleBanner()
        trace("phone-" + to.rawValue)
        if arrival {
            later(1.17) {
                guard self.person == .jane else { return }
                self.trace("incoming")
                withAnimation(self.reduced ? .easeOut(duration:0.12) : .timingCurve(0.25,0.69,0.27,1,duration:0.30)) { self.showCard = true }
            }
        }
    }

    // The incoming screen must be visible before the first particle can move.
    // Back-to-back switches invalidate outstanding animation completions.
    private func rebuildIfNeeded(_ token:UUID) {
        guard token == phoneTransition, person == .alice, !reveal, loading else { return }
        trace("dust")
        withAnimation(.linear(duration:reduced ? 0.18 : 1.91),completionCriteria:.removed) {
            rebuildProgress = 1
        } completion: { [weak self] in
            guard let self, self.phoneTransition == token, self.person == .alice, !self.reveal else { return }
            self.trace("restore")
            withAnimation(.smooth(duration:self.reduced ? 0.12 : 0.24)) { self.reveal = true }
            self.loading = false
        }
    }
    func act(_ event: Action) {
        if event == .reset || event == .deletionDemo { reset(); return }
        if event == .story { startStory(); return }
        refresh()
        status = nil
        trace(event.rawValue)
        do {
            switch event {
            case .jump: jump += 1
            case .remove: modal = .delete
            case .onlyMe:
                let now = Date()
                try service.deleteForMe(by:person,now:now)
                deadline = now.addingTimeInterval(5)
                modal = nil
                withAnimation(moving) { page = .chats }
                later(5.03) { withAnimation(self.moving) { self.refresh() } }
            case .both:
                guard person == .alice && state == .intact else { return }
                service.deleteBoth()
                modal = nil; page = .chats
            case .undo:
                try service.undo(by:person,now:.now)
                deadline = nil
                withAnimation(moving) { page = .chats }
            case .contacts, .chats:
                query = ""
                withAnimation(moving) { page = event == .contacts ? .contacts : .chats }
            case .open:
                origin = page
                query = ""
                page = .thread; unread = 0
                scheduleBanner()
            case .back:
                page = origin
                if filming && person == .jane && rows.last?.text == Self.thanks {
                    later(2.10) {
                        withAnimation(self.moving) { self.loopTyping = true }
                        self.trace("loop")
                        self.later(0.67) { self.trace("end") }
                    }
                }
            case .ask:
                if mayAsk { modal = .ask }
            case .request:
                try service.request(by:person,now:.now)
                trace("created")
                previousPhase = .deleted
                modal = nil
                later(86400) { self.refresh() }
            case .pending:
                if state == .pending && person == .alice { modal = .pending }
            case .cancel:
                try service.cancel(by:person,now:.now)
                closeReview()
            case .switchPhone:
                guard !paired else { return }
                let token = UUID()
                phoneTransition = token
                withAnimation(reduced ? .easeOut(duration:0.15)
                    : .timingCurve(0.35,0.05,0.18,1,duration:0.55),completionCriteria:.removed) {
                    changePhone()
                } completion: { [weak self] in
                    self?.rebuildIfNeeded(token)
                }
            case .review:
                let ticket = try service.review(by:person,now:.now)
                review = ticket
                modal = .review
            case .approve:
                guard let review, modal == .review else { return }
                try service.confirm(review,by:person,now:.now)
                previousPhase = .pending
                resultAnchor = service.history(.alice).last?.id
                loading = true
                trace("confirmed")
                closeReview()
            case .decline:
                try service.decline(by:person,now:.now)
                previousPhase = .pending
                closeReview()
            case .close:
                closeReview()
            case .send:
                guard !draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
                if person == .jane { hasReply = true }
                service.send(draft,by:person)
                if draft == Self.reply && person == .jane { trace("sent-reply") }
                if draft == Self.thanks && person == .alice { trace("sent-thanks") }
                arrivingID = rows.last?.id
                draft = ""
                sentCount += 1
            case .demo: modal = .demo
            case .expire:
                service.tick(Date().addingTimeInterval(86401))
                closeReview()
            case .revoke:
                service.revoke(3)
                modal = nil
            case .block: service.block(); closeReview()
            case .earlier:
                if state == .pending { service.removeFromJane(1) }
                modal = nil
            case .suggest: if let suggestion { draft = suggestion }
            case .reset, .story, .deletionDemo: break
            }
        } catch {
            closeReview()
            status = "This request changed. Check the details again."
        }
    }
    // Each simulator owns one copy of the fictional conversation. Only the
    // standalone test target accepts the small, session-scoped fixture protocol.
    private(set) var paired = false
#if targetEnvironment(simulator) && !CHAT_RESTORE_DEMO
    private func startPair(_ owner:CRPerson) {
        paired = true
        reset()
        storyMode = true
        service = CRService(messages:CRService.longHistory())
        person = owner
        if owner == .alice { page = .thread }
        do {
            try service.deleteForMe(by:.alice,now:Date().addingTimeInterval(-8))
            service.tick(.now)
        } catch { status = "Couldn’t open the demo"; return }
        let session = UUID().uuidString
        let path = FileManager.default.urls(for:.cachesDirectory,in:.userDomainMask)[0]
            .appendingPathComponent("restore-in-" + session)
        trace("pair-" + session)
        let token = generation
        Task { [weak self] in
            var consumed = 0
            let deadline = Date().addingTimeInterval(180)
            while let self, self.generation == token, !Task.isCancelled, Date() < deadline {
                try? await Task.sleep(for:.milliseconds(75))
                guard self.generation == token else { return }
                if let body = try? String(contentsOf:path,encoding:.utf8) {
                    let events = body.split(separator:"\n")
                    while consumed < events.count {
                        let name = String(events[consumed])
                        consumed += 1
                        if name == "stop" { return }
                        self.receiveFixture(name)
                    }
                }
            }
        }
    }

    private func receiveFixture(_ name:String) {
        guard paired, filming else { return }
        do {
            switch (person,name) {
            case (_,"begin") where received == 0:
                trace("running")
                for (i,line) in Self.panics.enumerated() {
                    later(1.38 + 1.17 * Double(i)) {
                        guard self.received == i else { return }
                        self.service.send(line,by:.alice)
                        self.received += 1
                        if self.person == .jane {
                            self.unread += 1
                        } else {
                            self.arrivingID = self.rows.last?.id
                        }
                        self.sentCount += 1
                        self.trace("incoming-\(i+1)")
                    }
                }
            case (.alice,"reply") where received == 3 && !hasReply && state == .deleted:
                hasReply = true
                service.send(Self.reply,by:.jane)
                sentCount += 1
                arrivingID = rows.last?.id
                trace("received-reply")
            case (.alice,"prepare") where hasReply && mayAsk:
                later(0.42) { self.scheduleBanner() }
            case (.jane,"request") where state == .deleted && hasReply:
                showCard = false
                try service.request(by:.alice,now:.now)
                trace("received-request")
                later(2.42) {
                    guard self.state == .pending else { return }
                    self.trace("incoming")
                    withAnimation(.timingCurve(0.24,0.54,0.25,1,duration:0.36)) { self.showCard = true }
                }
            case (.alice,"confirmed") where state == .pending:
                // Mirror only Jane's successful confirmation, after her sheet has closed.
                let decision = try service.review(by:.jane,now:.now)
                try service.confirm(decision,by:.jane,now:.now)
                resultAnchor = rows.last?.id
                previousPhase = .pending
                loading = true
                reveal = false
                rebuildProgress = 0
                let token = phoneTransition
                trace("received-approval")
                later(1.58) {
                    withAnimation(.easeOut(duration:0.20)) { self.previousPhase = nil }
                    self.later(0.31) { self.rebuildIfNeeded(token) }
                }
            case (.alice,"declined") where state == .pending:
                try service.decline(by:.jane,now:.now)
            case (.jane,"thanks") where !service.restoredIDs.isEmpty && rows.last?.text != Self.thanks:
                service.send(Self.thanks,by:.alice)
                arrivingID = rows.last?.id
                sentCount += 1
                trace("received-thanks")
            default: break
            }
        } catch {
            status = "Couldn’t update the demo."
            trace("fixture-failed")
        }
    }
#endif
    func begin(movie:Bool, deletion:Bool) async {
        guard !started else { return }
        started = true
        filming = movie
        start = .now
#if targetEnvironment(simulator) && !CHAT_RESTORE_DEMO
        if movie && ProcessInfo.processInfo.arguments.contains("-paired") {
            startPair(ProcessInfo.processInfo.arguments.contains("-alice") ? .alice : .jane)
            return
        }
#endif
        if !deletion { startStory() }
        guard movie else { return }
        trace("begin")
    }
}
