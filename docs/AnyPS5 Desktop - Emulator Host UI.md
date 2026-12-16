# The emulator host in the launcher's UI

[The emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) talks to the emulator host
(the separate program that runs PS1 games, PS2 games on a host with LRPS2 and,
experimentally, PS3 games on one with parallel-ps3). This page covers the UI built on it: a game's picture in the launcher,
the object that runs one game in one host, the controllers that play it, the
model of its in-game menu, and how the launcher plays a PS1, PS2 or PS3 disc from
its emulator library through all of them (behind settings that are off by
default, see "In the launcher", "PS2 games" and "PS3 games").

## Files

| File | What it does |
| --- | --- |
| [`lib/core/retro_host/retro_host_session.dart`](../lib/core/retro_host/retro_host_session.dart) | `RetroFrameSource` and `RetroHostSession`: the parts of `RetroHostClient` the UI uses. `RetroHostClient` implements them, and tests give a fake. Also `RetroHostStartRequest`, the `start` call's argument. |
| [`lib/ui/retro_host/retro_frame_image.dart`](../lib/ui/retro_host/retro_frame_image.dart) | Turns the host's frames into a `ui.Image`. |
| [`lib/ui/retro_host/retro_frame_view.dart`](../lib/ui/retro_host/retro_frame_view.dart) | Draws a picture on black at an aspect ratio. |
| [`lib/ui/retro_host/retro_host_focus.dart`](../lib/ui/retro_host/retro_host_focus.dart) | Reports whether the launcher's window has input focus. |
| [`lib/ui/retro_host/retro_host_game.dart`](../lib/ui/retro_host/retro_host_game.dart) | `RetroHostGame`: one game in one host. |
| [`lib/ui/retro_host/retro_host_keeper.dart`](../lib/ui/retro_host/retro_host_keeper.dart) | `RetroHostKeeper`: keeps the host of the last game running for the next one, and shuts it down when it is no longer wanted. |
| [`lib/ui/retro_host/retro_host_game_view.dart`](../lib/ui/retro_host/retro_host_game_view.dart) | Puts the last three together: a game's picture that pauses the game when focus is lost. |
| [`lib/core/retro_host/retro_pad.dart`](../lib/core/retro_host/retro_pad.dart) | `RetroPadInput`: one controller's state as the protocol's `input` carries it, made from the launcher's `PadState`. |
| [`lib/core/retro_host/retro_seats.dart`](../lib/core/retro_host/retro_seats.dart) | `RetroSeats`: which controller sits at each of the PS1's two ports. |
| [`lib/ui/retro_host/retro_host_controls.dart`](../lib/ui/retro_host/retro_host_controls.dart) | `RetroHostControls`: plays a `RetroHostGame` with the launcher's controllers, connects port 2 and forwards vibration. `RetroPadReader` is how it reads the controllers. |
| [`lib/ui/retro_host/retro_game_menu.dart`](../lib/ui/retro_host/retro_game_menu.dart) | `RetroGameMenu`: the in-game menu's rows (discs, core options, volume) and what choosing them does. |
| [`lib/core/retro_host/retro_resolution.dart`](../lib/core/retro_host/retro_resolution.dart) | `RetroResolutionChoice`: the internal resolution the menu offers for a status, each console's option key, and what the row says under it (see "Internal resolution"). |
| [`lib/core/retro_host/retro_auto_resolution.dart`](../lib/core/retro_host/retro_auto_resolution.dart) | `RetroAutoResolution`, `RetroAutoRules` and `RetroAutoMemory`: the Auto Optimizer's rules for a PS1 game's internal resolution, judged from `status.performance`, and what it remembers of each game (see "Auto resolution"). |
| [`lib/ui/retro_host/retro_auto_controller.dart`](../lib/ui/retro_host/retro_auto_controller.dart) | `RetroAutoController`: runs a `RetroAutoResolution` while a PS1 game plays on Auto, asks the host for the scale it chooses, and keeps its memory in the preferences (see "Auto resolution"). |
| [`lib/core/retro_host/retro_graphics.dart`](../lib/core/retro_host/retro_graphics.dart) | `RetroGraphicsSetting` and `RetroGraphicsChoice`: the Graphics page's other settings (smooth textures, fix wobbly 3D, widescreen, sharper textures), the core options each value sets, what a status allows of them, the note every Graphics row shares (`RetroGraphicsNote`), and the values a game starts with when the player chose none (see "Graphics"). |
| [`lib/ui/retro_host/retro_save_states.dart`](../lib/ui/retro_host/retro_save_states.dart) | `RetroSaveStates`: a game's save state slots as its states folder holds them, and saving into one (with a picture of the moment) and loading one, one at a time. |
| [`lib/ui/retro_host/retro_state_picture.dart`](../lib/ui/retro_host/retro_state_picture.dart) | `retroStatePicture`: the small PNG of the game's picture kept beside a saved state. |
| [`lib/ui/retro_host/retro_option_sections.dart`](../lib/ui/retro_host/retro_option_sections.dart) | `RetroOptionSection` and `retroOptionSection`: which section of the menu each SwanStation and LRPS2 option belongs to, which are graphics options the Graphics rows stand for, and which are not shown; `retroStartOptions`: the options a game starts with. |
| [`lib/core/retro_host/retro_host_install.dart`](../lib/core/retro_host/retro_host_install.dart) | `RetroHostInstall`: the host and SwanStation library a build runs, and whether it is checked before each start. |
| [`lib/ui/retro_host/retro_host_download_model.dart`](../lib/ui/retro_host/retro_host_download_model.dart) | `RetroHostDownloadModel`: the PS1 page's row that downloads, updates, repairs and removes the signed host, for PS1 or for the package that asked (`asking`), moving the core packages the player added with it, and what a failed check before a start leaves it saying. `retroDownloadProgressRow` is the progress row both emulator downloads share. |
| [`lib/ui/retro_host/retro_host_core_download_model.dart`](../lib/ui/retro_host/retro_host_core_download_model.dart) | `RetroHostCoreDownloadModel`: the PS2 emulator (LRPS2's core package) and the PS3 emulator (parallel-ps3's), each an emulator of its own on its console's page, set up with or without a host there, and removed again. |
| [`lib/ui/emulator_pages.dart`](../lib/ui/emulator_pages.dart) | The `EmulatorPages` part of `AppModel`: Settings › Emulators' row and status for each console, and each console's own page (see "Settings › Emulators"). |
| [`lib/core/retro_host/retro_bios.dart`](../lib/core/retro_host/retro_bios.dart) | `RetroBios`: checks the BIOS file a player chose as the emulator would, and copies it where it looks. |
| [`lib/ui/retro_host/retro_bios_model.dart`](../lib/ui/retro_host/retro_bios_model.dart) | `RetroBiosModel`: a console page's BIOS row, its file picker and what the player is told. |
| [`lib/ui/retro_host/ps3_firmware_model.dart`](../lib/ui/retro_host/ps3_firmware_model.dart) | `Ps3FirmwareModel`: the PS3 firmware row and the same question on a PS3 game's error screen (see "PS3 games"). |
| [`lib/core/retro_host/retro_keyboard.dart`](../lib/core/retro_host/retro_keyboard.dart) | `RetroKeyboard`: the keyboard as a PS1 controller, with the keys of a game's Controls. |
| [`lib/ui/retro_host_play.dart`](../lib/ui/retro_host_play.dart) | `RetroPlay` and the `RetroHostPlaying` part of `AppModel`: the PS1 and PS2 settings, starting a disc in the host, the commands while it plays, the menu's panel rows, closing. |
| [`lib/ui/retro_host/retro_play_view.dart`](../lib/ui/retro_host/retro_play_view.dart) | `RetroPlayView`: the game over the whole window, with `RetroGameNotice` for the loading and error screens. |
| [`lib/ui/retro_host/retro_unchecked_mark.dart`](../lib/ui/retro_host/retro_unchecked_mark.dart) | `RetroUncheckedMark`: the small corner label over a game on an unchecked host, only in debug and test builds. |

Each piece does one job and can be used alone. A settings preview can use
`RetroFrameView` with any picture, and a menu can follow `RetroHostGame` without
showing the picture.

## From frame to picture

The host writes each frame into shared memory and sends `frame`. The client
pins the newest frame and adds an event to `frames`
(`RetroHostClient.frames`). `RetroFrameImage` listens to that stream:

1. **It copies the frame right away.** On each event marked `drawn`, it copies
   the frame's `height` rows of `width` × 4 bytes into a Dart list. The
   client's documentation says why it cannot wait: a frame "stays readable until
   another frame replaces it", and a frame that was not drawn "can be read only
   until the next message". So the copy is made while the event is handled,
   before any other message can arrive. After that, nothing the host writes can
   change the picture. The copy goes through `PinnedFrame.copyPixels()`, which
   gives null once the frame's ring has been unmapped (by `close()` or a third
   ring); such a frame is dropped and the picture before it stays. Only the
   Dart copy reaches the raster thread, so it never reads the shared memory.
2. **It makes an image from the copy.** `decodeImageFromPixels` uploads it,
   with `PixelFormat.rgba8888` or `PixelFormat.bgra8888` to match the frame's
   format. Both formats come out as the same colours.
3. **It keeps up by skipping.** Uploading takes time. Frames that arrive during
   an upload are not queued: only the newest one is kept, and it is uploaded
   next. The protocol's `frame` section says this is correct: "Frames can be
   skipped; only the newest frame matters."
4. **It owns the image.** When a new image is ready, the old one is disposed
   and listeners are told. `RawImage` keeps its own clone, so a picture being
   painted is never disposed under it.

Only events marked `drawn` are shown. The client marks a frame drawn only when
its `epoch` belongs to the current game, so a frame left over from a game that
was stopped is never shown. When a game starts or ends, `clear()` removes the
picture and drops any upload still running. `RetroHostGame` also sets
`accepting` to false from the moment its game ends, is stopped or the host is
being shut down, until the next game is accepted. A frame that still arrives in
that time (the client keeps marking frames drawn until `release`) is ignored,
so the old game's last picture never comes back.

When the ring has no frame, the client adds an event with no frame. The picture
then stays as it is, which is what the protocol asks: "the launcher keeps
showing what it showed before".

## The picture on screen

`RetroFrameView` draws a black box. Inside it, centred, is an `AspectRatio`
with the core's display aspect ratio, which holds a `RawImage` stretched to
fill it. So the PS1's non-square pixels look right, and any spare space is
black bars. Pixels are not smoothed by default (`FilterQuality.none`). Before
the first frame only the black box is drawn.

`RetroHostGameView` takes the aspect ratio from `RetroHostGame.aspect`, which
comes from the game's last `status` ("aspect": "The display aspect ratio the
core reports; 1.3333333333333333 until it reports one").

## One game in one host: `RetroHostGame`

`RetroHostGame` runs one game on one `RetroHostSession` and owns the
`RetroFrameImage` of its frames. The session is its own until it is shut down
or detached (below), so the next game can start on the same host.
`RetroHostGame.launch(command: …)` starts a real host;
`RetroHostGame(session)` takes any session: one the launcher just started,
one kept from the last game, or a fake in the tests.

| Phase | Meaning |
| --- | --- |
| `idle` | No game started yet. |
| `starting` | Waiting for the host's `welcome` and the reply to `start`. |
| `loading` | `start` was accepted; `status.ready` is still false. |
| `playing` | `status.ready` is true. |
| `ended` | The game ended. `endStatus` holds the status it ended with (`errorCode` says why), and `failure` holds the reason when `start` was refused or no status came. |
| `closed` | The host was shut down. |

- **Start.** `start(RetroHostStartRequest)` waits for `ready`, sends `start`
  with the protocol's fields (`core`, `disc`, `system`, `saves`, and `options`
  and `initialDisc` only when given), clears the picture, and then asks
  `status` every 500 ms while a game is loaded. Only one game is started per
  `RetroHostGame`.
