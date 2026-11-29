# KOReader Thai

[ภาษาไทย](README.th.md) | **English**

KOReader Thai is an Android-focused KOReader fork with Thai reading improvements and builds for both 64-bit and 32-bit ARM devices. It retains KOReader's support for e-books, PDFs, and other document formats.

[Download releases](https://github.com/0xstillb/koreader-thai/releases) · [KOReader user guide](https://koreader.rocks/user_guide/) · [KOReader upstream](https://github.com/koreader/koreader)

## What this fork adds

- **Thai word breaking:** bundled Thai dictionaries provide word-aware line breaks in reflowable books. A curated supplement covers terms and spelling variants found in wuxia, cultivation fantasy, Chinese historical fiction, and Japanese light novels. Dictionary updates invalidate the relevant layout cache so pagination is rebuilt.
- **Thai Justify:** distributes extra spacing across Thai character clusters on justified lines. Enable it from **Typeset → Paragraph**; **Font Kerning: best** is recommended.
- **Fast first view for large EPUBs:** when partial rendering is enabled and applicable, KOReader lays out the current reading location first so the book can be opened sooner. The remaining layout continues in the background, with a progress indicator. Page counts can be estimates until that work completes. Very large books can still take time to finish their first full layout, especially on low-memory e-readers.
- **iReader sleep cover:** sends the current book cover to the iReader custom screensaver location and crops/resizes it to fill the display while preserving the cover's proportions.
- **Book metadata:** reads available series name, series index, and language metadata for display in KOReader's file manager. Values depend on the metadata embedded in the book.
- **ARM32 and ARM64 Android builds:** APKs are built for `armeabi-v7a` and `arm64-v8a` devices.

## Install on Android

1. Download the APK matching your device from [Releases](https://github.com/0xstillb/koreader-thai/releases).
2. Allow your file manager to install apps from unknown sources if Android asks.
3. Open the APK and install it.

## Set up the iReader sleep cover

In KOReader, enable **Screen → Show book cover on iReader sleep screen** and open a book with a cover. In iReader system settings, choose **Display → Screensaver → Custom**, select `koreader_ireader_cover_setup.png`, and set the mode to **Fixed**. The firmware must allow KOReader to write to its custom image folder.

## Suggested Thai typesetting

Open a Thai book and go to **Top menu → Typeset (A⁺) → Paragraph**. Enable **Thai Justify** and set **Font Kerning** to **best**. These paragraph values are a starting point and can be adjusted per book:

| Setting | Suggested value |
|---|---:|
| Max word expansion | 20% |
| Word spacing — scaling | 95% |
| Word spacing — reduction | 75% |

## Large EPUB rendering

KOReader's partial-rendering option is available in the reader's **Typeset** menu. For a large EPUB with no usable layout cache, it can show the current reading location before the full book layout finishes. The progress indicator tracks the background work; navigation and some document details may remain provisional until completion.

## Credits and license

This fork builds on [KOReader](https://github.com/koreader/koreader), maintained by its contributors. KOReader and its bundled components retain their respective licenses and notices. The main Thai word list and weak-word list are derived from [PyThaiNLP](https://github.com/PyThaiNLP/pythainlp) data published under CC0-1.0. See [COPYING](COPYING) and the component notices for license details.

Report fork-specific issues in the [issue tracker](https://github.com/0xstillb/koreader-thai/issues).
