# Source map

[Official Telegram-iOS repository](https://github.com/TelegramMessenger/Telegram-iOS) at commit `4334a025cfdfcbf10ed5d98d5f07914797e7c19f`. The patch targets that checkout. The composer icons, tab icons and background come from the same revision.

- [ChatListController](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/ChatListUI/Sources/ChatListController.swift#L825) supplies the folder menu entry point. The same file has the [one-sided deletion label](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/ChatListUI/Sources/ChatListController.swift#L5147).
- The composer uses the original [send plane](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Images.xcassets/Chat/Input/Text/SendIcon.imageset/send.pdf) and [emoji icon](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Images.xcassets/Chat/Input/Media/EntityInputEmojiIcon.imageset/emoji.svg). The send control is interactive. The emoji icon is a visual reference only.
- The native tab bar uses the three original Telegram [Contacts](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Images.xcassets/Chat%20List/Tabs/IconContacts.imageset/ic_tb_contacts.pdf), [Chats](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Images.xcassets/Chat%20List/Tabs/IconChats.imageset/ic_tb_chats.pdf) and [Settings](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Images.xcassets/Chat%20List/Tabs/IconSettings.imageset/ic_tb_settings.pdf) PDF templates. The bundled art has a local asset name. Selection and tint use the system tab bar.
- [Chat list rows](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/ChatListUI/Sources/Node/ChatListItem.swift#L2517) use the pinned background token. The [night theme](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramPresentationData/Sources/DefaultDarkPresentationTheme.swift#L487) defines `#1C1C1D` and the [day theme](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramPresentationData/Sources/DefaultDayPresentationTheme.swift#L543) defines `#F7F7F7`. The prototype extends the tint through the header, adds a slight highlight there and ends it at the last pinned row.
- [Gift offer bubble](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Components/Chat/ChatMessageGiftOfferBubbleContentNode/Sources/ChatMessageGiftOfferBubbleContentNode.swift#L129) and [gift bubble](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Components/Chat/ChatMessageGiftBubbleContentNode/Sources/ChatMessageGiftBubbleContentNode.swift) informed the card and button interaction.
- [Glass background](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Components/GlassBackgroundComponent/Sources/GlassBackgroundComponent.swift#L682) and [sheet motion](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/Components/SheetComponent/Sources/SheetComponent.swift#L340) informed the presentation. The demo uses SwiftUI glass effects, system sheets, native list actions and local spring transitions. The app keeps one navigation bar above the inbox and conversation. The left capsule narrows into Back, the action group slides to the center and the compose button gives way to the avatar. The request keeps an opaque gradient while the button scales. Both native sheets dim the content behind them. The background stops accepting touches and accessibility focus until dismissal.
- [Dust shader](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Components/DustEffect/Metal/DustEffectShaders.metal) and [layer](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Components/DustEffect/Sources/DustEffectLayer.swift) show Telegram’s deletion effect. The new `ChatRestoreDust.metal` uses SwiftUI’s shader interface and samples each rendered message to reassemble it in place. It runs in the app, before video capture.
- [Bubble geometry](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramPresentationData/Sources/PresentationThemeEssentialGraphics.swift) and [message backgrounds](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/ChatMessageBackground/Sources/ChatMessageBackground.swift) informed the custom grouped contours, tails and spacing.
- [Chat background](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/TelegramUI/Resources/fqv01SQemVIBAAAApND8LDRUhRU.tgv) was decompressed into a bundled vector asset. Photos are credited in Photo-Credits.md. Jane’s six-second message plays [Snow at Eight](Music/README.md), an original tune synthesized in Swift. The score uses no recorded samples or speech synthesizers.
- The [Telegram deletion method](https://core.telegram.org/method/messages.deleteHistory) and [FAQ](https://telegram.org/faq#q-can-i-delete-my-messages) describe existing deletion behavior. The request, consent and restore service in this project are proposals.

## Check the Telegram-iOS patch

Use a separate, clean checkout of [Telegram-iOS at the pinned revision](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f). Start in this repository. Set `TG` to that checkout.

```sh
TG=/path/to/clean/Telegram-iOS
git -C "$TG" rev-parse HEAD
git -C "$TG" apply --check --whitespace=error "$PWD/telegram-ios.patch"
```

The check leaves the checkout unchanged. To install the demo on a separate development branch of that checkout, run `git -C "$TG" apply "$PWD/telegram-ios.patch"`. To regenerate the patch from the standalone sources and assets, use `python3 Checks/Sync.py "$TG"` with a clean checkout. This overwrites the local patch file.

The patch adds a **Chat Restore Demo** action to the chat folder tab’s long-press menu. The presenter is gated by `CHAT_RESTORE_DEMO`, the simulator target and an iOS 17 availability check. The Bazel debug configuration supplies the flag and demo resources. The action opens the local sample conversation.

The patched `//submodules/ChatListUI:ChatListUITests` target compiled on the arm64 simulator configuration using Telegram’s build tools and fake signing. Only the standalone app was run. Full client launch, resource loading inside the Telegram host and live account behavior remain unverified.

## Standalone tests

Select the **ChatRestoreDemo** scheme in Xcode and use **⌘U**. The two paired capture tests require [separate simulators](Presentation/README.md) and skip on a normal run.

For a command-line run, choose a simulator identifier from `xcrun simctl list devices available` and set `SIMULATOR_ID` in your shell.

```sh
xcodebuild -project ChatRestoreDemo/ChatRestoreDemo.xcodeproj \
  -scheme ChatRestoreDemo -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
  -parallel-testing-enabled NO test
```

## Source notices

The upstream files and artwork linked above retain their original attribution and terms. [Verified-source.txt](Checks/Verified-source.txt) lists the original Git blob IDs. [Photo-Credits.md](Photo-Credits.md) covers the demo images. This independent concept is unaffiliated with Telegram.
