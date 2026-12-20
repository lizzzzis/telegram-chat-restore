import XCTest
import AVFAudio
import UIKit
@testable import ChatRestoreDemo

final class ChatRestoreTests: XCTestCase {
    @MainActor func testComposerArtwork() throws {
        for (resource, size) in [("cr-send", 30.0), ("cr-emoji", 24.0)] {
            let image = try XCTUnwrap(UIImage(named: resource))
            XCTAssertEqual(image.size, CGSize(width: size, height: size))
            XCTAssertEqual(image.renderingMode, .alwaysTemplate)
        }
    }

    @MainActor func testBundledMusicMessage() throws {
        let asset = try XCTUnwrap(NSDataAsset(name: "cr-voice"))
        let player = try AVAudioPlayer(data: asset.data)
        XCTAssertEqual(player.duration, 6, accuracy: 0.06)
        XCTAssertEqual(player.numberOfChannels, 2)
        XCTAssertEqual(player.format.sampleRate, 48_000, accuracy: 0.5)
    }

    let a = Date(timeIntervalSince1970:0)
    var b: Date { a.addingTimeInterval(6) }
    func pending() throws -> CRService {
        var model = CRService()
        try model.deleteForMe(by:.alice,now:a)
        try model.request(by:.alice,now:b)
        return model
    }
    func testOneSidedDeletePurgesUndoSnapshot() throws {
        var m = CRService()
        let old = m.history(.jane)
        try m.deleteForMe(by:.alice,now:a)
        XCTAssertEqual(m.history(.alice),[])
        XCTAssertEqual(m.history(.jane),old)
        XCTAssertThrowsError(try m.request(by:.alice,now:a))
        m.tick(b)
        XCTAssertFalse(m.hasUndo)
        XCTAssertTrue(m.canAsk)
        XCTAssertThrowsError(try m.undo(by:.alice,now:b))
    }
    func testUndoAndFreshMessage() throws {
        var m = CRService()
        try m.deleteForMe(by:.alice,now:a)
        m.send("New",by:.jane)
        try m.undo(by:.alice,now:a.addingTimeInterval(2))
        XCTAssertEqual(m.history(.alice),m.history(.jane))
        XCTAssertEqual(m.history(.alice).count,7)
        XCTAssertFalse(m.canAsk)
    }
    func testOnlyTheOtherPersonCanApprove() throws {
        var m = try pending()
        XCTAssertThrowsError(try m.review(by:.alice,now:b))
        XCTAssertThrowsError(try m.decline(by:.alice,now:b))
        XCTAssertThrowsError(try m.cancel(by:.jane,now:b))
        XCTAssertThrowsError(try m.request(by:.alice,now:b))
        let ticket = try m.review(by:.jane,now:b)
        XCTAssertThrowsError(try m.confirm(ticket,by:.alice,now:b))
        XCTAssertTrue(m.history(.alice).isEmpty)
        XCTAssertEqual(m.approvals,0)
    }
    func testApprovalPreservesAuthorTimeAndPhoto() throws {
        var m = try pending()
        let before = m.history(.jane)
        let ticket = try m.review(by:.jane,now:b)
        XCTAssertEqual(try m.confirm(ticket,by:.jane,now:b),6)
        XCTAssertEqual(m.history(.alice),before)
        XCTAssertEqual(m.history(.jane),before)
        XCTAssertEqual(m.history(.alice)[2].photo,"lake")
        XCTAssertThrowsError(try m.confirm(ticket,by:.jane,now:b))
        XCTAssertEqual(m.approvals,1)
    }
    func testEntireHistoryKeepsNewChatWithoutDuplication() throws {
        var m = try pending()
        let ticket = try m.review(by:.jane,now:b)
        m.send("Still on?",by:.alice)
        m.send("Yes",by:.jane)
        XCTAssertEqual(m.history(.alice).map(\.id),[7,8])
        try m.confirm(ticket,by:.jane,now:b)
        XCTAssertEqual(m.state,.approved(6))
        XCTAssertEqual(m.history(.alice).map(\.id),Array(1...8))
        XCTAssertEqual(m.history(.jane),m.history(.alice))
    }
    func testStaleConsentCannotRestoreRevokedRows() throws {
        var m = try pending()
        let t = try m.review(by:.jane,now:b)
        m.revoke(3)
        m.removeFromJane(4)
        XCTAssertThrowsError(try m.confirm(t,by:.jane,now:b))
        let latest = try m.review(by:.jane,now:b)
        XCTAssertEqual(latest.count,4)
        XCTAssertTrue(m.history(.alice).isEmpty)
        try m.confirm(latest,by:.jane,now:b)
        XCTAssertEqual(m.history(.alice).map(\.id),[1,2,5,6])
    }
    func testChangedTextRequiresNewReview() throws {
        var m = try pending()
        let t = try m.review(by:.jane,now:b)
        m.editOnJane(1,text:"Updated")
        XCTAssertThrowsError(try m.confirm(t,by:.jane,now:b))
        XCTAssertTrue(m.history(.alice).isEmpty)
    }
    func testNoApprovalAfterCancellationDeclineExpiryBlockOrBoth() throws {
        for scenario in 0..<5 {
            var m = try pending()
            let t = try m.review(by:.jane,now:b)
            var now = b
            switch scenario {
            case 0: try m.cancel(by:.alice,now:b)
            case 1: try m.decline(by:.jane,now:b)
            case 2: now = b.addingTimeInterval(86400)
            case 3: m.block()
            default: m.deleteBoth()
            }
            XCTAssertThrowsError(try m.confirm(t,by:.jane,now:now))
            XCTAssertTrue(m.history(.alice).isEmpty)
            XCTAssertFalse(m.canAsk)
            XCTAssertThrowsError(try m.request(by:.alice,now:now))
        }
    }
    func testIneligibleRoomsAndMessages() throws {
        for room in [CRService.Room.secret,.group] {
            var m = CRService(room:room)
            try m.deleteForMe(by:.alice,now:a)
            XCTAssertThrowsError(try m.request(by:.alice,now:b))
        }
        var rows = CRService.sample()
        rows[0].kind = .protected
        rows[1].kind = .ephemeral
        rows[3].kind = .revoked
        var m = CRService(messages:rows)
        try m.deleteForMe(by:.alice,now:a)
        try m.request(by:.alice,now:b)
        let scope = try m.review(by:.jane,now:b)
        XCTAssertEqual(scope.count,3)
        try m.confirm(scope,by:.jane,now:b)
        XCTAssertEqual(m.history(.alice).map(\.id),[3,5,6])
    }
    func testCrossRequestReplay() throws {
        var x = try pending()
        var y = try pending()
        let t = try x.review(by:.jane,now:b)
        XCTAssertThrowsError(try y.confirm(t,by:.jane,now:b))
        XCTAssertTrue(y.history(.alice).isEmpty)
    }
    func testPermanentDeleteDoesNotOfferRecovery() throws {
        var m = CRService()
        m.deleteBoth()
        XCTAssertTrue(m.history(.jane).isEmpty)
        XCTAssertThrowsError(try m.request(by:.alice,now:b))
    }
    @MainActor func testSwitchPreservesPrivateDraftsAndReset() {
        let s = CRStore()
        s.draft = "Private draft"
        s.act(.switchPhone)
        XCTAssertEqual(s.draft,"")
        s.act(.switchPhone)
        XCTAssertEqual(s.draft,"Private draft")
        s.act(.onlyMe)
        s.act(.reset)
        XCTAssertEqual(s.rows.count,6)
        XCTAssertEqual(s.state,.intact)
        XCTAssertNil(s.modal)
        XCTAssertTrue(s.drafts.isEmpty)
    }

