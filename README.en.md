# Blockism · Existence and Connection

[简体中文](README.md) · Godot 4.8 · Windows x64 and Android ARM64

Guide six geometric companions through a paper city. Jump from a teammate, invert gravity, trace an invisible outline, and leave a bridge for the next character. The campaign runs offline and has no purchases. The in-game interface is in Chinese.

![Paper city](docs/images/roof.jpg)

Import [project.godot](project.godot) into the standard Godot 4.8 editor and press F5. Use A/D, Space, F and Q/E to move, jump, use an ability and switch companions. Hold Shift or RT to sprint with any companion independently of their abilities. The touch stick sprints automatically by default. Turn off auto-sprint in the touch settings to restore the separate button. Esc pauses or cancels. Leaving a run or closing the window requires confirmation. The keyboard settings cover actions, companion slots, alternate keys and shortcuts. Esc stays available for cancellation. Keys 1–6 default to red, yellow, blue, purple, white and orange. Only companions already present in the current section can be selected. R restores the scene's opening formation. B opens the illustrated field guide. The game also accepts gamepad and landscape touch input.

The continuous campaign includes 108 connected sections. The guide covers six characters, 33 mechanisms and 108 journal entries. Old saves resume at the same named location.

The third menu entry provides three save slots and optional eight-part runs with randomized terrain, temporary upgrades and personal shadows. The daily seed uses UTC. Two devices on a trusted LAN can race the same course over UDP 36429 with a private IPv4 address and a four-digit room code. A separate relay score combines the host's odd legs and guest's even legs once both finish. Picking up a seal gives the other player a one-use fall guard. Both players collecting it on the same leg earns a two-second relay discount. Each player controls a separate team and can continue offline after a disconnect.

[Engineering notes in Chinese](docs/development.md) · [License](LICENSE) · [Font license](assets/fonts/LICENSE.txt)