- **Status.** Each `status` updates the aspect ratio. A ready status moves the
  game from `loading` to `playing`. An ended status ends it. After a host
  failure, the client's own short failure report (`errorCode` `hostExited` or
  `hostHung`) ends it the same way. When the host's connection ends, the game
  asks `status` at once instead of waiting for the next poll. Listeners hear
  of a status only when it says something new (`RetroStatus.sameAs`, which
  compares every field as protocol.md "status" writes it): a game that plays
  on with the same status, asked twice a second, rebuilds nothing.
- **Input.** `input(port, buttons, …)` forwards a controller state to the host,
  but only while a game is loaded and the window has input focus
  (`acceptsInput`). The client zeroes both ports when focus is lost, so
  dropping input while the window has no focus keeps them at zero.
- **Game calls.** `connectedPorts`, `changeDisc` and `setOption` send the
  protocol's methods of the same names, and only while a game is loaded. Each
  gives the host's `true` or `false`. It gives `false` when the call fails,
  and a host failure is then seen by the next status. After a disc change or
  an option the host took, `status` is asked at once, so the menu shows it.
- **Volume.** `setVolume` sends `volume` once the host has greeted the
  launcher, with or without a game. `volume` and `muted` keep what the player
  chose. `RetroHostGame.launch` starts the host with them, and the client
  sends them after `welcome`, as the protocol asks.
- **Pausing.** The game is paused while the player paused it or while the
  window has no focus, and these two are tracked apart. Losing focus pauses
  the game (`pause` with `true`). Getting focus back resumes it, unless the
  player had paused it. A game started while the window has no focus is
  paused as soon as `start` is accepted. `pause` is sent only when the
  combined state changes.
- **Focus.** `setFocused` also sets `RetroHostClient.inputFocus`, which zeroes
  the controllers and their motors, as the protocol's `input` and `rumble`
  sections require. `RetroHostFocus` takes focus from the app's lifecycle:
  the window has focus while it is `resumed`, and loses it when it is
  inactive, hidden or paused. After its first frame, and whenever it is given
  another game, it also passes on the state the app is already in. So a view
  opened while the window has no focus still pauses its game.
  Once the host has ended or been shut down, focus is still recorded but no
  longer passed to the client, whose streams are closed by then.
- **How the host ended.** `hostEnd` is the connection's end once it has one.
  `RetroHostEnd.unsupported` means the host speaks no protocol version this
  launcher offered, which the launcher shows as an emulator that needs
  updating (protocol.md "Host failure").
- **Stop.** `stop()` calls `stopGame()` (which enforces the 10-second stop
  limit), then `release`, and returns the status the game ended with. Stopping
  a game that is still `starting` cancels it. If `start` was not sent yet, it
  never is. If it was sent, the game is stopped and released as soon as the
  host's reply comes, and `stop()` waits for that.
- **Shut down.** `shutdown()` sends `shutdown`, waits for the connection to
  end (the client kills a host that has not exited within 15 seconds), then
  calls `close()`. `dispose()` shuts down too. Calling `shutdown()` again
  returns the same shutdown.
- **Detach.** `detach()` lets go of the host without shutting it down, so the
  next game can start on it. protocol.md "Processes" says "One host runs games
  one after another until the launcher exits or the host fails." It stops the
  game if it still runs, then calls `release` even for a game that ended on
  its own, since `start` is `busy` "if a game is loaded, running or ended",
  and asks `status`. It gives true only when the host still runs and `status`
  is `null`, that is, no game is loaded. Otherwise it shuts the host down and
  gives false. That covers a host that crashed, one still holding a game, a
  failed call, and the host protocol.md "release" describes, which "sends the
  reply to `release` and exits" after a game stuck in its core: it answers
  no `status` after that reply, so the call fails. A detached game's phase is
  `closed`, it sends nothing more, and `dispose()` leaves the host running.
  The window's focus is given back to the host (`inputFocus` true), as a new
  host starts with it, since the next game tells it its own.

After the host process exists, nothing here waits on the host on the UI
thread: every wait is a `Future`, and the client's time limits make sure each
one ends. Starting the process is the exception. `RetroHostClient.start` runs
on the UI isolate and returns once the process exists, so on Windows it takes
as long as `CreateProcessW`, which can be slow while antivirus scans a new
host executable.

## Controllers: `RetroHostControls`

`RetroHostControls` turns the launcher's controllers into the protocol's
`input` messages for one `RetroHostGame`. It reads them through a
`RetroPadReader`: the ids of the controllers connected now, in the launcher's
order with Player 1 first, and each one's `PadState`.
`RetroPadReader.inventory` reads a reader's `PadInventory` (SDL, or XInput
and winmm, or evdev).

**Buttons and sticks.** `RetroPadInput.fromPad` follows the bit table of the
protocol's `input` section: Cross 0, Square 1, Select 2, Start 3, D-pad up,
down, left and right 4 to 7, Circle 8, Triangle 9, L1 10, R1 11, L2 12, R2
13, L3 14, R3 15. Buttons go by their place on the pad, as the launcher's
readers name them (`south` is Cross, `east` Circle, `west` Square, `north`
Triangle), so an Xbox pad's A is Cross. PS/Guide, the touchpad and the extra
button send nothing: PS stays the launcher's (home, close the game). A trigger
counts as L2 or R2 from the point where the SDL reader counts it pressed
(0.35). The protocol says "-32768 is fully left or fully up". The launcher's
sticks go from -1 to 1 with down positive, so -1 becomes -32768 and 1
becomes 32767. Settings › Controllers › Stick Dead Zone (`deadzonePercent`)
applies to each stick. The older readers (XInput and winmm, evdev) give no
right stick or analogue triggers, so with them the right stick stays centred.

**Ports.** `RetroSeats` gives each controller a port and keeps it there while
the controller stays connected, so a press on another pad never swaps the
players. When the game starts, Player 1 (the controller used last) is at port
1 and the next controller at port 2. A controller that leaves frees its port.
The other player stays where they are, and the next controller to connect
takes the free port. Port 2 counts as connected while a controller sits
there. The protocol's `connectedPorts` section says "A game starts with 1",
so `connectedPorts` with `2` is sent when the game loads with two
controllers or a second one sits down, and `1` when it leaves. Port 1 always
has a controller in the host. Controls made for a game that is already loaded
do not know what the host has, so they send the count on their first read.
A count is the host's only once it answered `true`: one it did not take, or
a call that failed, is asked again by the next read, and nothing is asked
twice while a call waits.

**Sending.** The controllers are read every 16 ms, as the SDL reader polls
them. A port's state is sent when it changes. The protocol says the launcher
sends it "when the state changes, and once with all zeros when a game starts
or input focus is lost", and the client sends those zeros itself. So whenever
the game stops taking input (not loaded, or no focus), the controls forget
what they sent, and send both ports again in full once it takes input again.
They follow the game's changes as they happen, not only at each read, so
focus lost and back within 16 ms is not missed. A controller held through a
focus change therefore reaches the game again when focus comes back. A port
whose controller left is sent as idle. While `suspended` is true (the in-game
menu is open), both ports are sent as idle. When it becomes false, the
controllers are seated again first, and the buttons held at that moment stay
out of the game until they are let go, as
the launcher's own `PadGate` does when the launcher comes back in front. The
sticks come back at once.

**Vibration.** The protocol's `rumble` section says the launcher "forwards
them to the controller seated at that port, if it can vibrate". So each
`RetroHostGame.rumble` event goes to the controller at that port when the
reader's `PadRumble.canRumble` says it can, as `strong / 65535` and
`weak / 65535`. The controllers are seated again before a `rumble` is routed,
so one that just took a free port gets it. A `rumble` holds until the next one, but the SDL and evdev
readers stop the motors after the length they are given. So a level that is
not zero is given for `rumbleHold` (2 s) and given again every second. The
client already gives zeros for both ports when the game starts, pauses, ends
or loses focus, and gives nothing while paused or without focus. The controls
add the protocol's last case, "when a controller leaves its port": its motors
stop. They also stop every motor once no game is loaded, because a host that
is shut down sends no `rumble` and the client gives no zeros for a clean end.
From then on they ignore any `rumble` that still comes. Setting `vibration`
to false stops the motors and keeps later rumble away. `dispose` stops any
motor the game left running. It also sends idle for a port whose controller
held something, so a game that goes on is not left with a held button.

## The in-game menu: `RetroGameMenu`

`RetroGameMenu` is the menu's model. It shows no widget: a menu view lists
`rows` and calls the actions. The rows come from the game's last `status`:

- **Discs.** For a game with more than one disc, one `RetroDiscRow` per entry
  of `status.discs.labels`, with the inserted disc marked. A row can be
  chosen when it is not the inserted disc and no change is in progress
  (`discs.busy`). `chooseDisc` sends `changeDisc` with the row's index, which
  the protocol defines as "the index into `discs.labels`". `discChangeFailed`
  is `discs.failed`.
- **Core options.** One `RetroOptionRow` per entry of `status.options` that
  is shown (below), in the host's order. `title` is SwanStation's title
  without its own " (Restart)", since the menu says that under every option
  whose `restart` is true. `section` is where the row goes, and
  `optionsIn(section)` gives the rows of one section. `choice` is the label of
  `selected`. `pending` is true while the chosen value is not yet the
  `activeValue`, and `restartNeeded` is the option's `restart`.
  `stepOption(key, steps)` moves through `values` and stops at the first and
  last. It sends `option` with `key` and `value`.
- **Volume.** A `RetroVolumeRow` with the game's `volume` and `muted`.
  `stepVolume` moves it by tenths from 0 to 1, and turning it up unmutes.
  `toggleMute` switches `muted`.

**Sections.** The host lists every option SwanStation lets the player change
now: fifty for a PS1 game with the host and SwanStation recorded in
[`test/fixtures/retro-host-swanstation-status.json`](../test/fixtures/retro-host-swanstation-status.json).
`retroOptionSection(key)` sorts them by SwanStation's key,
`swanstation_<Group>_<Name>`, so an option a later SwanStation adds still
finds its place:

| Section | SwanStation options |
| --- | --- |
| Graphics (its page lists rows of its own, not these options; see "Graphics") | `GPU_*` and `Display_*`; LRPS2's `pcsx2_upscale_multiplier`, `pcsx2_anisotropic_filtering` and `pcsx2_widescreen_hint` |
| Audio | `Audio_*` and Mute CD Audio (`CDROM_MuteCDAudio`) |
| Controller | `Controller*` (`Controller_`, `Controller1_`, `Controller2_`, `ControllerPorts_`) |
| Console | `Console_*`, `BIOS_*`, CD-ROM Region Check, Read Speedup and Seek Speedup, CPU Overclocking |
| Advanced | everything else: the CPU's execution mode, how the disc is read, compatibility settings, run-ahead, hacks, and any group not named here |

Eighteen of the fifty are not shown. Ten are options players have no use
for in the launcher: the on-screen messages (the host draws none), the four
display offsets (sixty-one steps of SwanStation's own calibration each),
texture replacements (the host gives SwanStation no texture folder), the
development console's 8 MB of RAM (no game sold uses it), the CPU
recompiler's three debugging switches, and the light gun crosshair (the host
plugs in only DualShocks). Eight are hidden on purpose (see "Graphics"):
MSAA, which does not work on the host, and seven accuracy and compatibility
settings (the read-back renderer, interlacing, NTSC timings, 4:3 for 24-bit
display, the display crop, downsampling and `Main_ApplyGameSettings`). The
PGXP options other than PGXP itself, which the recording does not list, are
hidden the same way. A
value kept for one of them from before is not sent in `start`, so nobody is
left with a setting they can no longer change. For the same reason a value
kept for a graphics option is not sent either (`retroOptionSent`), except the
options the Graphics page's rows set.

LRPS2's VR is not shown either. Its stereo mode (`pcsx2_vr_mode`
`stereoscopic`) puts a picture for each eye side by side for a VR headset or a
3D display, AnyPS5 has neither, and its depth (`pcsx2_vr_depth`) only tunes
that mode. `retroOptionSection` leaves out every `pcsx2_vr_` key, so a stereo
mode kept from before is not sent in `start` either. That also keeps out of
the menu the host's refusal of a stereo frame too wide for it (host
`docs/protocol.md` "status": "`option` refuses `pcsx2_vr_mode`
`"stereoscopic"` [...] when the doubled frame would not fit"), where the row
only snapped back. SwanStation has no stereo option at the pinned commit.

