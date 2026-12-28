<img src="assets/supercaffeine.svg" width="100%" alt="superCaffeine — Keep your Mac awake. Click the menu bar cup to start Caffeine. Force click to also block system sleep.">

<p align="center">
  <strong><a href="https://github.com/minjcho/superCaffeine/releases/latest">Download for macOS ↓</a></strong>
  &nbsp; · &nbsp; macOS 14.6+
  &nbsp; · &nbsp; Apple silicon and Intel
</p>

**superCaffeine** lives in your Mac’s menu bar. Click the cup to keep your screen awake during a presentation, or give a long export two hours before your Mac can sleep again.

## One cup, three states

| Cup | What it means | Click | Force click or ⌥-click |
| :---: | --- | --- | --- |
| <img src="assets/cup-off.svg" width="40" alt="Empty cup"> | **Off**<br>Your Mac follows its usual sleep settings. | Start Caffeine | Turn on both |
| <img src="assets/cup-on.svg" width="40" alt="Full monochrome cup"> | **Caffeine on**<br>The display stays awake while you’re idle. | Turn off Caffeine | Also block system sleep |
| <img src="assets/cup-combined.svg" width="40" alt="Full orange cup"> | **Caffeine + system sleep blocked**<br>Caffeine also sets `pmset -a disablesleep 1`. | Turn off both | Keep only Caffeine on |

**No Force Touch?** Hold <kbd>Option</kbd> and click, or right-click the cup and choose **Disable System Sleep…**. On macOS 27 or later, you can also hold the cup for **0.4 seconds**.

> [!IMPORTANT]
> The orange cup means system sleep is blocked, even on battery power. Quitting the app leaves that setting in place. **Click the orange cup once to turn both modes off** before putting your Mac in a bag.

## Get started

1. Download the universal ZIP from [GitHub Releases](https://github.com/minjcho/superCaffeine/releases/latest). Unzip it and move **Caffeine.app** to **Applications**.
2. Open **Caffeine** and look for the cup in the menu bar. A regular click works without administrator access.
3. For a timed session, right-click the cup and choose **Activate for**. Pick a duration from 5 minutes to 5 hours, or choose **Indefinitely**.

Switching between the two active modes preserves the timer. When time runs out in the orange state, the app restores normal sleep and ends the session. If the change fails, the cup stays orange. If system sleep is already blocked at launch, the app starts in the orange state.

This fork shares the app name and update feed with [Caffeine](https://github.com/domzilla/Caffeine). Get updates for **superCaffeine** from this repository’s [releases](https://github.com/minjcho/superCaffeine/releases). The [v1.6.4 build](https://github.com/minjcho/superCaffeine/releases/tag/v1.6.4) uses an ad hoc signature and has no Apple notarization.

## System sleep and permissions

The first time you block system sleep, **Caffeine Sleep Control** asks for administrator approval. It installs a rule for your macOS account. After that, **any process running under your account** can run the two commands below through `sudo` without a password. Caffeine stores no password.

| Command | Effect |
| --- | --- |
| `sudo pmset -a disablesleep 1` | Block system sleep on battery and AC power. |
| `sudo pmset -a disablesleep 0` | Restore normal sleep, including when the app is unavailable. |

**Before uninstalling**, restore normal sleep, then right-click the cup and choose **Manage Sleep Permission… → Remove Access**. Removing access leaves the current power setting unchanged. The rule at `/private/etc/sudoers.d/caffeine-sleep-<uid>` survives restarts and app deletion.

<details>
<summary><strong>Settings and menu examples</strong></summary>

Right-click the cup to open **Settings…**. You can start Caffeine at login, activate it on launch, set a default duration, or stop it when you manually put your Mac to sleep. **Keep apps active** optionally simulates mouse activity at the current pointer position.

The original Caffeine screenshots below show the shared controls. This fork adds system sleep and permission controls to the menu.

<img src="https://github.caffeine-app.net/assets/menubar.png" alt="Caffeine in the macOS menu bar" width="277">

<img src="https://github.caffeine-app.net/assets/menu.png" alt="Caffeine duration menu" width="293">

<img src="https://github.caffeine-app.net/assets/preferences.png" alt="Caffeine settings" width="645">

</details>

## About the project

**superCaffeine** is a fork of [domzilla/Caffeine](https://github.com/domzilla/Caffeine). Tomas Franzén of Lighthead Software created the original Caffeine in 2006. In 2018, Michael Jones of IntelliScape Computer Solutions worked with Tomas to release the source under the [MIT License](LICENSE).

[Report a bug](https://github.com/minjcho/superCaffeine/issues) · [Changelog](CHANGELOG.md) · [Original Caffeine](https://caffeine-app.net)
