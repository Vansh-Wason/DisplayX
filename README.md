<p align="center"><img src="screenshot-icon.png" width="560" alt="DisplayX"></p>

<h3 align="center">Your TV, as a picture frame.<br>A Google TV-style Home at a third of the memory.</h3>

<p align="center"><img src="docs/tour.gif" width="900" alt="DisplayX tour"></p>

## ✦ Why DisplayX

◆ **Glass that moves.** Focus springs between apps and stretches on the way, so you see where you are from the sofa.

<p align="center"><img src="docs/glass.gif" width="720" alt="The glass focus stretching from app to app"></p>

◆ **A new line every time you come Home.** It follows the hour, and the weather if you turn it on.

<p align="center"><img src="docs/greetings.jpg" width="900" alt="Three greetings on a real TV in one afternoon: Afternoon. Long day? / Five-minute break. Honest. / Something light? Brain's off."></p>

◆ **Frosted glass clock.** Your wallpaper shows through the digits, which stay readable on any picture.

<p align="center"><img src="docs/glass-clock.jpg" width="900" alt="The glass clock over city lights from space, on a real TV: Good morning. Big plans?"></p>

◆ **Continue watching.** Resume your shows in one press. The focused one grows, the rest step back.

<p align="center"><img src="docs/home.jpg" width="900" alt="Home on a real TV: Continue watching with one tile grown, posters blurred, and the apps row below"></p>

◆ **Menus on frosted glass.** Wi-Fi and inputs open right on Home; the gear opens your TV's own Settings.

<p align="center"><img src="docs/hover.jpg" width="600" alt="The Wi-Fi menu over the glass top bar, on a real TV"></p>

◆ **Settings on the TV.** Go up to the top bar and a DX icon slides out beside the gear: round icons or banners, your own
app order (the icons wiggle while you move them), dark wallpapers first, and Continue watching on or off.

<p align="center"><img src="docs/settings.jpg" width="600" alt="DisplayX settings on a real TV: App icons, Reorder apps, Smart wallpapers, Continue watching"></p>

◆ **Wallpaper mode.** After 5 s idle only the picture, the time and the greeting remain (dark pictures first each time, if you turn on
Smart wallpapers), with a new greeting every 2.5 minutes;
the next press just wakes it (play, pause and the other media keys still go to what is playing). Five dark NASA photos come
with it; add your own or use only those.

<p align="center"><img src="docs/wallpaper-mode.jpg" width="900" alt="Wallpaper mode on a real TV: only the aurora, the time and the greeting"></p>

<p align="center"><img src="docs/wake.gif" width="800" alt="Wallpaper mode wakes into Home, and the glass focus moves along the apps row"></p>

◆ **Light.** 64 MB against Google TV home's ~176 MB. No ads, no tracking, no account.

<sub>Real TCL Google TV. Posters blurred on purpose. The wake-up animation joins still captures with a recording of the apps row.</sub>

## ▸ Install in one command

**Get it:** on this page, **Code › Download ZIP** and unpack it, or `git clone https://github.com/Vansh-Wason/DisplayX`.
Windows needs nothing else; macOS and Linux need `curl` and `unzip` (macOS has both).

On the TV: **Settings › System › About**, press **Build** 7 times, then **Developer options › Wireless debugging › On**.<br>
<sub>Android TV 8 to 10 has no Wireless debugging: turn on **USB debugging** and **Network debugging** there, use `<tv ip>:5555` as the address, and choose **Always allow** when the TV asks.</sub>