`open()` pauses the game (`pause` with `true`, the same as the player's own
pause) and sets the controls' `suspended`, so presses in the menu never reach
the game. `close()` gives the controllers back at once, so a button still
held from the menu reaches the game only once it is pressed again, then
resumes the game. Neither does anything after waiting for the host, so
opening the menu again while a close still waits for its reply keeps the
controllers out. A menu disposed while open closes the same way. A game that
is not loaded has no menu to open.

## Internal resolution

The menu's Graphics page (see "Graphics") starts with an **Internal
resolution** row: the scale the game is drawn at.

**Which option, and when it shows.** The row is
`swanstation_GPU_ResolutionScale` for a PS1 game and
`pcsx2_upscale_multiplier` for a PS2 game (`retroResolutionKey`), told apart
by the status's own `console`. It shows only while the host limits that
option to what it can pass on, as host `docs/protocol.md` "status" says:

> For the internal resolution (`swanstation_GPU_ResolutionScale`), while
> `hardware` is `true`, `values` lists only the whole-number scales whose
> largest frame the host can pass on

and, for PS2, only with the capability AnyTogether/anyps5-retro-host#25
added, on the host's `main` since it merged as [44060c0](https://github.com/AnyTogether/anyps5-retro-host/blob/44060c080daa514049df228f1827f1dced925f6a/docs/protocol.md):

> | `ps2ResolutionLimits` | A PS2 game's internal resolution (`pcsx2_upscale_multiplier`) is limited to what the host can pass on, as PS1's is ([`status`](#status)). A launcher offers a PS2 internal resolution only to a host that lists it |

So `RetroResolutionChoice.of(status, limitsPs2:)` gives nothing before the
first status, while `status.hardware` is false (the host then lists every
value and limits none), when the core lists no such option, or for a PS2
game on a host without `ps2ResolutionLimits` (`RetroHostGame.limitsPs2Resolution`,
from `welcome`).

**Which values.** The launcher offers Native, 2x, 3x, 4x, 6x and 8x for PS1
(`"1"` to `"4"`, `"6"`, `"8"`) and Native, 2x, 4x and 8x for PS2
(`"1x (Native)"`, `"2x"`, `"4x"`, `"8x"`; LRPS2 has no 3x or 6x), and of
those only the ones the host lists, in the host's
order. The value the game has is always shown, also one the launcher does not
offer, with the host's label, so the row never claims a value the game does
not use. 6x and 8x are there for strong graphics cards, for the player to
choose (SwanStation's 5x and 7x are left out): on a 1080p or 1440p display
most of the gain is at 2x to 4x, and PS2 games at 8x ran at 26 to 40 frames
a second on an RTX 4080 SUPER in the host's own measurement (host
`docs/ps2.md` "Drawing"), so a game never starts at 8x unless the player
chose it. The labels are the
launcher's (`retroResolutionNative`, `retroResolutionScale` "%@x"), not the
cores', which disagree ("3x (for 720p)" in SwanStation).

**What the row says** (`RetroGraphicsNote`, worded by
`retroResolutionDetail`):

- the host could not use the value saved (`status.resolutionError` not
  empty): "The emulator can't show the resolution you saved, so the game uses
  4x.", naming `activeValue`; the first page's Graphics row says the same
  instead of its own line, so the refusal shows before the page is opened. It
  names the emulator, not the graphics card:
  the host limits a scale both for the largest texture the card's OpenGL
  context allows and for its own 8192 × 8192 frame, and the recorded refusal
  below is the second, on a card that could draw it. The host's English
  sentence goes only to the launcher's log, once per change;
- a PS1 value chosen and not yet drawn (`selected` is not `activeValue`, or
  `graphicsPending`): "Takes effect in a moment.";
- a PS2 value chosen: "Takes effect when the game is started again.", since
  LRPS2 reads it only while the game loads (`restart` is `true`);
- a PS2 game otherwise: "Changes take effect when the game is started again.";
- a PS1 game otherwise: "Draws the game sharper. Higher values need a faster
  graphics card."

**Choosing.** `RetroGameMenu.chooseResolution` sends `option` with the
value, only one the row offers and not the one already chosen. Once the host
takes it, `AppModel` keeps it in `Preferences.retroHostOptions`, as any
option, and `retroOptionSent` sends it in the next game's `start` of that
console. The host judges a kept value again at every start, so a value that
no longer fits (another graphics card) starts the game at the largest that
does, with `resolutionError`. `RetroHostGame.start` leaves a kept PS2 value
out of `start` on a host without `ps2ResolutionLimits`, and the client throws
`StateError` before it sends one to such a host, in `start` or `option`.

**Not in Settings yet.** Settings › Emulators has no resolution rows. A
preference chosen there would be a value no host has judged, and whether a
host limits PS2 is known only once it has greeted the launcher; the row in
the game's menu needs neither. Settings rows come later (see "Graphics"); a
PS1 game's automatic choice is "Auto resolution".

## Auto resolution

A PS1 game whose player kept no internal resolution plays on **Auto**: the
Auto Optimizer chooses the highest scale it keeps full speed at on this PC,
from the host's measurement of each game (capability `gamePerformance`, host
`docs/protocol.md` "status", on the host's `main` since
AnyTogether/anyps5-retro-host#28; the client reads it, see the client doc's
"Game speed"). The protocol lines it relies on:

> `speed` is the frames in which the core handed over a picture [...]
> divided by 5 × `timing.fps` [...] A game the host keeps up with is at 1,
> give or take a frame or two [...] so a launcher judges a few windows, not
> one.

> `performance` is `null` until the game has played for 5 seconds since the
> last of these: [...] the core applied an option (`activeValue` took the
> value chosen) [...] So [...] the 5 seconds never mix two settings, and a
> launcher that changes one waits 5 seconds for the result.

**Why PS1 only.** SwanStation applies its resolution while the game runs, so
a scale that turns out too slow is undone within seconds of play. LRPS2 reads
`pcsx2_upscale_multiplier` only when the game starts (`restart` is `true`), so
a PS2 step down would need the player to restart the game; PS2 keeps the
player's value, and its Auto comes with a restart offer.

**When it judges** (`RetroAutoResolution.observe`, `RetroAutoRules`).
`RetroAutoController` hands it the game's last status every 5 seconds
(`AppModel.retroAutoEvery`) and takes one reading at least 4.5 seconds after
the last (`RetroAutoRules.early`: `Timer.periodic`'s callbacks come a little
sooner or later than its duration, and throwing a reading away for a few
milliseconds dropped about every other one in the first live run). The
status is the last of the game's twice-a-second polls, so two readings may
share up to about a second of the host's measurement; the rules judge several
readings, never one. A reading counts only 20 seconds after the game started
or its scale last changed (loading, shader compiles, the redraw), while the
game plays (`performance` not null, `ready`, no `graphicsPending`, no
`progressLabel`) and the menu is closed. The menu opening (the controller
listens to the menu, so also between two judgements), or a status that does
not count, breaks the run of readings (`RetroAutoResolution.interrupted`),
so readings from before a pause never add up with those after it.

**The rules.** The figures are the host's measurements on an RTX 4080 SUPER:
one full-speed window reads 0.994 to 1.004, and Jak and Daxter at a scale
just too high read 0.956 to 0.990. A game also slows for a moment for
reasons no resolution changes: Spyro the Dragon at 2x read 0.983 then 0.836
once (a new scene), with each frame taking 78% of its time at the median,
and a first version that judged the mean of six readings lowered it to Native
and marked 2x slow for good.

- **Down one scale** after two readings in a row below 0.95 with `work` at
  least 1 (the frames themselves take longer than their time: the PC cannot
  keep up at this scale), or six readings (30 seconds) in a row each below
  0.995 (a small but steady loss). The scale left is marked slow for the
  game. One slow moment among full-speed readings does neither.
- **Up one scale** after twelve readings (a minute) each at 0.995 or more
  with `work` at most 0.5, to the next scale the host lists, unless that is
  past what the view needs or marked slow: a slow scale caps the climb, so a
  scale above one that ran slow is never tried. SwanStation emulates a frame
  inside `retro_run`, so its `work` is its share of the frame's time.
- **The floor.** Slow at the smallest scale, nothing is lowered further and
  the optimizer stops for that game: the limit is not the resolution.
- **The view's need** (`retroAutoDisplayNeed`): a PS1 picture is 240 lines,
  so the largest scale worth drawing is the view's height in pixels over 240,
  rounded up (5x at 1080 lines, 6x at 1440). `AppModel.retroDisplayHeight` is
  the launcher view's physical height, asked at every judgement, so a resized
  window or another display caps the next climb.

**The start.** `RetroAutoResolution.startScale` starts a game at the scale
its memory last used, else 2x, at most the view's need and never a scale
marked slow. `RetroHostGame.start` asks for it once the host has greeted the
launcher, so a memory kept with another host version is not used, and sends
it as the start's `swanstation_GPU_ResolutionScale` only to a host that lists
`gamePerformance`. The GPU and the game's other graphics settings are known
only from its statuses; when they differ from the memory's, the game has
started at the memory's scale, and the rules judge it from there. An older host gets no resolution and starts at
SwanStation's own default, as before.

**What it remembers** (`Preferences.retroHostAuto`, by the game's title ID,
never sent anywhere): the graphics card that drew the game
(`status.gpu.renderer`), the host's version (`welcome.hostVersion`, which
names the cores it ships), the game's other graphics settings
(`retroAutoConfig` over `retroGraphicsKeys`), the scale last used and the
scales marked slow. When the card, the host or those settings differ from
the memory's, it starts again with no scale marked slow, since what ran slow
with others proves nothing now. The controller looks at the memory only from
a status that measured the game (`ready`, `performance` and `gpu` given): the
host lists the options from the core's start but names the GPU only once it
draws, and a memory taken before that, with no GPU, would match any card and
carry one card's slow scales to another. Changing a Graphics setting mid-game starts
a new optimizer that settles first.

**The row.** On a host that lists `gamePerformance`, a PS1 game's Internal
resolution row starts with Auto (`retroResolutionAuto`, "Auto (2x)", naming
the scale the game draws at). Choosing a value turns Auto off and keeps it in
`Preferences.retroHostOptions` as before. Every choice in the row, Auto or a
value, waits its turn behind the ones made before it
(`RetroPlay.resolutionChoices`), and one that is no longer the last made when
its turn comes, or after it waited for the host, sends and keeps nothing
(`RetroPlay.resolutionChoice`). A change Auto already asked for is answered
first (`RetroAutoController.stop`), and a stopped controller does not count
it. `RetroHostGame.refresh`, which `setOption` asks once the host took an
option, completes once a `status` begun after the call was answered (asked
while one is on its way, it waits for the one after it; the game's own twice
a second ask never makes it wait longer), so the status the choice is then
judged by is one the host gave after Auto's change was taken. So whatever the player chooses last is what the game draws at and what
is kept, however fast the choices come. Choosing the value the game already
has keeps it without sending it again, also right after Auto changed to it.
When the host refuses a value, a game on Auto stays on Auto. A choice that
fails is logged and does not hold up the next. Choosing Auto removes the kept
value, so
every game without one starts on Auto, and starts the optimizer at the scale
the game draws at. Saying when Auto lowered a scale, and Auto for PS2, come
later.

## Graphics

The menu's first page has a **Graphics** row after Audio ("Resolution,
textures and widescreen."). Its page holds the internal resolution and a few
settings of the game's console, each a row of plain values that sets one or
two core options. It is a small set on purpose: the settings that change the
look the most, with good defaults, and nothing that only trades accuracy. The
design and its measurements are in the launcher PR that added the page.

