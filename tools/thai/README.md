# Thai EPUB performance checks

Run `lua tools/thai/cache-test.lua` at the repository root. The Android workflow runs the dictionary and line-break checks in the pinned crengine checkout. Edit `cr3gui/data/wordbreak/th_fiction_words.txt` there, then run `node tests/thaiwordbreak/check_dict.js --write`. Commit the generated header and update the expected test counts after reviewing the diff. Re-pin crengine in base and base in KOReader. The generated content fingerprint covers all three lists and is independent of checkout line endings. Algorithm changes also require a version change in `ThaiWordBreak::getHash()`.

## Offline ARM64 lab

Use a new directory under /data/local/tmp on a test reader. The tools do not need app settings or access to a sync account.

1. Run `./tools/thai/make-books.ps1 -Output <empty-directory> -Chapters 50,225,300,1000,3000,5000` in PowerShell 7. Copy the results to `books/` in the scratch directory. These are synthetic workloads using repeated prose. The image test uses repeated SVG references and does not measure high-resolution photo decoding.
2. Extract `libluajit.so` and `libkoreader-monolibtic.so` from lib/arm64-v8a in each APK. From assets/module/koreader.7z extract data/epub.css, data/hyph, data/wordbreak, fonts-thai/Sarabun/Sarabun-Regular.ttf. Place the two flat libraries and asset trees under `old/` and `new/` respectively.
3. Build `runner.c` using the Android NDK clang with `--target=aarch64-linux-android26 -L<directory-containing-libluajit.so> -lluajit -o probe` (put runner.c before -lluajit). Copy probe and probe.lua to both directories. Set mode 700 on both probe binaries. Place compare.sh at the scratch root. Run `sh compare.sh unique-run-name` from there. A new cache is created per round. Use LF for shell scripts.
4. For the worker and progress checks copy compat.lua, the built frontend/apps/reader/modules/readerrolling.lua, and the installed plugin's grimmlink_progress_controller.lua, grimmlink_delivery.lua and grimmlink_tracking_controller.lua to new/. Only use trusted builds. From new/ use a fresh absolute cache directory for each test, then repeat with the same cache for warm opens.

```sh
export LD_LIBRARY_PATH=. BOOK=../books/thai-1000.epub
mkdir tracked worker
GRIMMLINK=1 CACHE="$PWD/tracked" XP='/body[1]/DocFragment[499]/body[1]/p[9]/text()[1].0' ./probe
WORKER=1 CACHE="$PWD/worker" ./probe
```

The probe uses actual CRE libraries, the Sarabun font at size 38 and a 1264×1680 grayscale buffer. It measures elapsed time through the first in-memory draw, process CPU time, peak RSS and mean of five page draws. The worker test uses a real fork, shared memory and document rendering with simulated suspend/resume events. The progress test runs GrimmLink controller code with a fixture database and a local event bridge. It checks exact pagination, snapshot creation, restoring the same XPointer and page, and rejection of numeric-only EPUB locations. No server traffic is sent. This excludes Android UI startup, physical E-Ink refreshes and server-side conflict resolution.

## Ocean 5 Pro, 2026-12-20

Android 14, MT8781V/NA, 6 × 2.0 GHz and 2 × 2.2 GHz maximum frequencies. MemTotal 4,005,076 KiB. Initial MemAvailable 2,269,280 KiB. 43 GiB free on the data volume. USB powered, 100% battery and 26°C at both readings. Discharge on battery remains unmeasured.

Synthetic results below are medians of three runs on the installed Dec 6 engine and the P1–6 ARM64 engine (crengine c40658ec). The open times include dictionary and font initialization. Exact tracking was tested separately. Smaller is better.

| Fixture | First draw ms, old → new | Mean turn ms, old → new | Peak KiB, old → new |
|---|---:|---:|---:|
| 50 | 139.9 → 139.2 | 8.8 → 8.9 | 53172 → 53292 |
| 225 | 368.9 → 117.1 | 8.9 → 8.7 | 54956 → 54520 |
| 300 | 128.3 → 129.2 | 8.4 → 8.7 | 54996 → 55260 |
| 1000 | 264.1 → 262.2 | 9.2 → 9.3 | 62084 → 61960 |
| 3000 | 679.3 → 679.8 | 10.8 → 11.0 | 81440 → 81656 |
| 5000 | 1168.3 → 1161.6 | 12.4 → 12.9 | 100236 → 100364 |
| Single XHTML 300 | 439.6 → 442.9 | 9.0 → 9.4 | 55208 → 55116 |
| Mixed scripts | 161.1 → 161.4 | 8.2 → 8.4 | 53328 → 53060 |
| SVG | 105.0 → 105.5 | 8.8 → 8.7 | 54948 → 55196 |
| Resume 1000 | 262.6 → 263.3 | 9.6 → 9.8 | 61964 → 61944 |
| Warm 1000 | 109.6 → 109.7 | 9.8 → 10.0 | 56688 → 56884 |

