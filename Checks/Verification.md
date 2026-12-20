# Verification

The standalone project was built from the files in this submission on Apple silicon with Xcode 27.2 and iOS 27.2 Simulator.

| Check | Result |
| --- | --- |
| Local service, state and audio | 16 tests passed, including the six-second stereo audio asset, denial, expiry, blocked requests, stale consent, repeated approval, both-sided deletion and uniqueness after a 4,386-message merge. |
| Interactive UI | 4 tests passed, covering the expiry label and its placement above the action button, approval, dismissal and decline, swipe-to-delete with Undo, and typing and sending a message. |
| Two simulators | 2 paired UI tests passed separately through the capture script. The default single-device run skips these two cases. |
| Patch | Regenerated from the packaged Swift, Metal and assets. Identical to the supplied patch. Applied with strict whitespace checks to the pinned Telegram-iOS checkout. |
| ChatListUI | Built the patched ChatListUITests target for arm64 Simulator with fake signing. Xcode 27.2 was used with the upstream 27.1 version check overridden. The Telegram host was compiled only. |

[Passed cases](Tests.txt) · [Run instructions](../SOURCES.md) · [Integration limits](../INTEGRATION.md)

The two presentations use the same simulator recordings. Both exports were decoded in full. Each has 2,922 frames at 60 fps and lasts 48.70 seconds. Frame timestamps increase at 1/60-second intervals. Neither presentation has an audio track. The playable music is part of the app.

All binary objects in the patch were decoded. The single music file matches the bundled stereo AAC asset byte for byte. The labels in the Xcode app and the applied patch both read “Your request expires in 24 hours”.

| File | SHA-256 |
| --- | --- |
| 01-Chat-Restore-Video.mp4 (separate video) | `99db001606b51f72b1d49579b17aa01bd7796c653469a7d7f0ba0b1a6edf0449` |
| 01-Chat-Restore-Video-4K.mp4 (separate video) | `8898150214edb539f36d05f7eccd8ba007f23ffbcec8bea7f0144e78a5eda4fc` |
| telegram-ios.patch | `d8b98dd7dd440eb37e7e4693ce87f22f34ae9b374f03b36d2a27bc3291f77937` |
| voice.m4a | `a7a38718e251dd468319d050fd401f63781b177a26deb73450813c2167d2fbe6` |
