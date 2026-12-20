import Foundation

enum CRPerson: String, Hashable, Sendable {
    case alice = "Alice", jane = "Jane"
    var other: CRPerson { self == .alice ? .jane : .alice }
    var photo: String { self == .alice ? "red" : "lina" }
}

struct CRMessage: Equatable, Identifiable, Sendable {
    enum Kind: Sendable { case ordinary, ephemeral, protected, revoked }
    let id: Int
    let author: CRPerson
    var text: String
    let time: String
    var photo: String? = nil
    var voiceSeconds: Int? = nil
    var pinned = false
    var daysAgo = 0
    var kind: Kind = .ordinary
    var revision = 1
}
struct CRReview: Equatable, Sendable {
    let request: UUID
    let approver: CRPerson
    let revision: Int
    let count: Int
    let oldestDay: Int
    let newestDay: Int
    let hasPhotos: Bool
    let hasAudio: Bool
    var range: String {
        func label(_ offset:Int) -> String {
            if offset == 0 { return "Today" }
            let calendar = Calendar(identifier:.gregorian)
            let date = calendar.date(byAdding:.day,value:-offset,to:.now) ?? .now
            return date.formatted(Date.FormatStyle(date:.abbreviated,time:.omitted,locale:Locale(identifier:"en_US")))
        }
        if oldestDay == newestDay { return label(oldestDay) }
        return label(oldestDay) + " – " + label(newestDay)
    }
    var media: String {
        if hasPhotos && hasAudio { return "Photos and voice messages" }
        if hasPhotos { return "Photos" }
        if hasAudio { return "Voice messages" }
        return "Text only"
    }
}
enum CRState: Equatable, Sendable {
    case intact, undo, deleted, pending, approved(Int), declined, cancelled, expired, unavailable
}
enum CRFailure: Error, Equatable { case ineligible, forbidden, stale, empty }