    @MainActor func testJaneAndAliceKeepNewMessagesAndRestoreOneCopyOfPinAndVoice() throws {
        var m = CRService()
        try m.deleteForMe(by:.alice,now:a)
        m.tick(b)
        for text in CRStore.panics { m.send(text,by:.alice) }
        m.send(CRStore.reply,by:.jane)
        XCTAssertEqual(m.history(.alice).map(\.text),CRStore.panics + [CRStore.reply])
        XCTAssertEqual(m.history(.jane).count,10)
        try m.request(by:.alice,now:b)
        let ticket = try m.review(by:.jane,now:b)
        XCTAssertEqual(ticket.count,6)
        XCTAssertEqual(m.history(.alice).count,4)
        try m.confirm(ticket,by:.jane,now:b)
        m.send(CRStore.thanks,by:.alice)
        XCTAssertEqual(m.history(.alice).map(\.id),Array(1...11))
        XCTAssertEqual(m.history(.alice),m.history(.jane))
        XCTAssertEqual(m.history(.alice).filter(\.pinned).map(\.id),[5])
        XCTAssertEqual(m.history(.alice).compactMap(\.voiceSeconds),[6])
    }

    @MainActor func testThreeYearsOfHistoryAllOrNothing() throws {
        let messages = CRService.longHistory()
        XCTAssertEqual(messages.count,4386)
        for allow in [true,false] {
            var m = CRService(messages:messages)
            try m.deleteForMe(by:.alice,now:a)
            for line in CRStore.panics { m.send(line,by:.alice) }
            m.send(CRStore.reply,by:.jane)
            try m.request(by:.alice,now:b)
            let ticket = try m.review(by:.jane,now:b)
            XCTAssertEqual(ticket.count,4386)
            XCTAssertEqual(ticket.oldestDay,1095)
            XCTAssertEqual(ticket.newestDay,0)
            XCTAssertTrue(ticket.hasAudio && ticket.hasPhotos)
            let copy = m.history(.jane)
            XCTAssertEqual(m.history(.alice).count,4)
            if allow { try m.confirm(ticket,by:.jane,now:b) }
            else { try m.decline(by:.jane,now:b) }
            XCTAssertEqual(m.history(.jane),copy)
            XCTAssertEqual(m.history(.alice),allow ? copy : Array(copy.suffix(4)))
            XCTAssertEqual(m.restoredIDs.count,allow ? 4386 : 0)
            XCTAssertThrowsError(try m.confirm(ticket,by:.jane,now:b))
            m.send(CRStore.thanks,by:.alice)
            let rows=m.history(.alice)
            XCTAssertEqual(rows.count,allow ? 4391 : 5)
            XCTAssertEqual(rows.count,Set(rows.map(\.id)).count)
        }
    }
    func testEmptyScopeCannotBeApproved() throws {
        var m = try pending()
        for id in 1...6 { m.removeFromJane(id) }
        let ticket = try m.review(by:.jane,now:b)
        XCTAssertEqual(ticket.count,0)
        XCTAssertThrowsError(try m.confirm(ticket,by:.jane,now:b))
        XCTAssertEqual(m.history(.alice),[])
    }
}
