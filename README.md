![Alice](Pictures/alice-banner.png)

# Alice

A voice assistant for Windows. Say **"Hey Alice"**, ask something, and she answers out loud from the corner of your screen. She thinks with **Claude, Gemini or GPT**, whichever you choose, using **your own API key**.

**Website:** [prozila2912.github.io/Alice](https://prozila2912.github.io/Alice/), with the story of how and why she was made.

**Discord:** [join the Ask Alice server](https://discord.gg/mvUDVnEuMp) for help, ideas and news.

![The dashboard](docs/dashboard.png)

> This is a hobby project. It is not made, checked or supported by Anthropic, Google, OpenAI, ElevenLabs, Discord or Microsoft.

## What she can do

- **Answer questions**, and look things up on the web when needed (with Claude or GPT)
- **Apps:** open and close them, bring one to the front, keep it on top, move it to another monitor
- **Web:** open sites, search Google or YouTube, go to a tab you already have open in Firefox
- **Music and sound:** play, pause, skip, volume, switch between headphones and speakers
- **Timers and reminders:** "set a timer for 10 minutes", "remind me tomorrow at 5 to call my mum". She speaks up when they're due, even with her microphone off, as long as she is running
- **Discord:** open a friend's chat and type your message, or change your own status. She never presses send
- **Dashboard** with your chats and all settings. Press F11 for full screen
- **Android app** that talks to your PC over your home Wi-Fi
- Cut her off in the middle of a sentence by saying "Alice"

She can't delete files, change passwords, buy things or run commands.

> **Reminder:** if you click **Microphone off**, her microphone is off, so she won't hear "Hey Alice". Click **Microphone on** or **Talk to Alice** when you want her back.

## Her settings

Pick her voice, speed and personality, and connect your own keys. Everything is on one page in the dashboard, and changes save by themselves.

![Voice settings](docs/settings-voice.png)

![The API keys page, where you add your own keys](docs/settings-keys.png)

## What you need

- Windows 10 or 11 with English speech recognition, and a microphone
- An API key for **one** of these: [Claude](https://platform.claude.com/settings/keys), [Gemini](https://aistudio.google.com/apikey) or [GPT](https://platform.openai.com/settings/organization/api-keys). You pay that company for what you use, so **set a spending limit there**
- Optional: **your own ElevenLabs API key**, for nicer voices and better hearing. Without one she uses the voices and hearing built into Windows

## Choose who she thinks with

| | Looks things up online | Good to know |
| --- | --- | --- |
| **Claude** | Yes | The one Alice was made and used with every day |
| **GPT** | Yes | New here. Names the websites an answer came from |
| **Gemini** | No, but she can open a search for you | New here. Google's terms ask you to be 18 or older |

You need a key for the one you choose, and you can switch at any time under **Alice Dashboard > Settings > API keys**. GPT and Gemini have only been tested with pretend keys so far, so please [say so](../../issues) if something doesn't work.

## Get your Claude API key

This is separate from a Claude subscription: you add a little credit and pay for what you use.

1. Go to the [Claude Console](https://platform.claude.com) and sign in or make an account.
2. Open **Billing** and add a small amount of credit. Leave **auto-reload** off, so it can never take more by itself.
3. Look for the **spending limit** in the settings and set one you are happy with.
4. Open [API keys](https://platform.claude.com/settings/keys), press **Create Key**, name it "Alice" and copy it. It is shown only once.
5. Paste it into the installer, or later into **Alice Dashboard > Settings > API keys**. She checks it and says whether it works.

If a key ever gets out, delete it on the same page and make a new one.

## Or a GPT API key

This is separate from a ChatGPT subscription.

1. Go to the [OpenAI Platform](https://platform.openai.com) and sign in or make an account.
2. Open [Billing](https://platform.openai.com/settings/organization/billing) and add a small amount of credit. Leave automatic top-ups off.
3. Open [API keys](https://platform.openai.com/settings/organization/api-keys), create a key named "Alice" and copy it.
4. In Alice, choose **GPT** and paste it.

## Or a Gemini API key

1. Go to [Google AI Studio](https://aistudio.google.com/apikey) and sign in.
2. Create an API key and copy it.
3. In Alice, choose **Gemini** and paste it.

Read [Google's terms](https://ai.google.dev/gemini-api/terms) first. You must be 18 or older. On the free plan Google may use what you ask to improve its products. For apps used in the EEA, Switzerland or the UK, the terms ask for the paid plan, so switch billing on there.

## Install

1. Download **Alice.zip** from the [Releases](../../releases) page.
2. Right-click it and choose **Extract All**.
3. Open the new folder and double-click **Install Alice**.
4. Choose Claude, Gemini or GPT, paste your key and press **Install**.

It needs no administrator rights and downloads nothing. Alice goes into a folder called `Alice` in your user folder.

Windows may warn you, because these are scripts from the internet that nobody has paid to sign. All the code is here for you to read first. If Smart App Control blocks it, please don't turn that protection off just for this.

## Nicer voices with ElevenLabs (optional)

You need your own ElevenLabs account and API key. None is included, and the free plan is enough to try it.

1. Make a free account on [ElevenLabs](https://elevenlabs.io).
2. Open [API keys](https://elevenlabs.io/app/developers/api-keys) and create a key named "Alice". Allow it to use **Text to Speech**, **Voices (read)** and **Speech to Text**, and leave the rest off.
3. Copy the key.
4. In Alice, open **Alice Dashboard > Settings > API keys**, paste the key under **ElevenLabs key** and press **Connect** there.
5. Pick a voice under **Settings > Voice** and press **Hear it**.
6. For better hearing, switch on **Use ElevenLabs to understand me** under **Settings > Hearing**.

If the free allowance runs out, she goes back to the Windows voices by herself.

Never share your keys or post them in an issue here.

## The phone app (optional)

1. On the PC, open **Alice Dashboard > Settings > Phone**, allow the connection and make a code.
2. Copy `Alice.apk` from the `Alice\Phone app` folder to your Android phone (Android 10 or newer) and install it.
3. Type the code into the app.

## Use her away from home with Tailscale (optional)

[Tailscale](https://tailscale.com) makes a private connection between your own devices. With it, the Alice app reaches your PC from anywhere, without opening your PC to the internet. Its personal plan is free. What you ask her still costs the same.

Set up the phone app at home first. Then:

1. **On the PC:** install Tailscale from [tailscale.com/download](https://tailscale.com/download) and sign in.
2. **On the phone:** install Tailscale from the Play Store, sign in with **the same account** and switch it on.
3. **Restart Alice on the PC.** Then, still on your home Wi-Fi, ask her something in the phone app. This is when the app learns where your PC is on Tailscale.
4. **Test it:** switch the phone's Wi-Fi off, leave Tailscale on, and ask "Open the calculator on my PC".

Before you go out:

- Leave the PC on with Alice running. In Windows, set **Settings > System > Power** so it doesn't go to sleep while plugged in.
- Keep Tailscale switched on on the phone.
- If your PC is off, the app can still answer and control the phone, but only if you put a Claude key in the app under **Options**. That part works with Claude only.

If it doesn't connect, check that both devices show as connected in Tailscale, then repeat step 3 at home. Don't forward ports on your router for this. You don't need to, and it's less safe.

## Your privacy

- Waiting for "Hey Alice" happens on your PC. That sound is not saved or sent anywhere.
- Your question goes to Anthropic, Google or OpenAI, whichever you chose, with the names of your apps, your sound outputs and the current song.
- With an ElevenLabs key, the recording of your question and the text of her answers go to ElevenLabs. If you use Windows' online speech recognition, your question goes to Microsoft.
- Keys are stored encrypted for your Windows account. Chats are only kept if you switch that on, as plain text on your PC.

You can tell her about yourself in `Alice\Settings and chats\about.txt`. Make that file in Notepad and write a few lines.

## Remove her

Choose **Uninstall Alice** in the Start menu. Then delete your keys on the websites you got them from if you don't need it any more.

## Questions or problems

Open an [issue](../../issues), write to ask.alice.app.help@gmail.com, or ask in the [Ask Alice Discord server](https://discord.gg/mvUDVnEuMp). Never send your keys.

## For developers

Everything is Windows PowerShell 5.1 with WPF, plus a little Node.js for the phone link and plain Java for the Android app.

| Part | What it does |
| --- | --- |
| `Program/Alice.ps1` | The pop-up: hearing, speaking and the fixed list of things she may do |
| `Program/Ask-AI.ps1` | Sends one question to Claude, Gemini or GPT |
| `Program/AliceDashboard.ps1`, `AliceSettings.ps1` | The dashboard and its settings |
| `Phone app/link.js` | The PC's side of the encrypted Wi-Fi link |
| `phone-app-source` | The Android app |

The ready-made phone app, its speech files and `node.exe` are only in the release zip.

Built together with Claude. Licensed under the [MIT License](LICENSE.txt). Other people's parts are listed in [THIRD-PARTY.txt](THIRD-PARTY.txt).
