# NanoShrimp

<img src="NanoShrimp.gif" width="210" alt="A shrimp falls asleep, springs upright and winks">

A small, open-source posture reminder for macOS 14 or later. NanoShrimp uses the Mac camera and Apple Vision to compare your current position with one you choose. It works offline with no accounts or external dependencies.

![NanoShrimp startup window](Preview.png)

## First use

1. Open NanoShrimp. Use **Preview joke** to try the black screen and chime for three seconds without opening the camera.
2. Click **Start camera** and allow camera access. Keep the camera still and face the screen. Try to include both shoulders in the picture.
3. Sit comfortably upright. Click **Save upright position** and hold still for three seconds.
4. Return to work. You can close the window while tracking. Click the camera icon in the menu bar to show NanoShrimp, stop the camera, or quit.

After eight seconds of sustained change, every connected screen goes black and shows the same joke. The chime plays once. Return to your saved position to clear the screen or click **Stop camera**. At less than 100% dimming, clicks pass through to the app underneath. You can also stop the camera in the menu bar or press Command–Period while NanoShrimp is active. NanoShrimp leaves hardware brightness unchanged.

Raise sensitivity for smaller movements. Increase the delay if you often look down to read. Set dimming to 0% for a message without darkening. Use **Recalibrate** after moving your chair, screen or camera. If camera access is denied, enable NanoShrimp in System Settings → Privacy & Security → Camera and reopen it.

![Black screen with a posture joke](Joke.png)

Each reminder and preview picks another line from a shuffled list. All 12 lines appear before any repeat. Edit `Sources/Jokes.swift` to add your own.

## How it works

NanoShrimp looks for a single face about six times per second. During calibration it takes the median face height in the frame, face width and, when visible, the distance between the face and shoulders. A lower face, a larger face or a smaller head-to-shoulder gap combined with head movement can trigger a reminder. A short moving average and a delay help ignore brief changes. If your face disappears or video stops, NanoShrimp clears the dimming.

These are estimates from a front view. NanoShrimp cannot directly measure the curve of your back. Looking down, turning your head, moving your chair closer or changing the camera angle can affect the result. Automatic camera framing can also hide changes in distance. If reminders seem inconsistent, check lighting, turn off Center Stage and recalibrate.

## Privacy

Video is processed in memory on your Mac. NanoShrimp does not record or upload video, request microphone access or use a network service. Your reference stays in memory until you quit, recalibrate or switch cameras. Only reminder preferences are saved to macOS user defaults. The camera starts only when you choose to start it. Tracking stops when the displays sleep or the user session becomes inactive.

## Build from source

Install Apple's Command Line Tools for Xcode with a recent Swift compiler and macOS SDK. From this folder run

```sh
./build.sh
open build/NanoShrimp.app
```

The script runs the posture tests, draws the app icon, builds for the current Mac's processor, and signs the bundle locally. You can move the app to Applications. The local build has no Apple Developer ID signature or notarization. Rebuilding may prompt for camera access again.

The detection logic is in `Sources/Posture.swift` and the camera pipeline is in `Sources/Camera.swift`. The tests in `Tests/main.swift` use synthetic measurements and require no camera.

## Mascot

The dashboard and joke screen animate the shrimp from `Sources/Shrimp.swift`. Turn on **Reduce motion** in macOS Accessibility settings for a still mascot. The Mac app icon uses the same drawing in a fixed pose. To export a looping GIF and the icon PNGs, run `build/icon --gif` after building. The files appear in `build/NanoShrimp.gif` and `build/NanoShrimp.iconset/`.

## License

MIT. See [LICENSE](LICENSE).
