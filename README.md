# My Achievement Tracker (ESO)

Addon som visar **framsteg för valda achievements** i en flyttbar panel (quest-liknande lista).

## Installation (Windows / PC där ESO körs)

1. Kopiera mappen `MyAchievementTracker` till:

   `Dokument\Elder Scrolls Online\live\AddOns\`

   (Byt `live` mot `pts` om du kör på public test server.)

2. Starta spelet eller kör `/reloadui` i chatten efter att du lagt till eller uppdaterat filer.

3. Under **Inställningar → Addons** ska **MyAchievementTracker** synas. Aktivera det.

## API-version

Manifestet anger `## APIVersion`. Om spelet säger att addon är inaktuell efter en stor patch: öppna `MyAchievementTracker.txt` och uppdatera `## APIVersion` till det värde som visas i spelets felmeddelande eller på [ESOUI APIVersion](https://wiki.esoui.com/APIVersion).

## Användning

- **Achievements-journalen:** högerklicka på en achievement och välj **Spåra (My Achievement Tracker)** eller **Sluta spåra**.
- **Chat:** `/mat help` — övriga kommandon listas där.

## Utveckling på Mac, test på PC

Redigera filerna i det här repot på Mac och synka/kopiera hela `MyAchievementTracker`-mappen till PC:ens `AddOns`-katalog innan du testar in-game.