| Console | Row | Values | Core options set |
| --- | --- | --- | --- |
| PS1 | Smooth textures | Off, Smooth, Extra smooth | `swanstation_GPU_TextureFilter` `Nearest`, `Bilinear`, `xBR` |
| PS1 | Fix wobbly 3D | Off, On | `swanstation_GPU_PGXPEnable` `false`, `true`; PGXP's culling and texture correction stay at their on defaults |
| PS1 | Widescreen | Off, On | `swanstation_GPU_WidescreenHack` and `swanstation_Display_AspectRatio` together: `false` and `4:3`, `true` and `16:9` |
| PS2 | Sharper textures | Off, On | `pcsx2_anisotropic_filtering` `disabled`, `16x` |
| PS2 | Widescreen | Off, On | `pcsx2_widescreen_hint` `disabled`, `enabled (16:9)` |

**The model.** Each row is a `RetroGraphicsSetting` (its kind, console, the
values it offers as `RetroGraphicsOffer`s, and whether it needs the GPU), and
`RetroGraphicsChoice.of(status, setting)` is what one status allows of it,
pure and tested on the real hosts' statuses. One row builder,
`_retroGraphicsRow`, draws every setting, after the internal resolution's
own row (`_retroResolutionRow`), and both say their note through
`retroGraphicsNoteDetail`.

**What the host lists is what is offered.** A row shows only when the
status lists its first option, and a setting that changes only what the core
draws with the GPU (smooth textures, fix wobbly 3D, sharper textures) only
while `status.hardware` is true. A value is offered only when the host lists
every option it sets with that value among the option's `values`, so a host
that offers fewer keeps its limits. The chosen value is the offer whose value
of every option is chosen; when none matches whole (`JINC2`, say, or the
widescreen hack without its aspect ratio) the first option's value is shown
with the host's label until another is chosen.

