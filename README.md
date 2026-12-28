<img src="https://github.caffeine-app.net/assets/icon.png" alt="Icon" width="239"/>

# Caffeine
### Don't let your Mac fall asleep.

Caffeine is a tiny program that keeps your Mac awake, useful for ensuring that long running tasks aren't interrupted by your computer going to sleep.

### Installation

Download Caffeine at https://caffeine-app.net and drag it into your Applications folder, then double-click the icon to launch it.

### Usage

Caffeine puts a coffee cup icon in the right side of your menu bar. Click the cup to toggle whether Caffeine is active or not -- a full cup means Caffeine will prevent your Mac from automatically going to sleep, dimming the screen or starting screen savers. An empty cup means your Mac will sleep normally.

<img src="https://github.caffeine-app.net/assets/menubar.png" alt="Menubar" width="277"/>

For more control, right-click (or ⌘-click) the icon to show the menu. From here, you can access the preferences window or set a timeout if you only need Caffeine to prevent sleep for a little while.

<img src="https://github.caffeine-app.net/assets/menu.png" alt="Menu" width="293"/>

Caffeine is intended to be simple, yet powerful. Options you can configure include whether to start Caffeine automatically every time you start up your Mac, whether Caffeine should activate every time it starts, and a default duration if you always want Caffeine to turn itself off after a set time.

<img src="https://github.caffeine-app.net/assets/preferences.png" alt="Preferences" width="645"/>

### System sleep

**Force click** or **Option-click** the cup to disable or restore system sleep. On macOS 27 and later the system can deliver a click before it reports any pressure. If a quick force click behaves like a normal click, hold the cup for 0.4 seconds until you feel the feedback. You can also right-click and choose **Disable System Sleep…**.

The cup has three states.

| Cup | Mode | Click | Force click or Option-click |
| --- | --- | --- | --- |
| Empty, monochrome | Off | Start Caffeine | Start Caffeine and block system sleep |
| Full, monochrome | Caffeine | Turn off | Also block system sleep |
| Full, colored | Caffeine and system sleep blocked | Turn both off | Keep Caffeine on and allow system sleep |

Switching between the two active modes preserves the timer. If the timer expires in combined mode, Caffeine requests normal sleep and ends the session. A failed change keeps the previous state visible.

The first toggle opens Caffeine Sleep Control. Approving the macOS administrator prompt installs a per-user rule in `/private/etc/sudoers.d/caffeine-sleep-<uid>` and completes the requested toggle. Subsequent force clicks switch sleep immediately. Caffeine stores no password. The app's on-demand XPC service runs as the current user and only requests one of these two commands.

- `/usr/bin/pmset -a disablesleep 1` disables sleep.
- `/usr/bin/pmset -a disablesleep 0` allows sleep.

**Permission scope** — Any process running as that user can invoke those two commands through sudo without a password. The rule persists across restarts and app deletion. Before uninstalling, choose **Manage Sleep Permission… → Remove Access** and approve removal. This only removes the permission. It leaves the current power setting unchanged.

This setting affects both battery and AC power and remains in effect if Caffeine quits. If Caffeine starts with system sleep already blocked, it resumes in combined mode. Allow sleep again before putting your Mac in a bag. If Caffeine is unavailable, you can restore normal sleep in Terminal with `sudo pmset -a disablesleep 0`.

### FAQ

##### Is this the same Caffeine that I've used before?

Yes! Tomas Franzén of Lighthead Software originally developed Caffeine in 2006, and it has been a well known and loved utility for Mac users for many years. Its simplicity has allowed it to continue working perfectly long after active development had ceased.

In 2018, Michael Jones (IntelliScape Computer Solutions) reached out to Tomas to inquire if they could continue development of Caffeine.

Tomas has graciously provided the source code under an open source license, allowing IntelliScape Computer Solutions to continue developing Caffeine where he left off.

##### Does this work with macOS 10.x?

No, this version requires at least macOS 11 (Big Sur). Caffeine for macOS Yosemite or later (including Catalina) is available at: https://www.intelliscapesolutions.com/apps/caffeine/

##### How is Caffeine different or better than alternatives (such as Amphetamine, KeepingYouAwake, etc)?

Due to the long period of inactivity for Caffeine, a lot of different and great options have been developed. While the alternatives are great apps and definitely worth your consideration, we believe that Caffeine's power lies in its simplicity and ease of use.

### Support

If you have questions, comments or other feedback get in touch at https://caffeine-app.net/support.
