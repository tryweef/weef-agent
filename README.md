# Weef for Claude

Weef is a Windows app that records your match, finds the moments that matter, and lets you edit and export the video. This plugin connects Claude Code to the Weef you already have open, so you can ask for an edit in plain words and watch it happen on the Weef timeline.

- Find the best moments of your last session and turn them into clips
- Build a vertical edit with titles, music and sounds on the beat, then export it
- Work through the comments you left on the timeline, one by one
- Check an edit with a contact sheet before you export

## What you need

- Windows 10 or 11
- Weef installed and open, with an active trial or subscription: https://weef.gg
- Claude Code (terminal, IDE extension, or the Code tab of the desktop app)

The Weef server is local and runs only in Claude Code on Windows; it does not load in the plain chat of claude.ai.

## Install

In Claude Code, version 2.1.275 or later:

```
/plugin install weef --marketplace tryweef/weef-agent
```

Then open Weef and ask Claude for an edit.

The first time Claude connects, Weef asks if you want to edit together. You decide what Claude can do in Weef, under Settings › Connections, and you can change it anytime.

## How it connects

Weef Agent is a small program that ships inside the Weef app (`WeefAgent.exe`). It talks to the open Weef through a local pipe on your PC: there is no web address, no account to link and no token to paste. This plugin adds one short batch file, `scripts/weef-agent.cmd`, that Claude Code runs to start it. It needs nothing but Windows itself: no Node.js, no PowerShell script and no download.

1. It looks for the Weef installation, first in the install location recorded in the Windows registry (read with the built-in `reg query`), then in `%LOCALAPPDATA%\Programs\Weef`, then in `%ProgramFiles%\Weef`.
2. It starts `resources\WeefAgent.exe` from there and hands it Claude's input and output untouched.
3. If Weef is not installed, it prints one short message saying where to get Weef (https://weef.gg) and stops. Nothing else.

The file does not download, install or write anything, does not open Weef, and makes no network calls. It changes no setting of your PC.

## What data it uses

Everything runs on your PC. The plugin stores nothing. Weef keeps your projects and a local activity log with no content (which tool ran and when).

What Claude can read depends on the permissions you set in Weef: proposed clips and moments, the timeline, comments you left, a transcript, frames or video of a recorded session, and what the Weef window shows. Frames, transcripts and screen captures are shared with Claude only for a task you allow, and then they are processed under your Claude account's terms.

Weef's privacy policy: https://weef.gg/privacy. Terms: https://weef.gg/terms.

## Troubleshooting

- "Weef is not installed" (the `weef` server shows as not connected in `/mcp`, with that message): install Weef from https://weef.gg, open it, then restart Claude Code or run `/mcp` and reconnect.
- "Weef is not open": open Weef. Weef Agent connects by itself when Weef is running.
- Weef works with one assistant at a time. If you connected Claude to Weef by hand before, remove that entry so two copies do not compete (`claude mcp remove weef`).

## Support

support@weef.gg for help, security@weef.gg for security reports.

## License

The files of this plugin (manifest, script, skill and documentation) are under the MIT License, in `LICENSE`. The license does not cover the Weef app, which has its own terms, nor the Weef name and logo.
