# Blockism · Existence and Connection

[Home / 首页](README.md) · [简体中文](README.zh-CN.md) · Version **0.99.29** · Godot 4.8 · Windows x64 / Android ARM64

**[Discover Blockism on GodotHub](https://godothub.com/zh/1535934/blockism)**

<p align="center">
  <img src="icon.png" width="112" alt="Blockism icon">
</p>

Switch between six shapes, each with a personality and ability of its own. Help one another explore the many colours of the Paper Cities. As you uncover how the cities came to be, you’ll also begin to discover why the shapes themselves exist.

Only by lending each other a hand can you go farther. What treasures or secrets await you at the end of the journey? Enjoy this world of Constructivism and folded paper!

In *Existence and Connection*, switch between six companions to open paths for one another. Meet Grey, the page keeper, in the story and the archive.

**BLOCKISM** is a constructivist side-scrolling puzzle platformer about existence and connection, told through paper, geometry, colour and sound. The campaign is fully playable offline, with no accounts or in-app purchases. Keyboard, gamepad and landscape touch controls are supported. Play in Simplified Chinese, English or Japanese.

![A rooftop in the paper city](docs/images/roof.jpg)

## 0.99.29 · Chain swings

Orange can swing across all 17 of her main-story stages. Jump and use Skill to hook a high ring, press Jump in the air to transfer, then release with Skill on the upswing. Stay on shore to attach a low bridge for companions.

The expedition now shares movement and jump bindings with the street. Rebind Passage to change Drop. Its folding exit tracks the seal and remaining enemies. The journal pairs story prints with a moving terrain profile.

## 0.99.28 · Fold and rebound

In the 18-room expedition, jump on gold rims and dodge red patterns. Use A/D to move, Space to jump twice and S to drop. Ctrl + F8 toggles mouse input. New story text and expedition menus are in Simplified Chinese.

## Impressions on paper

Open the City Archive to browse four collections. Floating cities, character portraits, story prints and paired silhouettes each remember their own page. Swipe to turn a page in full screen and use Back to leave.

Explore nine tracks in the music gallery. Drag the playhead beneath the record to revisit a passage. The first launch follows the system language for Chinese, Japanese or English. You can change it in Settings.

![City Archive](docs/images/archive.jpg)

The pause menu now links to the workshop. Use matching versions for LAN play. Back up your journeys and shared `.preferences` file before upgrading. Older builds may be unable to read upgraded saves.

## Exploring the city

In Field Guide → Scenery Gallery, choose an unlocked scene. Cycle Cover time, Sun style and Moon style independently. The preview shows the celestial body being edited. The title follows the selected cover time. These choices belong to the current save slot and leave gameplay lighting unchanged.

Horizontal paper mist marks fading scenery. Vertical pleats mark a phasing zone. Mist covers the full height of the street. Move past either side to clear your view. Use high contrast to see beams through mist or reduced motion to freeze the drift.

Play the shapes like an instrument on the cover. Each skyline follows the local clock. Select a fixed day or night in accessibility settings. Ten story folds now connect streets in the main journey. Continue from the start of an unfinished fold. Open Loose Pages on the cover to revisit the dialogue, play six memory puzzles and view the keepsake. Chapter One is available in Chinese, English and Japanese.

Use Contents to jump to a collected section. Swipe, scroll, press Q/E or Page Up/Down, or use the controller bumpers to turn pages. Pages and dialogue keep separate positions while the book is open. After the first story fold, open Paper puzzles to pick any of the six puzzles. Use A/D to step and F to act.

In Cable Tower and Twin Swings, attach Orange to a high ring with Ability. Swing forward, jump in midair to catch the next ring, and use Ability again on the upswing to release. Red can brake by reversing direction during the second half of a dash. Temporary dash trails support teammates. White can fix a rope bridge in place for ten seconds.

Hold Q/E or LB/RB to choose a companion. Open Team tools with F2 to view statistics, undo a move or enable local co-op on desktop. Press Start on the second controller to join. The default P2 keys are J/L, I, K, U and O. Remap them under Keyboard → P2. In local co-op the default arrow keys also drive P2. Each player keeps their own character when the other switches. Mobile supports co-op over LAN.

Choose Fast travel on the ending screen or from the pause menu on a main street to revisit a discovered entrance. Select a city to see its three shafts and 18 streets. Press F for a discovered street’s plan, G for shafts or Tab for the current room. Switch cities with Q/E, controller bumpers, the mouse wheel or a swipe. Travelling resets temporary mechanisms and positions while keeping collectibles.

## Features

- **Six companions** with distinct movement and abilities. Switch characters and cooperate to solve puzzles.
- **108 connected sections** through the paper city, with 33 mechanisms and terrain types. Discover optional seals along the way.
- **Illustrated field guide** with animated demonstrations of the companions and mechanisms, plus 108 journal entries. Seals reveal hidden lines in the journal.
- **Eight-Fold Resonance** draws an eight-section challenge from existing terrain. Choose temporary perks three times during a run, and track adjusted time, seals, objectives and your longest landing chain.
- **Daily and LAN challenges:** UTC-seeded daily routes, personal best shadows for matching runs, and local two-player races with cooperative fall guards. No public matchmaking service is required.

## Six companions

| Companion | Role | Ability and cooperation |
| --- | --- | --- |
| Red | Speed | Double-jump, horizontal dash and wall climb; use Yellow's head to reach high platforms, or dash above a spark line |
| Yellow | Bounce | Bounce, charge and boost another companion's jump from its head |
| Blue | Gravity | Reverse gravity between floor and ceiling, activate ceiling triggers and invert companions using still water |
| Purple | Phase | Pass through thin walls, reveal hidden bridges and avoid scanning lights; become solid again to operate triggers |
| White | Trace | Draw temporary bridges, solidify outlines and trace a phased companion so others can use it |
| Orange | Tether | Attach, swing or pull moving platforms; a steady tether can support a companion as a bridge |

Keys 1–6 correspond to the companions above. Only those already present in the current section can be selected. On a return trip through a well, the indicated companion can join if you have met them. Seamless transitions preserve the active companion where possible; the story can introduce a new leader. Recall restores the section's initial formation.

![The illustrated field guide](docs/images/guide.jpg)

## Download and run

[Choose your Windows or Android build](README.md#downloads) · [All release files](https://github.com/fanquanpp/blockism/releases/latest)

The single Android ARM64 APK uses the Device signing key. The old standard APK and v0.70.0 cannot upgrade in place. Keep the original installation to protect your local save.

To run from source, clone the project, import [project.godot](project.godot) into Godot 4.8 and press F5 after import.

```bash
git clone https://github.com/fanquanpp/blockism.git
cd blockism
```

Install export templates matching your editor version. For Windows and Android export tools, directories and signing, see the [engineering notes](docs/development.md). The source version and published binary release may differ; check the actual tag and release assets.

## Controls

During exploration, press F3 or tap the folded page at the top right for quick tools. On a controller, press Start, then Y. F4 opens the music library. Browse nine tracks, tap the timeline to seek and leave to restore the previous score. Near a shaft, tap its gate or press S to enter. All three keyboard shortcuts can be rebound.

| Action | Keyboard default | Gamepad default | Landscape touch |
| --- | --- | --- | --- |
| Move | A/D or Left/Right | Left stick or D-pad | Horizontal stick |
| Jump / invert gravity | Space, W or Up | A | Main action button |
| Ability | F | X | Secondary action button |
| Sprint (all companions) | Auto, hold Shift to walk | Auto, hold RT to walk | Push the stick fully to sprint; lightly to walk |
| Switch companion | Q/E or 1–6 | LB/RB | Companion cards |
| Recall party | R | Y | Return arrow |
| Pause / cancel | Esc | Start / B | Pause icon |
| Field guide | B | View / Back | Book icon |
| Controls | F1 | L3 | Question mark |
| Paper Cities | M | R3 | Folded map |
| Toggle room plan in atlas | Tab | X | Room plan |
| Recenter atlas | R | Y | Find my shaft |

- Swap ten gameplay bindings in Gamepad mapping. Auto-run is independent for keyboard, controller and touch. Adjust pointer size and timeout in display settings.
- The atlas tracks visited floors and shortcuts. The room plan shows platforms, companions and devices in your current section. Press B on the keyboard at an entrance for one of four illustrated passage guides. Stand by the downward arrow beneath the pulley and press S, Enter, Down or D-pad Down, or tap the gate or prompt. Each of the 18 wells connects six sections. Climb the central platforms or drop down the sides. Recall in a well returns to the last street.
- Open 17 shortcuts from floor 5 of the later well to floor 3 of the previous one. Use recruited companions to unlock nine side passages. Return to earlier sections through a well to bring the indicated guest and open eight rooftop connections from above. Open routes persist per save slot.
- Walk left through the mint arch at a campaign entrance to return to the previous exit. Fold gates also work in reverse. Recall resets the puzzle at the entrance. The pause menu lets you return to the furthest section you have visited. Challenge routes keep their original order.
- Device colors identify the companion involved. Look for individual badges on shared doors and follow the overhead seal indicator to find optional upper paths.
- Tap jump for a short leap; hold for a higher leap. Red can climb walls and dash horizontally, in the direction of movement or facing when stationary. Its aerial dash recovers on landing.
- All companions can sprint and use wind tracks; the wind effect belongs to the character who stepped on the track and resets on recall or a new section.
- Slide from jump toward the secondary touch button to chain a dash. Disable auto-sprint in the touch layout settings to restore the dedicated sprint button.
- Keyboard bindings, alternate keys, shortcuts, gamepad actions and stick dead zones are configurable. Each touch control can be moved and resized independently; changes are saved automatically.
- Reduced motion, high contrast and always-visible hidden bridges are separate options. Subtitles and first-encounter hints appear along the bottom; select a hint to open a matching guide animation.
- Falls return a companion to the last safe beam. Recall resets the current section's mechanisms. The campaign autosaves the last safe foothold, active companion, latched circuits and well landing. Pausing or leaving the app flushes progress. Invalid footholds fall back to the section entrance. Leaving requires confirmation. Challenge and multiplayer runs cannot be resumed mid-run.

## Saves, settings and challenges

Each of four groups supplies a short sprint and a longer cooperative section. After every two sections, choose one of three offered perks from a pool of 13, or keep the original movement. Perks last only for that run; land in quick succession, collect seals and satisfy section objectives to reduce adjusted time, while falls incur a penalty. Objectives include a clean section, collecting the seal or chaining three jumps; the normal objective bonus is 1.5 seconds.

Menu scale in display settings ranges from 80% to 105%. Use the language button in the lower right of the title screen to cycle through Chinese, English and Japanese. The first item in Saves & Challenges opens the three save slots. In Field Guide → Scenery Gallery, select a title scene, palette and music independently. Only discovered themes are available. Select again to reset. In full screen use Left and Right to browse, Space or a tap to hide controls, P to freeze motion and Esc to return.

Saves & Challenges provides random runs, a daily route and route-code entry. Daily routes use the UTC date. Solo players can race the best shadow for a matching route where a compatible local recording exists. Three local save slots keep campaign progress, seals and challenge records separate.

### Local multiplayer

- Run the same game version on two devices on a trusted LAN. Open Saves & Challenges → Play together.
- In Six folds, use one screen on desktop or join the host by private IPv4 and four-digit room code over TCP 36430. Each player controls one shape. Hold both stamps together, then cross the bridge as a pair. The host runs the simulation and can restart a room. If the guest leaves, a desktop host can continue locally. A mobile host returns to the lobby.
- For a race, select Race on the same page.
- The host creates a room; the guest enters the host's private IPv4 address and four-digit room code. The game uses UDP 36429.
- Both players share the route and countdown but control separate teams and solve their own puzzles; the other player appears as a translucent shadow.
- Picking up a seal sends the other player a guard that reveals hidden bridges and cancels one fall penalty. Offering a guard to one another on the same leg reduces relay time by another two seconds.
- Once both finish, a relay score combines the host's odd legs and the guest's even legs. A disconnected player can continue alone. Pausing and selecting perks still count toward multiplayer time.

## Project links

[Changelog (Chinese)](CHANGELOG.md) · [Development, export and validation notes (Chinese)](docs/development.md) · [Future gameplay design proposal (Chinese)](https://github.com/fanquanpp/blockism/issues/1)

## License

The software and associated documentation are available under the [MIT License](LICENSE). The third-party Noto Sans SC and JP fonts are separately licensed under the [SIL Open Font License 1.1](assets/fonts/LICENSE.txt); refer to the individual license files.
