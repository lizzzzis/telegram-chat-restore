# Snow at Eight

An original six-second Christmas tune for Jane’s message in Chat Restore. The melody is in D major, with four bars of 6/8. The Swift source synthesizes struck bells, plucked strings, sustained chords and sleigh bells. All sounds are generated from oscillators and envelopes. No speech engine, third-party recordings or sample libraries are used.

[Play the bundled recording](../ChatRestoreDemo/App/Art.xcassets/cr-voice.dataset/voice.m4a) · [Read the score and synthesis code](SnowAtEight.swift)

To render a fresh copy on macOS with Xcode 27.2, run these commands from the repository root.

```sh
out=$(mktemp -d)
xcrun swiftc -O Music/SnowAtEight.swift -o "$out/snow"
"$out/snow" "$out/SnowAtEight.wav"
afconvert -f m4af -d aac -b 192000 -q 127 "$out/SnowAtEight.wav" "$out/voice.m4a"
afinfo "$out/voice.m4a"
```

The app plays the 48 kHz stereo AAC file through AVAudioPlayer. The 40 bars in the bubble show the relative RMS levels of successive 150 ms sections of the original PCM recording. The same asset is included in the Telegram-iOS patch. The video leaves the play button untouched.
