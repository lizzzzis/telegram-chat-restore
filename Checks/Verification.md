# Verification

The standalone project was built from the files in this submission on Apple silicon with Xcode 27.2 and iOS 27.2 Simulator.

| Check | Result |
| --- | --- |
| Local service, state and assets | 17 tests passed, including the composer icons, the six-second stereo audio asset, denial, expiry, blocked requests, stale consent, repeated approval, both-sided deletion and uniqueness after a 4,386-message merge. |
| Interactive UI | 4 tests passed, covering the expiry label and its placement above the action button, approval, dismissal and decline, swipe-to-delete with Undo, and typing and sending a message with the 44 × 44 pt send target. |
| Two simulators | 2 paired UI tests passed separately through the capture script. The default single-device run skips these two cases. |
| Patch | Regenerated from the packaged Swift, Metal and assets. Identical to the supplied patch. Applied with strict whitespace checks to the pinned Telegram-iOS checkout. |
| ChatListUI | Built the patched ChatListUITests target for arm64 Simulator with fake signing. Xcode 27.2 was used with the upstream 27.1 version check overridden. The Telegram host was compiled only. |

[Passed cases](Tests.txt) · [Run instructions](../SOURCES.md) · [Integration limits](../INTEGRATION.md)

The two presentations use the same simulator recordings. Both exports were decoded in full. Each has 2,874 frames at 60 fps and lasts 47.90 seconds. Frame timestamps increase at 1/60-second intervals. Neither presentation has an audio track. The playable music is part of the app.

At 8.15 seconds in both exports, the caret first appears as the software keyboard starts rising. The tap precedes that frame. Both exports use the same event times. Jane’s screen was checked in the chat list, open chat, keyboard transition and approval sheet for the Simulator Home indicator.

All binary objects in the patch were decoded. The single music file matches the bundled stereo AAC asset byte for byte. The labels in the Xcode app and the applied patch both read “Your request expires in 24 hours”.

| File | SHA-256 |
| --- | --- |
| 01-Chat-Restore-Video.mp4 (separate video) | `3253a4342830b7c28651eb4cc61033357b2368be0b1b87074d9c81fc55e33220` |
| 01-Chat-Restore-Video-4K.mp4 (separate video) | `03178bc499bc7ea4c9bdf84424832dcfb084da912e27518d73a26e0157b57431` |
| telegram-ios.patch | `8d20c088a0c7ca24061e4bd664390ce57a05c76bdc60741854a76c6093c88ca5` |
| voice.m4a | `a7a38718e251dd468319d050fd401f63781b177a26deb73450813c2167d2fbe6` |
