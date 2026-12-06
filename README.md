# Sefirah

**Your web novels, fanfiction, manga and webtoons, directly in [KOReader](https://koreader.rocks/).**

Browse multiple sources, follow your favorite stories, download chapters and read offline. Export novels as **EPUB** and manga as **CBZ**, without a computer to prepare your reading.

## Features

### Library and discovery

| Personal library | Source selection | Novel catalog |
| :---: | :---: | :---: |
| <img src="images/library.jpg" alt="Sefirah personal library with saved titles" width="260"> | <img src="images/browse-sources.jpg" alt="Browse tab listing the installed novel sources" width="260"> | <img src="images/browse-catalog.jpg" alt="NovelFire catalog with search, filter and menu buttons" width="260"> |

- **Four tabs:** Library, Browse, Sources and More.
- **Novels and manga:** switch between content types in the Library, Browse and Sources tabs.
- **Personal library:** keep track of followed titles and resume reading. Manga you read or download are added to the Manga tab automatically (this can be turned off in the settings).
- **Recent reads:** titles you read without adding them to your library appear in a separate history.
- **Grid or list:** choose the number of columns (2-4) and rows (1-4), or switch to a list mode with one row per title (thumbnail, source, chapter count, download progress). Separate settings for Library and Browse.
- **Page indicator** ("Page N / M"), with direct jump by tapping it in the Library. Can be turned off.
- **Search and sorting:** alphabetical order, new chapters, recently added or recently read.
- **Release tracking:** refresh one title or your entire library to check for new chapters.
- **Global search** across installed sources, tolerant to typos and partial titles ("Sailormoon" finds "Sailor Moon"), with the best matches first. **Search by author** is available in global and per-source search.
- **Browsing filters**, depending on the source: included and excluded genres (AND / OR), publication years, minimum and maximum chapter count, status, tags, official translation, anime adaptation, adult content, rankings, time periods and sorting (most viewed, popular this week, recently added...).
- **Filters remembered per source**, with source filtering by language ("Multilingual" is its own category).
- **Sources installed on demand** from the Sources tab, using the online catalog of [Sefirah Source Hub](https://thefoolwholovestheworld.github.io/Sefirah-Source-Hub/).
- **Cached covers**, with separate options to disable them in the library, catalogs and title details.

### Novels and fanfiction

| Novel details | Chapter list | Reader reviews |
| :---: | :---: | :---: |
| <img src="images/novel-details.jpg" alt="Shadow Slave novel details and reading actions" width="260"> | <img src="images/novel-chapters.jpg" alt="Shadow Slave chapter list with search, comments, download, translation and sort buttons" width="260"> | <img src="images/novel-reviews.jpg" alt="Shadow Slave reader reviews" width="260"> |

| Reading view | Reading settings |
| :---: | :---: |
| <img src="images/novel-reader.jpg" alt="Novel chapter displayed in the built-in reader" width="320"> | <img src="images/novel-reader-settings.jpg" alt="Font, size, spacing, width, margins, dictionary and night mode settings of the novel reader" width="320"> |

- **Title details** with cover, description, favorites and resume reading.
- **Chapter management:** search, jump to a chapter, and sort in ascending or descending order. The chapter list can open on the page of the chapter you are reading.
- **Download symbol:** downloaded chapters are prefixed with "↓" in the list so you can see at a glance what is available offline (chapters exported to EPUB keep their "⇩").
- **Built-in reader** with font selection, text size, line spacing, text width and margins settings (small, medium, large).
- **Optional chapter title:** hide the title bar text to give more room to the story. The back arrow and the settings gear stay available.
- **Large navigation buttons** in the reader, which can be turned off.
- **Brightness and warmth by swiping** along the edges of the reader: left edge for brightness, right edge for color temperature. Can be turned off.
- **Physical page-turn buttons** work in the reader, lists and screens, and move on to the next chapter at the end of a chapter. *Support still to be confirmed on some models (Kobo Libra, Kindle Signature, Voyage, Oasis).*
- **KOReader dictionary integration** while reading.
- **Previous and next chapter navigation**.
- **New chapter alerts**, per novel: when you add a novel to your favorites, Sefirah asks whether you want to be notified. Alerts can also be enabled for all novels or turned off in the settings. Each time the e-reader connects to Wi-Fi, notified novels are checked and a popup with the cover appears for each one that has new chapters, anywhere in KOReader.
- **Reading speed (words per minute)**, measured from the pages you actually read, and shown in the progress center. It can be turned off.
- **KOReader statistics:** reading time and pages in Sefirah's reader are also counted in KOReader's own Statistics screen.
- **Reviews and comments**, where supported by the source: title reviews, chapter comments and paragraph comments. On **Royal Road**, chapter comments are paginated (10 per page) and replies are shown as threads under each comment (all, first 3 or none, configurable).
- **Optional offline comments.** Downloading comments can make chapter downloads slower.
- **Hide comments and reviews** by long-pressing the corresponding icon.

*Available features depend on the source.*

### Downloads and offline reading

| Download queue |
| :---: |
| <img src="images/download-queue.jpg" alt="Download queue with Novels and Manga tabs" width="320"> |

- **Download chapters** to prepare your reading without an internet connection.
- **Dedicated Downloads screen** with Novels / Manga tabs, download settings in the menu and direct opening on the page of the latest download.
- **Persistent download queue**, retained after restarting KOReader. Manga downloads appear in the queue too.
- **Pause, resume, reorder and cancel** downloads.
- **Configurable automatic resume** after a network interruption or restart.
- **Download ahead while reading:** disabled, or 1, 3, 5 or 10 chapters ahead.
- **Check downloaded chapters:** detects truncated manga pages and empty files, then re-downloads only the damaged chapters. For novels, checks that chapters are not empty.
- **Reliable downloads:** a page received cut off is retried instead of being saved as complete, and a clear message is shown when the device runs out of storage.
- **Less lag while reading:** downloads run at low priority and slow down while a reader is open (configurable).
- **Configurable progress notifications**.
- The queue waits for the network to return **without turning Wi-Fi back on itself**. A deliberate action while offline (manual add, "Retry", "Resume") offers to turn Wi-Fi on.

### Chapter translation

Translate a chapter from the reader or the title details page into your chosen language.

| Engine | Setup |
| --- | --- |
| **DeepL** (API Free) | API key required |
| **Google Translate** | No API key required, but noticeably slower |
| **Gemini** | API key required |

*Availability, quotas and any charges depend on the provider. Text submitted for translation is sent to the selected service.*

### EPUB export

Export novels in the format that suits your reading:

- **One EPUB containing the selected chapters**.
- **One EPUB per chapter**.
- **Grouped volumes**.
- **A chapter range**.

Chapters are fetched before the EPUB is built.

**Synchronization with your KOReader library.** For an EPUB exported by Sefirah, your position is kept in sync in both directions: reading in Sefirah updates the EPUB's progress in the KOReader library, and the chapter you reach when reading the EPUB in KOReader is reported back to Sefirah. Sefirah only touches EPUB files it created itself and can match exactly with the chapters it exported.

### Manga, manhwa and webtoons

| Manga reader | Reader menu |
| :---: | :---: |
| <img src="images/manga-reader.jpg" alt="Manga page displayed in the built-in reader" width="320"> | <img src="images/manga-reader-menu.jpg" alt="Manga reader menu with chapter navigation, zoom, direction, mode, double page and page number options" width="320"> |

- Choose between **Sefirah's built-in reader** and **KOReader's native reader**.
- **Reader menu:** previous and next chapter, go to page, zoom, fit width or fit page, reading direction, mode, double-page handling and page number display.
- **Configurable reading direction:** automatic, left to right or right to left.
- **Manga and manhwa modes** for traditional pages and long vertical images.
- **Long pages split into screen-sized sections**.
- **Optional rotation of double-page spreads**.
- **Page number display** and automatic navigation to the next chapter.
- **Next chapter preloading**, which can be disabled.
- **Parallel image downloads**.
- **Configurable image quality:** original or compressed.
- **Brightness and warmth by swiping** on the edges, like in the novel reader.
- **Automatic library entry** for manga you read or download, which can be turned off.
- **Storage management:** space limit, delete after reading, cleanup by title or remove all downloads.
- **CBZ export** for offline reading.

### Progress center

| Progress overview | Quest log |
| :---: | :---: |
| <img src="images/progress-center.jpg" alt="Progress center with level, experience and reading statistics" width="320"> | <img src="images/quest-log.jpg" alt="Daily reading quests with XP rewards" width="320"> |

| Achievements | Community ranking |
| :---: | :---: |
| <img src="images/achievements.jpg" alt="Reading achievements sorted by difficulty" width="320"> | <img src="images/ranking.jpg" alt="Community ranking with podium and player list" width="320"> |

Track your reading activity in a dedicated space, with four tabs (Progress, Quests, Ranking, Achievements) and a guided tour on first opening:

- **XP and levels**: 50 XP per page and 200 per chapter (manga: 20 and 100).
- **Daily, weekly and monthly quests**, with goals that keep growing as you level up.
- **Achievements** organized by difficulty (Easy, Medium, Hard).
- **Pages, chapters and reading time tracking**.
- **Reading speed** in words per minute.
- **Reading streaks**.
- **Optional community leaderboard** (General, Week, Popular, Friends), where your stats (pages read, chapters, streak, words per minute) are visible in the ranking and in a friend's menu. A unique public username is required to appear in it.
- **Friends and profile picture**, chosen from your e-reader or online. Your profile can show your recent reads or your favorite books.
- **Help screen** explaining levels and ways to earn XP.

Local progress and quests are managed on the device. Community features require an internet connection and the configured leaderboard service.

### Interface and customization

| More menu | General settings |
| :---: | :---: |
| <img src="images/more-menu.jpg" alt="More tab with Settings, Downloads and Quests and levels entries" width="320"> | <img src="images/settings-general.jpg" alt="General settings: night mode, language, alerts, reader buttons, brightness swipe, chapter title and reading speed" width="320"> |

- **Night mode** throughout the plugin.
- **17 interface languages:** Arabic, Chinese (Simplified and Traditional), Dutch, English, French, German, Indonesian, Italian, Japanese, Korean, Polish, Portuguese (Brazil and Portugal), Russian, Spanish and Turkish.
- **Automatic language selection** based on KOReader, or manual selection.
- **Settings organized by category**, including general, downloads, covers, translation and manga.
- **Optional quest popups** and per-feature toggles (large reader buttons, brightness swipe, chapter title, reading speed...).
- **Reset progression statistics** without deleting your library or downloads.

## Sources

**Sefirah does not include any source.** Sources are small Lua files downloaded on demand from the online catalog of [Sefirah Source Hub](https://thefoolwholovestheworld.github.io/Sefirah-Source-Hub/). This keeps the plugin light, and sources can be fixed or added without a new plugin release.

| Manga sources |
| :---: |
| <img src="images/sources-manga.jpg" alt="Sources tab listing manga sources, with settings icons for installed ones and install icons for available ones" width="320"> |

### Installing and managing sources

1. Connect your e-reader to Wi-Fi and open the **Sources** tab.
2. Tap the **antenna icon** and choose **Refresh the catalog**.
3. Tap the **install icon** next to a source to download and install it. It then appears in **Browse**.
4. When a newer version exists, an **Update** button appears in the source's settings.
5. **Delete the source** removes its file. A source from the catalog can be downloaded again at any time.

You can also **receive a source with a code**: create or test a source on Sefirah Source Hub, which shows a 4-digit code valid for a few minutes, then choose **Receive with a code** in the antenna menu and enter it. No cable and no restart needed.

Sources already installed on your e-reader keep working if you update the plugin. Sources you had installed are restored automatically when the catalog is refreshed, if a plugin update removed them.

### Available sources

The catalog evolves, so the list below is a snapshot and the Sources tab is the reference. Languages are those of the source's content.

#### Novels and fanfiction

| Source | Language |
| --- | --- |
| 69书吧 — 69shu | Chinese |
| Ar Novel | Arabic |
| Archive of Our Own — AO3 | Multiple |
| Azora Moon | Arabic |
| Beast Novels | English |
| Blume-Verse | English |
| Cenele | Arabic |
| Ixdzs8 | Chinese |
| Kakuyomu | Japanese |
| LightNovelVF | French |
| Linovelib | Chinese |
| LNCrawler | Multiple |
| MyDramaNovel | English |
| Novel Mania | Portuguese |
| NovelFire | English |
| NovelFrance | French |
| NovelFull | English |
| NovelNinja | English |
| RanobeHub | Russian |
| ReadNovel | English |
| Rewayahfans | Arabic |
| Royal Road | English |
| SeaNovel | Arabic |
| SkyNovels | Spanish |
| TruyenDichAI | Vietnamese |
| Wattpad | Multiple |
| Wordrain | English |
| WuxiaWorld.site | English |

#### Manga and webtoons

| Source | Language |
| --- | --- |
| Anime-Sama | French |
| Chikari | English |
| FMTeam | French |
| InManga | Spanish |
| MangaBall | Multiple |
| MangaDex | Multiple |
| Mangakatana | English |
| MangaPill | English |
| WEBTOON | Multiple |

### Source availability and limitations

Websites may change their structure, limit requests or use protections that are incompatible with the plugin. **A source being listed does not guarantee uninterrupted access or access to its entire catalog.**

Languages, filters, reviews and comments vary by source. Sefirah does not guarantee access to content requiring authentication, a subscription or an official app.

Use sources and download features in accordance with authors' rights and platform terms.

## Installation

1. Download the plugin archive from the [latest release](https://github.com/thefoolwholovestheworld/sefirah.koplugin/releases/latest).
2. Close KOReader.
3. Extract the archive into KOReader's `plugins` directory.
4. Make sure `main.lua` is directly inside `plugins/sefirah.koplugin/`, with no extra nested folder.
5. Restart KOReader.
6. Open **Sefirah** from the **Tools** menu.
7. Connect to Wi-Fi, open **Sources**, refresh the catalog and install your preferred sources.
8. Open **Browse**, select a title and add it to your library.

## Updating

1. Close KOReader.
2. Back up your Sefirah data as a precaution.
3. Replace the `sefirah.koplugin` folder with the one from the new release.
4. Restart KOReader.
5. Open **Sources** and refresh the catalog if some sources are missing or have an **Update** button.

Settings and library data are stored in KOReader's settings directory, separately from the plugin code. **Do not delete this data when updating.**

*Updating to 1.8: all achievements except "Level 4" and "Level 12" are reset (the XP you already earned is kept), and all XP rewards are multiplied by 10.*

## Troubleshooting

### Sefirah does not open

- Make sure KOReader was closed while copying the files.
- Check that the archive was fully extracted.
- Make sure the plugin folder does not contain another nested `sefirah.koplugin` folder.
- Copy the complete plugin folder again if an error mentions missing files.
- If Sefirah no longer opens after your e-reader went to sleep, update to version 1.6.1 or later, which fixes this.

If the plugin fails to open, diagnostic information may be written to **`sefirah/last_open_error.txt`** inside KOReader's settings directory, as well as **`crash.log`**.

### No source is available, or a source is missing

- Sources are not bundled with the plugin: connect to Wi-Fi, open **Sources** and choose **Refresh the catalog** from the antenna menu.
- If the catalog does not load, check your connection and try again later.

### A source stops working

- Check your connection.
- Try again later: the website may be temporarily unavailable.
- Make sure you are using a recent version of Sefirah, and that the source is up to date (**Update** button in the source's settings).
- Check any **`*_last_error.txt`** files generated for the source.

When reporting an issue, include:

- Your KOReader and Sefirah versions.
- Your e-reader model.
- The affected source and its version.
- Steps to reproduce the problem.
- The error message or relevant log, **with API keys and other private information removed**.

Report bugs and source issues through [GitHub Issues](https://github.com/thefoolwholovestheworld/sefirah.koplugin/issues).

## Translations and contributions

The reference strings in the code are written in **French**. Translation files are located in **`locales/`**.

### Fixing a translation

1. Open the file for the relevant language.
2. Edit only the **translated values**.
3. Do not change the **French keys**.
4. Submit your changes in a pull request.

### Adding a language

1. Copy `locales/en.lua`.
2. Rename the copy using the appropriate language code.
3. Translate the values while keeping the keys unchanged.
4. Add the language to the selector in `ui/settings_dialog.lua`.

Some translations are machine-generated and may need proofreading.

### Adding or fixing a source

Sources are created, tested and shared with [Sefirah Source Hub](https://thefoolwholovestheworld.github.io/Sefirah-Source-Hub/), a web app that generates a source from a site's address and tests it. Source files and the catalog live in the [Sefirah-Source-Hub](https://github.com/thefoolwholovestheworld/Sefirah-Source-Hub) repository.

Contributions are also welcome for bug fixes, source maintenance and documentation improvements.

## Credits and license

**Original project:** [Mythos](https://github.com/unitreign/Mythos), by **unitreign**.  
**Fork and modifications:** **thefoolwholovestheworld**.

Sefirah is distributed under the **GPL-3.0** license, like the original project.

See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md) for licensing and attribution details.