/// In-memory service simulator. Each array is one user's visible cloud history.
/// The deletion marker contains IDs only. The temporary undo snapshot is purged
/// when the undo window ends. All restore candidates come from Jane's current rows.
struct CRService {
    enum Room { case direct, secret, group }
    private let room: Room
    private(set) var state: CRState = .intact
    private var alice: [CRMessage]
    private var jane: [CRMessage]
    private var undoBuffer: [CRMessage]?
    private var deletedIDs = Set<Int>()
    private var pendingID: UUID?
    private var revision = 0
    private var until: Date?
    private var undoUntil: Date?
    private var nextID: Int
    private var blocked = false
    private(set) var approvals = 0
    private(set) var restoredIDs = Set<Int>()
    private static let samplePhoto: String? = "lake"
    static func sample() -> [CRMessage] {
        [
            CRMessage(id:1,author:.alice,text:"Are you free this weekend?",time:"9:28"),
            CRMessage(id:2,author:.jane,text:"Voice message · 0:06",time:"9:29",voiceSeconds:6),
            CRMessage(id:3,author:.jane,text:"Our cabin view 🥹",time:"9:30",photo:samplePhoto),
            CRMessage(id:4,author:.alice,text:"Okay, I’m in 😍",time:"9:31"),
            CRMessage(id:5,author:.jane,text:"Saturday at 8 by the station",time:"9:32",pinned:true),
            CRMessage(id:6,author:.alice,text:"I’ll bring coffee ☕️",time:"9:33")
        ]
    }
    // Three years of offline fixtures. The opening lines and the final reply
    // are sent later as new messages, outside the deletion boundary.
    static func longHistory() -> [CRMessage] {
        let topics = [
            ["Coffee after work?", "At our usual place?", "Yes, around six?", "See you there ☕️"],
            ["I found the book!", "How is it?", "Already on chapter four.", "I’m next in line 📚"],
            ["Are you at the park?", "Just got here.", "By the fountain?", "I see you!"],
            ["Made pasta today", "Did you try the new recipe?", "Yes! It worked", "Save me some 😋"],
            ["It’s finally sunny", "Walk after lunch?", "I’ll grab my camera", "Perfect 📷"],
            ["I got us tickets!", "For the early show?", "Yup, at seven", "You’re the best 🫶"]
        ]
        let times = ["9:32","9:45","9:47","9:51"]
        var result = [CRMessage]()
        result.reserveCapacity(4386)
        for day in stride(from:1095,through:1,by:-1) {
            let topic = topics[day % topics.count]
            for i in 0..<4 {
                let photo:String? = i == 2 && day % 19 == 0 ? ["flower","coffee","coast","dog"][day % 4] : nil
                result.append(CRMessage(id:1-day*4+i,author:i.isMultiple(of:2) ? .jane : .alice,
                    text:topic[i],time:times[i],photo:photo,daysAgo:day))
            }
        }
        return result + sample()
    }
    init(room: Room = .direct, messages: [CRMessage] = CRService.sample()) {
        self.room = room
        self.alice = messages
        self.jane = messages
        self.nextID = (messages.map(\.id).max() ?? 0) + 1
    }
    func history(_ person: CRPerson) -> [CRMessage] { person == .alice ? alice : jane }
    var hasUndo: Bool { undoBuffer != nil }
    var canAsk: Bool {
        state == .deleted && room == .direct && !blocked && !deletedIDs.isEmpty
    }
    mutating func tick(_ now: Date) {
        if let deadline = undoUntil, now >= deadline {
            undoBuffer = nil
            undoUntil = nil
            if state == .undo { state = .deleted }
        }
        if let deadline = until, now >= deadline, state == .pending {
            finish(.expired)
        }
    }
    mutating func deleteForMe(by person: CRPerson, now: Date) throws {
        guard person == .alice, state == .intact, !alice.isEmpty else { throw CRFailure.forbidden }
        deletedIDs = Set(alice.filter { $0.kind == .ordinary }.map(\.id))
        undoBuffer = alice
        alice = []
        undoUntil = now.addingTimeInterval(5)
        state = .undo
    }
    mutating func undo(by person: CRPerson, now: Date) throws {
        tick(now)
        guard person == .alice, state == .undo, let snapshot = undoBuffer else { throw CRFailure.stale }
        alice = (snapshot + alice).sorted { $0.id < $1.id }
        undoBuffer = nil
        undoUntil = nil
        deletedIDs = []
        state = .intact
    }
    mutating func deleteBoth() {
        alice.removeAll()
        jane.removeAll()
        undoBuffer = nil
        undoUntil = nil
        restoredIDs = []
        finish(.unavailable)
    }
    mutating func block() {
        blocked = true
        if state == .pending || state == .deleted { finish(.unavailable) }
    }
    @discardableResult
    mutating func request(by person: CRPerson, now: Date) throws -> UUID {
        tick(now)
        guard person == .alice, canAsk else { throw CRFailure.ineligible }
        let id = UUID()
        pendingID = id
        state = .pending
        until = now.addingTimeInterval(24 * 3600)
        return id
    }
    private func eligible() -> [CRMessage] {
        let existing = Set(alice.map(\.id))
        return jane.filter { $0.kind == .ordinary && deletedIDs.contains($0.id) && !existing.contains($0.id) }
    }
    mutating func review(by person: CRPerson, now: Date) throws -> CRReview {
        tick(now)
        guard person == .jane, !blocked, room == .direct, state == .pending, let id = pendingID else { throw CRFailure.forbidden }
        let rows = eligible()
        return CRReview(request:id,approver:person,revision:revision,count:rows.count,
            oldestDay:rows.first?.daysAgo ?? 0,newestDay:rows.last?.daysAgo ?? 0,
            hasPhotos:rows.contains { $0.photo != nil },hasAudio:rows.contains { $0.voiceSeconds != nil })
    }
    @discardableResult
    mutating func confirm(_ review: CRReview, by person: CRPerson, now: Date) throws -> Int {
        let fresh = try self.review(by:person,now:now)
        guard fresh == review else { throw CRFailure.stale }
        let rows = eligible()
        guard !rows.isEmpty else { throw CRFailure.empty }
        let merged = (alice + rows).sorted { $0.id < $1.id }
        guard Set(merged.map(\.id)).count == merged.count else { throw CRFailure.stale }
        alice = merged
        restoredIDs = Set(rows.map(\.id))
        approvals += 1
        finish(.approved(rows.count))
        return rows.count
    }
    mutating func decline(by person: CRPerson, now: Date) throws {
        tick(now)
        guard person == .jane, state == .pending else { throw CRFailure.forbidden }
        finish(.declined)
    }
    mutating func cancel(by person: CRPerson, now: Date) throws {
        tick(now)
        guard person == .alice, state == .pending else { throw CRFailure.forbidden }
        finish(.cancelled)
    }
    private mutating func finish(_ outcome: CRState) {
        pendingID = nil
        until = nil
        deletedIDs = []
        state = outcome
    }
    mutating func removeFromJane(_ id: Int) {
        if deletedIDs.contains(id) { revision += 1 }
        jane.removeAll { $0.id == id }
    }
    mutating func revoke(_ id: Int) {
        removeFromJane(id)
        alice.removeAll { $0.id == id }
        undoBuffer?.removeAll { $0.id == id }
        deletedIDs.remove(id)
    }
    mutating func editOnJane(_ id: Int, text: String) {
        if let i = jane.firstIndex(where: { $0.id == id }) {
            if deletedIDs.contains(id) { revision += 1 }
            jane[i].text = text
            jane[i].revision += 1
        }
    }
    mutating func send(_ text: String, by person: CRPerson) {
        let value = text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        let m = CRMessage(id:nextID,author:person,text:value,time:"9:41")
        nextID += 1
        alice.append(m)
        jane.append(m)
    }
}