On a computer on the same Wi-Fi, in the DisplayX folder. Windows (PowerShell):

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -Tv <address shown under Wireless debugging>
```

macOS or Linux (Terminal):

```bash
bash install.sh <address shown under Wireless debugging>
```

<sub>On a Mac, if it says "No route to host": System Settings › Privacy & Security › Local Network › turn on your terminal app.
The address under Wireless debugging changes its port each time that switch is turned on, so read it again before each run.</sub>

It pairs, asks four optional questions (arrow keys on Windows, a number on macOS and Linux), each showing what it costs,
then installs, adds the wallpapers and makes DisplayX your Home. Press Enter four times and nothing extra goes online:<br>
**wallpapers** (the five included pictures or yours) · **a name** (or none) · **weather** (off, found automatically, or your city) · **update notes** (off or on).<br>
The installer also grants the permissions, copies the theme and sets up the Home button, so installing the APK by itself is not supported.

<p align="center"><img src="docs/installer.png" width="900" alt="The installer's four choices in a PowerShell window"></p>

↺ **Undo:** on the TV, **Settings › Apps › DisplayX › Uninstall**, and your old Home is back (if you had switched it off, switch it on first). From a computer: the same command with
`-Uninstall` added (Windows), or `UNINSTALL=1 bash install.sh <address>` (macOS, Linux).<br>
<sub>Left on the TV afterwards, all harmless: the photos it copied (`Pictures/TV_Wallpapers`), the TV's accessibility switch (left on), the TV's own Home app (left enabled, if the installer had to enable it), and your computer in the TV's list of paired debugging devices (remove it under Wireless debugging, then turn debugging off).</sub><br>
↻ **Update:** run the same command again. **From 1.3 or older, download this folder again first:** its installer puts the old app back. It fetches the newest release each time and keeps your earlier answers unless you change them.<br>
<sub>Because it always fetches the newest release, no checksum is fixed in the installer. It prints the downloaded file's SHA-256; compare it with the one in the [release notes](https://github.com/Vansh-Wason/DisplayX/releases/latest).
To have the installer compare it and stop if it differs, give it that value: `-Sha256 <value>` (Windows) or `DISPLAYX_SHA256=<value>` before `bash` (macOS, Linux).</sub>

## ◉ How it compares

<p align="center"><img src="docs/compare.jpg" width="900" alt="cleanyourtv default next to DisplayX"></p>

| | Memory | Feel |
|---|---|---|
| Google TV home | ~176 MB + 96 MB background | Ads and rows of recommendations |
| **DisplayX** | **64 MB** | Your pictures, glass, Continue watching |
| cleanyourtv default | 29 MB | Minimal grid |

<sub>Memory measured on the same Google TV 14 emulator with the same apps; the DisplayX half of the picture is from a real TCL. On real TVs DisplayX measured 43 MB (1.8 GB Haier), 63–84 MB (2.4 GB TCL) and 79–99 MB (2 GB OnePlus 55Q1, Android 11, in a user's field test).</sub>

## ▣ Tested on

| Brand | Model | Year | Android | Home memory |
|---|---|---|---|---|
| TCL | 55Q6C | 2025 | Google TV 14 | 63–84 MB |
| Haier | MatrixTV DE | – | Google TV 14 | 43–68 MB |
| OnePlus | 55Q1 | 2019 | Android TV 11 | 79–99 MB |

<sub>Tried it on another TV? Open an issue with the brand, model, year, Android version and memory use, and it goes in this table.</sub>

## ✓ Safe by design

✓ **No account, no ads, no tracking.** It goes online only for poster images and, if you turn them on, the weather and a daily update note.<br>
✓ **Installs beside your TV's own Home.** Nothing is deleted, and it's undone in one command.<br>
✓ **Keeps your accessibility services.** TalkBack and others stay on.<br>
✓ **Tested.** 10,000 random remote presses with no crash, 346 unit tests, and lint with 0 errors.

<details><summary><b>Permissions, build from source, settings</b></summary>

**Permissions**
- `READ_MEDIA_IMAGES`, or `READ_EXTERNAL_STORAGE` on Android 8 to 12: your wallpapers.
- `READ_TV_LISTINGS`: Continue watching.
- The installer grants both. Where they are not granted, DisplayX asks for them once, the first time it opens.
- `INTERNET`: see the list below.
- Accessibility (`HomeKeyService`): the installer turns it on. It sends the Home button here, which TVs whose Home button skips the chosen Home need. To do that the TV hands it every remote key press, in every app, and the name of the window in front. It only compares them with the Home, Settings and app buttons; it cannot read what is on screen, and nothing is stored or sent.
- Notification access (`GuardRevival`): the installer grants it. Its only use is to restart the helper after the TV kills it; no notification is read.
- Unchanged from cleanyourtv's launcher: `ACCESS_NETWORK_STATE` and `ACCESS_WIFI_STATE` (the network button), `ACCESS_FINE_LOCATION` (the Wi-Fi name) and `WRITE_SECURE_SETTINGS`. The last two only work if granted over ADB, and the installer grants neither.
- Also unchanged from cleanyourtv's launcher: `yandex.tv.permission.ACCESS_TV_SOURCE`, a TV maker's own permission. On Yandex TV sets it lets Home open an HDMI or tuner input; every other TV ignores it.

**Everywhere it goes online**
- The TV, always: Continue watching poster images, from the addresses your streaming apps give.
- The TV, only if you turn weather on: open-meteo.com, hourly, with your place rounded to about 10 km.
- The TV, only if you turn update notes on: GitHub's releases API, once a day. It never downloads or installs anything.
- The installer, on your computer: GitHub for the release, Google for adb if you have none, and, only if you pick weather, ipwho.is or open-meteo.com once to find your city.
- Each of those sees your IP address, as any website you open does. DisplayX sends nothing else about you or the TV: no app list, no ID, and it calls itself only `DisplayX`, not your TV's model.
- Nothing else: no account, no analytics, no ads.
- Like cleanyourtv's launcher, DisplayX answers `market://launch` links from other apps by opening the app they name.

