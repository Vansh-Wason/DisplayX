# AGENTS.md

For coding agents (Claude Code, Codex, Gemini CLI, Cursor and others) setting up this Home on someone's TV. People
should start with [README.md](README.md).

## What this is, and when it fits

A Home screen for Android TV and Google TV, built on the [cleanyourtv](https://github.com/Gathin23/cleanyourtv)
launcher. It has its own app ID, so it installs beside the cleanyourtv launcher, never over it.

It fits when the person wants:
- a wallpaper-first, Google TV-style Home (Continue watching, an apps row, a big clock);
- a light Home for a 2 GB TV;
- no network use by default, beyond Continue watching posters from the streaming apps' own image addresses.

For a plain, minimal Home, cleanyourtv's own launcher is the better choice.

## Tested on

| TV | Android | RAM | Home memory (PSS) |
|---|---|---|---|
| TCL 55" Google TV (MediaTek) | 14 | 2.4 GB | 63–84 MB, all effects on |
| Haier Google TV (MediaTek) | 14 | 1.8 GB | 43 MB plain tiles; 68 MB with a wallpaper slideshow |
| OnePlus 55Q1 (MediaTek), field test by a user | 11 | 2 GB | 79–99 MB; needed `text_shadows: false` (grey box behind the clock) |
| Google TV 14 emulator (x86, fresh, no Google account) | 14 | 2 GB | 62–65 MB through 10,000 random key presses, no crash |
| Android TV 8 emulator (x86) | 8 | 2 GB | Runs, wallpapers load (from v1.1) |

Untested elsewhere. Say so to the person, and screenshot after installing (below).

## Steps

1. **Debloat first:** follow cleanyourtv's `PROMPT.md` and its safety rules for disabling apps. This repo changes
   nothing about that, and adds no extra disabling steps.
2. **Build:** `git clone https://github.com/Gathin23/cleanyourtv`, `cd cleanyourtv`, `git checkout 718f98c9`, then
   `git apply <this repo>/source/displayx.patch`. Then `cd launcher` (the Gradle wrapper is there, not in the root) and run
   `./gradlew testReleaseUnitTest assembleRelease -PlauncherApplicationId=<app id> -PlauncherAppLabel=DisplayX -PlauncherVersionCode=<n> -PlauncherVersionName=<x.y> -PlauncherDisplayX=true`,
   with the numbers of the release the patch belongs to: without them the build calls itself 3.2, and a TV that has a newer DisplayX refuses it. The tests must pass.
   The APK is `launcher/app/build/outputs/apk/release/app-release.apk`.
3. **Install:** Windows: `install.ps1 -Tv <tv ip>:<port> -Quiet [-Apk <your build>] [-Wallpapers <folder>] [-Name <name>] [-Weather <lat,lon>] [-UpdateNotice yes|no]`.
   macOS and Linux: `QUIET=1 [APK=<your build>] [WALLPAPERS=<folder>] [NAME=<name>] [WEATHER=<lat,lon>] [UPDATE_NOTICE=yes|no] bash install.sh <tv ip>:<port>`.
   Without an APK given it downloads the newest release each run and prints its SHA-256; with `-Sha256 <value>` (`DISPLAYX_SHA256=<value>`),
   the value from the release notes, it compares the file and stops if it differs. If the download fails and an earlier run saved a copy, it
   installs that copy and says so at the end: tell the person. Ask the person for each answer first; never guess.
   An unpaired TV needs `-PairAt <address> -PairCode <code>` (`PAIR_AT=`, `PAIR_CODE=`); Android TV 8 to 10 uses `<tv ip>:5555` and an
   on-screen "Allow debugging?" box instead. A photo folder with no jpg, png or webp stops the run before anything is installed.
   The TV keeps all photos in one folder: a photo whose file name is already there, or was used by another photo in the same run, is left
   out and named, never written over; one that fails to copy is named at the end and the rest of the install goes on.
   Remove it again with `-Uninstall` (`UNINSTALL=1`). If the TV's own Home was switched off it is switched on again first, and with no other Home nothing is removed. It leaves the copied photos, the TV's accessibility switch on, the TV's own Home
   app enabled and the computer's debugging pairing. It grants the photo and
   TV-listings permissions, turns on the Home-key accessibility helper and grants notification access (used only to restart that helper), pushes
   `theme/config.json`, makes this Home the default, and keeps every other accessibility service on the list. On
   Google TV it adds `stock_home_redirect`, because Google TV keeps its own home for the Home button even when another
   app holds the Home role.
4. **Check:** confirm it's in front with `dumpsys activity activities | grep topResumedActivity`. Take a screenshot.
   Ask the person to press Home and the gear on the real remote: an injected key is not proof.
5. **Close ADB:** finish as cleanyourtv's `PROMPT.md` says.

## Publishing a release (maintainer)

Upload the build to the GitHub release as `displayx.apk`, whatever the file is called on disk (`apk/displayx-1.5.1.apk` here), and
put its SHA-256 in the release notes (`sha256sum displayx.apk`, or `Get-FileHash displayx.apk` on Windows). Both installers fetch
`releases/latest/download/displayx.apk`: under any other name they get a 404, and a computer that installed before falls back to
its saved, older copy.

## Settings an agent may change

Change these in `theme/config.json`, then run the installer again:

| Key | As shipped | What it does |
|---|---|---|
| `glass_clock` | true | Frosted glass clock. It keeps a contrast floor and adds a dark halo over busy pictures. The halo is the dark backing: with `text_shadows` false it is faint, so over bright, busy photos set this false too (solid white clock) |
| `liquid_clock` | false | Android 13+ only (ignored on older TVs): the big clock as thick glass that bends and frosts the wallpaper behind it, with a sharp lit edge. It smokes darker by itself where the picture behind it is bright. Replaces `glass_clock` when on. About 1 ms per draw, once a minute (tested on the TCL only) |
| `text_shadows` | true | Big soft shadows under the clock and greeting. Some MediaTek GPUs draw them as a grey box: false leaves a short light shadow |
| `software_shadows` | false | Draws shadowed text in software, for a GPU that draws every wider text shadow as a dark box (seen on one TCL chip) |
| `dock_apps` | unset | The apps row's order: a list of package names; the rest follow from A to Z |
| `hidden_apps` | unset | A list of package names to leave off Home. Unset leaves off `com.mitv.gallery` and `com.cltv.hybrid` |
| `reduced_motion` | false | No zoom, shine, page slide or long cross-fade |
| `wallpaper_true_color` | false | Wallpapers decoded in full colour: no banding, about twice the memory per picture |
| `liquid_glass` | true | Glass top bar and the moving glass focus |
| `wallpaper_mode` | true | After 5 s idle only the wallpaper, clock and greeting stay; the next key only wakes. With Smart wallpapers on (DisplayX settings on the TV, off as shipped) dark pictures (under a quarter brightness) play first each time the mode starts, then the rest, shuffled inside each group; off, all are shuffled and none is measured; picked by brightness, no setup |
| `app_icon_shape` | `"circle"` | Home's apps row: `"banner"` shows the Apps page's rounded banners; `"circle"`, anything else or no key shows round icons. A choice made in DisplayX settings on the TV wins |
| `wallpaper_fit` | `"stretch"` | `"stretch"` fills the screen; anything else crops. A portrait photo is always cropped, and one longer than 4:1 is skipped |
| `tile_glow_ring` | false | A white ring off the focused tile, besides its glow. On if the key is removed; never drawn while `liquid_glass` is on |
| `weather_location` | unset | `"lat,lon"`: weather in the greeting from open-meteo.com. Unset means no weather call; Continue watching posters are still fetched |
| `settings_key_clear_task` | false | On MediaTek TVs, Back from Settings returns Home |
| `greeting_name` | unset | A name in the greeting. Ask the person; never guess. A name over 12 characters goes on its own line |
| `update_repo` | unset | `"owner/repo"`: once a day the greeting may mention a newer GitHub release. It never downloads anything. Opt-in only |

The other keys DisplayX's patch adds, with what the code does when the key is absent. "Home" acts on the DisplayX Home.
"Base" acts on cleanyourtv's own layout, which lies under the DisplayX Home and shows only with `gtv_home` false; the
shipped theme sets three of those all the same.

| Key | Acts on | Absent | What it does |
|---|---|---|---|
| `gtv_home` | Home | false (shipped: true) | The DisplayX Home, drawn over cleanyourtv's layout |
| `watch_apps` | Home | every app | A list of package names: Continue watching shows only their rows |
| `gtv_plain_tiles` | Home | false | No zoom or shine inside a tile, for TVs short of memory |
| `gtv_app_colour` | Home | false | A gradient in the focused app's colour, with no wallpapers |
| `keep_location_off` | Home | false | Switches the TV's Location off each time Home opens. The owner's choice only (see Don't). Needs `adb shell pm grant <app id> android.permission.WRITE_SECURE_SETTINGS`, which the installer does not give |
| `animator_scale_percent` | both | 0 | Sets the TV's animation speed (0 to 100 percent) again at every start, for firmware that resets it; 0 leaves it alone. Needs `WRITE_SECURE_SETTINGS` as above |
| `edge_fade` | Base | 0 (shipped: 140) | Width in dp (0 to 400) of the fade at both ends of a single row |
| `hero_name_size` | Base | 0 (shipped: 44) | The top shelf's app name in sp (0 to 96); 0 keeps the built-in size |
| `hero_drop` | Base | 0 (shipped: 10) | dp (0 to 80) the top shelf's name sits lower |
| `watch_panel` | Base | false | Continue watching cards above the shelf (needs `READ_TV_LISTINGS`) |
| `last_opened` | Base | true | The "Last opened" line under the app's name on the cinematic shelf |
| `greeting_quirks` | Base | false | The greeting above the clock is a quirky line by the hour and the weather |
| `hover_menus` | Base | false | Menus that open on landing on the Inputs and Wi-Fi buttons |
| `pill_labels_on_focus` | Base | false | The round Inputs and Wi-Fi buttons widen to show their label while focused |
| `tile_glow` | Base | false | The focused tile glows in its own colour |
| `ambient_strength` | Base | 100 | Strength of the app-colour wash in percent (10 to 100) |
| `clock_size` | Base | 0 | The clock's size in sp (0 to 120); 0 keeps the layout's own |
| `wallpaper_text_colour` | Base | false | Clock, date and greeting take a pale tint of the colour opposite each wallpaper |
| `wallpaper_fade` | Base | false | Each change of picture cross-fades instead of cutting |
| `wallpaper_rotation_seconds` | Base | 0 | cleanyourtv's rotating collection changes every this many seconds (0 to 3600) instead of whole minutes; `wallpaper_rotation_minutes` must still be set |

The rest of the keys are cleanyourtv's (`themes/README.md` there). A mistyped key or a value of
the wrong kind is ignored without a message. On the TV, DisplayX settings (the DX icon that slides out beside the gear when focus is in the top bar) has four of its own: App icons, Reorder apps, Smart wallpapers and Continue watching. Those are kept in the app, survive an update and win over this file; a changed `dock_apps` drops the order made on the TV.
The installer keeps `greeting_name`, `weather_location` and `update_repo` as the TV has them unless an option changes them, and
says which other keys set on the TV it did not carry over.

## Don't

- **Don't install over the cleanyourtv launcher:** build with your own `-PlauncherApplicationId`.
- **Don't set `weather_location` or `greeting_name` without asking.** They're the owner's choice.
- **Don't ship pictures you have no right to share.** Wallpapers go in the TV's `Pictures/TV_Wallpapers`.
- **Don't change system settings** (Location, DNS, animations) from here. `keep_location_off` is an owner opt-in.
