# Chat Restore for Telegram iOS

Alice taps **Delete for Me** and loses three years of messages. Jane still has the conversation. Alice can ask Jane to restore the missing history to their original chat.

| Alice sends a request | Jane reviews 4,386 messages | Alice gets the history back |
|:---:|:---:|:---:|
| ![Request sheet with a 24-hour expiry](Preview/request.jpg) | ![Message count, media and date range before approval](Preview/review.jpg) | ![Restored bubbles forming above the new messages](Preview/restore.jpg) |

**What runs here**  
A native iOS prototype with a local Swift service and fictional data. The [Telegram-iOS patch](telegram-ios.patch) adds a debug entry to ChatListUI. Real accounts, network requests and server-side restoration are outside this build.

## Run on one iPhone simulator

Open [ChatRestoreDemo.xcodeproj](ChatRestoreDemo/ChatRestoreDemo.xcodeproj) in Xcode. Select **ChatRestoreDemo**, choose an iPhone simulator and press **⌘R**. Tested with Xcode 27.2 and iOS 27.2 on Apple silicon. No Telegram account, API keys or extra packages are needed.

1. As **Jane**, wait for Alice’s three messages. Open Alice’s chat, tap the suggested reply above the composer and press Send.
2. Tap the phone name to switch to **Alice**. Her copy only contains the new messages. Wait for the banner, then tap **Restore Chat History → Send Request**.
3. Switch to **Jane**. Tap **Review Request**. Check the dates, count and media types. Swiping the sheet down keeps the request open. Tap **Restore Entire Chat** to approve.
4. Switch to **Alice**. The older messages appear above the conversation. Check the pin, photo, voice message and receipt. Send **THANK YOU!!!** and switch back to Jane.

To test a refusal, choose **Demo → Restart Story** and select **Decline Request** during review. To start before deletion, choose **Demo → Try Chat Deletion**, swipe left on Jane, then tap **Delete → Delete for Me**. Let Undo expire and open Jane from Contacts.

Tap Play on the six-second message to hear [Snow at Eight](Music/README.md). The same message is available after restoration.

## What consent covers

- Only Jane can approve Alice’s request. It expires after 24 hours. Alice can cancel it.
- Jane approves the entire eligible history in one step. If an older message changes, approval requires a fresh review.
- Jane’s copy stays intact. The merge preserves the original message IDs, authors and dates. New messages stay in place without duplicates.
- Deletion for both stays final. Secret Chats, groups, protected content and disappearing messages are excluded.

The demo resets on relaunch. Only Jane and Alice share an interactive conversation. The long history uses repeating sample dialogue. Other inbox rows, attachments and the microphone are visual examples.

## Review the implementation

| Area | Source |
| --- | --- |
| Eligibility, expiry, consent and merge | [RestoreService.swift](ChatRestoreDemo/App/RestoreService.swift) |
| Role changes and request state | [Store.swift](ChatRestoreDemo/App/Store.swift) |
| Conversation, banner, card and sheets | [Screens.swift](ChatRestoreDemo/App/Screens.swift) |
| Touch feedback and particle effect | [Motion.swift](ChatRestoreDemo/App/Motion.swift) · [ChatRestoreDust.metal](ChatRestoreDemo/App/ChatRestoreDust.metal) |
| Model and UI tests | [Unit tests](ChatRestoreDemo/Tests/ChatRestoreTests.swift) · [UI tests](ChatRestoreDemo/UITests/ChatRestoreUITests.swift) |
| Telegram client and server scope | [Patch instructions](SOURCES.md) · [Integration notes](INTEGRATION.md) |

## Demo video

The submitted video combines two iOS Simulator recordings. Each phone stays in its own role. XCUITest taps the system keys and controls. The app renders every chat interaction and the restoration effect. The presentation renderer adds the phone frames, camera motion, backgrounds and timing changes, including faster typing. See [Recording the demo](Presentation/README.md) to reproduce it.

[Verification](Checks/Verification.md) · [Telegram source references](SOURCES.md) · [Photo credits](Photo-Credits.md)
