# Setting up your devices: a step-by-step guide

Date: October 6, 2026. A practical companion to [Setup-Settings.md](Setup-Settings.md).

This is a guide for you to follow yourself. No device settings were changed while writing it. Check off each item after verifying the result, not merely after pressing the buttons.

## How to use this guide

**Work from top to bottom. If something already works, verify it and skip the setup steps.** You do not have to do everything in one evening.

- **iPhone** — 16 Pro Max phone.
- **iPad** — It's an A16 tablet. Its mouse is a Pebble Mouse 2, and its keyboard is an Asus KW100.
- **Host** means your home Windows computer. The right-hand monitor always shows its applications.
- **RDP** means your remote work Windows desktop, displayed on two vertically stacked monitors.
- **Fedora** — A separate laptop server, not RDP or WSL.
- **TickTick Premium** — A paid-up primary personal planner.
- **Garmin Venu 3** is already paired with the iPhone and delivers work alerts to your wrist, both at home and away.
- **Focus** is a mode that silences selected notifications. It is not a data synchronization switch.
- The path **Settings → General → About** means: open Settings, tap General, then tap About.
- **Touch and hold** means keeping your finger on the item for about a second until a menu appears. **Tap** means a brief touch.

Instructions are designed for already installed **iOS 27 and iPadOS 27**. Menu names depend on language, application version and work account. Below are Russian names and English landmarks. If the name is different, search in Settings. If there is no switch at all, you do not need to reset the device or change the region for the instructions: mark the item as inaccessible.

**The main change after adding Garmin:** do not silence work apps on the iPhone if you need their notifications on the watch. First verify iPhone → Garmin delivery (step 18a), then remove duplicate sounds. Step 29 is now devoted entirely to TickTick; there is no need to create a second list in Apple Reminders.

**What is already configured and does not require alteration:** Media Assist works; RDP takes up the right two monitors; Basilisk V3 Pro serves a PC; desk, Fantech OC1 Pro chair and bracket monitors are conveniently adjustable.

### Roadmap

| Pass | Sections | What you will achieve |
|---|---|---|
| First | A–D | Data security, applications, sound, comfortable iPad |
| Second | E–G | Notifications, calendar and verified calls |
| Third | H–I | Personal settings, file transfer and quick commands |
| If necessary | J | Access to home devices from the trip |
| At the end | K | General check and reminder for each day |

## A. Preparation and protection of access

### 1. Check device information

**On the iPhone, then on the iPad:**

1. Open it **Settings** — Cog badge.
2. Open it **General → About**.
3. Write the model name and iOS/iPadOS version in the table below. No serial number is required.
4. On the iPad, see if there are settings in the main menu **Cellular data**. If you don't, we're going to connect out of the house over the phone.

**On a home PC:**

1. Turn off the working RDP.
2. Open it **Start → Settings → System → About**.
3. Find it **Features of Windows → Release** Write down the Home/Pro/Other edition.

| What | Fill in |
|---|---|
| iOS | 27; minor version can be added |
| iPadOS | 27; minor version can be added |
| iPad Wi-Fi / Cellular | |
| Windows: Release | |
| Main calendar: Google/Microsoft/Other | |
| Primary Password Manager | |
| The main application of personal tasks | TickTick Premium |
| The clock | Garmin Venu 3 connected to iPhone |

- [ ] Versions are recorded; home PC and RDP are not confused.

### 2. Make a backup copy

**Perform on each Apple device:**

1. Connect the device to home Wi-Fi and charging.
2. Open it **Settings → Your name at the top → iCloud**.
3. Find it **Backup in iCloud / iCloud Backup**.
4. Turn it on **Backup of this iPhone/iPad**, If it's off.
5. Press **Create a backup copy / Back Up Now**.
6. Check the date of the last successful copy.
7. If you don't have enough space, you need to solve the vault issue first, so don't delete unfamiliar backups at random.

**Important:** Synchronized photos and files do not become an independent archive just because backup is enabled; deletion from the synchronized library can spread to other devices.

- [ ] The iPhone and iPad have a fresh, successful copy.

### 3. Check the Apple Account and Locator

**On both devices:**

1. Open it **Settings: Your name**.
2. Make sure it’s your personal Apple Account; both devices are the same.
3. Open it **Locator / Find My → Find iPhone / iPad**.
4. Turn it on **Find an iPhone/iPad**, **Locator Network**, **Last geography**, if these items are available.
5. Open the app **Locator → Devices**.
6. Make sure you see your devices. Don't press "Erase" to check.

**On the iPhone:**

1. Open it **Settings Your Name → Sign-in and Security**.
2. Check two-factor authentication and a trusted number.
3. Open it **Recovery Contacts / Recovery Contacts**. In some versions, the section is located inside **Account recovery**.
4. If there is a suitable trusted person, click **Add Recovery Contact** The invitation must be accepted by the recipient.
5. Don’t turn on the Recovery Key simply because you’ve seen a nearby item.

