# Security

Memizer keeps people's files, and on request deletes the originals from
their gallery, so problems here are taken seriously.

## Reporting a vulnerability

Please do not open a public issue. Write to **cvignesh404@gmail.com** with
what you found and how to reproduce it. You will get a reply as soon as
possible, and credit in the release notes if you want it.

## Supported versions

Only the latest release receives fixes. *Check for updates* in Settings
shows whether you have it.

## Worth knowing

- The vault lives in the app's private storage. It is not encrypted beyond
  what Android does for app data, and a backup zip is not encrypted at all:
  keep backups somewhere you trust.
- A backup being restored and the update feed are both treated as untrusted
  input: file names from a backup are checked before use, and an update is
  only offered from an `https` address. So is media shared from other apps.
- Sticker packs are the one thing other apps can read, and only apps holding
  WhatsApp's sticker permission.
