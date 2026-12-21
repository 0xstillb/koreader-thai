<p align="center">
  <a href="https://koreader.rocks/"><img src="https://raw.githubusercontent.com/koreader/koreader.github.io/master/koreader-logo.png" alt="KOReader" width="104"></a>
</p>

<h1 align="center">KOReader Thai</h1>

<p align="center"><strong>Read Thai with room for the story.</strong><br>
A KOReader build for Android e-readers, with Thai-aware typography and tools for long books.</p>

<p align="center">
  <a href="https://github.com/0xstillb/koreader-thai/releases/latest"><img src="https://img.shields.io/badge/Download-latest%20Android%20APK-496b68?style=for-the-badge" alt="Download latest APK"></a>
  &nbsp;
  <a href="README.th.md"><img src="https://img.shields.io/badge/ภาษาไทย-อ่านที่นี่-8b6d46?style=for-the-badge" alt="อ่านภาษาไทย"></a>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/release/0xstillb/koreader-thai?label=Latest%20release&color=496b68" alt="Latest release">
  <img src="https://img.shields.io/badge/Android-ARM32%20%7C%20ARM64-496b68" alt="Android ARM32 and ARM64">
  <img src="https://img.shields.io/badge/Formats-EPUB%20%7C%20PDF%20%7C%20more-8b6d46" alt="Supported formats">
</p>

---

## Latest update

The [December 21, 2026 release](https://github.com/0xstillb/koreader-thai/releases/tag/v2026.12.21-thai.1) includes KOReader through [6c1ca45f1](https://github.com/koreader/koreader/commit/6c1ca45f1), a lazy loading menu for EPUBs and a single whole-page default for PDF and CBZ. Saved book settings and your global preferences still take priority.

## A reader shaped around Thai books

Thai novels deserve the same smooth page flow as every other book. KOReader Thai brings word-aware line breaks, Thai-friendly justification, and a better first view of very large EPUBs to the familiar KOReader reading experience.

Choose an EPUB or PDF, settle into your book, and let the reader keep working through the pages in the background when a full layout takes time.

## Made for long reading sessions

<table>
  <tr>
    <td width="50%" valign="top"><h3>Thai lines that read naturally</h3><p>A bundled Thai word dictionary guides line breaks across reflowable books. A curated vocabulary adds terms and spelling variants from wuxia, cultivation fantasy, Chinese historical fiction, and Japanese light novels translated into Thai.</p></td>
    <td width="50%" valign="top"><h3>See your place sooner in large EPUBs</h3><p>When partial rendering applies, the reader can show the current reading location while it lays out the rest of a large book in the background. A progress indicator shows that work. Page counts may remain estimates until layout finishes.</p></td>
  </tr>
  <tr>
    <td width="50%" valign="top"><h3>Justified Thai pages with less awkward spacing</h3><p>Thai Justify distributes extra space across Thai character clusters on justified lines. The result is designed for Thai text instead of relying on spaces between words.</p></td>
    <td width="50%" valign="top"><h3>Your series details stay close</h3><p>When embedded in the book, series name, series index, and language metadata can appear in KOReader's file manager.</p></td>
  </tr>
  <tr>
    <td width="50%" valign="top"><h3>iReader sleep screen</h3><p>Use the separate iReader Book screensaver plugin to show the current book cover on supported devices.</p></td>
    <td width="50%" valign="top"><h3>More books, more devices</h3><p>Read reflowable EPUBs and fixed-page PDFs alongside the other formats supported by KOReader. Android APKs are available for both ARM64 and ARM32 e-readers.</p></td>
  </tr>
</table>

## Start reading

1. Open [the latest release](https://github.com/0xstillb/koreader-thai/releases/latest).
2. Choose the APK for your device:

   | Device architecture | APK |
   |---|---|
   | ARM64 (`arm64-v8a`) | `koreader-thai-android-arm64.apk` |
   | ARM32 (`armeabi-v7a`) | `koreader-thai-android-arm32.apk` |

3. Back up your reading data and install the matching APK over an older build signed with the same certificate. If Android reports a signature conflict, stop and verify the APK source before uninstalling anything.

After installing this build, choose **Main menu → Update → Check for updates**. Android checks [0xstillb/koreader-thai stable releases](https://github.com/0xstillb/koreader-thai/releases/latest) and selects the APK matching your installed architecture. Tap **Update**, then **Install** and confirm in Android. Android may ask for permission to install from this source. Install this APK manually once if your current build still checks upstream.

The APK is intended for sideloading and is not a Play Store release.

## Get the most from Thai typesetting

Open a Thai book and go to **Top menu → Typeset (A⁺) → Paragraph**. Enable **Thai Justify** and set **Font Kerning** to **best**.

| Setting | Starting point |
|---|---:|
| Max word expansion | 20% |
| Word spacing — scaling | 95% |
| Word spacing — reduction | 75% |

Adjust these per book and screen. They are suggested starting points for Thai justified text.

## Set up an iReader sleep cover

The built-in Custom sleep-cover integration has been removed. To show the current KOReader book cover, install the separate [iReader Book screensaver plugin](https://github.com/0xstillb/ireaderlight.koplugin/tree/main/ireaderbookcover.koplugin). Copy its folder into `koreader/plugins/`, restart KOReader, and enable it under **Tools → More tools → iReader Book screensaver**. In iReader settings, select **Display → Screensaver → Book**. See the plugin README for details and compatibility.

The same [iReader plugin collection](https://github.com/0xstillb/ireaderlight.koplugin) also includes frontlight brightness, warmth, and preset controls.

## About large EPUBs

Open an EPUB and choose **Top menu → Settings → Document → EPUB lazy loading**. Enable partial renderings and reopen the book for changes to take effect.

- **Automatic** is the default and applies to eligible books with at least 500 XHTML spine entries.
- **On** lowers the threshold to two entries. Both modes require unique, linear XHTML entries of at most 1 MiB each. Ineligible books load normally.
- **Off** uses the original loader.

GrimmLink is optional. Books tracked by GrimmLink use exact pagination for synchronization. Full-book search completes the layout and may take time. A valid existing cache can make opening times similar across modes.

For a large book without a usable layout cache, partial rendering may display the current reading position before the full book is laid out. This depends on the document and reader settings. While background layout runs, page counts can be estimates and the book may take time to finish processing on low-memory devices.

## Built on KOReader

KOReader Thai is based on [KOReader](https://github.com/koreader/koreader), the open-source document reader maintained by its contributors. The Thai word lists are derived in part from [PyThaiNLP](https://github.com/PyThaiNLP/pythainlp) data published under CC0-1.0. KOReader and bundled components retain their own licenses and notices; see [COPYING](COPYING) and the component notices.

Questions or issues specific to this fork? Open an issue in the [KOReader Thai tracker](https://github.com/0xstillb/koreader-thai/issues).
