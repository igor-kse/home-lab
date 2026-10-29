# Personal and work device setup

Date: October 6, 2026, a customization plan, not a report of changes made to devices.

## 1. What we're building

The idea of the setup is a good idea: the computer remains a workspace, the iPad becomes a separate communication and scheduling panel, the iPhone provides accessibility outside the home, and the most useful thing here is a predictable distribution of attention, notifications and sound.

| The device | Primary role | Additional role |
|---|---|---|
| Main PC, three monitors | Code, work applications, agents, documentation | Screen demonstration and viewing of meeting materials |
| 11th generation iPad, A16 | Chats, calendar, scheduling, sound and camera calls | Hiking terminal to home PC and Fedora |
| iPhone 16 Pro Max | Out-of-home communication, calls, MFA, fast task capture | Access point and call backup terminal |
| Laptop with Fedora | Home server | Rare multi-day trips |
| AirPods Pro 3 | Call Media Assist, Use Outside the Home | Listening to Speech and Media with Personal Correction |
| Sony WH-1000XM6 | Music, Concentration and Comfort for PC | Backup headset |
| Razer Basilisk V3 Pro | The main mouse of the PC | He is constantly in the work area |
| Logitech Pebble Mouse 2 | A separate iPad mouse | Tablet rides |
| Garmin Venu 3 connected to iPhone | Vibration and quick viewing of work notifications at home and outside the home | Signals of selected TickTick reminders via iPhone |
| TickTick Premium | The main personal planner on the iPhone, iPad and host | Plan of the day, recurring cases, calendar planning |

**Confirmed by the user:** Media Assist works; iPhone and iPad upgraded to version 27; purchased TickTick Premium; Garmin Venu 3 is already connected to the iPhone and conveniently shows working notifications, including Gmail. After updates and when you first use a new app, a short check is enough, rather than reconfiguring the entire setup.

The basis of the document is iOS 27 and iPadOS 27. Menu paths can vary in language and minor version; while using a search in Settings. One personal Apple Account is assumed on both devices. The region of actual use should be checked separately; Georgia is included below. The main PC is Windows: the upper and central monitors are occupied by working RDP under the corporate VPN, the right one remains on the host for background information and browser chats. The table is adjustable in height, monitors are on adjustable brackets, the Fantech OC1 Pro chair is already convenient for the user.

The name "AirPods 3 Pro" is interpreted as **AirPods Pro 3**, Not AirPods 3. The mouse is specified by the user: **Logitech Pebble Mouse 2**. Logitech called the second generation **M350s**; The M350 is specified, so the Easy-Switch guidelines below apply specifically to the Pebble Mouse 2/M350s.

## 2. Major decisions

1. **At home, the sound of the meeting lives on the iPad.** The PC connects to the same meeting when you need to show code or read a demo on the big screen.
2. **One active microphone and one audio output per meeting.** By default, both are AirPods connected to the iPad.
3. **Garmin signals, the iPad allows you to read and respond.** The iPhone stores work notifications and transmits them to the watch even at home; outside the home, it becomes the main communication screen, and the duplicate of sounds on the PC / iPad is reduced after checking the clock.
4. **Focus on iPhone and iPad is set up independently.** For different device roles, disable Share Across Devices / Accounting on all devices in the Focus section.
5. **TickTick Premium is the primary personal planner.** The meeting is stored in the organizer's calendar, the team task is in the work tracker, the personal file and the next step is in TickTick. Apple "Reminders" as the second task center is not needed.
6. **First integrations: LocalSend and secure remote access.** Phone Link, additional display and common keyboard to implement only when you need it.

## 3. AirPods, hearing and legibility of English

### 3.1. What functions solve different tasks

| Function | Appointment in this setup |
|---|---|
| Media Assist | Personal sound correction, including calls; basic working option |
| Hearing Aid | Strengthening of surrounding sounds in transparency mode |
| Conversation Boost | Helping to talk to the person in front of you; not specially treating a remote Teams member |
| Headphone Accommodations / Headphone Adaptation | Alternative way to customize audio; Apple explicitly describes application to third-party video calls |
| ANC/Noise Canceling | Reduced ambient noise; useful to evaluate for operation near the system unit |
| Voice Isolation / Voice Isolation | Processing your outgoing voice; not adjusting your interlocutor’s speech to your audiogram |