Only the 225-chapter fixture crossed the new partial rendering threshold. For 5000 chapters the load alone took 972 ms. There is no demonstrated 30% gain for large books, nor a general reduction in page turn latency or peak RAM. The ARM64 standalone segmenter benchmark went from 43.03 to 44.12 ns/character (+2.5%). Edge storage fell from 24 to 12 bytes per entry. The 650 generated subject/action pairs check one boundary per combination. They do not constitute an independently annotated corpus.

GrimmLink v4.1.1 tracked EPUBs use full pagination before ReaderReady. Opening at fragment 110 and moving five pages yielded the same page, XPointer and percentage after restoring a snapshot on cold and warm runs.

| Chapters | First ms | Warm ms | Position |
|---|---:|---:|---|
| 225 | 377.8 | 89.3 | 95/185, 51.4% |
| 1000 | 1420.3 | 113.8 | 95/819, 11.6% |
| 5000 | 6957.2 | 286.6 | 95/4091, 2.3% |

The old 1000-chapter layout cache was rejected on style mismatch. Rebuilding it preserved the fragment 499 test location, then page 414/819 after five turns. A 3000-chapter background job saved its layout after simulated suspend/resume. Combined sampled PSS reached 75005 KiB. Cache factor 5 triggered a storage warning on the same full book. Factors 10, 15, 20, 30 and 40 completed without that warning. The normal default remains 40 on this device.

Before a stable rollout, check real library sessions with the adapter, highlights, links/footnotes, actual suspend and wake, battery discharge, and a large non-synthetic novel. The APK tests do not cover these end-to-end.

## Build 4 EPUB qualification

Compared ARM64 builds 2 and 4 on the same reader with fresh CRE cache directories, alternating run order over three rounds. Times are medians to the first drawn page, with partial pagination enabled and the normal storage factor of 40. These are library-level measurements, excluding app startup and network calls.

| Input | Build 2 ms | Build 4 ms |
|---|---:|---:|
| 5000 synthetic spine items | 1167.9 | 1078.4 |
| 100 real chapters repackaged locally as one flat XHTML | 738.5 | 142.8 |
| 11 MiB original EPUB | 1746.6 | 1710.0 |
| 7.4 MiB original EPUB | 1038.8 | 998.6 |

The parser still imports all spine documents. Only layout of eligible flat prose is windowed. The short-chapter buffer is limited to entries above the ZIP stream's 16 KiB output block and at most 64 KiB. Repeated inline CSS caching was dropped after measuring no material benefit. Full-layout first-page buffers matched build 2 on the image, CSS, single-600 and repackaged fixtures. Initial estimated page counters differ until full pagination.

Run `sh window.sh unique-name` with the probe and assets in the working directory and the generated samples in `books/`. For private books use `RESIZE=1` instead of the synthetic selection assertions. Both originals and the local one-file variant retained their text anchors through 38, 46 and 38 px. The worker fixture simulates suspend/resume and verifies a warm cache. A separate opt-in lab run with the installed plugin client and a paired Adapter checked retrieval, same-position upload, receipt completion and read-back. No account data, server addresses or private books are included here.

Low-memory trials on the 11 MiB EPUB with factors 6 and 12 used 123024 and 140120 KiB peak RSS respectively, versus a median of 153432 KiB at 40. Cache pressure warnings were expected. Time to first page increased to 2172 and 1890 ms. Explicit user overrides take precedence. Run `lua tools/thai/cache-test.lua` to verify the thresholds.

## EPUB navigation regression tests

Run `lua tools/thai/epub-jump-test.lua` from the repository root. It runs the reader controller without loading any plugin. The Android build runs this suite and the cache policy test before fetching dependencies.

For ARM64 tests copy `jump.sh` (LF), `jump.lua`, `probe.lua`, `compat.lua`, and the current `readerrolling.lua` to the scratch directory described above. Use the generated books and the three plugin source files specified in step 4. Keep account settings and databases out of the directory. Run each command once per fresh run name.

```sh
sh jump.sh many
BOOK=books/single-600.epub sh jump.sh flat
```

The reference run obtains real XPointers at pages 50, 300, the penultimate page and page 10. Tests open with separate cache directories in both page and scroll modes. Check the target rectangle after drawing, since page numbers are provisional under partial rendering. Ordinary sessions also exercise ToC navigation, Thai text selection, restoration of a saved location, and page turns in page mode.