Source: [Apple - Recovery Contact](https://support.apple.com/en-us/102641).

- [ ] Devices are visible in Locatore, recovery methods tested.

### 4. Check the lock and protection of the phone

**iPhone:**

1. Open it **Settings → Face ID and password code**.
2. Enter the current code.
3. Check that Face ID is used to unlock.
4. If the code is short/easily guessed, select **Change the password to the password code settings** You have to change the good code, you don't have to change it.
5. Find it **Stolen Device Protection / Stolen Device Protection** and turn it on.
6. If there is **Require Security Delay / Require Security Delay**, Choose **Always / Always /**, If you're willing to wait for sensitive changes, or leave the standard option out of familiar places.

**iPad:**

1. Open it **Settings → Touch ID and password**.
2. Check the code and unlock through Touch ID.
3. Press if necessary **Add a print** and add a finger, which is convenient to touch the top button at the horizontal position of the tablet.

**Verification:** Lock every device and unlock it in the normal way, don't use the old password as the only recorded option after a change.

Source: [Apple — Stolen Device Protection](https://support.apple.com/en-us/120340).

- [ ] Unlocking works, new code is known, iPhone protection is enabled.

### 5. Check the backup login to work accounts

**Make on PC in the corresponding account:**

1. For Google, open up [Google security settings](https://myaccount.google.com/security).
2. Check the selected account with the avatar on the top right.
3. Open it **Two-step authentication**.
4. Add the authorized backup method, if available, save the backup codes in a secure location, accessible without a lost phone.
5. For a Microsoft worker, open up [Security info](https://mysignins.microsoft.com/security-info).
6. Press **Add sign-in method / Add sign-in method** and choose the option authorized by the organization.
7. Check the new method with a separate entrance, without removing the old one or closing a single work session.

If the organization manages this section, follow its procedure. Backup phone does not guarantee the recovery of every working MFA.

- [ ] Losing your iPhone won’t leave you without a single way to log in.

### 6. Updates and Autocomplete Passwords

**On iPhone and iPad:**

1. After backup, open up **Settings → Main → Software Update**.
2. If you need an update, choose a quiet time, connect the charging and perform the installation by prompts.
3. V **Auto-updates** turn on automatic security updates; choose the automatic installation of the OS taking into account the work schedule.
4. **Beta updates** Leave it off.
5. Open it **Settings → Main → Autofill and Passwords / AutoFill & Passwords**.
6. Turn on autocomplete and leave your primary password manager selected.
7. Check login to a familiar site, don't transfer all passwords to a new app for the sake of this instruction.

Source: [Apple - Autocomplete](https://support.apple.com/guide/iphone/automatically-fill-in-strong-passwords-iphf9219d8c9/27/ios/27).

- [ ] Updates are checked, autocomplete offers the desired storage.

## B. Working applications

### 7. Install and open the necessary applications

**On the iPhone, then on the iPad:**

1. Open it **App Store → Search →**.
2. Install the applications used: **Microsoft Teams**, **Google Chat**, **Google Calendar**, **Google Meet**, **Gmail**, **Google Drive**.
3. Outlook, OneDrive, and other clients only add if your work is needed.
   TickTick and Garmin Connect can already be installed: check their availability, do not create new accounts and do not buy Premium again.
4. Open each application and log in to the correct account.
5. For Teams/Meet, allow microphone and camera; for work chats and calendar, notifications.
6. If an organization requires an Authenticator/Company Portal, use its personal device connection instructions.
7. Make sure that real work chats, files and meetings are visible. If you're not allowed in by politics, don't try to bypass your personal account.

**If access is accidentally denied:** open up **Settings → Applications → the desired application** The microphone/camera is also available via **Confidentiality and security**.

- [ ] A working account is opened on both devices.

### 8. First, allow the necessary notifications at the system level

**On both devices:**

1. Open it **Settings → Notifications → Teams**.
2. Turn it on **Allow Notifications/Allow Notifications**.
3. Allow me **Lock screen**, **Notification centre**, **Banners**.
4. Leave the sounds on for now, we'll check the delivery first, then we'll remove the extra.
5. Repeat for Google Chat, Gmail, Calendar, TickTick and used call client. iPhone be sure to save **Notification centre** Apps that should be displayed on Garmin.
6. Come back in **Display of miniatures / Show Previews** and choose **Unlocked / When Unlocked**.
7. V **Delivery on schedule / Scheduled Summary** Exclude work chats, email, calendar, and TickTick. If the summary is turned off, you don't have to turn it on.

**Verification:** Ask to send a test message, lock the device. The notification should come. If it doesn't come, don't move on to muffling the notifications in Focus.

- [ ] Notifications are delivered to both devices without Focus.

## C. AirPods and sound

### 9. Check out the working Media Assist

**On the iPad:**

1. Put on the AirPods.
2. Open it **Settings → Bluetooth**.
3. Find AirPods and click on the name if it hasn't already written **Connected**.
4. Return to the Settings home screen and click the AirPods name. Alternative is the button **ⓘ** next to them in Bluetooth.
5. Open it **Hearing Health → Hearing Assistance → Adjustments**. In the Russian interface, look for the Hearing Health/Hearing Help section.
6. Make sure that **Media Assist** And the correct call corrections are on. The names of the switches can be **Adjust Calls and FaceTime**, **Adjust Music and Video**.
7. Leave the working audiogram, amplification and balance as is, and a new hearing test is not required to complete this step.
8. Turn on a familiar snippet of speech and check the comfortable volume.

**If no menu is available:** Make sure the AirPods are plugged in, not just lying around. If the corrected sound works, don't reset your headphones. Write down a different menu name for further validation.

Source: [Apple — Media Assist](https://support.apple.com/en-us/120992). Hearing Assistance redefined Headphone Accommodations: [Apple - the adaptation of headphones](https://support.apple.com/en-au/102663).

- [ ] Media Assist is saved and the sound is comfortable.

### 10. Select the AirPods Switching Behavior

**If automatic switching is already satisfied - leave it and only perform the check.**

For manual, predictable options on iPhone and iPad:

1. Connect AirPods to the configurable device.
2. Open the AirPods settings.
3. Find it **Connect to iPhone/iPad/Connect to this…**.
4. Choose **The last time you connect to this... When Last Connected…**.
5. Repeat on the second device.

To manually select the sound:

1. Put your finger down **top-right** — The control room will open.
2. In the playback block, press the audio output selection icon, usually a triangle with circles.
3. Choose AirPods. If you don't have any, open Bluetooth and plug in there.

**Verification:** Turn it on your iPad, then open a regular video on your iPhone. Make sure the route behaves as you expect. Outside the house, manually select AirPods on your iPhone.

Source: [Apple - switching AirPods](https://support.apple.com/en-lamr/guide/airpods/-dev228ba3df8/web).

- [ ] It is clear how to direct the sound to the iPad and return it to the phone.

### 11. Remove unnecessary sound changes if they interfere

1. With AirPods connected, open the Control Center.
2. Hold the volume slider.
3. For a test call, choose a convenient noise control mode: **Noise Cancellation/Noise Cancellation** or **Transparency / Transparency**.
4. If available **Spatial Audio / Spatial Audio**, Turn it off for comparison.
5. Check the AirPods settings **Conversation Awareness** and **Personalized Volume**. If the sound changes suddenly, turn them off temporarily.
6. Comparison on a short call. You can return the convenient functions one at a time.
7. On the iPhone, open it **Settings → Notifications → Announce Notifications** And turn off work chats if it's on. In another version, search for "Declar Notifications" through search.

Do not increase the amplification for the sake of a tick. Voice Isolation for the outgoing microphone is checked separately during the call if the application offers this mode.

- [ ] During speech, the volume and sound do not change unexpectedly.

### 12. Add quick access to hearing and focus

**On both devices:**

1. Open the Swipe Control Center down from the upper right corner.
2. Hold the empty space or press **+**.
3. Press **Add a control element / Add a control**.
4. Through search add **Hearing/Hearing** or the available element of Hearing Assistance.
5. Leave easy access to **Focusing**, volume and nets.
6. Click the empty space to exit the edit.
7. Check that the item opens the settings you want, and if Hearing Assistance has already been added automatically, you don't need the second item.

- [ ] Loudness, hearing and Focus are available without hiking on the long menu.

## D. Comfortable iPad and power

### 13. Charging and locking

**iPad:**

1. Open it **Settings → Battery Health / Battery Health**.
2. Turn it on **Limit 80% / 80% Limit**.
3. If the item is moved in your version, find “80%” through the search for settings.
4. Open it **Screen and brightness → Autolock** and choose **5 minutes** as a starting point.
5. Before the trip, return the full charge: turn off the limit or press **Charge to 100%**, If such a button is available.

**iPhone:**

1. Open it **Settings → Battery → Charging / Charging**.
2. Put a limit on it **90%**; If you don’t have enough for the day, choose 100%.
3. At 100% on **Optimized charging**, If it's off.
4. V **Screen and brightness → Autolock** Choose 1 minute or a convenient short interval.

Sometimes a device with a limit is charged up to 100% to clarify the charge estimate - you do not need to fix this with a reset.

Sources: [Apple's iPad battery](https://support.apple.com/en-nz/118418), [iPhone limit](https://support.apple.com/en-ie/108055).

- [ ] Limits are set, it is known how to charge up to 100% before the trip.

### 14. Connect Pebble and Asus – only if not already connected

**Pebble Mouse 2 M350s:**

1. Turn the mouse on with the bottom switch.
2. Select an Easy-Switch free channel, such as the first one.
3. Hold this button for about three seconds until the indicator blinks quickly.
4. On the iPad, open it **Settings → Bluetooth**.
5. In the list of new devices, click **Pebble Mouse 2…**.
6. Move the mouse: a pointer should appear on the screen.

If it's just the M350 and not the M350s, don't use the three-channel instruction, it's a different version. You don't need to re-match the already connected mouse.

**Asus KW100:**

1. If the keyboard is already typing on the iPad, move on to the next step.
2. Turn it on **Fn + 1 more than three seconds**, For the first channel already occupied, you can choose a free channel via Fn + 2 or Fn + 3.
3. On the iPad **Settings → Bluetooth** choose **ASUS…KW100**.
4. If the iPad shows the code, dial it **Asus** and press Enter.
5. Open "Notes" and type a few words.

Sources: [Logitech — Pebble Mouse 2](https://www.logitech.com/en-ie/shop/p/pebble-2-m350s-wireless-mouse), [ASUS - Instruction KW100](https://dlcdnets.asus.com/pub/ASUS/Accessory/Keyboard/ASUS_Mashmallow_Keyboard_KW100/Q22606_KW100_QSG_773x275mm_V4_WEB.pdf).

The Razer Basilisk V3 Pro remains a PC mouse. You don't need to switch it to a tablet.

- [ ] Pebble moves the pointer, Asus prints on the iPad.

### 15. Configure the language, keys and iPad pointer

1. Open it **Settings → Main → Keyboard → Keyboards**.
2. Add Russian and English if they are not available.
3. Press Asus **Fn + F12** for macOS/iOS/iPadOS mode **Keyboard → Hardware keyboard**. The partition can only appear when the Asus is connected.
4. Choose the necessary layouts for Russian and English.
5. If the keys are acting unusually, open **Modifier keys/modifier keys** And check the Command/Option assignment, don't change everything.
6. In "Notes" check the language switching **Control + Space**; You can also use a separate Globe key if you have one.
7. Check copy/paste via Command+C/Command+V. On a third-party keyboard, the role of Command depends on its mode and key assignment.
8. V **Settings → Main → Trackpad and mouse** Pick up the speed and scrolling. Check the secondary press.
9. If the sign is small: **Universal access management of the pointer** — increase the size.

**Verification:** type a line in two languages, copy it and paste it in another note, make sure you scroll.

- [ ] Printing and switching the language is convenient.

### 16. Deploy applications and widgets

**On the iPad:**

1. Go to the home screen.
2. Hold the empty space until the icons start swaying.
3. Drag to the bottom panel of Dock: Teams, Google Chat, TickTick, calendar, browser, Files – what you really use.
4. To remove excess from Dock, drag the icon back to the screen; the app is not removed.
5. Press **Modify Adding a Widget** or **+**, depending on the version.
6. Add a calendar with upcoming events, TickTick "Today" (in more detail step 29) and "Power Elements".
7. If the widget shows the wrong list/account, hold it **Change the widget** Choose the right option if the app supports it.
8. Press **Ready**.

On the iPhone, make the first page simpler: communication, calendar, tasks, maps, camera. The rest of the apps can be removed from the home screen to the library without being deleted.

- [ ] The desired applications are without search, widgets show the desired data.

### 17. Make the text readable and include two windows

**On the iPad:**

1. Open it **Settings → Screen and brightness → Text size** and make it comfortable.
2. Sit in your normal working position and read the message. Don't check the readability with the tablet in your hand.
3. Where necessary: **Universal access → Application settings / Per-App Settings → Add the application** — Choose a chat and enlarge the text separately for it.
4. On the installed iPadOS 27, open **Multitasking and Gestures / Multitasking and Gestures** and choose **Windowed Apps / Windowed Apps**.
5. Open the chat. Pull around the corner of the window if a size change marker is available.
6. Show Dock in a short motion from the bottom edge, open TickTick and place it next to you, and you can open a separate calendar to review meetings.
7. Try it **Stage Manager** In the same section, only if you want a group of windows, just two windows.

The number of windows is no more important than the convenience of text and subtitles.

Source: [Apple - Windows in iPadOS 27](https://support.apple.com/guide/ipad/work-with-multiple-windows-at-the-same-time-ipad08c9970c/ipados).

- [ ] The chat and calendar are read from the workplace.

## E. Notifications and day regimes

### 18. Turn off Focus syncs

**On iPhone and iPad:**

1. Open it **Settings → Focusing / Focus**.
2. Turn it off **Accounting on all devices / Share Across Devices**.
3. Don’t turn off iCloud, calendar, or file sync: it’s a different mechanism.

**Verification:** Temporarily turn on Do Not Disturb on your iPhone through Control Center. On your iPad, this mode should not turn on. Then turn it off on your phone.

- [ ] Device modes are independent.

### 18a Save working notices to Garmin Venu 3

The watch is already plugged in and running. No re-pairing is required.

**On the iPhone:**

1. Open Garmin Connect and check that Venu 3 is connected/synchronized.Don't swipe Connect forcefully after each use.
2. Open it **Settings → Bluetooth → i near Venu 3**.
3. Check **Share System Notifications/Share System Notifications**, If the item is displayed; it should be included.
4. Open it **Settings → Notifications → Gmail**.
5. Leave it **Admission of notifications** and **Notification centre** turned on.
6. Repeat for Teams, Google Chat, selected calendar and TickTick.
7. Leave the preview **When Unlocked / Unlocked / Unlocked**, then check the display on the watch. Don't put "Always" globally for the sake of showing the text: it reveals the content on the locked phone.
8. If the phone is ringing, try the silent mode of the phone first and repeat the Garmin test. Don't turn off notifications or the Notification Center for silence.

**On the clock:**

1. Open the Venu 3 settings menu (usually by holding down the lower Back/Menu button) **Settings**.
2. Open it **Notifications & Alerts → Smart Notifications → General Use**.
3. Allow the desired categories of calls and applications, check the vibration.
4. Check that "Do Not Disturb" is now off **During Sleep** and **During Activity** Separate rules - set them up in their own mode.
5. V **Privacy** Choose a convenient way to display content so that work messages do not open unexpectedly to others.

**Verification:** If you have an iPhone locked, get a new Gmail and a Teams message, then remind TickTick from step 29. Repeat with Focus "At the table." Also check the status of when the iPad is unlocked and when the watch is removed/charged: the phone or iPad should remain a noticeable reserve.

On iOS, app selection goes through the iPhone notification settings, not the Android instruction with the App Notifications listing in Garmin Connect: [Garmin - Selection of Notifications](https://www8.garmin.com/manuals/webhelp/GUID-9CC4A873-E034-4A06-B2E0-636DCFE760EE/EN-GB/GUID-5A95D297-7177-4745-ADAF-AC4855E0B7FA.html), [Smart Notifications Venu 3](https://www8.garmin.com/manuals/webhelp/GUID-9CC4A873-E034-4A06-B2E0-636DCFE760EE/EN-GB/GUID-8C09610D-27F6-40DC-8304-8FB56430DEB4.html), [iPhone requirements](https://support.garmin.com/en-SG/?faq=TLeDN92ZU0AgN4df6HakwA).

- [ ] Garmin signals, the iPad is easy to answer; without a watch, the connection is also noticeable.

### 19. iPhone: Create "At the Table"

It's an optional mode to suppress entertainment **iPhone → Garmin** If the old profile is already created according to the previous instruction, correct its list of applications at paragraphs 6-7.

1. Open it **Settings → Focus → + → Own / Custom**.
2. Name the regime **At the desk**, Choose any icon and color.
3. Press **Set up focus**.
4. Open it **Apps/Apps**.
5. Choose exactly **Silence Notifications From**. Don't confuse it with "Allow from.".
6. Add only distracting news, games and similar apps whose signals are not needed on the watch.
7. **Remove from silenced Gmail, Teams, Chat, TickTick and Calendar**, If their signals are needed on Garmin, leave the Authenticator available as well.
8. In the section **People / People** choose **Silence notifications from** And leave the list blank if you want to keep a personal connection, so if the list is already full, check who it's drowning out.
9. If you see **Intelligent Breakthrough & Silencing**, Turn it off for this mode so that the rules are predictable.
10. Automatic Schedule and Smart Activation are not included yet.
11. In the control room, press the inscription **Focusing at the table**.

**Verification:** Ask for a work message. Garmin should get an iPhone signal, iPad should get a response message, separate personal call and Teams. If the clock is silent, turn off Focus and compare: don't leave an unverified profile turned on.

**How to cancel:** Control point → active Focus → press "At the table" to turn off. Do not delete applications or disable their system notifications.

Source: [Apple – permission and silence of Focus notifications](https://support.apple.com/guide/iphone/allow-or-silence-notifications-for-a-focus-iph21d43af5b/27/ios/27).

- [ ] Home mode is working, personal communication is available.

### 20. iPhone: Getting back in touch outside the home

1. Before you leave, open the control room.
2. Press **Focusing**.
3. Turn it off **At the desk**. A separate profile "On the street" is not needed yet.
4. Open Teams/Chat and make sure the app is not in its own Do Not Disturb mode.
5. On the first test, turn off the Wi-Fi **Settings through Wi-Fi**, To check the cellular network.
6. Ask to send a message and make a test call.
7. After checking, return the Wi-Fi.

- [ ] On the mobile Internet, working communication comes to the iPhone.

### 21. iPad: Create a “Connection”

1. Open it **Settings → Focus → + → Own**.
2. Name it **Connection**.
3. V **applications** choose **Allow notifications from Allow Notifications from**.
4. Add Teams, Google Chat, Gmail, TickTick, the calendar you use, Meet, the personal messengers you need, and the MFA app if you use it on your iPad.
5. V **People** Choose the loved ones whose notifications are needed, check the parameters of authorized calls.
6. Leave the automatic schedule off for now.
7. Energize mode through Control Center.
8. Ask to send a working message when the iPad is locked and when the calendar is open.

After a successful test, you can disable **message sounds** for noisy chats within each app. Do not disable all Teams sounds with a global switch until you have verified that incoming calls are still noticeable.

- [ ] The iPad receives working signals and doesn’t show any extra apps.

### 22. iPad: Create a "Call"

1. Similarly, create a Focus **Call me**.
2. V **Appendices to Allow Notifications from** Add Teams and Meet.
3. Add only the really necessary emergency applications/contacts.
4. Automatic start when opening Teams is not yet turned on: the application is also used for correspondence.
5. Before the meeting, turn on this Focus manually.
6. Come back after the meeting **Connection**.

Focus does not separate Teams messages from Teams calls within the same permitted app, and Teams’ banners during a meeting are governed by its own settings.

- [ ] There is a separate mode of the meeting, it is clear to return to the "Communication".

### 23. Teams: Do not lose notifications due to an active PC

**On the iPad:**

1. Open Teams.
2. Press the avatar/profile icon.
3. Open it **Notifications/Notifications**; in some versions, first **Settings**.
4. Find it **Block notifications / Block notifications**.
5. Open it **When active on other devices / When active on other devices** or **When active on desktop**.
6. Turn off the lock so that Teams on PC/RDP does not jam the iPad.
7. Check **During quiet time / Quiet hours**. In the setup phase, remove the unexpected constraints.
8. Check notifications of direct messages, mentions and calls.

**On the iPhone:** Also disable this lock if you need signals on Garmin when the PC is running, organize home silence through the sound of the phone and suppress unnecessary applications, keeping working applications allowed in Focus.

**Verification:** Leave Teams open on PC/RDP. Lock the iPad and get a test message. Separately check the call.

Source: [Microsoft – Teams notifications on mobile devices](https://support.microsoft.com/en-us/teams/notifications-settings/troubleshoot-notifications-in-microsoft-teams-mobile-apps).

- [ ] A working PC client does not deprive the iPad of notifications.

### 24. Google Chat and Mail: Remove Doubles

**If you are using a separate Google Chat:**

1. Open it on your iPad, check your work account.
2. Open a noisy space → press the name from above → **Notifications/Notifications**.
3. Choose the option for mentions/important actions, if available. For important direct dialogues, leave the notifications on.
4. Open the Gmail menu **Settings**.
5. Find Chat/Chat notification settings for the same account. Turn off Chat duplicates inside Gmail, leaving a separate Chat app notifying.
6. If you don't have a separate switch, check to disable the Chat tab in Gmail. Don't turn off all mail if you need email notifications.
7. Check Gmail **Settings → Email Notifications / Email Notifications**. Keep the mail flowing to Garmin comfortable, but if there's too many signals, try it **Important / High Priority Only**, Then check to see if the letters are missing.
8. Reconfigure your iPhone accounts, make sure you don't accidentally change your personal email instead of your work email.

**Verification:** One Chat message should create one expected signal on the device, not messages from two apps.

Source: [Google – Chat notifications on iPhone/iPad](https://support.google.com/chat/answer/7655718?co=GENIE.Platform%3DiOS&hl=en).

- [ ] Chat is not duplicated via Gmail.

### 25. Remove unnecessary banners on your home PC and in RDP

1. Start with Home Windows: Rotate RDP.
2. If Teams is installed on a host, open it **… → Settings → Notifications and activities**.
3. From messages and mentions, choose the option **only in the feed / feed**, If available, instead of banners; turn off message sounds.
4. For Google Chat in the browser, open its settings and turn off desktop notifications if they duplicate the iPad.
5. Now deploy the RDP and repeat the settings if necessary **inside a working client**. This is a separate Windows, the host settings are not automatically transferred there.
6. Don’t turn off all Windows system notifications for chats.
7. If the app doesn’t allow you to save calls and remove messages separately, leave calls running first; an additional banner is better than a missed appointment.

**Verification:** The message is visible on the iPad, and there is no unnecessary cascade on the center screens, and before this test, the original settings can be photographed so that you can easily return them.

- [ ] The doubles are muffled exactly where they need to be.

### 26. Personal time and sleep

1. On the iPhone, create Focus **Personal** Just like "At the Table.".
2. Choose **Silence notifications from** Work chats and work mail.
3. If your personal and work accounts are in the same app, this will silence the entire app, then use the notification schedule within your work account, if available.
4. Leave personal calls and necessary contacts allowed.
5. On the iPad, create a similar mode if the tablet is used in the evening for personal use.
6. Add the schedule only if the opening hours are predictable: **Focus → Mode Needed → Add Schedule → Time**.
7. If you’re using Sleep Focus, check its schedule separately; don’t create a second competing schedule unnecessarily.

Such a personal/night Focus may intentionally dim the work signals on Garmin. TickTick leave available if it has personal evening chores. Don't use this profile instead of the "At the table" worker.

Teams/Outlook's quiet hours can sync between their mobile apps. In unexpected silence, check both Focus and Quiet time. [Microsoft - Quiet Clock](https://support.microsoft.com/en-us/teams/platform/quiet-time-in-microsoft-teams-for-mobile-devices).

- [ ] Working hours end predictably, and morning notices return.

## F. Calendar, tasks and quick notes

### 27. Set up a Google Calendar

This step is done if meetings come to Google Workspace, so leave Microsoft events on their original calendar; you don't have to manually copy everything to Google.

1. On the iPad, open it **Google Calendar**.
2. Press the avatar and check the account.
3. Open the menu **☰** And turn on the calendars you want.
4. Open it **⁇  → Settings → the desired calendar**. For the main calendar, the item may be called **Events/Events** at the account address.
5. In the notification section, put a regular reminder **10 minutes**. All-day event notifications are set up separately.
6. Open an existing upcoming meeting: check the date, time, organizer and Meet/Teams link.
7. On your iPhone, log in to the same account and check the meeting display.
8. Don't expect calendar reminders to be independent on devices: some changes are synchronized. Focus gives a different visibility of the house, not different copies of the event.

**Verification:** Create a personal calendar event "Notification Check" in about 15 minutes, set a reminder in 10 minutes, make sure the signal comes. After checking, delete only that test event.

Source: [Google Calendar Notifications](https://support.google.com/calendar/answer/37242?co=GENIE.Platform%3DiOS&hl=en).

- [ ] The calendar shows real meetings and reminds on time.

### 28. Check Microsoft Calendar and Remove Repeated Memos

1. If your appointments come to Microsoft 365, open it **Outlook → Calendar** Or the Teams calendar.
2. Check that your work account is selected and the next meeting is visible.
3. At the first stage, leave your notifications on.
4. When the reminder comes, look at which apps the banners came from: Google Calendar, Apple Calendar, Outlook or Teams.
5. Choose the main app for each calendar, such as Google Calendar for Google, Outlook for Microsoft.
6. V **Device settings → Notifications → Duplicate application** Turn off its notifications only if it does not not notify you of other calendars.
7. If there are personal events, instead of general disabling, find the settings of a specific calendar within the application. If there is no such setting, leave a backup take until you select the appropriate scheme.

Do not delete events to eliminate notification duplicates. A calendar app is a way of viewing, not a separate copy of each event.

- [ ] It is clear which app reminds of each group of meetings.

### 29. Configure TickTick Premium on three devices

#### 29.1. Log in to an existing account

1. On your iPhone, open TickTick **Settings / Settings → account / avatar**.
2. See if you sign in, Apple, Google or email. Write it down without a password.
3. Check your Premium status. If you don't pay up, use it **Restore Purchase / Restore Purchase**, If the subscription is purchased through the App Store; do not buy a second time.
4. On the iPad, open TickTick and log in **in the same way as the same account**. “Login with Apple” with hidden email and login with regular email can lead to different accounts.
5. On the home host, open up [TickTick](https://ticktick.com/) The web version is enough; the Windows client can be borrowed from the official website.
6. Create a test task on the iPhone in the built-in **Incoming / Inbox**. Check it on your iPad and host, then mark it on the host and check the sync back.

#### 29.2. Create minimum lists

1. Open the TickTick listing sidebar.
2. Press **Add a list/Add List** — usually a button **+** near the lists.
3. Create **Personal and everyday life**.
4. Repeat for **Development** and **Personal projects**.
5. Built-in **Incoming** Save for quick capture, do not create a second Inbox.
6. Open it **Today / Today**. If the partition is hidden, find the setup **Smart Lists / Smart Lists** and turn it on.
7. Transfer ideas from Included to the desired list by opening a task, selecting a list, setting a date only when you are going to do the task or there is a real deadline.

Work team tasks remain in the corporate tracker; do not copy their description to a personal service. For personal projects, TickTick stores the following actions, and the existing project tracker stores detailed tasks if you are already using it.

#### 29.3. Widget and day plan

1. On the iPad, hold the empty space of the home screen **Modify Adding a Widget**.
2. Find it **TickTick**, Select a list widget of sufficient size and add.
3. Hold the widget **Change the widget** Choose **Today**, If the widget supports list selection, or take another TickTick widget with a list of tasks.
4. In the app, open the tab **Calendar/Calendar**. If it's hidden, check the tab bar settings **Tab Bar**.
5. Select a day/week from the view menu. A day is enough for a start.
6. Set 1 to 3 important actions for today. For a specific work block, open the task → date/time → set the time and duration/end if available. Don't turn all tasks into a rigid schedule.
7. On your iPhone, add a small widget/quick TickTick input at will. Write down new thoughts in Inboxes, disassemble in the morning or evening.

Sources: [TickTick - widgets](https://help.ticktick.com/articles/7055780404896202752), [calendar](https://help.ticktick.com/articles/7055782166172532736).

#### 29.4. Check out the reminder on Garmin

1. Create a task **Checking TickTick and the clock**.
2. Click the date/calendar icon in the task.
3. Choose a time in a few minutes and check separately **Reminder / Reminder**: It must be assigned, not just the date of the task.
4. Save the task. On your iPhone, leave TickTick allowed in notifications, Notification Center, and Focus at the table.
5. Lock your iPhone, put on a Garmin and wait for the signal.
6. Check the reminder on your phone and watch. If it's not there, first turn off Focus for comparison, then check step 18a.
7. Mark the task performed in TickTick on the iPad. Run with Garmin is not expected: the watch here displays an iPhone notification.
8. V **TickTick → Settings → Sounds & Notifications / Sounds and Notifications** Remove unnecessary repeated/persistent reminders if enabled. Check the actual signatures of the available settings.

Create Repetitive Tasks Through Date **Repeat/Repeat** One notification is usually enough; Garmin should not vibrate for every non-urgent idea.

Source: [TickTick - reminders](https://help.ticktick.com/articles/7055782395743567872).

#### 29.5. Optional: Show meetings inside TickTick

The easiest working option is to leave Google/Outlook separate and use TickTick only for tasks. If that's enough, skip the subitem.

**Local calendar iPhone/iPad:**

1. Make sure the calendar you want is already visible in Apple’s Calendar app. Google Calendar doesn’t add an account to your system calendar by itself.
2. Open a personal account if necessary **Settings → Applications → Calendar → Calendar accounts → Add an account** And turn on its calendars, and add your work account only in a way that the organization allows you to.
3. Open it in TickTick **Calendar Subscription / Calendar Subscriptions → Local Calendar / Local Calendar**. The partition could be inside **Calendar & Mail**.
4. Allow access to read calendars if you agree with the volume of data **iOS Settings → Privacy and Security → Calendars → TickTick**.
5. Select only the necessary calendars, turn on the option **Show only in calendar / Show only in calendar**, If it's available.
6. Open the event to view without changing the actual work meeting. Check the time against the original calendar.
7. Leave appointment notifications with the original Google Calendar/Outlook. In the TickTick settings, find local/signed calendar notifications and turn off duplicates without turning off task reminders. If there is no separate setting, leave the calendar outside TickTick until you select a convenient scheme.

Local Calendar - setting up a mobile / supported client; **does not automatically display these events on Windows/web**. For viewing on all devices in **TickTick → Settings → Calendar Subscription** You can select the available account connection/subscription. Before confirming, read the permissions and connect the test personal calendar. Add one calendar in one way so you don't get duplicates. [TickTick: Local Calendar](https://help.ticktick.com/articles/7209482814528421888), [subscription](https://help.ticktick.com/articles/7055781614550253568).

Google two-way sync is a separate feature that records changes, not a synonym for calendar reading. At the start, don't turn it on, don't export all tasks to Google. If necessary, first a separate personal test calendar, change and delete one test event in both directions. Work calendars without permission not to connect; private ICS-URL do not publish. [TickTick: Google Integration Changes Journal](https://ticktick.com/public/changelog/en.html).

- [ ] One Premium account on all devices; "Today" is visible on the iPad; a test reminder has reached Garmin; calendar duplicates are missing.

## G. Calls and RDP

### 30. Check Teams and English subtitles on iPad

1. Arrange for a short test with a friend or colleague. The document itself does not send any invitations.
2. Connect AirPods to iPad and enable Focus **Call me**.
3. Open Teams Invitation on iPad **Joining / Joining**.
4. Check the camera and audio output before entering; select AirPods if necessary.
5. Inside the meeting, press **… / More**.
6. Find it **Include subtitles / Turn on live captions**. In some versions, first **Language and Speech / Language and Speech**.
7. In subtitle settings, check the language of speech **English**. If only the organizer can change the language, ask him to check the settings; don't turn off someone else's transcription to access the item.
8. Ask for a few sentences, a few numbers and a name in English.
9. Check the legibility, the volume and the subtitles, ask them to rate your voice.
10. If you can adjust the style of subtitles, increase the font to convenient.

If necessary, during an active call, open the Control Center → application / microphone controls → compare **Standard** and **Voice Isolation**. If you don't have one, use Teams' own settings.

Source: [Microsoft - Teams subtitles](https://support.microsoft.com/en-us/teams/meetings/use-live-captions-in-microsoft-teams-meetings).

- [ ] Both of you can hear the subtitles matching English.

### 31. Check Meet on iPad

1. Open the test meeting link in Google Meet.
2. Check the AirPods, camera and microphone before entering.
3. In the meeting, touch the screen so that the buttons appear.
4. Press **… → Enable subtitles / Turn on captions** button **CC**, If you can see it.
5. Through the meeting/subtitle settings, select the English language of speech.
6. Repeat a short speech and microphone check.

Normal English subtitles are needed; paid translation into another language is not a mandatory part of this scheme.

Source: [Google – Meet subtitles on iPhone/iPad](https://support.google.com/meet/answer/15077804?co=GENIE.Platform%3DiOS&hl=en).

- [ ] Meet also works with selected sound and subtitles.

### 32. Teams: Add a computer without a second sound

Pick one first, **where the work is shown**:

| What do you show | Where to open Teams on your computer |
|---|---|
| Home IDE/Personal Project | On Home Windows |
| Corporate IDE/working data within RDP | Permitted Work Client within the RDP |

1. Enter the meeting on the iPad as in step 30.
2. In the selected PC environment, open the same meeting with the same work account.
3. If a choice is offered, press **Add this device / Add this device**. Don't choose to reschedule if you want to leave the audio on your iPad.
4. On the PC entry screen, select **Don't Use Audio/Don't Use Audio Off**.
5. If you’re already connected to the sound, find the audio shutdown in the meeting itself; just switching off the microphone isn’t enough.
6. Leave your PC camera off if you use an iPad camera.
7. Ask the person to say a few words: the sound should go once, through the AirPods on the iPad.
8. On PC, press **Share / Share → Window / Window** and select the desired IDE/program for the preview.
9. Ask them to confirm that they see the right window.
10. Press **Stop the demonstration / Stop sharing** And exit the test meeting on both devices.

**For RDP:** If you connect to a meeting on a host, a demonstration of an RDP window can show a large remote desktop at once. It is preferable to choose a work window from a client within a corporate environment, if this scheme is supported there. If the second device is banned or there is no working client, use the route authorized by the organization, rather than sending data to a personal account.

Source: [Microsoft's second device](https://support.microsoft.com/en-us/teams/calls-devices/join-a-microsoft-teams-call-on-a-second-device).

- [ ] The PC shows the desired window, the iPad remains the only source of audio.

### 33. Meet: Enable Companion mode on your computer

1. Leave the iPad as a normal member of the meeting with sound.
2. On a PC in the right environment – host or RDP – open the same Meet link.
3. On the page before the entrance, click **Other Connection Options / Other Joining Options**.
4. Choose **Use the additional mode/Use Companion mode**.
5. If the item is difficult to find, open [Companion mode page](https://g.co/companion) and enter your meeting code.
6. Press **Presentation / Present now** And choose a window with the right material.
7. Make sure the audio stays on the iPad.
8. After the meeting, close both connections.

Source: [Google — Companion mode](https://support.google.com/meet/answer/11295507?hl=en).

- [ ] Meet on PC is used for materials without echo.

### 34. Check the backup scenario

1. During the test meeting, open it on your iPhone.
2. If the app offers portability to your phone, select it. If it adds a second device, turn off the audio/get on the iPad first.
3. Connect the AirPods to your iPhone.
4. Make sure you talk and hear through your phone.
5. Return the normal pattern after the test.

If the AirPods fail, the backup is Sony or any other available audio device, which is also better checked once in advance, rather than during an important conversation.

- [ ] We can continue without an iPad.

### 35. Save the working RDP scheme

Your two monitors are already configured correctly - the connection settings are not changed.

1. On the host, find the connection file used `.rdp` Or a label.
2. If it’s a file, make a regular copy with a clear name, such as “Working RDP – Reserve.”.
3. Start the usual connection and check: top/bottom - RDP, right - host.
4. Roll the RDP button **—** At the top of the connection bar. Don't select "Out of system.".
5. Return the RDP from the taskbar and make sure the windows are preserved.
6. When demonstrating, check the preview of the selected window every time, especially if personal AI chats are open on the right.

The existing [instruction on two RDP monitors](../PC/WinRDP-2of3M-usage.md) Do not copy the connection address or monitor numbers from it without checking: these are parameters of a particular configuration.

- [ ] Switching host  ⁇  RDP remains familiar, a backup of the connection is saved.

## H. Personal settings and communication outside the home

### 36. Customize the vibration and screen of the iPhone

1. Open it **Settings → Sounds, tactile signals → Tactile signals / Haptics**.
2. Choose **Always play / Always play**, If you want to vibrate and in silent mode.
3. Open it **Rington to Tactile Signals** And choose a well-distinguished pattern.
4. Make a test incoming call with your phone in your pocket.
5. If desired, turn on the visual signal: **Universal access → Audiovisualization → Flash for Alerts**. The title and options available depend on the version.
6. V **Screen and brightness** Choose the lyrics, True Tone and Night Shift for comfort.
7. If Always-On is distracting at home, turn it off **Screen and brightness → Always On Display**.
8. Look for auto-brightness in **Universal access → Display and text size → Autobrightness**.

Settings are already convenient — no need to change. Vibration applies to the iPhone; similar behavior of the iPad is not expected.

- [ ] The incoming call is noticeable, the screen is comfortable.

### 37. Allow mobile data and check hotspot

**iPhone:**

1. Open it **Settings → Cellular / Mobile Service / Cellular**.
2. Check the cellular data on.
3. In the list of applications, allow Teams, Meet, Chat, calendar, and authentication used.
4. For the desired SIM, open the data parameters **Voice and data**. If available, start with **5G Auto**; with instability, compared with LTE.
5. Open it **Settings → Modem Modem / Personal Hotspot**.
6. Set your Wi-Fi password, turn it on **Allow others** Leave the page open for the first time.

**iPad:**

1. Open it **Settings → Wi-Fi**.
2. Choose the name of the iPhone. With one Apple Account, you may not need a password; otherwise, enter the password from the previous paragraph.
3. Open a regular website, then make a short test call.
4. After the test, return the iPad to your home WiFi.

If hotspot doesn't appear, check the fare support and both Wi-Fi/Bluetooth switches **Maximum compatibility**, Try it if you're having trouble detecting it, don't reset the network by doing it first.

Source: [Apple - modem modem](https://support.apple.com/en-gb/guide/iphone/iph45447ca6/26/ios/26).

- [ ] The iPad can access the internet via phone.

### 38. Check Application Rights and Personal Functions

Do one sub-item, checking the result.

| What | Where to press | What to do |
|---|---|---|
| Geoposition | Settings → Privacy and Security → Geolocation Services → Application | For most, choose "When using"; cards/taxis leave the correct accuracy |
| Camera/microphone | Ibid. Camera or Microphone | Allow Teams/Meet; remove from unnecessary apps |
| Advertising | Ibid. -- Tracking | Turn off tracking requests if you don’t need them |
| AirDrop | The main ones are AirDrop | "Contacts only"; when transferring temporarily "For all for 10 minutes" |
| Auto-unloading of applications | Applications → App Store → Download unused | Turn off if rare MFA/VPN applications must always be installed |
| Appendix updates | Apps: App Store | Enable application updates |
| Time | Main → Date and time | “Automatically”; system time zone not to be changed for the sake of a foreign customer |
| Keyboards | Keywords: Keyboard | Russian and English; change autocorrection only if it interferes |
| Emergency contacts | Health → profile icon → Medical card → Change | If desired, fill in and check availability from the lock screen |
| SOS | Settings → Emergency call – SOS | Read the call method; do not call the emergency service to check |
| Unknown calls | Applications → Telephone | Check Filtering of Unknown Numbers: Recruiter/Courier Calls Should Not Accidentally Disappear |

On the iPad, repeat the applicable privacy clauses. Don't turn off all background processes en masse. Apple Intelligence on the iPad A16 is not configured; on the iPhone, this is an optional feature, not a condition of this scheme.

- [ ] Permissions are clear, the necessary work functions work after the changes.

### 39. Personal and working browser, documents and photos

1. If you're using Safari, open it **Applications → Safari → New Profile**.
2. Create profiles **Personal** and **Work**, A browser profile separates some of the browsing data, but does not replace enterprise device management.
3. Open a work link and check that you are logged in with the right account.
4. For a working scan, use the scan function in Drive/OneDrive: **+ → Scanning**, Check the save folder and the readability of the file.
5. On the iPhone **Settings → Camera → Formats** Leave the usual shooting format; turn on ProRAW/ProRes only if necessary.
6. V **Settings Your Name → iCloud → Photo** Check if you need to sync. With a limited space on the device, you can optimise storage.

Turning on iCloud Photos starts syncing the library. First, check the location in iCloud and whether you have a separate copy of important photos.

- [ ] Working scans are stored in the working folder, personal photos - in the selected personal storage.

## I. Optional facilities

### 40. Handoff and link transfer between iPhone and iPad

1. On both devices turn on Wi-Fi and Bluetooth.
2. Open it **Settings → Main → AirPlay and Continuity / AirPlay & Continuity**.
3. Turn it on **Handoff**. In older versions, it's called a section **AirPlay and Handoff**.
4. On your iPhone, open a personal page in Safari, click the address and select **Copy**.
5. On iPad, open “Notes”, hold the text field **Insert**.
6. Make sure the link is inserted. Devices should be nearby and use the same Apple Account.

If the working application prohibits copying outwards, this setting does not remove the ban. For Windows, Apple's shared buffer does not appear in this way.

Source: [Apple — Handoff](https://support.apple.com/en-gb/guide/iphone/iphcec5d0a9d/27/ios/27).

- [ ] A personal link is passed between Apple devices.

### 41. LocalSend: files between host and iPad/iPhone

1. Open it on your home PC [Official website LocalSend](https://localsend.org/).
2. Download the Windows version from the link from the site and install.
3. On iPhone/iPad, install LocalSend from the App Store at the link from the official website.
4. Connect devices to your home network and open LocalSend on the sender and receiver.
5. Permission on iPad/iPhone **Local area network**, When the request comes up.
6. On Windows, if a firewall request appears, allow the app to be used on a trusted home network. You don't need to turn off the firewall completely.
7. In LocalSend on PC, choose **Send / Send → File / File** and provide a harmless personal PDF.
8. Select your iPad from the list of devices.
9. On the iPad, press **Accept/Accept**.
10. Open the file and check the contents.
11. Repeat back through the button **Share it with LocalSend**, If it is available, or file selection within LocalSend.

On your mobile device, keep LocalSend open during transmission. If the devices can't see each other, check guest Wi-Fi, VPN, and LAN resolution; don't reconfigure your corporate VPN for the test.

- [ ] The personal file went both ways.

### 42. iCloud for Windows – only if needed

1. Nana **hoste**, Not inside the working RDP, open the Microsoft Store.
2. Find it **iCloud** It's from Apple and it's installed.
3. Open the app, sign in to your personal Apple Account, confirm login.
4. Enable only you need: iCloud Drive, Photos or Passwords.
5. If Passwords is selected, follow the suggestion to install an official extension for your browser.
6. Check one file or autocomplete of one familiar site.
7. Do not turn on the synchronization of a huge photo library until you have evaluated the free space and the desired behavior.

Source: [Apple - setting up iCloud for Windows](https://support.apple.com/en-gb/guide/icloud-windows/icwee190673a/icloud).

- [ ] The necessary personal data is available on the host; unnecessary modules are not included.

### 43. Action button: two simple actions instead of complex automation

Perform after manual Focus switching has already been checked.

**Create a shortcut called Start work:**

1. On the iPhone, open it **commands/Shortcuts**.
2. Press **+** for the new command.
3. Search for action, find it **Set Focus / Set Focus**.
4. Add the action and click on the name of the mode inside it.
5. Choose **At the desk**.
6. Put it out **Continue reading On until Turned Off**.
7. Use the shortcut name menu to rename it **Start work**, then save it.
8. Create a second shortcut called **Away**, with the action **Turn off the At the desk Focus**.
9. Run both in turn and check the Focus icon.

**Collect the menu for the button:**

1. Create a third command **Mode of day**.
2. Add the action **Select from the menu / Choose from Menu**.
3. Name two points **At the desk** and **Out**.
4. Under the branch **At the desk** add **Run Shortcut/Run Shortcut to Work**.
5. Under the branch **Out** add **Executing the command**.
6. Check the location: each action should be in its own branch, until the next menu item; not after the end of the menu.
7. Run the command with the ← button and check both choices.
8. Open it **Settings → Action button / Action Button**.
9. Choose **Fast command/Shortcut Mode of the Day**.
10. Hold the physical Action button on your iPhone: the menu should open.

If the editor interface is uncomfortable, leave two separate commands on the home screen through the command menu **On the Home screen.**. That's also a full-fledged result. You don't need geolocation automation yet, because being at home doesn't mean you're sitting at an iPad.

Sources: [Apple - Shortcuts menu branches](https://support.apple.com/en-qa/guide/shortcuts/apdd7bf369da/ios), [Action Button](https://support.apple.com/en-gb/guide/shortcuts/apdfea15680b/ios).

- [ ] The button or shortcuts turn on/off the home Focus.

### 44. Sony: check the convenient settings

1. Open it **Sony Sound Connect** On your phone, connect WH-1000XM6.
2. Make sure that this particular headset is chosen.
3. Check the firmware update offer. Install it with enough charge and not before the meeting.
4. Find it **Speak-to-Chat** In the settings of the device and turn off if it interferes with saying something out loud.
5. Turn on Multipoint only if necessary: find **Connect to 2 devices simultaneously**.
6. Following the hints, connect the second device and check what happens to the sound when an incoming call is made.
7. If switching gets in the way, turn off multipoint and leave Sony at the PC.

Source: [Sony – Sound Connect Features for the XM6](https://helpguide.sony.net/mdr/2984/v1/en/contents/TP1001856857.html).

- [ ] Sony behaves predictably; AirPods remain the backbone of correction calls.

### 45. Phone Link and Additional Security Features – Optional

**Phone Link is only needed if you want regular iPhone calls/messages on your home PC.**

1. Open the host **Communication with the phone / Phone Link**.
2. Choose **iPhone**.
3. Turn on Bluetooth on your PC and iPhone.
4. Scan the proposed QR code with the camera of the phone and go through pairing.
5. Check the confirmation codes, allow only the necessary functions.
6. In Phone Link settings, disable duplicate notifications of work chats.
7. Make a test call. If the app doesn't work, cut the connection through its settings.

The iPad is not suitable for this function. [Microsoft — Phone Link](https://support.microsoft.com/en-us/windows/apps/phonelink/phone-link-requirements-and-setup).

**Advanced Data Protection** You can configure it separately after step 3:

1. On the iPhone, open it **Settings → Your Name → iCloud → Advanced Data Protection**.
2. Read the Recovery and Device Compatibility Requirements.
3. If you're ready, press **Turn it on** And follow the clues.
4. If the device is incompatible, do not delete it from your account automatically: first decide how it will be used.

Source: [Apple — Advanced Data Protection](https://support.apple.com/en-us/108756).

- [ ] Optional functions are included consciously or omitted.

## J. Travel and Remote Access – Additional Stage

It's **Access to a personal home PC/Fedora**, If you already have secure remote access working, use it and skip installing a second VPN.

### 46. Connect your home PC and iPad to Tailscale

1. Open it on your home PC [Tailscale official page](https://tailscale.com/download).
2. Download the Windows client, install and log in to the selected personal account.
3. On iPad and iPhone, install Tailscale at the link from the same page / App Store.
4. Come in **same account** Allow the addition of the VPN configuration.
5. Turn on the connection. Your home PC and mobile devices should appear on the list of devices.
6. In the Tailscale control panel, check the network composition: there should be only expected devices and participants.
7. Write down the Tailscale address of your home PC from a device card, usually of a type `100.…`. Don't put a random address out of an example.
8. Exit node and corporate network routes are not included.

Check first without an active working RDP session and without a conflicting corporate VPN. If a corporate VPN is required all the time, do not disable it for the sake of instructions: compatibility should be checked according to the rules of this environment.

This does not yet include desktop access: the next step is to configure the receiving PC.

Source: [Tailscale - Getting Started](https://tailscale.com/docs/how-to/quickstart).

- [ ] Personal devices are visible on one expected private network.

### 47. Connect from iPad to Home Windows

**If you skip Windows Home, this version of the built-in RDP host. Don't install workaround patches.**

**On a home PC with supported Windows edition:**

1. Open it **Parameters → System → Remote Desktop**.
2. Turn it on **Remote desktop** and confirm.
3. Leave the authentication at the network level if offered.
4. Check which user has the right to log in; use if necessary **Remote Desktop Users**.
5. Make sure you know your account password. Windows Hello PIN is not usually a password for RDP.
6. Leave the PC on and awake for the test. You don't have to open the ports on the router.

**On the iPad:**

1. Install **Windows App** from Microsoft.
2. Turn on Tailscale.
3. In Windows App, select **+ → Add PC / Add a computer**.
4. In the field **PC Name** Type the Tailscale address of your home PC from step 46.
5. Specify the account of the receiving Windows or select a request when connecting.
6. Save the connection and open it.
7. If a certificate warning appears, check the identity of your PC; do not mindlessly turn on the credibility of any warning.
8. After entering, check the mouse, keyboard and scale.

**Check outside:** Connect your iPad to the hotspot iPhone and your phone to the cellular network, and reconnect. Home Windows can lock the local screen and change the layout of the windows: test at quiet times. To end, close the remote connection; do not choose to turn off your home PC.

Sources: [Microsoft — Windows App](https://learn.microsoft.com/en-us/windows-app/get-started-connect-devices-desktops-apps), [switching on Remote Desktop](https://support.microsoft.com/en-us/windows/experience/connectivity-networking/how-to-use-remote-desktop).

- [ ] The personal PC is accessible from the mobile network; the behavior of the local session is known.

### 48. Fedora: Add a server if you really need it

Perform on **Fedora laptop** under a sudo user, not inside a WSL/enterprise RDP. This step adds a VPN client and service; not required for basic iPhone/iPad settings.

1. Open an existing Fedora terminal or an existing SSH connection to it.
2. Check the system with this command:

   ```bash
   cat /etc/os-release
   ```

3. Make sure it's the right Fedora. If it's not, stop there.
4. Check if the client is installed:

   ```bash
   tailscale status
   ```

5. If the client is already working, do not reinstall it: check the account and go to paragraph 9.
6. If no command is found, open up [Official Tailscale Instructions for Linux](https://tailscale.com/docs/install/linux). For regular Fedora, you can download the official installer separately:

   ```bash
   curl -fsSL https://tailscale.com/install.sh -o /tmp/tailscale-install.sh
   ```

7. View the file through `less /tmp/tailscale-install.sh` (exit key) `q`), then perform the installation if you use this method:

   ```bash
   sudo sh /tmp/tailscale-install.sh
   ```

8. Start the service and enter, one command:

   ```bash
   sudo systemctl enable --now tailscaled
   ```

   ```bash
   sudo tailscale up
   ```

   Open the link in your browser and authorize the server with the same personal account. Do not send the authorization link to anyone.

9. Check the address:

   ```bash
   tailscale ip -4
   ```

10. On the iPad, turn on Tailscale and open it **well-known** If you use Tailscale-IP and a port, the service should listen to the appropriate interface, and the firewall should allow access.
11. If the panel is only running through a domain name/HTTPS, a bare IP may not work. Use a configured name and trusted certificate. Don't turn off TLS verification to bypass the error.

**If the site does not open:** Tailscale doesn't automatically change Caddy, DNS, container port binding, and firewall. Don't open all ports, don't turn off protection. It's this service that needs to be configured; its actual addresses and rules are not known here.

For SSH on iPad, use the client you have selected: **new connection → Fedora address from Tailscale → your user → configured SSH port → separate device key**. If you don't already have a separate key, release it and add it to the server separately; don't copy the main private key to the chat. When you first log in, check the server print with the trusted existing connection.

- [ ] The necessary personal service is available through a mobile network or it is accurately recorded which service requires a separate setup.

### 49. Build a Minimum Kit for Travel

1. Charge your iPhone, iPad, and AirPods; temporarily reset the 80/90% limit if necessary.
2. Check the backup login and access to the password manager.
3. In Drive/OneDrive, click on the required permitted documents **… Available offline / Make available offline**, if the function is available.
4. Turn on air mode for a minute and make sure these documents actually open. Then turn it off.
5. Check the hotspot and log in to the nearest meeting from your phone.
6. If you need a home PC, check its power and lack of sleep for the required time. VPN does not include the computer turned off.
7. If you take a Fedora laptop, consider that the services on it will leave the house with it. Check the backup and the admissibility of a break before the power is turned off.
8. Take chargers, iPad cable, Asus/Pebble as needed, don't count on docks and cables at your destination.

- [ ] The travel scenario was checked before leaving the house.

## K. Final inspection and daily use

### 50. Take short checks

| Verification | What to do | What's gonna happen |
|---|---|---|
| Home | iPhone “At the table”, iPad “Connection”, Teams is open on PC; receive a message | Garmin signals via iPhone, iPad can be answered; PC doesn't fall asleep with banners |
| TickTick | Create a task on the host, ask a reminder, check the iPad and block the iPhone | Task synchronized, Garmin showed reminder |
| Outside | Turn off "At the table", check through the cellular network | Message and call arrive on iPhone |
| Meeting | iPad with AirPods + PC without audio | Audible once, no echo, subtitles read |
| Demonstration | Show one window from the right environment | The interviewer sees the selected host window or RDP |
| Reserve | Go from iPad meeting to iPhone | The conversation continues with a clear audio route |

If the check does not pass, do not complicate the scheme with automation: first fix this particular route.

### Sitting to work memo

1. iPhone: turn on **At the desk**.
2. iPad: turn on **Connection**, Watch the upcoming meeting and TickTick "Today.".
3. Check the charge of the AirPods and the connection Garmin to the iPhone; without the clock leave a noticeable reserve on the iPad / phone.
4. Deploy RDP when you need a work environment. The right screen stays on the host.

### Memo "meeting begins"

1. Connect the AirPods to the iPad.
2. Turn it on **Call me**, Open the invitation.
3. Check the microphone, sound and subtitles.
   If the Garmin vibration interferes, temporarily turn on “Do Not Disturb” on the watch and turn off after the meeting.
4. If necessary, add a PC without audio from the correct environment.
5. Check the preview of the demonstrated window.

### "Leave the house" memo

1. Turn it off **At the desk** on the iPhone.
2. Connect the AirPods to the iPhone.
3. Block iPad and PC; complete the work session according to the usual rules.
4. Take a phone, case and, if necessary, a tablet.

### If something stops working

| Symptom | Check in order |
|---|---|
| No notice | Internet → active Focus → system permissions → application settings → blocking “on other devices” / quiet hours |
| On the iPhone there is a notification, Garmin is silent | Share System Notifications → Focus iPhone → DND / Smart Notifications |
| TickTick is out of sync | One account and login method → Internet → update the list; do not create a new account or buy Premium again |
| No sound | Volume → selected audio output → connecting AirPods → audio settings of the meeting |
| Echo | The second device reproduces sound → turn off its audio completely |
| The iPad doesn't print Asus | Power → selected Bluetooth channel → connection in settings → Fn+F12 mode |
| LocalSend does not see the recipient | Both applications are open → one network → access to the local network → VPN / Wi-Fi isolation / firewall |
| RDP home is not connected | Home PC enabled → Tailscale online on both → correct address → RDP included → correct credentials |

### Not yet required

- Buy a KVM, combine mice, or turn an iPad into an optional monitor.
- Remove the existing RDP into two screens.
- Reconfigure the chair and brackets on the photo: the current landing suits you; focus on your own comfort sitting and standing.
- Reset AirPods or re-build a working Media Assist.
- Configure all optional functions at once, just enough that the daily routes work without thinking.
