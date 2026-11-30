# CyberShield

CyberShield is a 3D tower-defense game that introduces malware threats and cybersecurity defenses through interactive play. Defend a simulated computer system by choosing and upgrading towers as malware travels along attack routes.

**Learn the threat. Understand the defense. Protect the system.**

## The problem and our approach

Cybersecurity concepts can be difficult to understand through definitions alone. CyberShield uses a game-based simulation to help learners recognize common malware and see how different defensive tools contribute to protecting a system.

Players encounter Virus, Worm, and Trojan threats and use Antivirus, Firewall, and Intrusion Detection System (IDS) towers. Each has a distinct role: Antivirus attacks eligible malware, Firewalls slow and block threats at barriers, and IDS towers reveal hidden Trojans so defenses can target them.

## How to play

1. Protect the CPU. Malware that reaches it reduces its integrity; the level ends if integrity reaches zero.
2. Buy towers with Security Credits and place them on available tower slots. Click a tower in the side panel, drag its preview, then release when it snaps to a slot. Right-click while dragging to cancel.
3. Use the towers for different threats. A Trojan is hidden until an IDS detects it. Firewall barriers can block malware and can be damaged if overwhelmed.
4. Clear each wave to continue. Virus threats begin in Wave 1, Worms join from Wave 2, and Trojans join from Wave 3. Later waves can include the available types.
5. Complete a level to unlock the next one. Level 1 has one attack route, Level 2 has two, and Level 3 has three.

### Controls

- **WASD or arrow keys:** move the camera.
- **Left-drag or middle-drag over the map:** pan the camera.
- **Mouse wheel:** zoom the angled Orthogonal view; in Top View it pans vertically.
- **Camera selector:** switch between Orthogonal and Top View.
- **Speed button:** cycle through 1x, 1.5x, and 2x gameplay speed.
- **Pause button or Escape:** open the pause menu.

## Download and installation

### Windows build

- [Download CyberShield from GitHub Releases](https://github.com/JohnnDennver/CyberShield/releases)
- [Visit the CyberShield website](https://cybershieldweb.vercel.app/) for project information and the download link.
- Download and extract the Windows ZIP, then run `CyberShield.exe`.
- Keep `CyberShield.pck` in the same folder as `CyberShield.exe`. `CyberShield.console.exe` is included as an optional console build.

### Run from source

1. Install Godot Engine 4.7.2.
2. Clone or download this repository.
3. Open `project.godot` in Godot and run the project.

## How it was made

CyberShield is built with **Godot Engine 4.7.2** and **GDScript**. The project uses Blender for 3D modeling, Krita for graphic and interface work, GitHub for version control, and Pixabay for audio resources.

## Educational use of IT

The game applies information technology to cybersecurity education through a simulated digital system, 3D game development, and interactive feedback. It introduces ideas such as malware behavior, threat detection, network filtering, defense placement, and resource allocation. It can support classroom discussion or independent learning about how security controls have different purposes and limitations.

## Current state

CyberShield includes three levels, progressive waves, tower purchases and upgrades, camera navigation, pause/settings controls, and a Windows build distributed through GitHub Releases. Gameplay values and interface details may continue to change as the project develops.

## Safety notes

CyberShield is an educational simulation. Its malware and defense behaviors are simplified for gameplay; it does not contain or run real malware and does not protect a computer or network. Do not use it as a substitute for real cybersecurity tools or professional security practices.