**Build from source**
1. Get [cleanyourtv](https://github.com/Gathin23/cleanyourtv) at the commit the patch was made for: `git clone https://github.com/Gathin23/cleanyourtv`, `cd cleanyourtv`, `git checkout 718f98c9`.
2. Apply the patch there: `git apply <DisplayX folder>/source/displayx.patch`.
3. `cd launcher`, then run `./gradlew assembleRelease -PlauncherApplicationId=tv.displayx.home -PlauncherAppLabel=DisplayX -PlauncherVersionCode=19 -PlauncherVersionName=1.5.1 -PlauncherDisplayX=true` (`gradlew.bat` on Windows). Without the version the build calls itself 3.2, and a TV that has a newer DisplayX refuses it; without `launcherDisplayX` it has cleanyourtv's icon and font.
4. The APK is `launcher/app/build/outputs/apk/release/app-release.apk`. Give it to the installer: `-Apk <file>` on Windows, `APK=<file>` on macOS and Linux.

Android wants every app signed, so releases carry one key and your own build carries yours; that is all it means, and anyone may build and change DisplayX. When the copy on the TV has another key, the installer removes it first and says so: your photos and answers stay.

**Changing things later.** The DX icon beside the gear has the everyday settings; what you choose there stays through updates and wins over the file. For everything else, edit `theme/config.json` in the DisplayX folder, then run the installer again; it keeps your name, weather and update choice. A mistyped key or a value of the wrong kind (`"true"` in quotes, a number out of range) is ignored without a message, so check the spelling.

| Key | As shipped | What it does |
|---|---|---|
| `dock_apps` | not set | The order of the apps row: a list of package names, such as `["com.netflix.ninja", "com.google.android.youtube.tv"]`. The rest follow from A to Z. An order made on the TV (Reorder apps) wins until you change this list |
| `hidden_apps` | two (not listed in the file) | A list of package names to leave off Home. Without it `com.mitv.gallery` and `com.cltv.hybrid` (live TV, which the Inputs menu opens) are left off |
| `app_icon_shape` | `"circle"` | The apps row on Home: `"banner"` shows the same rounded banners as the Apps page; `"circle"` (or no key) shows round icons. A choice made on the TV wins |
| `wallpaper_fit` | `"stretch"` | `"stretch"` fills the screen and bends a picture that is not 16:9; any other value crops it instead. A portrait photo is always cropped, and a picture more than 4 times as long as it is high (or the other way round) is skipped |
| `wallpaper_true_color` | not set (off) | `true` shows wallpapers in full colour: no banding in dark skies, about twice the memory per picture |
| `wallpaper_mode` | `true` | `false` keeps the rows on screen instead of fading to the picture after 5 s |
| `reduced_motion` | not set (off) | `true` drops the zoom, the shine, the page slide and the long cross-fade |
| `glass_clock` | `true` | `false` gives a solid white clock |
| `text_shadows` | not set (on) | `false` if a grey box shows behind the clock (below) |
| `software_shadows` | not set (off) | `true` if a dark box shows behind every shadowed text, as one TCL chip draws it |

[AGENTS.md](AGENTS.md) has the other DisplayX keys; the rest are cleanyourtv's (`themes/README.md` there).

**Known limits.** DisplayX is in English only, laid out left to right. With the remote you can rearrange the apps, not the rows or the top bar.

**Two Home-button helpers?** If another launcher's Home-button helper is on as well (cleanyourtv's own launcher has one), the two compete for the Home button. Turn one off on the TV: **Settings › System › Accessibility** (**Device Preferences › Accessibility** on older Android TV), pick that launcher's helper, **Off**.

**A grey box behind the clock?** Some MediaTek TVs draw the big text shadows as a box. Set `"text_shadows": false`; over bright, busy photos also set `"glass_clock": false`, since the glass clock relies on its dark halo.
</details>

## § Legal

<sub><b>No affiliation.</b> DisplayX is an independent open-source project. It is not affiliated with, endorsed by or
sponsored by Google, TCL, Haier, any TV maker, any streaming service, studio or photographer. Android, Google TV and all
other product names, logos, app icons, show titles and artwork that appear in screenshots are trademarks or copyright
of their respective owners. They are shown only to illustrate how the Home displays your own apps and shows (nominative
use); DisplayX promotes no show, app or brand.</sub>

<sub><b>Wallpapers.</b> The five included pictures are dark NASA photographs: an aurora, city lights and the Milky Way
from the International Space Station, Saturn from Cassini, and Earth setting behind the Moon from Artemis II. NASA does not
copyright its images; each source is in <a href="wallpapers/NOTICE.md">wallpapers/NOTICE.md</a>. NASA does not endorse DisplayX.</sub>

<sub><b>Takedown.</b> If you own anything shown or included here and want it credited or removed, open an issue and it
will be handled promptly.</sub>

<sub><b>No warranty.</b> The code is MIT-licensed and provided "as is", without warranty of any kind. You install it on
your own TV at your own risk. Built on <a href="https://github.com/Gathin23/cleanyourtv">cleanyourtv</a> (MIT, <a href="LICENSE-cleanyourtv">LICENSE-cleanyourtv</a>). Inter
font (cut down to Latin letters): SIL Open Font License 1.1 (<a href="INTER-FONT-OFL.txt">INTER-FONT-OFL.txt</a>).</sub>
