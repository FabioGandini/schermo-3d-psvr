# PSVR 3D Screen

**English** | [Italiano](README.it.md)

Use a PlayStation VR (PSVR1) as a 3D screen on Windows, to watch the 3D videos you open in Chrome.
No Steam, SteamVR, controllers or extra downloads needed.

![The page with its three steps, the adjustments and the preview](schermate/pagina.png)

*The screenshots use a computer-drawn test scene.*

## What you need

- Windows 11 (tested on Windows 11 Pro) and Google Chrome
- A PSVR1 with its Processor Unit (the small box) and power supply
- A free HDMI output on the graphics card and a USB port

## 1. Connect the headset

1. Connect the power supply to the Processor Unit.
2. Run an HDMI cable from the **graphics card** to the **HDMI PS4** input of the Processor Unit.
3. Connect the USB cable from the Processor Unit to the PC.
4. Plug the headset into the Processor Unit and turn it on.
5. Press `Win+P` and choose **Extend**. The headset must not be the main display.

## 2. Install (only once)

1. Download the files with **Code → Download ZIP** and extract them to a permanent folder that you will not move later.
2. Open PowerShell in that folder and create the desktop icon:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\crea-icona.ps1
   ```

3. Close any program that is using the headset, turn it on and double-click the **Schermo 3D PSVR** icon.
4. If the driver is missing, **Install driver** appears at the top. Press it and accept the Windows administrator request.
5. When the page asks for it, **turn the headset off and on again**.

If the button does not work, you can install the driver by hand from PowerShell **as administrator**, with the headset on:

```powershell
powershell -ExecutionPolicy Bypass -File .\installa-driver.ps1
```

**What changes on your PC:** the script assigns the WinUSB driver, which is built into Windows, only to the PSVR command channel
(USB `054C:09AF`, interface 5). With the standard driver that channel is read-only and 3D cannot be turned on.
Display, audio and sensors are left alone. The driver applies to the USB port in use: if you change port, the button appears again.

## 3. Watch a video

1. With the headset on, double-click the **Schermo 3D PSVR** icon. The page language is chosen at the top right.
2. Press **1. Connect the headset** and pick "PS VR". "Headset connected" must appear.
3. Start the video in a normal Chrome window, press **2. Choose the video** and select that tab. Then make the video full screen on its site.
4. Choose the right **Format** (see below).
5. Press **3. Watch in the headset** and allow Chrome to manage your displays if it asks.
6. Put on the headset and press `R` to center the screen.

This is the image sent to the headset, one half per eye. The curvature compensates for the lenses:

![Image sent to the headset](schermate/visore.png)

### Which format to choose

![How to recognize the formats](schermate/formati.png)

| What you see on the site | Format |
|---|---|
| Two normal images side by side | 3D side by side |
| Two images side by side, almost square, curved or distorted at the edges | VR 180° side by side |
| Two images, one above the other | 3D top/bottom |
| Two panoramic images, one above the other | VR 360° top/bottom |
| A single image | Normal 2D video |

### Keys while watching

| Key | Effect |
|---|---|
| `R` | puts the screen back in front of you |
| `+` `−` or mouse wheel | closer and farther |
| `→` `←` | brings the image toward you or pushes it away |
| `↑` `↓` | taller or shorter image |
| `,` `.` | less or more sharpness |
| `K` `L` | eye distance, 1 mm at a time: helps if you see double or your eyes get tired |
| `0` | resets depth, height, sharpness and eye distance |
| `S` | swaps the eyes, if depth looks inverted |
| `Esc` | exits. If it does not respond, hold mute on the cable or double-click the app icon again |

### Buttons on the headset cable

| Button | Effect |
|---|---|
| mute (microphone) | puts the screen back in front of you |
| hold mute for about a second | leaves the headset view and brings the page back to the monitor |
| `+` `−` | brings the screen closer or farther |

`+` and `−` also keep changing the volume of the headset earphones.

## 4. Play games with the headset as a normal display

1. Turn on the headset and double-click the **Schermo 3D PSVR** icon. You can close the page right away: steps 1, 2 and 3 are not needed.
2. In the game's graphics settings choose the headset as the display, at 1920×1080.
3. Use the buttons on the cable to center the screen and bring it closer.

The image is 2D. Every size change also centers the screen. At one point of the range, toward the small sizes, the headset shows a spinner for a couple of seconds: this is normal and goes away by itself.

### Move the view with your head

Head movement can replace mouse movement. It is always off at startup.

| Button on the cable | Effect |
|---|---|
| mute held for about a second | turns it on or off, with a sound from the PC |
| `+` `−` while it is on | sensitivity |
| short press on mute | centers the screen, as usual |

- While it is on, the screen stays fixed in front of your eyes. When you turn it off, it goes back to a fixed place in the room.
- It only acts when a full-screen window is in front. Turn it off in menus and maps, where it would move the pointer.
- Tested with Red Dead Redemption 2 (Story mode) using mouse and keyboard. With a controller connected the game ignores the mouse, and so your head too: turn the controller off.
- Other games may ignore a simulated mouse.
- **Single player only.** Do not use it in online games: an anti-cheat could mistake it for a cheat.

## Files on your PC

With **Open a file from this PC** the app detects the 3D format from the file name (for example `HSBS`, `Half-OU`, `VR180`) or from its proportions. If it cannot tell, it says so and you choose the format yourself.

Play, pause, 10 seconds back and forward and a seek bar appear below the preview. While wearing the headset:

| Control | Effect |
|---|---|
| `Space` | pause and resume |
| `A` `D` | 10 seconds back and forward |
| moving the mouse | shows the controls for 3 seconds; click the buttons or the bar |

The mouse works if it is on the headset display.

Adjustments made on a file apply only to files of that format. Your usual ones come back when you choose a video from a site or reopen the page.

## WebXR sites (experimental)

`estensione-webxr` is a Chrome extension that presents the PSVR to web pages as a WebXR headset, without SteamVR. It moves the Chrome window to the headset, corrects the image for the lenses and passes head rotation to the page.

It is a first trial: **it only acts on the [official WebXR samples](https://immersive-web.github.io/webxr-samples/)**, and so far it has been tested with a simulated headset, not yet on a real one.

1. Open `chrome://extensions`, turn on **Developer mode**, press **Load unpacked** and choose the `estensione-webxr` folder.
2. Turn on the headset and open the **Schermo 3D PSVR** app: it must stay open.
3. On the extension page press **Connect the headset**. All three lines must turn green.
4. Open the [demo page](https://immersive-web.github.io/webxr-samples/immersive-vr-session.html) and press **Enter VR**.

| Control | Effect |
|---|---|
| mute on the cable, or `R` | centers the view |
| mute held for about a second, or `Esc` | exits and puts the window back on the monitor |
| mouse click or `Space` | selects what you are looking at |

There is no support for hand controllers or for head position, only rotation.

## Saved settings

Closeness and height are remembered for each format. Language, format and adjustments are saved in `Documents\Schermo 3D PSVR\impostazioni.json`. To start over, delete that file while the page is closed. The screen size for games is in `dimensione-schermo.txt` and the head sensitivity in `sensibilita-testa.txt`, in the same folder.

Closeness and height have no effect in the VR 180° and 360° formats.

## Troubleshooting

| Problem | What to do |
|---|---|
| "It does not accept commands" | Turn the headset off and on, then press 1 again. If **Install driver** appears, press it. |
| The device list is empty | The headset is off or the USB cable is unplugged. |
| "The headset is in use" | Close SteamVR, iVRy or other windows of this page. |
| "I cannot find the headset display" | Turn on the headset, press `Win+P` and choose Extend. |
| The keys do not respond | Click the headset image: your last click was on another window. |
| Squashed image | Check the format and that the video is full screen, then correct with `↑` and `↓`. |
| Black screen | The site probably uses copy protection. |
| No sound from the headset earphones | Try selecting the headset as the Windows audio output. |

At the bottom of the page, **Technical details** shows the commands sent and the detected proportions.

## Restore the original driver

With the headset on, right-click `ripristina-driver.ps1` and choose **Run with PowerShell**. This script has not been tested yet.
iVRy and similar programs may need this restore first.

## Limits

- The video must already be in 3D: a normal video stays 2D.
- Only head rotation is tracked, not movement.

## How it works

- `avvia.ps1` starts a small service reachable only from this PC (`localhost:47853`), serves the page, checks the driver, saves the settings and sends commands to the headset through WinUSB. It also reads the buttons on the cable. It closes by itself about 3 minutes after you close the page and turn off the headset.
- `schermo-3d-psvr.html` captures the Chrome tab, reads the sensors with WebHID and draws the image for both eyes with WebGL.

## Credits

Headset protocol and lens correction are derived from these projects:
[Monado](https://gitlab.freedesktop.org/monado/monado), [OpenHMD](https://github.com/OpenHMD/OpenHMD),
[PSVRFramework](https://github.com/gusmanb/PSVRFramework) and [psvr](https://github.com/thestr4ng3r/psvr).

Unofficial project, not affiliated with Sony Interactive Entertainment.