Apple separates Media Assist and Hearing Aid. The former operates in different noise control modes, the latter enhances the environment in transparency, and the Hearing Assistance setting can use the Hearing Test result or a specialist audiogram. [Apple: Hearing Assistance and Media Assist](https://support.apple.com/en-us/120992).

**Do not add two correction schemes.** When Hearing Assistance is enabled, Headphone Accommodations settings are redefined. Work Media Assist leave the main one; the alternative is to touch only for a separate comparison or diagnosis. [Apple: Headphone Accommodations](https://support.apple.com/en-au/102663).

Georgia is on the official Hearing Test and Hearing Aid availability lists as of the date of the check, which does not mean that all Hearing Health features are equally available in all countries of travel. [Apple: Availability by region](https://www.apple.com/airpods-pro/feature-availability/).

### 3.2. Recommended profile for the meeting

- Connect AirPods to your iPad and check Media Assist in AirPods → Hearing Health / Hearing Assistance → Adjustments. Do not change operating settings just to match the instructions.
- Frequency adjustment is based on the test result/audiogram, not assigning yourself an arbitrary amplification of "high for English" and not compensating everything with general volume.
- For the first comparison, turn off Spatial Audio and head tracking, automatic volume personalization, and Conversation Awareness if the appropriate switches are available, so it's easier to assess stable legibility; return convenient features one at a time.
- In a quiet room, compare ANC to transparency, choose a mode that is easier to understand speech and more comfortable to speak for yourself.
- Leave system warnings about the volume of the headphones. If it's still illegible, first check the landing, profile, communication quality and subtitles.
- At the Control Center, add the available "Hearing", volume, Focus, battery power, and adjust the volume of the meeting separately from the amplification of the surrounding sounds.
- The results of the auditory test are considered personal data; do not upload the audiogram to work chats and random services.

If the hearing loss has not yet been evaluated by a specialist, an audiogram will help you choose a correction, there is no reason to prescribe specific dB amplification: the document adjusts the workflow, not the treatment.

### 3.3. Protect the audio route from accidental switching

For a predictable start of the meeting, I recommend on iPhone and iPad: AirPods settings → Connect to This iPhone / iPad → **When Last Connected to This Device**. Before you meet, you can choose AirPods on your iPad manually; when you leave home, you can choose your iPhone. If the automatic switch is already running smoothly, you can save it and check the script with the incoming call and the launch of the video on your phone. [Apple: Switching AirPods](https://support.apple.com/en-lamr/guide/airpods/-dev228ba3df8/web).

Not to consider pairing AirPods with Windows as a guarantee of the same Media Assist that runs over the iPad. For a home circuit, such pairing is not required at all.

### 3.4. Subtitles

In Teams and Meet include **English subtitles with English language of speech**. It's a useful second pillar for names, numbers and unfamiliar accents. Translation into Russian is a separate feature, depending on the application and the license; it's not necessary to understand the original speech.

If the demo is open on a PC, the subtitles are more convenient to read there, closer to the main view. On an iPad, increase their size if the setting is available. Don't confuse live subtitles with recording or stored transcription: the latter are turned on by the rules of a particular meeting.

Sources: [Teams subtitles](https://support.microsoft.com/en-us/teams/meetings/use-live-captions-in-microsoft-teams-meetings), [Meet subtitles on iPhone/iPad](https://support.google.com/meet/answer/15077804?co=GENIE.Platform%3DiOS&hl=en).

## 4. iPhone Settings: Communication, Security and Personal Use

These are recommended reference values, not a requirement to include each item.

### 4.1. Accounts and Recovery

| Setting up | What to choose |
|---|---|
| Apple Account | Personal account; workmail connect within working applications |
| Password code | Minimum six-figure, better comfortable long; Face ID enabled |
| Stolen Device Protection | Select the “Always” security delay if waiting is acceptable for sensitive changes |
| Find My/The Locator | Enable iPhone search, locator network and send the latest geolocation |
| Account recovery | Add a trusted contact/check a trusted number; have access to recovery if you lose your phone |
| Backup copy | iCloud Backup enabled; check available space and date of last successful backup |
| MFA Google/Microsoft | Register a backup login method authorized by the organization; recovery codes are stored separately from the phone |
| Password manager | Use one primary, disable competing autocomplete |
| Updates | Stable system and security updates; do not update immediately before an important call |

Stolen Device Protection has conditions and delays for some actions: check them once when setting up, especially before you travel. [Apple: Protecting the stolen device](https://support.apple.com/en-us/120340).

Apple Passwords is suitable for Apple+Windows via iCloud Passwords. When working regularly on Linux, evaluate the entire route of accessing passwords before transferring storage. Don't change an already convenient manager just for the sake of this plan. [Apple: passwords in Windows](https://support.apple.com/guide/icloud-windows/autofill-passwords-in-a-web-browser-icw76039ec0f/1.0/icloud/1.0).

Advanced Data Protection to consider separately after configuring the recovery: to enable understanding how to recover data without the phone. Recovery Key is not just necessary "to check the box". [Apple: Advanced Data Protection and Recovery](https://support.apple.com/en-us/108756).

### 4.2. Screen, sound and fast action

| Section | Recommendation |
|---|---|
| Main screen screen | First page: communication, calendar, tasks, maps, camera; entertainment on the second / in the library |
| Lock screen | Next meeting, battery; no sensitive details of work events |
| Always-On Display | Optionally, you can turn off your home if it’s a distraction near your iPad |
| Autolocking | 30 seconds – 1 minute as start; increase in case of inconvenience |
| Text | Size by comfort; separately increase in frequently used applications |
| Brightness | Automatic; True Tone to taste, Night Shift in the evening in comfort |
| Calls and notifications | Save the delivery of the desired applications to the Notification Center for Garmin; the sound of the phone can be muffled separately after the clock test |
| Flash for notifications | Optional as an additional visual cue; not the only way to spot a call |
| Action Button | Quickly capture the task or menu "On the street / Behind the table / Note" via Shortcuts |
| Control Center | Focus, access point, battery, hearing, QR scan; remove infrequently used |
| Announce Notifications | Work chats in headphones do not read; select only the really necessary ads |

"Silence of unknowns" does not include thoughtlessly: a recruiter, courier or new work contact can call from an unfamiliar number, first assess which real calls will be lost.

### 4.3. Network and nutrition

- Cellular data allows Teams, Meet, mail, calendar, and authentication applications, so you don't cut back on the background for a small battery gain.
- 5G Auto is a reasonable starting point if the operator's network is stable, compared to LTE in a place with unstable connectivity.
- Personal Hotspot set up in advance, use a strong password; at home check the iPad connection, then check the appointment via the mobile network.
- If the iPad is Wi-Fi-only, consider the phone as its external communication channel. If Cellular, first evaluate the benefits of a separate tariff; for rare departures, hotspot is enough.
- For home Wi-Fi, leave a private address; change the privacy settings of a particular network only when a problem is diagnosed.
- iPhone Charging Limit: **90% as a start**, It's 100 percent for travel; 100 percent for 100 percent for Optimized Battery Charging. 80 percent makes sense if you have enough autonomy.
- Low Power Mode should be used situationally, not as a permanent mode of the work phone. Before a long call, charge and a stable network are more important.
- Do not keep the phone charging under the cloth and in the sun; the photo edge of the table next to the window is worth checking for heating.

The choice of limit is supported on the iPhone 15 and later. [Apple: Charge Limit](https://support.apple.com/en-ie/108055).

### 4.4. Privacy and everyday settings

- Notifications for Show Previews: **When Unlocked**.
- Camera and microphone: access to working applications as needed; revoke the superfluous.
- Geolocation: For most “When Used” applications; accurate for maps/taxis and other applications that actually need it.
- Tracking: Prohibit requests if inter-application ad tracking is not required.
- AirDrop: Contacts Only; All for 10 Minutes Enable only for a specific transmission.
- Siri on a locked screen – by convenience; check what personal activities are available without unlocking.
- Auto-update applications enable; unloading unused applications is best turned off if the infrequently used MFA/VPN/trip program should always be ready.
- Health: Fill in the Medical ID and emergency contacts if desired, check the Emergency SOS settings.
- Camera: normal photos in standard mode, ProRAW / ProRes include on the task; working scans save to the desired working Drive / OneDrive, do not leave a single copy in the film.
- Photos: When you enable iCloud Photos, understand that deletion is synchronized; it is not an independent archive.
- Safari: personal and work profiles/groups of tabs, if you work through Safari. Work links are easier to open in the agreed working browser.
- Keyboard: Russian + English, easy switching; auto-replace where it spoils commands, names and URLs.
- Date/Time: Automatically; add a second working time zone to the calendar rather than rearrange the system clock.
- Apple Intelligence on the iPhone 16 Pro Max is optional; availability varies by language and region.

## 5. iPad Settings: Home Communication Panel

### 5.1. Basic setup

Repeat from the iPhone: updates, personal Apple Account, Find My, backup, application rights, private previews, one password manager. For Touch ID, add fingers that are convenient to press the top button in the horizontal position.

| Setting up | A recommendation for your desk |
|---|---|
| Orientation | Horizontal; during stationary work, fix |
| Dock | Teams, Google Chat, TickTick, calendar, browser, Files; no unnecessary entertainment |
| Home screen | Upcoming meeting, TickTick "Today," battery |
| Calendar widget | For review; exact time and reference check inside the calendar |
| Multitasking | Start with two windows: chat + calendar/tasks |
| Focus | Separate home profile; Share Across Devices turned off |
| Notifications | Working chats and meetings are allowed; advertising, news and games are turned off |
| Charge | 80% Limit for permanent operation at the socket |
| Autolocking | 5-10 minutes to start; longer only if you really need a permanently visible panel |
| Screen when leaving | Block with the top button, even if a long timer is set at home |
| Text | Enlarge so as to read from the working position without leaning towards the table |

The iPad A16 supports an 80 percent limit. With a long connection, power and temperature are more important than trying to discharge it to zero every day. [Apple: iPad battery](https://support.apple.com/en-au/118418).

### 5.2. The capabilities of the A16

- **On the installed iPadOS 27, use window applications or Stage Manager** Start with two windows: chat and TickTick. [Apple: Windows in iPadOS 27](https://support.apple.com/guide/ipad/work-with-multiple-windows-at-the-same-time-ipad08c9970c/ipados).
- Stage Manager, if you're comfortable with the separate groups of windows: "Connection", "Plan", "Trip". On a small screen, the usual two windows can be more convenient.
- Stage Manager support on the built-in screen **meaningless** Opportunity to expand the desktop to an external monitor: The A16 is not on a separate list of models with this extension.
- **Apple Intelligence is not supported on the iPad A16.** Regular cloud-based AI apps don’t stop working, but the iPhone’s AI system features can’t automatically be expected on an iPad.

Sources: [Apple: Stage Manager and External Screen](https://support.apple.com/en-us/105075), [Apple Intelligence Requirements](https://support.apple.com/en-ie/121115).

### 5.3. Mouse and Asus KW100

- Hide individual mouse and keyboard via Bluetooth, give clear names when possible.
- Pebble attach to the iPad: the PC already has the main Razer Basilisk V3 Pro, so you don't need to switch the mouse between them. The Pebble Mouse 2 M350s has three Easy-Switch Bluetooth channels available, but the rest can be left free. iPadOS is supported, and Logi Options + is not available on it - do pointer settings with the iPad. [Logitech: Pebble Mouse 2 M350s](https://www.logitech.com/en-sa/products/mice/pebble-2-m350s-wireless-mouse.910-007015.html).
- Hardware keyboard: check Russian and English layouts, the actual behavior of Alt/Option and Win/Command.
- Configure the modifier keys if the location is unusual. Check copying, pasting and switching the language in Teams and the browser.
- `Command + Space` — search, `Command + Tab` — Switching applications; Command retention shows available combinations in applications that support it.
- Trackpad and mouse: pick up the speed of the pointer, the direction of scrolling and the secondary press. The availability of individual points depends on the input device.
- Universal access → Pointer control: increase the pointer if it is lost at a distance.
- Full Keyboard Access to enable if you want full non-touch access; for normal typing, unusual key interceptions are not necessary.
- AssistiveTouch is not turned on just for the sake of a standard Bluetooth mouse; it is needed for additional actions / special control.

A separate iPad keyboard is a reasonable solution: you can answer the chat without switching the main keyboard from the IDE. After NuPhy arrives, leave it only on your PC first. If a particular model supports multiple connections, a second profile on the iPad can be added later; the exact combinations are taken from its instructions. The model name does not by itself prove support for the desired mode.

### 5.4. Camera and position

In the photo, the iPad is on the left and well below the main screens. For a calendar, this is normal; for a long hangout, the camera will look from the bottom and the side. During the meeting, raise the iPad closer to the level of the face and to the central monitor, without overlapping the work area. First try the existing stand / permutation, then decide if you need a bracket.

Check the frame, the light from the window and the reflections in the glasses. If Center Stage is available in the application used, compare with a fixed frame: automatic framing does not need to be more convenient. During an important call, keep the meeting app in the foreground; the behavior of the camera when folding check in advance.

## 6. Notifications: at home and outside the home

### 6.1. General outline

| Script | iPhone | iPad | PC |
|---|---|---|---|
| Work at the table | Working apps are allowed to allow signals to reach Garmin; phone can be held without sound | Read/answer, TickTick; minimum of duplicate sounds | No chat banners; only really important system events |
| Outside | All necessary work calls, private messages, mentions and meetings | Maybe stay home | Not necessary for accessibility |
| Focused work | Close and selected urgent channels | Mentions/Urgent Messages if needed; the rest is packaged | Substantive work area |
| Call me | Minimum distractions | Meeting; other banners muted | Demonstration and materials without pop-up messages |
| Personal time | Personal contacts; work exceptions by arrangement only | Work muted | At will |

Focus doesn't know by itself which device is more convenient right now.Apple knows how to sync Focus between devices, but we need different rules, so **Share Across Devices to turn off**. It doesn't turn off the synchronization of calendars, notes or files. [Apple: Focus in iOS 27](https://support.apple.com/en-ae/guide/iphone/iphd6288a67f/27/ios/27).

### 6.2. iPhone profiles

**"At the table.".** Only unnecessary entertainment, news and other distractions are silenced. Gmail, Teams, Chat, calendar and TickTick, whose signals are needed on Garmin, are not included in the list of jammed applications. Home Focus is optional: if everything is convenient without it, it is enough to remove unnecessary sounds / banners after checking the delivery on the watch. Voiceless mode of the phone and suppression of delivery via Focus are different settings.

**"Outside the house.".** The easiest option is to turn off the home Focus. If you want a separate profile, allow work applications, personal communications, calendar, maps. Don't give them a Scheduled Summary.

**"Personal/Sleep.".** Leave loved ones, alarm clocks and real emergency exceptions, set availability at night by arrangement, not automatically for all chat rooms.

Start by manually switching to Control Center. Then do Shortcuts: "Get to work" turns on the home Focus, "Get out" turns it off. In both states, the necessary work notifications must reach the iPhone and Garmin. "Personal / Sleep" can intentionally mute this route.

### 6.3. iPad profiles

**"Communication.".** Allow Teams, the selected Google Chat client, calendar, TickTick and personal important messages. The watch gives a tactile signal, the tablet gives a convenient response screen. Remove the iPad sound only after checking; when the watch is charged or removed, the tablet / phone remains a reserve.

**"Call me.".** Leave the appointment app and the emergency exceptions you need, manually turn it on before you log in, and don't rely on opening the app always being the start of the call.

**"Not working.".** Work notifications are muted, saving the selected personal features of the tablet.

### 6.4. Settings of the applications themselves

- **Teams on iPad:** disable "Block notifications when active on desktop" if the tablet is the main message terminal, otherwise a working PC client can suppress the desired mobile notifications, incoming calls have separate behavior; check them, too. [Microsoft: Mobile Notifications](https://support.microsoft.com/en-us/teams/notifications-settings/troubleshoot-notifications-in-microsoft-teams-mobile-apps).
- **Teams on PC:** Remove the sounds and banners of messages if they duplicate the iPad, do not turn off all communication in the application if you need it to demonstrate the screen.
- **Google Chat:** For noisy spaces — mentions; direct messages and important workspaces — notifications. If Chat is available both inside Gmail and in a separate application, choose one push source.
- **Mail:** Save the user-friendly Gmail signals on Garmin. If there are too many, narrow down the categories inside Gmail; don't turn off the entire iPhone delivery; after filtering, check the actual work email.
- **Calendar:** Check Google Calendar/Apple Calendar/Outlook/Teams/TickTick; keep TickTick task reminders separate.
- **Scheduled Summary:** Only for non-urgent content; not for appointments, selected work emails and TickTick reminders that must reach Garmin on time.
- **Quiet hours:** Teams/Outlook can synchronize quiet hours between mobile apps of the same account. [Microsoft: Quiet time](https://support.microsoft.com/en-us/teams/platform/quiet-time-in-microsoft-teams-for-mobile-devices).

Push doesn't require you to keep all apps open at all times. Don't swipe work apps forcibly after every use, and don't consider turning off Background App Refresh guaranteed harmless "optimization." If you lose the notification, first check Focus, app settings, and organizational policies.

### 6.5. Garmin Venu 3 - working signals on the wrist

This is a user-tested part of the setup: Save the pairing with the iPhone; connect the watch to the iPad is not required; on the iPhone, check the resolution of Share System Notifications for the watch in Bluetooth, and on the right applications, Allow Notifications and other devices **Notification Center**. Start with the preview **When Unlocked**, Do not disclose the content of all working messages on a locked screen without the need. [Garmin: the choice of notifications iPhone](https://support.garmin.com/en-SG/?faq=TLeDN92ZU0AgN4df6HakwA).

Venu 3 to check out **Settings → Notifications & Alerts → Smart Notifications → General Use**; Separate exercise and sleep settings, check for vibration and privacy. [Garmin: Smart Notifications Venu 3](https://www8.garmin.com/manuals/webhelp/GUID-9CC4A873-E034-4A06-B2E0-636DCFE760EE/EN-GB/GUID-8C09610D-27F6-40DC-8304-8FB56430DEB4.html).

The choice of applications for iPhone and Android differs: do not search for an Android switch list in Garmin Connect for iOS. Do not turn off the Notification Center from Gmail / Teams to reduce duplicates - you can lose the signal on the watch. [Garmin: Notification management](https://www8.garmin.com/manuals/webhelp/GUID-9CC4A873-E034-4A06-B2E0-636DCFE760EE/EN-GB/GUID-5A95D297-7177-4745-ADAF-AC4855E0B7FA.html).

For the test, get a new Gmail message, a Teams message and a TickTick reminder when the iPhone is locked, then repeat from Focus "At the table." During the meeting, the clock can be temporarily translated to "Do Not Disturb" if the vibrations interfere. The clock signal does not replace the audio of the meeting and does not confirm the message automatically; respond more conveniently to the iPad. Here, TickTick on Garmin means a notification from the iPhone, rather than the promise of a separate application or tasks from the clock.

## 7. Work accounts, calendar and tasks

### 7.1. applications

Install only the right set: Teams, Gmail, Google Chat, Google Calendar, Meet, Drive; Outlook/OneDrive – if they are actually used by an organization. Teams by itself does not mean that you need to start a parallel Outlook calendar for all Google events.

An organization may require an Authenticator, Company Portal, or application management, go through its regular connection, read before registering a personal device whether the entire device is managed or only work data, if the policy prohibits export, do not transfer work documents to your personal iCloud, LocalSend, or home server.

### 7.2. Where what's stored

| Essence | Main site | How to use it on iPad |
|---|---|---|
| Google Workspace Meetings | Original Google Calendar | Meet's schedule and opening |
| Microsoft 365 Meetings | Source Exchange/Outlook Calendar | Viewing and Entry to Teams |
| Project objectives | Employer tracker; for personal projects – selected personal tracker | List of current tasks and quick links |
| Personal Affairs, Training, Small Personal Projects | TickTick Premium | "Today", calendar of the day, widget and quick input |
| Working papers | Enterprise Drive/OneDrive/Other Authorized Storage | Reading, matching, offline files as needed |
| Quick personal actions/ideas | Built-in "In" TickTick | Later, assign a list and the next step; leave long notes in the app |

Google Calendar can be selected as the main working review if most meetings are there. If there are many meetings in Microsoft 365, you can find a single review client that supports both accounts and is authorized by the organization. **Do not copy meetings manually between calendars:** Updates, cancellations and responses to the organizer are lost.

Use TickTick under the same account on the iPhone, iPad and home Windows/web, check the availability of the already paid Premium. Do not buy a subscription again.

### 7.3. TickTick Premium: Minimum Structure

- Built-in **"Incoming"** — a quick phone grab.
- Lists **"Personal and life"**, **"Development"**, **"Personal projects"** — to start with these three.
- **"Today."** — 1 to 3 big results and necessary small things. Don't set a deadline for all ideas.
- In the Premium calendar, set aside time for specific actions, such as “Self-solve the Java problem, then test it.”.
- Repeats are for real, regular tasks only. Notifications are for time-bound tasks; the rest is enough to see on the list. This is especially important when reminders come to Garmin.
- On the iPad - TickTick widget "Today", on the iPhone - quick input to "Inbox", on the host - client or TickTick tab.

External calendars to connect **necessarily**. To start with, Google/Outlook reminds you of meetings, TickTick reminds you of tasks. If you want a single review, choose one way to connect a calendar, do not add it simultaneously as a Local Calendar and through an account/URL. Local calendars are available on iOS/iPadOS, but setting them does not automatically create the same overview in Windows. [TickTick: Subscriptions](https://help.ticktick.com/articles/7055781614550253568), [local calendar](https://help.ticktick.com/articles/7209482814528421888).

URL subscription and Google two-way integration are different mechanisms. Google's two-way sync is possible, but it doesn't need to be enabled: first check the reading of events and no duplicates, and test the two-way record only on a separate personal calendar; connect the working calendar to the personal TickTick only if the organization allows it; secret ICS-URL is not published. [TickTick: Google two-way sync](https://ticktick.com/public/changelog/en.html).

Initial reminders of the meeting: 10 minutes on the iPad; on the iPhone, leave a reserve before an important meeting; for everyday events, remove unnecessary repetitions after a week of observation; in calendar names and colors, divide "Work", "Personal", "Study".

### 7.4. Planning ritual

- In the morning: watch meetings, select 1-3 results of the day, check the charge of the AirPods.
- If you have an idea: write to one Inbox, do not send yourself to three messengers.
- After the meeting: decisions and actions immediately in the appropriate tracker; calendar stores time, tracker - execution.
- In the evening: disassemble Inbox, watch the first event tomorrow, turn on personal mode.

## 8. Calls: specific scenarios

### 8.1. Normal meeting without showing the code

1. AirPods connected to iPad; volume checked and Media Assist.
2. On the iPad, Focus "Call" is enabled.
3. Open Teams/Meet, check the selected audio output and microphone.
4. Enable English subtitles and a comfortable camera.
5. Use the PC as usual, without a second audio connection to the meeting.

### 8.2. Teams: iPad for sound, PC for demo

1. Enter a meeting on iPad with AirPods.
2. Open the same meeting on PC and choose to add a device / **Add this device**, If proposed, transfer to another device will change the original scheme.
3. PC to select entry **audioless**. One microphone off is not enough if the speakers are still reproducing the encounter.
4. Check that the sound and microphone remain on the iPad. On the second device, the camera is turned off by default; use one camera as needed.
5. With a PC, demonstrate a specific IDE/browser window; make sure that personal chats and secrets do not fall into the selected area.
6. Upon completion, exit from both devices unless the client has completed the second connection automatically.

Microsoft supports adding a second device to the call, and the specific buttons and features depend on the client and the type of meeting. [Microsoft: Second Device](https://support.microsoft.com/en-us/teams/calls-devices/join-a-microsoft-teams-call-on-a-second-device).

### 8.3. Google Meet: iPad + Companion mode on PC

1. On the iPad, enter the usual way: AirPods, microphone, camera.
2. On PC, open the same meeting → Other joining options **Use Companion mode**.
3. From the PC, show the screen, read the chat and materials. Check which panels are displayed in a particular meeting; if necessary, have a normal PC connection without audio.
4. In this scenario, the Companion mode is required **PC**; You don’t need to turn your iPad into a companion device.

Companion mode is created for the second screen without acoustic feedback and supports demonstration from a computer. [Google: Companion mode](https://support.google.com/meet/answer/11295507?hl=en).

### 8.4. If the connection or application fails

| Problem | Action |
|---|---|
| Lost sound | Check the output device and volume on the iPad, then connect AirPods |
| There was an echo | Turn off the entire audio of the second device, not just its microphone |
| The interviewee doesn't hear you well | Check your chosen microphone, compare Standard/Voice Isolation, assess noise and network |
| The iPad is dead/frozen | Switch to iPhone with AirPods, then close the old connection |
| Home Internet's gone | iPhone via cellular network; or hotspot for iPad |
| AirPods are dead | Sony/Other Available Headset + Subtitles; Know the Switching Route in advance |
| We need a long, complex demonstration | Leave the iPad as an audio terminal, the PC as a full member without audio |

## 9. Sony WH-1000XM6

Keep Sony the main comfort headset for the PC, AirPods for meetings with working personal correction, not to consider Sony's usual EQ the equivalent of the AirPods hearing profile.

- In Sony Sound Connect, update the firmware and check the convenient settings.
- Multipoint PC + iPhone / iPad is possible, but enter it only if necessary: a call on the second device can change the playback. Multipoint is not the simultaneous mixing of two audio streams.
- Turn off Speak-to-Chat if it interferes with speaking code, reading aloud, or talking while working.
- If automatic noise reduction modes are distracting, choose a stable mode at the table.
- Before using Sony as a backup headset, conduct a real call with the chosen microphone.The quality of the music does not show the quality of two-way Bluetooth communication.

Sony sources: [Multipoint](https://helpguide.sony.net/mdr/2984/v1/en/contents/TP1001863603.html), [Speak-to-Chat](https://helpguide.sony.net/mdr/2984/v1/en/contents/TP1001858904.html).

## 10. Device bundles

### 10.1. iPhone ↔ iPad

One Apple Account, Wi-Fi/Bluetooth, and Handoff provide a useful basis for continuing supported activities and a common buffer of exchange between Apple devices. Personal data is synchronized through separately selected iCloud services. Check one simple route: copy a link to an iPhone → paste on an iPad. Working applications can restrict copying by organization policies. [Apple: Continuity](https://support.apple.com/guide/ipad/intro-to-continuity-ipad1ddf3831/ipados).

AirDrop can be used for one-time files, iCloud can be used for personal data, Hotspot can be used to connect iPads to the Internet outside the home, and iPhone calls to iPads can only be turned on if regular phone calls have to come to the tablet, otherwise it's another source of duplicates.

### 10.2. LocalSend: Fast files and links

**I recommend it first.** Install on Windows, iPhone and iPad; Fedora only if you want this route. Suitable for personal screenshots, PDF and links between different OS over the local network.

On the iPhone/iPad, allow access to the local network and open the app for the duration of the transfer. Don't count on constant background reception. If the devices can't see each other, check the shared network, guest isolation and firewall. Leave a confirmation of reception. [LocalSend: Official website](https://localsend.org/).

### 10.3. iCloud for Windows

Connect only the right modules: for example, personal photos or iCloud Drive; Passwords — if you choose Apple Passwords. This does not require you to move the working Drive to iCloud. First check the amount of data that will start to sync on the PC. [Apple: iCloud for Windows](https://support.apple.com/en-gb/guide/icloud-windows/icwee190673a/icloud).

### 10.4. Phone Link/Contact with the Phone

Optional for regular iPhone calls, messages and notifications on Windows: You need the right Bluetooth; iPhone features are different from Android, **The iPad is not connected in this way**. Don't expect full control of the screen and all of the phone's apps. [Microsoft: Requirements for Phone Link](https://support.microsoft.com/en-us/windows/apps/phonelink/phone-link-requirements-and-setup), [Microsoft Link to Windows: Application description](https://apps.apple.com/sn/app/link-to-windows/id6443686328?platform=ipad).

In your scheme, the value is limited: returning all notifications to the PC is against the idea of putting them on the tablet. If you include them, leave only those categories that actually help.

### 10.5. Shared mouse and keyboard

Apple Universal Control is a bundle **Mac + iPad**, Sidecar also refers to Macs. do not plan them for the current PC. [Apple: Universal Control](https://support.apple.com/en-au/102459).

The main circuit: Razer Basilisk V3 Pro + Keychron (later NuPhy) on PC; Logitech Pebble Mouse 2 + Asus KW100 on iPad. This allows you to respond on a tablet without switching input devices. Manually switching a supported multi-channel keyboard remains optional. Smoothly moving the cursor across the screen boundary and Bluetooth hardware switching are different things. The current KVM scheme does not require.

### 10.6. iPad as an additional monitor

Low priority: the PC already has three monitors. The tablet is more useful as an independent communication device that continues to work when the PC is restarted. The additional display programs make sense to explore later for a specific scenario, such as a trip; they are not needed to implement this plan.

## 11. Remote access to PC and Fedora

### 11.1. Preferred architecture

**iPhone / iPad → private VPN network → home PC or Fedora.** For example, Tailscale, if you don't already have a configured and suitable solution, this is an offer; the current performance of the VPN and the server has not been tested here.

Access only to the right devices/services. Don't throw RDP, SSH and administrative panels directly into the Internet. Check compatibility with a corporate VPN: multiple VPN profiles on iOS can compete, and operating rules can restrict access.

Tailscale supports VPN On Demand on iOS. Start with a manual connection, check it over a cellular network, then automate. Conventional access to home resources does not require routing the entire Internet through a home exit node. [Tailscale: VPN On Demand](https://tailscale.com/docs/features/client/ios-vpn-on-demand).

### 11.2. Windows with iPad

The Windows App on the iPad is good for connecting to the Remote PC; the Windows edition on the host PC must support the RDP host role, usually Pro/Enterprise, not Home. It's desktop access, not automatically turning the iPad into a fourth monitor. RDP can lock the local console and change the geometry of the session - check in a quiet session. [Microsoft: Windows App](https://learn.microsoft.com/en-us/windows-app/get-started-connect-devices-desktops-apps), [Remote Desktop](https://support.microsoft.com/en-us/windows/experience/connectivity-networking/how-to-use-remote-desktop).

To read logs, fix a little bit or check the process of an iPad with a keyboard is enough. For long work with three monitors and a bad network, comfort will be limited. Do not build the main route of calls through a remote desktop: Teams / Meet run locally on the iPad.

### 11.3. Fedora with iPad/iPhone

- Web-panels of personal services - through the browser and VPN; add clear bookmarks.
- SSH - through a client with key support; choose by convenience and key storage policy, without the mandatory subscription for the sake of rare access.
- Long server processes run in a managed environment, such as systemd/tmux for the intended purpose: folding the iPad application and breaking the SSH should not destroy work.
- For a mobile device, select a separate revocable SSH key, do not copy the main private key via the messenger.
- Server access check with Wi-Fi turned off on iPhone: the test inside the home network does not prove availability on the outside.

The Fedora laptop and the WSL environment of the main PC are different nodes. The settings of one environment are not automatically transferred to the other.

### 11.4. A trip with a server laptop

If you pick up a Fedora laptop, your home services will go with it. Before you go, decide what services should remain available at home, what can be stopped, and what requires another permanently switched on node, open/close the lid and sleep check in advance, do not change the power policy experiment during important work.

Plan on the eve of the trip: up-to-date backup, available keys and MFA, hotspot/VPN check, charging, necessary offline documents. If access to the PC is necessary, check its power and recovery after the Internet break; VPN alone will not wake the computer turned off.

## 12. Additional Thoughts on Photography

1. **The top monitor is for rare glances.** Agents, progress and statuses are appropriate; long readings of the dialogue should be temporarily transferred to the center screen.
2. **The side screen with documentation is worth a little to unfold to yourself.** For long reading, move the desired page to the center; do not keep your neck constantly turned.
3. **The iPad needs two things:** It's low on the side for the day panel and higher on the center for the camera, which is what I'd check out before buying accessories.
4. **Text is more important than number of windows.** If you have to lean to the iPad for chats, zoom in/close it up instead of placing another column.
5. **Window on left:** Check the glare at different times of the day, the brightness of the screens and the camera's illumination. The curtain is already there, which is a convenient regulator of light.
6. **The system unit next to the iPad:** In a control call, ask to rate the background of the fans and prints. Quiet switches will help with mechanical noise, but will not replace the choice of microphone and the correct position.
7. **Charging area:** One available iPad cable and the permanent seat of the AirPods case must be checked with a single glance before meeting.
8. **The backup is more important than the fourth screen:** Once a month, check your phone on your mobile network, and when the power fails, the phone remains an independent channel.
9. **Do not create three task centers.** Devices can show a single list in different ways; three copies of the list quickly diverge.
10. **The independence of the iPad from the PC is a strong point.** Building, playing, updating the driver, or restarting Windows should not interrupt the meeting.

## 13. Implementing procedures

### First: one quiet evening

- [ ] iOS/iPadOS 27 is already installed; check backup, Find My and backup login options.
- [ ] Save working Media Assist settings; check AirPods selection on iPad.
- [ ] Set up English subtitles for Teams/Meet.
- [ ] Make one short call in real-world applications.
- [ ] Check iPad + PC: Demonstrate screen without echo.
- [ ] Turn off Focus synchronization, set the minimum “At the table” and “Call”.
- [ ] Check Gmail/Teams/TickTick on Garmin with your home Focus; work apps on your iPhone do not jam.
- [ ] Make sure Teams on iPad doesn’t suppress messages because of an active PC.
- [ ] Enable the 80% limit of the iPad, choose the convenient limit of the iPhone.

### Then: within a week

- [ ] Put Dock and home screens in order.
- [ ] Remove calendar, email and Google Chat duplicates.
- [ ] Configure the keyboard/mouse and convenient text size on the iPad.
- [ ] Try two positions of the scheduling tablet and the camera.
- [ ] Set up LocalSend, transfer a personal PDF and link in both directions.
- [ ] Check hotspot and switch to iPhone.
- [ ] Check the single TickTick Premium account, Inbox, Today widget and calendar/tracker boundaries.

### Later, if required

- [ ] VPN + access to Fedora from the mobile network.
- [ ] Windows App on iPad and trial RDP session.
- [ ] Automate Focus after a week of manual use.
- [ ] Phone Link, Sony multipoint, general input - only if a specific uncomfortable operation is detected.

## 14. Verification of the result

| Verification | Criteria for success |
|---|---|
| Working message at home | Garmin gives a signal through the iPhone, on the iPad is easy to read / answer; PC does not create a cascade of banners |
| TickTick reminder | Created on a host, visible on an iPad/iPhone; when a reminder is assigned, the signal comes to Garmin |
| Same message outside the home | Coming to iPhone after leaving home Focus |
| Teams incoming call | Visible on the right device even when Teams is open on PC |
| Next meeting | You can see the link and the right time; there are no unnecessary duplicates of reminders |
| English speech | Media Assist remains active; comfortable volume and readable subtitles |
| IDE demonstration | The interviewer sees the desired window, no echo, the sound remains on the iPad |
| An incoming call to an iPhone during a meeting | Audio behavior is understandable and acceptable; AirPods don't unexpectedly change route |
| Exit outside | iPhone is back main channel, AirPods are easy to switch |
| Wi-Fi failure | The meeting continues via iPhone or hotspot |
| Remote access | Home resource opens via cellular network without public RDP/SSH |
| Loss of the phone | There is an independent way to restore Apple/Google/Microsoft access |

To compare sound, use the same short snippet of English speech and about the same comfortable volume: first evaluate legibility without subtitles, then with them. Write down how many times you have to ask and how tired it is 20-30 minutes of conversation. The louder version is not necessarily more legible.

## 15. What to clarify on the next pass

iOS/iPadOS 27, TickTick Premium, and Garmin Venu 3’s working notifications via iPhone are already known. The list of working apps; Apple Account region; Wi-Fi or Cellular for iPad; Windows editorial; password manager; corporate limitations of MDM/VPN and calendar integrations; the connection characteristics of the new keyboard are useful for fine-tuning. These unknowns do not interfere with the main scenario.
