# Recording the demo

The interactive app runs on one simulator. The submission video uses two dedicated iPhone 17 Pro simulators on iOS 27.2 with portrait displays of 1206 × 2622 pixels. Use English software keyboards and dismiss any first-use prompts. The script runs only against the two simulator IDs you specify. It sets their status bars to 09:41 with a full battery for recording.

From the repository root, run `xcrun simctl list devices available`. Set `JANE_UDID` and `ALICE_UDID` to distinct simulator IDs and choose an output directory that does not exist yet.

```sh
export JANE_UDID='simulator-id-for-jane'
export ALICE_UDID='simulator-id-for-alice'
zsh Presentation/Record.command "$HOME/Desktop/ChatRestoreCapture"
```

[Record.command](Record.command) builds the app and UI tests, compiles the renderer and starts [Pair.py](Pair.py). Two XCUITests press the keyboard keys, tap the real controls and check the draft and the result. A local relay exchanges fixed scenario events through simulator cache files. Each phone uses its own sample history. Jane’s approval triggers the restoration event.

The output directory contains the two raw captures, event timings, test logs and **01-Chat-Restore-Video.mp4**. Keep device logs and test bundles local. To clear the recording overrides afterwards, run

```sh
xcrun simctl status_bar "$JANE_UDID" clear
xcrun simctl status_bar "$ALICE_UDID" clear
```

## Presentation timing

[DynamicPerspective.swift](DynamicPerspective.swift) combines both continuous recordings on one playback clock. When Jane opens Alice’s chat, the renderer measures the transition from the first moving frame. It plays each distinct recorded step once at 60 fps. If the sequence cannot be identified reliably, it keeps the original timestamps. It accelerates typing by 2.5× for Jane and 2.2× for Alice and uses short speed ramps around taps. Jane taps the message field once. When the simulator pauses on its first keyboard launch, the renderer moves that pause before the touch. It samples the recorded keyboard motion at 60 fps, starting with the frame that shows the caret and the first upward movement together. If the motion cannot be identified, the renderer keeps the normal playback schedule. The phone tilts on the send and restore buttons. Touch indicators, bubbles, sheets and the Metal effect come from the app. The presentation is silent.

The iOS 27.2 Simulator captures the Home indicator on Jane’s dark screen. The renderer removes it from the exported video using nearby pixels from each frame. This correction covers only the 144 × 5 pt strip in the bottom safe area of Jane’s display. The source recordings and system gestures stay unchanged.

To rerender from a new capture, set `CAPTURE` to the directory containing Jane.mp4, Jane.txt, Alice.mp4 and Alice.txt. The command writes to a new temporary directory.

```sh
work=$(mktemp -d)
xcrun swiftc -O Presentation/DynamicPerspective.swift -o "$work/render"
"$work/render" "$CAPTURE" "$work/video.mp4" 1440 --buttons-only
```

To export the square 4K version from the same recordings, run

```sh
"$work/render" "$CAPTURE" "$work/video-4K.mp4" 3840 --buttons-only
```

The two exports use the same camera and playback timing. The 1440 × 1440 file uses H.264. The 3840 × 3840 version uses HEVC. The simulator sources are 1206 × 2622. Both videos run at 60 fps for 48.42 seconds. Timing may vary when recording another run.
