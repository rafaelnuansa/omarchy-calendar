# Calendar Dashboard

An Omarchy bar clock that opens a tabbed dashboard. It is derived from the built-in `omarchy.clock` and replaces it.

![Preview](preview.png)

- **Calendar** with recent notifications
- **Media** player with lyrics
- **Notes** and reminders with a time picker and icons
- **Weather** and **Wallpaper** tabs
- Tabs can be reordered or hidden in the settings dialog

The interface text is in Indonesian.

## Install

    omarchy plugin add https://github.com/rafaelnuansa/omarchy-calendar.git --enable

## Remove

    omarchy plugin remove rafael.clock

Notes are kept in `~/.local/state/omarchy/clock-reminders.json`. Delete that file to remove them.

## Dependencies

Omarchy 4.6+, `curl`, `jq`. The Gabarito font is used when installed; otherwise the system fallback.

## Network

- Media tab: sends the playing track's title and artist to [lrclib.net](https://lrclib.net) to fetch lyrics.
- Weather tab: sends your Omarchy weather location to [wttr.in](https://wttr.in).

Nothing is requested until the tab is opened.

## Test

    node test.js