The absent, disabled and untracked cases have no plugin dependency. The handoff case invokes the plugin's apply function offline against an already partial layout. It is a test of the jump event only. A tracked session still uses exact pagination before the plugin starts. The upper bound on partial layouts detects accidental sequential layout, but does not measure ZIP reads or DOM imports.

## Build 8 reader policy

Open an EPUB and select Settings → Document → EPUB lazy loading. The global preference applies on the next open. Automatic uses the deferred importer for eligible books with 500 or more separate spine files. On lowers this threshold to two. Off retains the original importer. Partial rendering must be enabled. A single XHTML file uses a bounded initial layout of eligible flat paragraphs and still imports the entire file.

Metadata reads, legacy percentage resumes, reloads, unsupported streams, duplicate or nonlinear chapters and files above 1 MiB per chapter keep the original importer. Tracked GrimmLink books and unknown tracking status require exact pagination. An instance-level guard withholds page totals during partial layout if tracking changes. The plugin files are unchanged. Starting a search completes layout synchronously and restores the XPointer. The first such search can take several seconds.

Android lookahead is zero below 256 MiB available or 1 GiB total, one below 512 MiB available or 2 GiB total, and two otherwise. Only small entries are prefetched. The worker imports up to 24 entries between pause checks. A broken chapter with no usable body receives an error paragraph and prevents saving the incomplete cache.

Generate fresh fixtures including 50, 500 and 5000 chapters. Copy `ab.lua` and `ab.sh` with the other lab files. Run `sh ab.sh ab-run` and `sh lazy.sh lazy-run` in separate new cache directories. Use `PREFETCH=2` to exercise high-memory devices. The worker harness simulates Android suspend and resume, and early close uses the real reader close handler.

### Signing updates on Windows

The Android APK workflow exports aligned unsigned inputs. Download both architecture artifacts from a trusted run, keeping the artifact directories intact. Keep the original signing keystore on the signing machine and back it up privately. Run PowerShell 7 with the Android SDK and JDK installed.

```powershell
gh run download <run-id> --dir inputs
./tools/thai/sign-update.ps1 -InputDirectory inputs -OutputDirectory signed
```

Use a fresh output directory. The script checks the pinned certificate, application id, version pair, architecture, alignment and signature schemes. Distribute the two signed APKs only after the script writes SHA256SUMS.txt. A regenerated debug keystore cannot update an existing installation.

## Build 7 probe baseline

Copy `lazy.sh` alongside the navigation scripts above. Use the generated `thai-5000.epub`, `thai-50.epub`, `anchor-500.epub` and `single-300.epub` under `books/`. Run `sh lazy.sh fresh-name` in the isolated directory. The final line must say `OK lazy import, fallback and worker cache`.

The probe passes an optional boolean to the native document loader. Ordinary opens keep their existing behavior. The native counters report spine items opened by the chapter importer and placeholders still pending. They exclude archive metadata, navigation and other resource reads. A full reference supplies destinations and page count for the specific font and viewport. The test does not pre-resolve a remote destination before calling the plugin.

The experiment requires a modern DOM, a stream supporting independent reads and at least 500 unique linear XHTML entries, each at most 1 MiB. Size estimates are only for initial layout. A ToC entry targeting an internal id can cause an early import of its chapter. Books with such anchors in every chapter may see little benefit. The worker must import all remaining items before saving. Check both a cold reopen after an early close and an exact warm reopen from the worker cache. Keep this opt-in confined to the probe pending whole-book search, malformed chapter recovery, complex books and application-level sync testing.

### Android build 7 device results

Tested the ARM64 libraries from [run 50638662941](https://github.com/0xstillb/koreader-thai/actions/runs/50638662941) in the isolated runner on an iReader. The table gives medians of three alternating pairs on the 5,000-file fixture with fresh document caches and identical layout settings.

| Initial page | Normal import | Deferred import |
| --- | ---: | ---: |
| Spine items opened | 5,000 | 2 |
| First draw from probe start, ms | 1,069.5 | 362.3 |
| Peak RSS through first draw, KiB | 99,880 | 64,512 |

The first page pixel buffer matched the build 4 control. In the offline handoff test, jumps to reference pages 50, 300, 4090 and 10 opened one additional item each in page mode and 3, 2, 2 and 2 in scroll mode. The worker test checked 100 foreground text ranges while a fork completed pagination. A warm reopen used zero spine imports and restored page 300 of 4091. Initial page counts are approximate. First-draw memory excludes the subsequent full render and worker. These results do not measure APK startup, display refresh or server latency.
