import XCTest

final class ChatRestoreUITests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        if name.contains("TwoPhones") {
            guard ProcessInfo.processInfo.environment["CR_PAIR"] == "1" else { return }
            app.launchArguments += ["-film","-paired",name.contains("Alice") ? "-alice" : "-jane"]
        }
        if name.contains("Swipe") { app.launchArguments = ["-delete-demo"] }
        app.launchArguments += ["-AppleLanguages","(en)","-AppleLocale","en_US"]
        app.launch()
    }
    @discardableResult private func ready(_ name: String, timeout: Double = 10, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let item = app.buttons[name].firstMatch
        if !item.exists { XCTAssertTrue(item.waitForExistence(timeout:timeout),name,file:file,line:line) }
        if !item.isEnabled { XCTAssertTrue(item.wait(for:\.isEnabled,toEqual:true,timeout:timeout),name,file:file,line:line) }
        if !item.isHittable { XCTAssertTrue(item.wait(for:\.isHittable,toEqual:true,timeout:timeout),name,file:file,line:line) }
        return item
    }
    func press(_ name:String) { ready(name).tap() }
    func photo(_ name:String) {
        let artifact = XCTAttachment(screenshot:app.screenshot())
        artifact.name = name
        artifact.lifetime = .keepAlways
        add(artifact)
    }
    func openAfterArrival() {
        let row=app.buttons.matching(NSPredicate(format:"identifier == 'open' AND label CONTAINS 'HOW DID I DO THAT?!'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout:12))
        row.tap()
    }
    func start() {
        openAfterArrival()
        ready("pin")
        ready("voice")
        press("suggest")
        press("send")
        photo("01-Jane-full")
        press("switchPhone")
        ready("ask")
        XCTAssertFalse(app.buttons["pin"].exists)
        XCTAssertFalse(app.buttons["voice"].exists)
        photo("02-Alice-banner")
        press("ask")
        let expiry = app.descendants(matching: .any)["requestExpiry"].firstMatch
        XCTAssertTrue(expiry.waitForExistence(timeout: 4))
        XCTAssertEqual(expiry.label, "Your request expires in 24 hours")
        XCTAssertTrue(expiry.frame.maxY < ready("request").frame.minY)
        press("request")
        ready("pending")
        press("switchPhone")
        ready("review")
        photo("03-Jane-card")
        press("review")
    }
    func testApproveEntireHistoryFromSecondPhone() {
        start()
        ready("approve")
        XCTAssertTrue(app.staticTexts["4,386 messages"].waitForExistence(timeout:4))
        XCTAssertFalse(app.buttons["item-3"].exists)
        XCTAssertEqual(ready("approve").label,"Restore Entire Chat")
        photo("04-Jane-summary")
        press("approve")
        let receipt = app.staticTexts["You restored Alice’s chat history"]
        XCTAssertTrue(receipt.waitForExistence(timeout:5))
        XCTAssertTrue(receipt.wait(for:\.isHittable,toEqual:true,timeout:4))
        photo("11-Jane-approved")
        press("switchPhone")
        XCTAssertTrue(app.staticTexts["4,386 messages restored"].waitForExistence(timeout:5))
        ready("pin")
        XCTAssertTrue(app.staticTexts["Our cabin view 🥹"].exists)
        press("suggest")
        press("send")
        XCTAssertTrue(app.staticTexts["THANK YOU!!!"].waitForExistence(timeout:5))
        for text in ["I DELETED OUR CHAT!!!","OMG","HOW DID I DO THAT?!","THANK YOU!!!"] {
            XCTAssertEqual(app.staticTexts.matching(NSPredicate(format:"label == %@",text)).count,1,text)
        }
        photo("05-Alice-result")
        press("switchPhone")
        XCTAssertTrue(app.staticTexts["THANK YOU!!!"].waitForExistence(timeout:4))
        photo("09-Jane-thanks")
        press("back")
        let alice=ready("open")
        XCTAssertTrue(alice.label.contains("THANK YOU!!!"))
        photo("10-Jane-inbox")
    }
    func testReviewCanCloseWithoutDismissingRequest() {
        start()
        ready("decline")
        // Drag the system handle. The inner scroll view can consume a swipe on the summary.
        let handle = ready("Sheet Grabber")
        let startPoint = handle.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5))
        let endPoint = app.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.97))
        startPoint.press(forDuration:0.12,thenDragTo:endPoint)
        XCTAssertTrue(app.buttons["decline"].waitForNonExistence(timeout:4))
        press("review")
        press("decline")
        press("switchPhone")
        XCTAssertTrue(app.staticTexts["Request declined"].waitForExistence(timeout:5))
        XCTAssertFalse(app.buttons["pin"].exists)
        XCTAssertFalse(app.buttons["voice"].exists)
        XCTAssertFalse(app.buttons["ask"].exists)
        photo("06-Alice-declined")
    }
    func testSwipeDeleteUndo() {
        ready("open").swipeLeft()
        photo("07-Swipe")
        if app.buttons["remove"].exists { press("remove") } else { press("Delete") }
        press("onlyMe")
        press("undo")
        press("open")
        ready("pin")
        ready("voice")
    }

    private func pause(_ seconds:TimeInterval) { Thread.sleep(forTimeInterval:seconds) }
    private func compose(_ text:String, shouting:Bool = false) {
        let field = app.descendants(matching:.any).matching(identifier:"message").firstMatch
        XCTAssertTrue(field.isHittable || field.wait(for:\.isHittable,toEqual:true,timeout:6))
        let idleHeight = field.frame.height
        field.tap()
        let kb = app.keyboards.firstMatch
        let initial = kb.keys[shouting ? "T" : "Y"]
        XCTAssertTrue(initial.isHittable || initial.wait(for:\.isHittable,toEqual:true,timeout:7),
                      "Show the English software keyboard on the dedicated simulator.")
        let shift=kb.buttons["shift"].firstMatch
        if shouting { shift.doubleTap() }
        var symbols = false
        for c in text {
            if c.isPunctuation && !symbols {
                kb.keys["more"].tap()
                symbols = true
            }
            let name = c == " " ? "space" : String(c)
            kb.keys[name].tap()
            if c == " " { symbols = false }
        }
        XCTAssertEqual(field.value as? String,text)
        pause(0.16)
        contact("send")
        XCTAssertTrue(app.staticTexts[text].exists || app.staticTexts[text].waitForExistence(timeout:4))
        XCTAssertLessThanOrEqual(field.frame.height,idleHeight + 1, "The empty composer must return to one line.")
        XCTAssertTrue(kb.exists, "Sending should leave the keyboard in place.")
        let bubble = app.staticTexts[text].firstMatch
        XCTAssertTrue(bubble.isHittable)
        XCTAssertLessThan(bubble.frame.maxY,field.frame.minY)
        pause(0.28)
        bubble.press(forDuration:0.18)
        XCTAssertTrue(!kb.exists || kb.waitForNonExistence(timeout:4))
    }
    private func contact(_ name:String) {
        ready(name).press(forDuration:0.255)
    }
    // Two recording tests are started by Presentation/Record.command.
    // They never touch the avatar switcher of the manual demo.
    private func requirePair() throws {
        if ProcessInfo.processInfo.environment["CR_PAIR"] != "1" {
            throw XCTSkip("Use Record.command to start both simulators.")
        }
    }
    func testTwoPhonesJane() throws {
        try requirePair()
        let row = app.buttons.matching(NSPredicate(format:"identifier == 'open' AND label CONTAINS 'HOW DID I DO THAT?!'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout:65))
        pause(0.55)
        row.press(forDuration:0.24)
        // Read accessibility frames once both glass surfaces have settled.
        pause(0.55)
        ready("pin")
        ready("voice")
        pause(0.45)
        compose("You can request a chat restore.")
        pause(7.5)
        let review = ready("review",timeout:55)
        pause(1.18)
        let answer=app.staticTexts["You can request a chat restore."]
        XCTAssertTrue(answer.isHittable)
        XCTAssertLessThan(answer.frame.maxY,review.frame.minY)
        XCTAssertLessThan(review.frame.maxY,app.descendants(matching:.any).matching(identifier:"message").firstMatch.frame.minY)
        review.coordinate(withNormalizedOffset:CGVector(dx:0.51,dy:0.814)).press(forDuration:0.26)
        ready("approve")
        XCTAssertTrue(app.staticTexts["4,386 messages"].exists)
        pause(2.12)
        contact("approve")
        XCTAssertTrue(app.staticTexts["You restored Alice’s chat history"].waitForExistence(timeout:8))
        pause(10.5)
        XCTAssertTrue(app.staticTexts["THANK YOU!!!"].waitForExistence(timeout:50))
        pause(1.0)
        contact("back")
        XCTAssertTrue(ready("open").label.contains("THANK YOU!!!"))
        let next=app.buttons.matching(NSPredicate(format:"identifier == 'open' AND label CONTAINS 'typing'")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout:6))
        pause(2)
    }
    func testTwoPhonesAlice() throws {
        try requirePair()
        pause(16)
        ready("ask",timeout:85)
        XCTAssertFalse(app.buttons["pin"].exists)
        XCTAssertTrue(app.staticTexts["You can request a chat restore."].exists)
        pause(0.72)
        contact("ask")
        ready("request")
        pause(1.8)
        contact("request")
        ready("pending")
        pause(10.2)
        XCTAssertTrue(app.staticTexts["4,386 messages restored"].waitForExistence(timeout:35))
        ready("pin")
        XCTAssertTrue(app.staticTexts["Our cabin view 🥹"].exists)
        pause(0.62)
        compose("THANK YOU!!!",shouting:true)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format:"label == 'I DELETED OUR CHAT!!!'")).count,1)
        pause(10.3)
    }
    func testTypingAndSendingInDemo() {
        openAfterArrival()
        let editor = app.descendants(matching:.any).matching(identifier:"message").firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout:4))
        let screen = app.windows.firstMatch.frame
        let restingFrame = editor.frame
        if screen.width == 402 && screen.height == 874 {
            XCTAssertEqual(screen.maxY - restingFrame.midY, 48, accuracy: 1)
            XCTAssertEqual(restingFrame.minX - screen.minX, 85, accuracy: 1)
        }
        editor.tap()
        let tip=app.staticTexts.matching(NSPredicate(format:"label BEGINSWITH 'Speed up your typing'")).firstMatch
        if tip.waitForExistence(timeout:1.6), app.buttons["Continue"].exists { app.buttons["Continue"].tap() }
        photo("08-English-Keyboard")
        if screen.width == 402 && screen.height == 874 && app.keyboards.firstMatch.exists {
            XCTAssertEqual(restingFrame.minX - editor.frame.minX, 18, accuracy: 1)
            XCTAssertLessThan(editor.frame.maxY, app.keyboards.firstMatch.frame.minY)
        }
        XCTAssertFalse(app.buttons["send"].exists)
        app.typeText("Still here!")
        let send = app.buttons["send"]
        XCTAssertTrue(send.waitForExistence(timeout:2))
        XCTAssertTrue(send.isHittable)
        XCTAssertGreaterThanOrEqual(send.frame.width, 44)
        XCTAssertGreaterThanOrEqual(send.frame.height, 44)
        XCTAssertLessThan(abs(send.frame.midY - editor.frame.midY), 4)
        press("send")
        XCTAssertTrue(send.waitForNonExistence(timeout:2))
        XCTAssertTrue(app.staticTexts["Still here!"].waitForExistence(timeout:4))
    }
}
