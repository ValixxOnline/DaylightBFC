# Daylight BFC

Better Forever Chat's formatting in the Daylight chat.

![Daylight BFC](Screenshots/banner.png)

![General](Screenshots/chat.png)

Daylight keeps its channel names and the other short tags. Better Forever Chat still supplies the icons, the names, the colours, and the copy links. A line it filters is taken out of the Daylight chat as well. The names in these shots are blurred.

The bridge runs while the chat style is Daylight. Classic already shows the rewritten lines on the game's own chat windows.

## Requirements

- [Daylight UI](https://www.curseforge.com/wow/addons/daylightui)
- Better Forever Chat
- Daylight UI Chat, for the Daylight chat style

WoW: Forever, interface `16001`.

## Install

1. Install Daylight UI, Daylight UI Chat, and Better Forever Chat.
2. Copy the `DaylightBFC` folder into `Interface/AddOns`.
3. Enable **Daylight BFC** at the character select screen.
4. `/reload`.

`/dui` opens Daylight UI's options. From API 1.30, open **BFC Bridge** in that addon's own section under Plugins. On API 1.29 it sits under **Valixx's**.

Lines already on screen keep the tag they had. New lines use Daylight's short tag.

## Chat

| Setting | What it does |
| --- | --- |
| Show Better Forever Chat in the Daylight chat | Puts the rewritten line into the Daylight chat. Off, Daylight keeps the line it copied as the message arrived. |
| Better Forever Chat | Opens Better Forever Chat's own settings. |
| Search | Opens Better Forever Chat's search. The magnifier in the chat header does the same while the chat style is Daylight. |
| Catch up | Opens the whispers, mentions, and alerts Better Forever Chat kept this session. |

Leave Better Forever Chat's input-bar position off. On, it moves the typing box.

## Channel tags

Short tags stay on Daylight's Messages page. With **Short tags** on and **Keep channel numbers** off, General is `[G]`, Trade is `[T]`, LocalDefense is `[LD]`, and the rest follow the letters on that page.

The level in front of a name, such as `[60]`, is the character's level. It is not a second channel tag.

Whisper tiles keep the message as it was sent.

## Slash

`/valixx` opens the welcome window: which of these plugins are installed, their versions, settings, and links. `/valixx news` opens What's new. The switches are on the BFC Bridge page. Better Forever Chat keeps `/bfc`.

## Deutsch

Daylight BFC zeigt Better Forever Chats Formatierung im Chat von Daylight UI. Die Kanalnamen und die übrigen Kurztags bleiben so, wie Daylight sie setzt. General ist dann `[G]`, nicht `[1. Gen]`. Icons, Namen, Farben und Kopierlinks kommen von Better Forever Chat. Eine Zeile, die Better Forever Chat filtert, verschwindet auch im Daylight-Chat. Im Screenshot sind die Namen verwischt.

Ab API 1.30 liegen die Optionen in den Daylight-UI-Einstellungen unter **BFC Bridge**, in der eigenen Sektion unter Plugins. Auf API 1.29 liegen sie unter **Valixx's**, Seite **BFC Bridge**. Die Lupe in der Kopfzeile öffnet die Suche, solange der Chat-Stil Daylight ist. Die Positionsoption der Eingabeleiste von Better Forever Chat bleibt aus, sonst verschiebt sie das Eingabefeld. Flüsterkacheln behalten den Text, wie er gesendet wurde. Die Zahl direkt vor dem Namen ist die Stufe.

## License

All rights reserved.

Daylight UI and Better Forever Chat are separate addons and keep their own licenses. This plugin does not ship their code or their media.