**What a row says** (`RetroGraphicsNote`): what the setting does while its
value is in effect; "Takes effect in a moment." while a chosen value of any
of its options is not yet `activeValue`; and for an option with `restart`
(LRPS2's widescreen patch, applied when the game boots), "Takes effect when
the game is started again." once chosen, otherwise "Changes take effect when
the game is started again.".

**Choosing.** `RetroGameMenu.chooseGraphics` sends `option` for each option
of the value that differs from the host's, in order, one choice at a time: a
choice made while another is still being sent is not taken, so two choices
never leave widescreen's hack from one and its aspect ratio from the other.
When the host refuses an option, those it took are asked back to what the
host had. Should the host refuse that too, the row claims neither value: a
setting whose options match no offer whole (the hack on at 4:3) shows its
first option with the host's label until the player chooses Off or On, which
sets every option of that value. Once the host took them all, every option of
that value is kept together, so the launcher keeps and sends widescreen's hack
and aspect ratio together. They are kept for every later game of the console
in `Preferences.retroHostOptions`, but PS1 widescreen's
(`RetroGraphicsSetting.perGame`, `retroGraphicsPerGameKeys`), which is kept in
`Preferences.retroHostGameOptions` under the game's title ID, as its save
states are, and sent only when that game starts. The hack suits 3D games and
breaks 2D and pre-rendered ones, and it also changes what the emulated GTE
computes, so one game's choice must not reach another. A PS1 widescreen value
kept for every game by an earlier version is no longer sent. LRPS2's
widescreen patch stays kept for every PS2 game, since LRPS2 applies it only to
a game its database has a patch for. The words of every Graphics row (titles, the
line under each, the values' labels) are in
[`lib/ui/retro_host/retro_graphics_words.dart`](../lib/ui/retro_host/retro_graphics_words.dart).

**Defaults.** `retroStartOptions` sends the kept values that are shown, over
`retroGraphicsDefaults` for the settings the player chose no value of:

- PS1: fix wobbly 3D on; and true colour on (`swanstation_GPU_TrueColor`,
  DuckStation's own default today), which has no row and is always sent on,
  with scaled dithering left at its on default. A player who wants the
  console's dithering back has no way to turn it off in the menu;
- PS2: sharper textures on (16x), which cost nothing measurable.

Smooth textures stay Off (`Nearest`, DuckStation's default too) unless the
player chooses Smooth or Extra smooth: bilinear filtering also smooths 2D
sprites, fonts and tiled backgrounds, which then show seams, and SwanStation's
per-game list sets `gpu_texture_filter` for no game. Widescreen is never on
unless the player turns it on: SwanStation's hack
breaks 2D and pre-rendered games and SwanStation's own per-game list turns it
off for none, and LRPS2's patch exists only for the games in its database.
`Main_ApplyGameSettings` stays at its on default and is no longer shown, so
SwanStation's per-game list still turns PGXP, true colour or upscaling off
for the few games it lists. The host ignores keys a core does not have, so
the defaults go to every host.

**Hidden.** `retroOptionSection` returns null for, so neither shows nor
sends:

- SwanStation's MSAA (`GPU_MSAA`): its shader needs OpenGL 4.0, the host
  makes the 3.3 context SwanStation asks for, so SwanStation falls back to
  software and the game never starts;
- SwanStation's accuracy settings: the PGXP options but PGXP itself, the
  read-back renderer, downsampling, NTSC timings, interlacing, the display
  crop, 4:3 for 24-bit display and `Main_ApplyGameSettings`;
- LRPS2's VR (see "Sections"), its paraLLEl-GS options (`pcsx2_pgs_*`,
  Vulkan only: the host makes no Vulkan context) and software renderer
  threads, and every other "Video", "Emulation" and "HW Hacks" option of
  LRPS2 c0d39a5's `libretro/libretro_core_options.h` (filtering modes,
  blending accuracy, interlacing, download mode, the EE and VU options, the
  60 fps and enhancement hints, the manual hardware fixes).

A value kept for any of them by an older launcher, which showed LRPS2's under
Advanced and sent them, is dropped from `start`. PS2's Advanced page keeps
LRPS2's system options (fast boot, disc speed, language unlock, cheats, the
external game database), its BIOS and the controllers.

**Not yet.** The values are the defaults above, not an automatic choice by
graphics card and display (the Auto Optimizer, a later PR, needs the host to
report the game's speed). Settings › Emulators has no Graphics rows yet.

## In the launcher

### Settings › Emulators

The section has one row for each console, PS1, PS2 and PS3, with how far its
setup is (`emulatorStatus`): **Not set up**, the download's progress, **Add
your PS2 BIOS to finish**, **Ready to play** or **Plays in PCSX2**. Under them
is **Show as folders**. A row opens the console's own page (`Layer.emulator`,
`openEmulator`), and Back returns to that row. A game whose console has no
emulator opens the same page from its **Set up** button, and Back then goes to
the game.

A page has every step of its console, in order, and never names or waits for
another console:

1. the launcher's own emulator: **Download the PS2 emulator**, then its
   version;
2. **PS2 BIOS**: the player chooses their file. It is checked as the emulator
   checks it and copied in, or refused at once (`RetroBios`);
3. **Play PS2 games in**: this window or the other emulator, shown only when
   both are there;
4. **Use PCSX2 instead**: an emulator installed on the computer;
5. **Remove the PS2 emulator**.

The PS3 page is the same, with parallel-ps3 (marked experimental), **PS3 firmware**
in place of the BIOS, and RPCS3.

All three run on one host, which is a detail the player is not asked to know.
Whichever is set up first brings the host with it
(`RetroHostDownloadModel.download`, `asking`), and only that console is turned
on. Setting up PS1 when another console already brought the host downloads nothing.
Removing one console deletes the host only when no other uses it. This replaced
one list in which PS2 could not be set up, or even seen, before PS1 was.

**The BIOS check.** SwanStation takes a file by its size (512 KiB, or a PS2's
or PS3's BIOS at its own size), so PS1's check is the size. For PS2 the file is
4 to 8 MiB and holds a ROM directory starting with `RESET` that lists `ROMVER`
(LRPS2's `IsBIOS`), since a console's other dumps (`.ROM1`, `.DIFF`) have the
size of a BIOS but are not one. Its `.nvm` and `.mec` files are copied along
when they sit beside it, and never over ones already there. The picker shows
every file, as a BIOS has no fixed extension.

### The host and its emulators

**The host.** A release build gets its host as it gets ffmpeg: the PS1 page
has a row for the PS1 emulator (`RetroHostDownloadModel`). Before
anything is installed it says **Download the PS1 emulator**. Nothing is asked
of GitHub until the player selects it. Then the row shows the download's
progress, and selecting it again stops it, even while the kept host is still
exiting. Once the checked files are being written over the old host's
(`RetroHostDownloadModel.placing`), the row says only that it is checking and
no longer stops it, so a half-replaced host is never left behind. The host comes from the host
repository's signed releases and is checked on download, as
[Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) "Finding and checking the host"
describes. Once it is installed the row says **PS1 emulator 1.0.0** (its
version), and selecting it looks for a newer release: "PS1 emulator 1.0.0 is
up to date" when there is none and the installed host passes its checks. A
host that failed its check before a start, or that is missing a file, is
downloaded again at any version. A file that cannot be written ends the
download with its reason, and so does a release whose tag is not the version
it is signed as: an older host published again under a higher tag is not taken
for an update. With no signed release yet the row says so. In Turkish every row
and message of the PS1 emulator addresses the player in the same informal
form as the PS1 rows beside them ("seç", "koy", "dene", "indir"), and names
the emulator "emülatör", as the rest of the launcher does, never "öykünücü".
The download is refused while a PS1 game plays, while one is starting in the
host (`RetroHostDownloadModel.holdForStart`, held from the checks before a
start until the game's play is set). Before the new host is put in place, the host kept for the next game is
shut down and waited for, so its held files are let go, and no game starts
until the install is done. When the launcher goes, a download stops and one
already fetched is not put in place (`RetroHostDownloadModel.close`), since
the hosts shut down as it goes may not have exited yet. The launcher does not
wait for one already being put in place, and quitting can cut it short. That
leaves no half-replaced host: `RetroHostRelease.install` writes the new files
into `RetroHost/host.new` on another isolate, so the window stays responsive,
and only then swaps the folders with two renames in one synchronous step on
the UI isolate, so the old host stays whole until then. A launcher stopped
between the two renames leaves the old host in `host.old`, and the next start
puts it back (`RetroHostRelease.restore`). The next start checks the installed
host anyway, and a missing host is offered for download again. The first host installed turns the setting
below on, since the player asked for the emulator to play PS1 games with it.

**The PS2 emulator.** LRPS2 is a package of its own
(`RetroHostCoreDownloadModel`, `RetroHostDownloadModel.ps2`), since a player
who plays only PS1 games should never download it. The PS2 page offers it
wherever a host can be downloaded, whether or not one is installed.

- **Download the PS2 emulator** with no host installed, a damaged one, or one
  whose release has no LRPS2 package (1.0.0) fetches the newest release's host
  and LRPS2 and puts both in place in one step. A newest release without LRPS2
  installs nothing, and the row says so. With a host whose release has the
  package, only the package is fetched, from that release (the one tagged as
  the host's `.release-tag`), and added beside the host. Either way it then says
  **PS2 emulator 1.1.0 is ready** and turns PS2 games on.
- Once added the row says **PS2 emulator 1.1.0**; selecting it looks for a newer
  release. An update from either page moves every installed package in the same
  step, and a new release without LRPS2 removes it and says so.
- **Remove the PS2 emulator** deletes LRPS2's files once the kept host has
  exited, and the host too when PS1 was never set up. The BIOS, memory cards and
  save states stay, so adding it again plays on as before.
- Adding and removing are refused while a game plays or starts, no game starts
  while they run, and the host is not downloaded meanwhile.

**The setting.** Whether PS1 discs play in the launcher's window
(`Preferences.retroHostPs1`) is off until the PS1 emulator is set up. It acts only
where a host is found (`AppModel.retroHostInstall`): the downloaded release
(`RetroHostDownloadModel.installed`), or in a debug or test build the host
that `ANYPS5_RETRO_HOST` names (`AppModel.retroHostUnchecked`, from
`RetroHostInstall.locate`), as protocol.md "Finding and checking the host"
allows: "Debug builds of the launcher MAY run the host named by the
environment variable `ANYPS5_RETRO_HOST`, and any core, without the checks.
Release builds ignore that variable." (A test build is a release-mode build
compiled to allow it, never published:
[Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) "Debug and test builds".) That
unchecked host comes first, and while it is used no download row is shown;
instead **Unchecked emulator (test build)** says that this build runs it
without checking its signature or files, and that normal releases only run the
signed emulator. Its words name no console, since the same host plays PS1
games and, with LRPS2 beside it, PS2 games. A Settings row alone is not enough, since a screenshot of
the game would not show it, so a game on that host is also marked where it
plays ("The unchecked-host mark" below). The core is the SwanStation library beside the host
(`swanstation_libretro.dll` on Windows,
`swanstation_libretro.so` on Linux), as a host release's zip holds the two.
Neither is looked for on every read: every PS1 tile and row uses the same
answer. The unchecked host is looked for once, since the environment that names
it does not change while the launcher runs. The downloaded host is read from
`RetroHost/host` (`RetroHostStore.installed` and its version) when the model
is made and again only when that folder may have changed: after a download
reached putting its host in place, and after the installed host failed its
check before a start, so a host with a file gone stops being offered to PS1
games. With no host found a PS1 disc goes to
DuckStation as before, even with the setting saved as on. With the setting
on, a PS1 disc needs no DuckStation: it is not shown as "Emulator required".

**PS2 games.** The PS2 page follows host `docs/ps2.md` "The BIOS":

- Where the host found has LRPS2 beside it (`RetroHostInstall.ps2Core`: a
  signed host with the PS2 emulator added, or an unchecked host built with
  it) and `Preferences.retroHostPs2` is on, a PS2 disc plays in the launcher's
  window instead of PCSX2 and needs no PCSX2 (`playsInHost`). Its BIOS goes in
  `AppPaths.retroPs2Bios`, `pcsx2/bios` in the same system directory, where
  LRPS2 looks.
- Where the host has no LRPS2, PS2 discs start in PCSX2. The setting does
  nothing then, even saved as on.
- Turning the setting on or off scans the library again, and so do adding and
  removing the PS2 emulator and a host update that drops it: a PS2 cue sheet
  is listed only while PS2
  discs play in the host, since PCSX2 does not boot one
  ([Standalone emulator library](<AnyPS5 Desktop - Standalone Emulator Library.md>)
  "Discovery").

A PS2 disc starts on the same host as a PS1 disc, with `console` `ps2`, LRPS2
as `core`, `saves` `AppPaths.retroPs2Saves` (`retro/saves/ps2`), and only the
kept options of LRPS2 (`pcsx2_...`, `retroOptionSent(key, console: RetroConsole.ps2)`); a PS1
disc gets only SwanStation's, so the two cores share one list of the player's
choices. A host whose `welcome` does not list `ps2` is never sent the game:
`RetroHostGame.consoleRefused` ends it and its screen says the host needs
updating; a toast says the same when a signed release's check finds no LRPS2
to hold.
LRPS2's `bios` (no BIOS it takes in `pcsx2/bios`) shows **No PS2 BIOS was
found** with the PS2 BIOS file asked for on the options key
(`retroBiosNeeded`), as the PS1 error screen asks for the PS1 one. The
in-game menu is the PS1 one: LRPS2's system and controller options are under
Advanced (`retroOptionSection`), with their own titles. Its resolution scale
(`pcsx2_upscale_multiplier`) is the Graphics page's Internal resolution row
(see "Internal resolution"), only on a host that lists `ps2ResolutionLimits`;
to any other host it is neither shown nor sent. Its anisotropic filtering and
widescreen patch are the page's Sharper textures and Widescreen rows, and its
other video, emulation and hardware fix options are hidden (see "Graphics").
`pcsx2_bios`, the BIOS file
LRPS2 starts with when the folder holds more than one, says it takes effect at
the next start. The kept host stays for the next game while the game selected
plays in the host, PS1 or PS2. Online play stays PS1-only and is not touched.

**PS3 games (experimental)** (host `docs/ps3.md`). The PS3 page works as the PS2
page does, with the host's PS3 package (`RetroHostDownloadModel.ps3`) and
`Preferences.retroHostPs3`, and plays PS3 discs on parallel-ps3 instead of RPCS3.
Until a host release has that package, its download installs nothing and says so.
While one core package is being added or removed, the other and the host wait
(`coreBusy`). A host update that drops a core says so for each core it drops.
What differs from PS2:

- **PS3 firmware** (in place of the BIOS row). parallel-ps3 needs Sony's own
  firmware, which is neither shipped nor downloaded: the player picks their own
  `PS3UPDAT.PUP` and [`ps3_firmware.dart`](../lib/core/retro_host/ps3_firmware.dart)
  copies it to `parallel-ps3` in the host's system directory, where the core
  installs it at the next start. Its
  header is checked as the core does first (magic, and lengths within the
  file), so a wrong file or a download cut short is refused at once. The core
  installs a file only while no firmware is installed, which it tells by
  `dev_flash/sys/external/liblv2.sprx`; a newly chosen file therefore removes
  that one file, or a newer firmware chosen for a game that needs it would do
  nothing. The saves (`dev_hdd0`) are not touched. Nothing is asked while a game
  plays, and no PS3 game starts while the file is being copied.
- **No firmware, or too old a one**, is one error code (`bios`), so one text
  covers both, and the options key on that screen asks for the file.
- **Loading** says that a first start can take several minutes: the core
  installs the firmware and compiles the game, and the host allows ten minutes.
- **No save states, resolution, Graphics page or Auto.** The host saves no PS3
  state, and it passes the core's resolution scale on without judging it.
- **Options.** parallel-ps3 lists about eighty, mostly accuracy and debugging
  switches that its game database sets where a game needs them. The menu shows
  language, region and confirm button under Console, and write color buffers,
  shader mode and SPU block size under Advanced (`_ps3Shown`); no other is
  shown or sent. The host lists none with `restart`, though the core applies
  them at a start, so the launcher says so itself (`retroOptionNeedsRestart`).

The library lists PS3 discs as extracted folders only. The host also takes
`.iso` images, which the library does not find yet. The Mac launcher, in
AnyPS5-ARM, has no PS3 yet.

**Starting.** `AppModel.play` sends a PS1 disc to `_playInHost` when
`playsInHost` says so. It asks the family rules first, as every start does.
For the downloaded release's host it then runs the checks before a start
(`RetroHostStore.check`). A host that fails them is not started: the toast
says the PS1 emulator did not pass its check and to download it again, and
its row in Settings › Emulators says why and offers it again. Then it opens a
host (`AppModel.openRetroHost`, which tests replace) with the player's volume.
A checked host is started through its checked files
(`RetroHostClient.start(checked: ...)`), which stay held until that host has
exited, across every game it plays. A kept host is checked again before each
later game while it stays in the keeper, so a download can still find it, and
is taken only once the check passed; one that fails is shut down through the
keeper, which a download waits for. No host starts, and no kept host is used, while
a download is putting a new host in place ("The PS1 emulator is being
updated"). Then it sends `start` with:

- `core`: the SwanStation library above (LRPS2 for a PS2 disc, with
  `console` `ps2`; see "PS2 games" above);
- `disc`: the disc's file (`.cue`, `.chd`, `.pbp` or `.m3u`; for PS2 `.iso`,
  `.chd`, `.cso`, `.zso`, `.cue` or `.elf`);
- `system`: `AppPaths.retroSystem`, `retro/system` in the launcher's
  settings folder, where protocol.md's `start` example keeps it;
- `saves`: `AppPaths.retroSaves`, `retro/saves/ps1` beside it;
- `options`: the SwanStation options the player chose in the menu before
  (`Preferences.retroHostOptions`), the internal resolution and the Graphics
  rows' options among them, and for a PS2 game LRPS2's (`retroOptionSent`),
  over the Graphics defaults of the settings not chosen (`retroStartOptions`,
  see "Graphics").

The family play-time watcher follows the game as it follows any game
(`FamilyGate.followGame`), and a family limit that closes games closes it
through Close game. No other game starts while it plays. A host that cannot
be started at all (a file that is not a program) says so in a toast. Every
path is sent normalized, so it has no `.` or `..` segment (protocol.md
"Paths").

**One host for several games.** A game that is closed, or that ended, leaves
its host running for the next game when `RetroHostGame.detach()` says no game
is loaded. `RetroHostKeeper` (`AppModel.retroHostKeeper`) keeps that one host.
The next PS1 game takes it instead of starting a new one, as long as it is the
same host program, and sends it the player's volume again. The kept host is
shut down:

- once the player has left the PS1 games: the game selected is not a PS1
  disc that plays in the host, the setting was turned off, or another game
  is starting or running (`_letUnwantedRetroHostGo`, checked on every change
  of the launcher's state);
- after five minutes without a game (`RetroHostKeeper.idleLimit`);
- when the launcher quits.

**Quitting.** Every close of the launcher (its Quit, the window's close,
Alt+F4, an update's installer) comes through the exit request in
`lib/main.dart`. Before it lets the launcher go, it calls
`AppModel.shutDownRetroHosts`: a host download stops first
(`RetroHostDownloadModel.close`), so one waiting for the kept host to exit is
not put in place as the launcher goes; then the game's host and the kept one
are told to shut down, and the launcher waits up to `RetroHostPlaying.quitLimit` (3 s,
under `LauncherShutdown.fallbackAfter`) for them to exit. A host told to shut
down "stops its game as `stop` does (memory cards are written), then exits"
(protocol.md "shutdown"). On Windows that is what saves the game: a host
still running when the launcher's process ends goes with its job object,
unsaved. On Linux a host still there gets SIGTERM from `PR_SET_PDEATHSIG`,
which it handles like `shutdown`. `AppModel.dispose` lets go of the game and
shuts the hosts down too, for a launcher that goes away without quitting (the
tests).

A kept host that ends by itself (it crashed, or exited after `release` as
protocol.md "release" allows) is forgotten and freed, and the next game starts
a new host, as protocol.md "Host failure" says: "The next game starts a new
host." A host that failed during a game is shut down when the game is left,
never kept.

**The host's environment.** On Windows the host gets the launcher's
environment. On Linux it gets the launcher's environment without what the
launcher's AppImage set (`RetroHostInstall.environmentFor`, which is
`GameProcess.withoutAppImage`), as a standalone emulator does: no `APPIMAGE`,
`APPDIR`, `ARGV0` or `OWD`, and not the AppImage's own `usr/share` at the head
of `XDG_DATA_DIRS`. `RetroHostClient.start` then gets it as the whole
environment (`inheritEnvironment: false`).

**The controllers.** `RetroHostControls` reads the app's own controller
reader: `ControllersModel.pads` in the launcher's order (Player 1, the
controller used last, first) and `ControllersModel.stateOf`. It turns the
motors through the reader's (`padMotors`), takes the dead zone from Settings ›
Controllers › Stick Dead Zone, and stops vibration when Settings › Behaviour ›
Controller Vibration is off.

**The keyboard.** `RetroKeyboard` plays the PS1 pad with the keys of the
game's Controls (`Controls.sources`: the launcher's layout with the keys the
player moved). Its state joins the controller at port 1, as a libretro
frontend binds the keyboard to player 1: buttons of both count, and a stick
comes from the keys while they tilt it. The touchpad's two halves are Select.
The stick modifier tilts the keyboard's sticks by the game's stick modifier
scale. Mouse buttons and the wheel are not read. The keys are read from
Flutter's `HardwareKeyboard.physicalKeysPressed` at each poll. While the game's
screen is in front, the launcher's own keys do nothing: only the in-game
shortcuts of Settings › Shortcuts and full screen act. PS opens the game's
menu. The screenshot and clip shortcuts (and Share) take nothing for a game
in the host yet, since they follow a game the launcher started as its own
process; they say so in a toast (`retroHostNoCapture`). A PS1 game's Game
Settings has a **Controls** row for its keys.

**The game's screen.** `RetroPlayView` draws the game over the whole window,
over the home screen and under every layer. While it starts or loads it shows
the game's name and a line of what it loads, with a progress line from
`status.progressPercent` when the host gives one. The line is the host's
`status.progressLabel` where the launcher speaks English, as the host's words
are English, and "Loading the game…" in the player's language otherwise
(`retroLoadingText`). It follows its `RetroHostGame` itself (a
`ListenableBuilder`), so a loading step redraws only the game's screen.

**The home screen under the game.** A game in the host counts as a game
playing (`AppModel.gamePlaying`, true for `running` or `retroPlay`). The home
screen rests under it as under any game: the theme's animation, a background
video or picture and the game artwork's drift stay still (`Backdrop`), the
home tiles' focus ring stops (`homeRingMoves`), and Glass's frame-time watch
does not count the game's frames.

**What the launcher redraws.** `RetroHostPlaying._retroChanged` hears every
change of the game. The launcher's state changes (`_changed`: the phones'
library, every game's state) only when the game's phase or its problem
changes. Anything else, a disc change or an option, is drawn again only while
the game's menu is open, since only the menu shows it. On the
game's screen the controller is the game's: Cross, Circle, Start and the
D-pad reach the game, not the launcher. Only PS acts. PS, PS held, the quick
menu shortcut, and the mouse's right or Back button open the game's menu.
While the game loads, PS or Esc gives the start up.

**The menu.** `Layer.retroMenu` is a panel styled as the quick menu
("Paused", the game's icon and name), as tall as its rows. Its first page:
Resume, each disc of a multi-disc game ("In the console." under the inserted
one), Save state and Load state where the host saves states (see "Save
states"), a row for each section that has rows (Audio, Graphics, Controller,
Console, Advanced, each with a line saying what is in it; see "Graphics" for
its page), and Close game. Choosing a
section shows its page, headed with its name: its SwanStation options as
choices of their labels, and in Audio, Volume (a bar in tenths) and Mute
first. An option that takes effect only when the game starts again says so
under its title, and a chosen value not yet in effect says when it will be.
Back on a section's page goes back to the first page, on that section's row.
The menu always opens on its first page. Opening it pauses the game and keeps
the controllers out of it. PS, Options or Resume close it, and so does Back
on the first page. Any other layer over the
game (a family notice) pauses it the same way, and the game's own screen back
in front resumes it. The game's play time is counted for the family rules
until it ends, not until its error screen is left. A chosen option is kept in
`Preferences.retroHostOptions` once the host took it, and the volume and mute
in `Preferences.retroHostVolume` and `retroHostMuted`, so the next game starts
with them.

**A memory card that cannot be read.** When a `status` says
`cardUnreadable`, memory card 1's file is there but the host could not read
it as a card, so it leaves the file as it is and this game's saves are
written nowhere (protocol.md "status"). The launcher says so once per game in
a toast (`retroHostCardUnreadable`), and the game plays on.

**Ending.** Close game stops the game (the host writes the memory card,
unless it could not read it, above) and releases it, keeps the host for the next game (above), then the library comes
back. A game that
ends without an error goes back to the library the same way. A game that ends
with an error stays on its error screen ("Night Racer stopped") with the words
for its `errorCode` (`retroHostErrorKey`; a code the launcher does not know is
"The game stopped because of an error.", as protocol.md "Compatibility" asks),
and Enter or Cross goes back to the library. A game with no BIOS it can use
also asks for the PS1 BIOS there (O or Triangle,
`RetroBiosModel.choose`, as the PS1 page's row does). A host that speaks another
protocol version shows that it needs updating, and a host that never greeted
the launcher shows that it could not be started.

## Save states

On a host that lists `saveStates` ([Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>)
"Save states"), a game's menu has **Save state** and **Load state** on its
first page, after the discs and before the sections, in sentence case like
every other row. They show once the game has shown its first frame
(`RetroHostGamePhase.playing`, the host's `status.ready`), since the host
answers `false` to a save or load before that; a row in focus while they
appear stays in focus (`_keepRetroMenuRow`). They are an offline feature for
one player, and nothing online uses them. On a host without the capability,
such as the signed host v1.0.0, the game starts without a states folder and
neither row shows.

How the standard emulators do it shaped this: RetroArch's Quick Menu has Save
State and Load State on a numbered slot of each game, with a picture of the
moment beside each state; DuckStation's pause menu lists each game's slots
with that picture and the date and time, and refuses a state its build cannot
read. Here the launcher shows the host's eight slots of a game as Slot 1 to 8.

- **The model.** `RetroPlay.states` is a `RetroSaveStates` over the game and
  its `RetroStateFolder` (`retro/states/<console>/<Game.titleId>`,
  `AppPaths.retroStates`), built from the same normalized disc path the
  host's `start.disc` gets, so the slot names cannot drift from the host's. It
  reads the slots when the game starts, after every save, and after a load
  that found its slot empty. Only two things change the folder while the game
  plays: the launcher's own saves, and a host's late write after a save that
  answered `fileError` (protocol.md: a save that late is still put in place if
  it had reached its rename). That late write is why a failed save takes the
  slot's picture away (below), and the slot's date shows it from the next
  read, after the next save or the next start. One save or load runs at a
  time (`RetroSaveStates.busy`); while it runs its slot says **Saving…** or
  **Loading…** (`RetroSaveStates.running`), which can take up to 4.5 seconds
  on a `fileError`, and any row chosen meanwhile does nothing.
- **One folder per game.** The host names a slot `<disc stem>.<slot>.state`
  and checks a state's game only by the console and that stem (protocol.md
  `otherGame`), so two games whose discs have the same file name (two
  "Disc 1.cue" in different folders) would share slots in one console folder,
  and one game's state would load into the other. protocol.md lets the
  launcher name any `start.states` folder, so each game gets its own, named by
  its `Game.titleId` with hyphens kept: the retro.json title ID for a game
  that has one, so its states stay when its folder moves, and otherwise the
  hash of its path and size the library names it by (a disc without a
  retro.json that is moved or renamed starts with no states, as with any other
  per-game record of it). Two games whose retro.json give the same title ID
  share their states. The memory cards stay shared by disc name in `saves`,
  as on main. No release ever wrote the per-console folder, so nothing is
  moved.
- **Save state's page.** Every slot, with the date and time its state was
  saved (`retroStateTime`, "2026-11-18 14:03", as the cloud saves show theirs)
  or Empty, and the picture kept beside it at the game's shape
  (`PanelRow.pictureAspect`, which also keeps an empty slot's place so the
  titles line up). An empty slot is saved into at once. A slot that holds a
  state asks **Overwrite slot N?** first (`Layer.retroOverwriteState`, a
  `ConfirmCard` with the game's icon): Cancel first, where the focus starts,
  then Overwrite, which says when the state it replaces was saved. Back, PS
  and Options on the question go back to Save state on that slot; held PS
  goes back to the game. A save that works says "Saved in slot N" and goes
  back to the game; one that does not says it could not be saved and stays on
  the page.
- **The picture.** `RetroSaveStates.save` takes a clone of the frame shown when
  the slot is chosen, which is the paused game's while the menu is open, and
  once the host has saved, `retroStatePicture` draws it 240 pixels wide at the
  game's display aspect and encodes it as PNG, kept beside the state. A save
  with no frame, or whose picture cannot be made or written, keeps no picture:
  the log says why, and the save still counts. A save that did not work takes
  the slot's picture away, since the new state may still land in it (a late
  write after `fileError`, or a host that went away after writing), unless the
  core refused it, which leaves the slot as it was. A game closed while its
  picture is being made writes none, since the next game may already be saving
  into that slot.
- **Late answers.** A save or load goes back to the game only if the menu still
  shows the page of the visit it was asked in (`RetroPlay.menuVisits`): one
  that answers after the player left the menu and opened it again leaves the
  new visit alone.
- **Load state's page.** The same slots; only a slot that holds a state can be
  chosen, and the focus starts on the first one. With nothing saved yet the
  first page's Load state cannot be chosen and says so. For a PS1 game its
  line says that the memory card goes back to that moment too, as the host's
  protocol.md says a PS1 state holds memory card 1. A load that works says
  "Slot N loaded" and goes back to the game, which goes on from the state. A
  load the host refused says why in plain words and stays on the page: a state
  of another version of the emulator (`otherCore`, a host release whose core
  build changed), of another game (`otherGame`), or a damaged file or one from
  a newer emulator (`badState`); anything else says only that it could not be
  loaded (`retroStateProblem`).
- **Rows that come and go.** The first page gains rows as the status changes:
  Save state and Load state at the first frame, and the discs and sections
  once the status lists them. `RetroPlay.firstPageRows` keeps the ids of the
  page last built, and `_keepRetroMenuRow` puts the focus back on the row it
  was on, wherever that row now is.
- **The game ending.** A game that ends while the menu or the question is open
  closes both (`retroMenuShown`), and the menu always opens on its first page.
  A PS1 game that ends with `errorCode` `other` right after a load the host
  answered `false` also says that its memory card may already be back at that
  moment (`retroStateCardAfterEnd`), since protocol.md says such a load may
  still have replaced card 1, also when the player closed the game while that
  load ran. Once a status asked after that reply says the game has not ended,
  the load left it untouched and it plays on, so a later `other` ending says
  nothing of the card (`RetroSaveStates.loadAnsweredFalse`).

## The unchecked-host mark

The host's protocol.md asks a launcher that runs an unchecked host to say so
where the game plays, and the review of host #14 made it a condition of test
builds: a test build running an unchecked host shows it on the game's screen,
every time, so a tester's screenshot of the game can never pass for a
release. A PS2 game on that host, on its unchecked LRPS2, is marked the same
way (`RetroPlay.unchecked` is the host's, whichever core it plays), so the
mark's words, like the Settings row's, name no console.

- **What it is.** `RetroUncheckedMark`
  ([`retro_unchecked_mark.dart`](../lib/ui/retro_host/retro_unchecked_mark.dart))
  is a small dark label in the window's bottom corner (start side, so on the
  left in left-to-right languages), with a flask icon in the warning colour
  and the same words as the Settings row, **Unchecked emulator (test
  build)**. It is drawn in the launcher's stack above the game and above every
  layer over it (the game's menu, Settings); only the starting card, call
  and pairing cards, toasts and window buttons are drawn above it. It lets the
  pointer through. So it shows on the
  loading screen, the playing picture, the paused game under its menu, any
  layer opened over the game, and the error screen, for as long as the game
  is `AppModel.retroPlay`. It is small and in a corner, as test and beta
  builds of other programs mark their output, so it does not hide the game.
- **When.** `RetroPlay.unchecked` is set when the game starts, from the
  install it starts (`!RetroHostInstall.checked`): the host `ANYPS5_RETRO_HOST`
  names. A debug or test build that plays a downloaded signed host shows no
  mark, since that host was checked.
- **Not in a release.** The launcher draws it only under
  `RetroHostPlaying.runsUnchecked`, a constant: `kDebugMode ||
  RetroHostBuild.testDefined`, which also decides whether the launcher looks
  for the unchecked host at all. Both are fixed when the launcher is compiled
  ([Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) "Debug
  and test builds"), so in a release the condition is `false` and the
  compiler leaves the mark out, as it leaves out the unchecked host itself.
  No setting, file or environment variable can turn it on or off.

## Tests

The tests in `test/ui/retro_host` use a fake session and fake frames, kept in
native memory as a real ring slot would be, so no host is started.

- [`retro_frame_image_test.dart`](../test/ui/retro_host/retro_frame_image_test.dart):
  - `rgba8` and `bgra8` frames read back as the right colours;
  - frames not marked drawn are skipped;
  - the copy is taken when the event arrives, so later writes to the slot do
    not show;
  - a frame whose ring was unmapped is never read or shown;
  - while an upload runs, only the newest frame is uploaded next;
  - `clear()` drops a frame still being uploaded.
- [`retro_host_game_test.dart`](../test/ui/retro_host/retro_host_game_test.dart)
  covers:
  - the `start` argument;
  - the status example from the protocol's `status` section;
  - no listener told of a status the same as the last, while loading or
    playing, and told of one that changed;
  - input filtering, pausing on focus loss and the player's own pause;
  - an ended status, a refused `start`, a host that never says `welcome`, and
    a host failure while playing;
  - stopping while waiting for `welcome`, and while `start` waits for its reply;
  - frames that arrive after the game ended or during shutdown;
  - focus changes after shutdown or a host failure;
  - `stop`, `shutdown` and `dispose`, including disposing before a game was
    started on a host that is gone;
  - `detach`: a host left running with no game and the next game started on
    it, a game that ended on its own released first, and the host shut down
    instead when it still holds a game, a call fails, it has ended or it was
    shut down.
- [`retro_host_keeper_test.dart`](../test/ui/retro_host/retro_host_keeper_test.dart)
  checks that a kept host goes to the next game of the same program once,
  that one of another program, a second one kept, or one idle too long is
  shut down, and that a kept host that ends by itself is forgotten and freed.
- [`retro_option_sections_test.dart`](../test/ui/retro_host/retro_option_sections_test.dart)
  sorts the fifty options of the recorded real status into their sections and
  the eighteen not shown, checks keys the recording lacks (port 2, multitap, a
  group SwanStation may add, PGXP's sub-options, another core's key), and the
  " (Restart)" titles; the options the Graphics rows set are sent and the other
  graphics options are not; LRPS2's VR, paraLLEl-GS, EE/VU and HW Hacks keys
  are neither shown nor sent; and `retroStartOptions` puts the kept values
  over the Graphics defaults, dropping a stereo or hardware fix kept from
  before, and sends PS1 widescreen only from the game's own kept values.
- [`test/core/retro_host/retro_auto_resolution_test.dart`](../test/core/retro_host/retro_auto_resolution_test.dart)
  reads the host's recorded statuses with `gamePerformance` (Spyro at full
  speed, Jak and Daxter at 8x, copied from the host's message fixtures into
  [`retro-host-performance-status.json`](../test/fixtures/retro-host-performance-status.json)
  and [`retro-host-ps2-performance-status.json`](../test/fixtures/retro-host-ps2-performance-status.json)),
  checks that a status differing only in `performance` says nothing new, and
  drives the rules: the start scale, two overloaded readings and the Jak 4x
  half minute stepping down, Spyro's full-speed readings and its live slow
  moment never doing so, slow readings whose frames took little time not
  doing so either, a timer's reading a few milliseconds early counting, a broken
  run of readings and a pause, a minute of headroom stepping up within the
  view's need and stopping below a slow scale, the floor, and the memory's
  JSON and matching.
- [`retro_auto_controller_test.dart`](../test/ui/retro_host/retro_auto_controller_test.dart)
  runs the controller on a fake host with a clock moved by hand: a slow game
  lowered and its memory saved, a minute of headroom raising it within the
  view's need, a refused change not counted, nothing judged with the menu
  open, a GPU not yet known never taking the memory (the old card's slow
  scales stay with it), a timer's uneven 5.01 and 4.99 second ticks keeping
  every reading, the menu breaking the run of readings, also when it opens and
  closes between two judgements, `stop` waiting for a change
  already asked and not counting it, another GPU starting the memory again,
  and nothing on a host without `gamePerformance`.
- [`retro_graphics_words_test.dart`](../test/ui/retro_host/retro_graphics_words_test.dart)
  checks each Graphics setting's title and line (widescreen's per console),
  the lines for a value not yet in effect, and the values' labels.
- [`test/core/retro_host/retro_graphics_test.dart`](../test/core/retro_host/retro_graphics_test.dart)
  reads the recorded SwanStation status and the real LRPS2's options
  (`lrps2-no-bios-folder` in `retro_host_ps2_recording.json`): each console's
  rows and none of the other's, nothing that needs the GPU without it, only
  the values the host lists, a chosen value no offer has (`JINC2`), widescreen's
  two options together, the notes (in a moment, LRPS2's widescreen at the next
  start), and the defaults, which smooth no textures at any resolution.
- [`retro_resolution_words_test.dart`](../test/ui/retro_host/retro_resolution_words_test.dart)
  checks the row's labels (Native, the scale, the host's own label for a
  value the launcher does not offer) and the line under it for each note.
- [`test/core/retro_host/retro_resolution_test.dart`](../test/core/retro_host/retro_resolution_test.dart)
  reads the recorded SwanStation status (eight scales, the menu offers four),
  and [`test/fixtures/retro-host-ps2-resolution-status.json`](../test/fixtures/retro-host-ps2-resolution-status.json),
  the host's `call-status-ps2-resolution.json` at `RETRO_HOST_COMMIT` (44060c0,
  #25 merged) byte for byte, recorded with the real LRPS2 and Jak and Daxter started
  at 8x in stereo on an RTX 4080 SUPER: 1x to 4x listed, 4x in use and
  `resolutionError` set. It checks the notes, a value the launcher does not
  offer, and that nothing is offered without the GPU, without the option, or
  for PS2 on a host without `ps2ResolutionLimits`.
- [`retro_host_launch_environment_test.dart`](../test/ui/retro_host/retro_host_launch_environment_test.dart)
  starts `AppModel.openRetroHost` on Linux with a host that writes the
  environment it got: the AppImage's variables are gone, `XDG_DATA_DIRS` has
  lost the AppImage's folder, and nothing of the test process's own
  environment came in. It also checks that Windows keeps the launcher's
  environment and that an empty whole environment is refused.
- [`retro_host_game_view_test.dart`](../test/ui/retro_host/retro_host_game_view_test.dart)
  checks the letterboxing and that a frame from the fake host reaches the
  screen. It also checks that an `inactive` lifecycle pauses the game and
  `resumed` resumes it, and that a view opened while the window is inactive
  tells its game at once.

  It also checks that a controller held while the window loses focus reaches
  the game again when focus comes back.
- [`retro_host_controls_test.dart`](../test/ui/retro_host/retro_host_controls_test.dart)
  covers:
  - a port's state sent once, then on each change;
  - port 2 connected when a second controller sits down, or when the game
    loads with two, and let go when it leaves;
  - both ports sent again after focus comes back, also when focus is lost
    and back between two reads;
  - `suspended`, and a button held when it ends kept out until pressed
    again, also on a controller that sat down just before;
  - vibration sent to the controller at its port, a leaving controller's
    motors stopped, motors stopped when the host is shut down (also against a
    late `rumble`), vibration turned off, and `dispose`, which also lets go
    of held buttons;
  - a `rumble` that comes as one controller takes another's port, and
    controls made for a game already loaded sending the port count;
  - a button kept out after the menu closed that is let go and pressed again
    while the window has no focus;
  - a `connectedPorts` the host did not take asked again, and never twice
    while a call waits.
- [`retro_game_menu_test.dart`](../test/ui/retro_host/retro_game_menu_test.dart)
  builds the rows from the protocol's status example. It checks disc changes,
  option steps, volume steps and mute, volume set before `welcome`, and that
  opening the menu pauses the game and suspends the controls, also when it is
  opened again while closing still waits for the host, and that a menu
  disposed while open gives the controllers back. `chooseResolution` sends
  `option` only for a value the row offers and not already chosen.
- [`retro_pad_test.dart`](../test/core/retro_host/retro_pad_test.dart) checks
  every button against the protocol's bit table, the triggers, both ends of
  the stick range and the dead zone.
  [`retro_seats_test.dart`](../test/core/retro_host/retro_seats_test.dart)
  covers who sits where as controllers come and go.
- [`fake_retro_host_session.dart`](../test/ui/retro_host/fake_retro_host_session.dart)
  holds the fakes: the session, frames, controllers (`FakePads`) and motors
  (`FakeMotors`).
- [`retro_host_play_test.dart`](../test/ui/retro_host_play_test.dart)
  plays a PS1 disc from a games folder through the launcher with a fake host
  ([`ps1_launcher.dart`](../test/support/ps1_launcher.dart)): the setting off
  (DuckStation as before) and without a host, the `start` argument with the
  player's paths, volume and options, the controller kept from the launcher
  on the game's screen, PS opening and closing the menu, the menu's first page
  and each section's page against the recorded real status (Back to the first
  page on the section's row, the restart marks, what is kept), the Internal
  resolution row (Native to 4x of the eight scales the host lists, a refused
  `option` not kept, a taken one kept and sent at the next start, no row while
  the host draws without the GPU), PS1 widescreen kept for the game it was
  chosen in only (a second PS1 game, `secondPs1`, starts without it, a choice
  kept for every game still reaches it, and the game's own value survives the
  preferences being saved and read back), Auto (the 2x start, the row with
  Auto first, a hand-picked value turning it off and Auto chosen again, a
  value picked while Auto's change is still being sent sent after it and
  kept, two choices made while it is sent with only the last acted on (2x,
  the 3x Auto's change left, or Auto), a refused value leaving the game on
  Auto, the start at what the memory learned, no Auto without `gamePerformance`, and a
  kept resolution starting the game with Auto offered but not chosen), options not shown and not sent, Close game keeping the host and the next game starting
  on it, the kept host shut down when the player leaves the PS1 games, after
  the idle limit and when another game starts, a kept host that crashed and a
  host that crashed during a game (both replaced by a new host for the next
  game), a host still holding a game after `release` (shut down), a memory
  card the host cannot read (said once), an error screen, a clean end, an
  outdated host, and a start given up. It also checks the review points of
  #161: the home screen's background and focus ring still under the game
  (`Backdrop` pumped with no fixed time); no launcher rebuild for a status that
  says nothing new, the open menu redrawn for one that does, and an error
  that is the launcher's change; the host looked for once; quitting
  (`shutDownRetroHosts`) shutting down the game's host and the kept one, and
  not waiting past its limit for a host that does not exit; the BIOS
  file asked for only for a missing BIOS, refused when it is not one; a game with
  no emulator opening its console's page, and Back from there; the Screenshot and Share toast; and the
  loading line in English and in Turkish.
- [`retro_host_play_golden_test.dart`](../test/ui/retro_host_play_golden_test.dart)
  draws the loading screen, the error screen (no BIOS, with the key that asks for it),
  the game's picture, the menu's
  first page over it (with the Graphics row after Audio), a PS1 game's
  Graphics page, a PS2 game's Graphics page with a saved 8x refused (the
  recorded LRPS2 status), its Console page, the game on an unchecked host with
  its mark in the corner, and Settings › Emulators: each
  console's row with its status, the PS1 and PS2 pages before anything is set up
  and once set up, the PS2 page of a debug host with its unchecked notice, and
  the PS3 page.
  The game's own goldens play on the signed release's host, as a release has
  it, so they show no mark.
- [`retro_host_unchecked_mark_test.dart`](../test/ui/retro_host_unchecked_mark_test.dart)
  follows a game on the host `ANYPS5_RETRO_HOST` names through every screen
  (loading, playing, its menu, Settings over it, stopped on an error) and
  finds the mark on each, finds it on none for a game on the signed release,
  and checks that `RetroHostPlaying.runsUnchecked` is the compile-time
  `kDebugMode || RetroHostBuild.testDefined` and `retroHostBuild` the build
  `RetroHostBuild.of(debug: kDebugMode)` gives.
- [`retro_host_release_play_test.dart`](../test/ui/retro_host_release_play_test.dart)
  plays a PS1 disc the release way, with the recorded signed release of
  `test/fixtures/retro_host_release` and no `ANYPS5_RETRO_HOST`. The host is
  started with a check whose files are still held, from the launcher's own
  storage and with that release's SwanStation. A host whose file changed is not
  started, the toast says so, and its row offers it again. From a fake GitHub
  the row downloads, checks and installs the release and turns the setting on.
  Selecting the row again finds it up to date and downloads nothing, while a
  broken host, or one missing a file, is downloaded again at the same version.
  A missing file is not looked for on every read: the host stays found until
  its check before a start fails, and only then is no longer offered.
  A kept host is checked again before its next game and shut down when its
  core changed, and nothing starts while a download is installing. A download
  shuts the kept host down and waits for it before the new host goes in, and
  is refused, leaving the kept host, while a game is starting; one the
  launcher closes during is not put in place. With no release the row
  says none is published yet. A download stopped while the kept host is
  still exiting is not put in place, nor is one when the launcher quits
  meanwhile (`shutDownRetroHosts`), and once the new host is being put in
  place the row no longer offers to stop it. Nothing downloads while a game plays, and a debug
  build that runs `ANYPS5_RETRO_HOST` shows no download but says its host is
  unchecked, which the signed release's rows never say.
- [`retro_keyboard_test.dart`](../test/core/retro_host/retro_keyboard_test.dart)
  checks the keyboard layout as a PS1 pad, a moved key, the stick modifier
  and the keys joining a controller.
  [`retro_host_install_test.dart`](../test/core/retro_host/retro_host_install_test.dart)
  checks where the host and core are found, that a debug or test build finds
  the named one and a release build none (even with an environment variable
  named like the test build's define), that a launcher compiled without
  `--dart-define=ANYPS5_UNCHECKED_RETRO_HOST_BUILD=true` is a release when it
  is not a debug build, and that no workflow, packaging script or tool names
  that define.

A widget test runs in fake time, but images are made by the engine in real
time. So the view test waits for a picture by taking turns: a short real wait
(`tester.runAsync`), then `tester.pump()`.

```bash
flutter test test/ui/retro_host test/ui/retro_host_play_test.dart test/ui/retro_host_play_golden_test.dart \
  test/core/retro_host/retro_pad_test.dart test/core/retro_host/retro_seats_test.dart \
  test/core/retro_host/retro_keyboard_test.dart test/core/retro_host/retro_host_install_test.dart   test/ui/retro_host_release_play_test.dart test/core/retro_host/retro_host_store_test.dart
```

### Against the real host

[`retro_host_game_real_test.dart`](../test/ui/retro_host/retro_host_game_real_test.dart)
runs `RetroHostGame`, `RetroHostControls` and `RetroGameMenu` against the real
host. It reads the same `ANYPS5_RETRO_HOST_REAL` file as the client's real
test ([Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>)), with one more optional
key, `fakeCore`: the host repository's test core (`tests/fake_core.c`, built
beside the host as `fake_core.dll` or `libfake_core.so`). Without the variable
the test is skipped, so CI skips it. Without `fakeCore` only the second case
is skipped.

- **SwanStation.** OpenBIOS boots the PS-EXE. The game reaches `playing`, and
  its `picture` shows two pictures that are not black and differ. A second
  controller sits down at port 2 and then leaves. The test records the calls
  that go through the session: the controls sent `connectedPorts` with `2`,
  then `1`, and the host answered `true` to both. `stop` then ends the game
  with no error.
- **The test core.** The test core's own description says it "rumbles port
  1's large motor while Cross is held". So holding Cross on the controller at
  port 1 must reach the core through `input`, and the core's vibration must
  come back to that controller's motors at full strength, then stop when
  Cross is let go. The menu then steps the core's `fake_color` option from
  Blue to Green, and the picture turns green. Choosing the second disc of a
  two-disc `.m3u` ends with `discs.inserted` at 1, not busy and not failed.

Both cases passed on Windows on 13 November 2026, with the host built from
the host repository's `stage2-gpu` branch (bde086e) with WinLibs GCC 15.2,
and SwanStation built for Windows. They have not been run again against the
host's `main` at 9052aff.

[`retro_host_app_real_test.dart`](../test/ui/retro_host/retro_host_app_real_test.dart)
reads the same file and runs the whole launcher against the real host. By
default the host and SwanStation are copied into one folder that
`ANYPS5_RETRO_HOST` names. With `releaseFolder` (a folder of what the host
repository's release workflow packed, such as its `release-<system>`
artifact) or `packer` and `coreLicence` (the packer packs the host and core),
the launcher gets its host as a release build does instead. The release is
signed with the fixture key of `test/fixtures/retro_host_release`, served from
a fake GitHub and downloaded through the PS1 page's row, and every host
is started through its checked files. Those must be held while it plays and
let go after it has exited. Then the PS-EXE is put on a disc in a games folder, OpenBIOS goes in the
PS1 BIOS folder, and `AppModel.play` starts the disc with the setting on. The
game reaches `playing` and shows two pictures that differ. A second
controller in the app's controller reader connects port 2. PS opens the menu
(the host takes `pause`) on its four sections, each section's page holds only
SwanStation options, CD-ROM Read Speedup is changed in Console and kept, the
volume is set in Audio and kept, and PS resumes. Close game leaves the host
running with a memory card written. The same disc then plays again in the
same host (its frames carry epoch 2, as protocol.md "start" counts games in a
host), Close game keeps the host again, and turning the setting off shuts it
down with a clean exit. Its helpers, shared with the test above, are
in [`real_host_support.dart`](../test/ui/retro_host/real_host_support.dart).
It passed on Windows on 13 November 2026 with the same host and SwanStation
builds, and again with the sections and the kept host the same day. On 15
November 2026 it passed on Windows the release way, with `releaseFolder` set to
the `release-windows-x64` artifact of a run of the host repository's release
workflow (fork run 43535853189): downloaded, installed into the launcher's storage,
started from the checked files, two games in one host, files let go after the
host exited. The host runs with the test's own environment, as the launcher starts
it, so WinLibs' `bin` folder has to be on `PATH` there.

Save states have tests of their own, replaying the recorded host of
[Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) "Save states":
[`test/ui/retro_host/retro_save_states_test.dart`](../test/ui/retro_host/retro_save_states_test.dart)
gives each recorded `saveState` and `loadState` reply to `RetroHostGame` and
checks the outcome the menu acts on, the start without `states` on a host
without the capability, the picture kept, one call at a time, no other call
of the game sent until a state call's reply, and a slot found empty. [`test/ui/retro_host_save_states_test.dart`](../test/ui/retro_host_save_states_test.dart)
plays them through the launcher: each game's own states folder (also for two
games whose discs have the same name) and the PS2 one, the rows only with the
capability and only from the first frame on (the focus kept as they appear),
saving into an empty and a used slot (Overwrite slot N?, with Cancel, Back, PS
and Options on it), Saving… and Loading… on the slot while a call runs, a
failed save, loading with each recorded refusal and its words, a slot found
empty, the game ending under the question, and a PS1 game ending with
`other` after a load answered `false`.
[`retro_host_play_golden_test.dart`](../test/ui/retro_host_play_golden_test.dart)
draws the menu with Save state and Load state (and Graphics after Audio),
Save state's slots with two
pictures saved from the game's frame through the real path, and Overwrite slot
1?.

PS3 has tests of its own, with no firmware of any kind:
[`test/ui/retro_host_ps3_test.dart`](../test/ui/retro_host_ps3_test.dart) covers
the rows, the firmware question, a disc's `start`, its missing firmware, its menu
and the signed release's PS3 package, and
[`test/core/retro_host/ps3_firmware_test.dart`](../test/core/retro_host/ps3_firmware_test.dart)
the copying, with stand-ins that have only the header
([`test/support/ps3_update.dart`](../test/support/ps3_update.dart)). The client
was also run against the host and core of host PR #32's Windows build with a real
disc folder and no firmware: it ended with `bios`, as recorded. No PS3 game has
been seen running in the launcher.

PS2 has tests of its own, with no BIOS of any kind:
[`test/ui/retro_host_ps2_test.dart`](../test/ui/retro_host_ps2_test.dart)
covers the PS2 page with and without LRPS2 beside the host, PS2 set up alone and
removed again with nothing of PS1 turned on, PS1 set up after it without a
download, a newest release without LRPS2, a PS2 disc's `start`, a PS1 disc on the same host, a host without `ps2`,
the real LRPS2's `bios`, a running PS2 game's menu, the
internal resolution on the Graphics page from the recorded LRPS2 status
(offered, chosen and kept on a host with `ps2ResolutionLimits`, its refusal
also on the first page's Graphics row; neither offered nor sent on one
without), sharper textures on in every PS2 `start`, a stereo VR and its depth
kept from before left out of `start`, and
the signed releases: 1.0.0 with no PS2 emulator to offer, and the 1.1.0 release
with its LRPS2 package
([`test/fixtures/retro_host_release_lrps2`](../test/fixtures/retro_host_release_lrps2/SHA256SUMS)),
offered on the PS2 page until it is added and then played on. From a fake
GitHub it downloads the host alone, adds the PS2 emulator (only this system's
LRPS2 files fetched), updates the host to a release with LRPS2 (moved) and
then to one without it (removed), and checks that a PS2 cue sheet
(`Ps1Launcher.addPs2CueSheet` in
[`test/support/ps1_launcher.dart`](../test/support/ps1_launcher.dart)) is
listed once LRPS2 is added and hidden again once it goes, with the setting
kept on throughout: the rescan of `RetroHostDownloadModel.lookAgain`. It also
removes the PS2 emulator and plays a PS1 game after, refuses adding it while a
game plays, and says it is not available when the installed host's release is
not on GitHub. It replays the statuses in
[`test/support/ps2_host_recording.dart`](../test/support/ps2_host_recording.dart)
(described in [Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>) "PS2 games").
[`retro_host_play_golden_test.dart`](../test/ui/retro_host_play_golden_test.dart)
draws the three consoles' rows, each console's page before and after its setup,
and the PS2 missing-BIOS screen.
[`retro_bios_test.dart`](../test/core/retro_host/retro_bios_test.dart) covers
which files are taken as a BIOS, with made-up files that hold only the frame.

## Not yet

- **Save states wait for the host.** Save state and Load state show only with
  a host that lists `saveStates`, which no signed host release does yet. No
  real game was saved or loaded through the launcher: the host's own test of
  that branch saved and loaded Spyro on SwanStation and Jak and Daxter on
  LRPS2, and the launcher was tested against that host's recorded replies.
- **No resume state, no deleting a slot.** RetroArch's and DuckStation's
  resume state on quit (the host takes it as a `path` state) and a way to
  delete a slot are not in this menu yet.
- **No PS2 game seen running in the launcher.** LRPS2 boots nothing without a
  Sony BIOS, and none may be used in a test, so the launcher's tests have only
  the real core's missing BIOS. A manual run of the host alone (host main
  1b57932 with LRPS2 c0d39a58 on Windows, driven over the protocol as this
  launcher drives it, with a player's own BIOS dumps, no window) booted three
  PS2 games with a correct picture, sound, pad input and clean stops, at full
  speed but for one reading of 51.5 frames a second while the graphics card
  was near full use, probably by another program. Two of them saved to the
  memory card and loaded it after a restart; LRPS2 made each new card blank,
  and the games offered to format it. The launcher's own window, job object
  and Linux and macOS builds were not part of that run, and no signed host
  release ships LRPS2 yet (host `docs/ps2.md` "Releases"). The PS2
  emulator's download was tested only against the recorded 1.1.0 fixture
  from host PR #22's packer, not a published release.
- **Only host 1.0.0 is published.** A release build downloads it, and it
  offers neither save states nor the PS2 emulator
  ([Emulator host client](<AnyPS5 Desktop - Emulator Host Client.md>), "Not yet").
- **No phone pad.** A phone or browser pad (Remote Play's) does not play a
  PS1 game in the host, and does not move the launcher while the game's own
  screen is in front.
- **No mouse.** The mouse buttons and the wheel in a game's Controls are not
  read for a PS1 game.
- **No default menu key.** With only a keyboard, the game's menu opens with
  the mouse's right button, or with a key the player gave Home or Quick menu
  in Settings › Shortcuts: neither has one by default, and Esc is Start in the
  default Controls. A default key changes every game's shortcuts, so it is
  left for the signed install, before release builds find a host.
- **Graphics.** The Graphics page offers fixed defaults, not an automatic
  choice by graphics card or display, and Settings › Emulators has no
  Graphics rows (see "Graphics"). How long a PS1 change takes to show, and the
  rows on a real game through the launcher, have not been seen: the tests use
  recorded statuses.
- **One copy per frame.** Each frame is copied once and uploaded through
  `decodeImageFromPixels`. A texture that shares the ring with the GPU would
  avoid the copy. That is worth doing only if a trace shows the copy costs
  frames.
