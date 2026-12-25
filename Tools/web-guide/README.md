# musq.app (2026-10-22, app pages 2026-12-25)

The public 3D exercise guide at <https://musq.app/>, built into the GitHub
Pages repo `musq-site` (a sibling of this repo; `CNAME` is musq.app). The hub
is the home page (the owner wants musq.app to open on the 3D lifter); guides,
the library, models and pictures sit under `/exercises/`, which itself
redirects home; the hand-written support page is `/support/`, next to
`privacy.html` and `terms.html`. It moved there from
`manhcuong5311-hue.github.io/musq/` on 2026-10-29, where `move_to_musq_app.py`
turned the old pages into redirects (run once, done). The app repo is named
`MUSQ`, so the site repo can't be `musq` (GitHub names ignore case).

What it holds, in English and the app's ten other languages:

| Page | What | Made by |
| --- | --- | --- |
| `/` | the app inside phones, then the guides by muscle | `build_site.py`, `pages.tour` |
| `/exercises/<slug>/` | 30 lifts in 3D | `build_site.py`, `page_copy*.py` |
| `/exercises/library/` | every exercise of the live app; its search box also knows a guide's local name (the page title up to its first break), equipment, level, muscle and what people call the movement in their language (`search_words.py`, never shown: Kniebeugen, sentadilla, 深蹲) | `build_site.py` |
| `/foundations/`, `/foundations/<move>/` | the x-ray course, ten moves | `pages.py`, `course.py` |
| `/stretches/`, `/stretches/<group>/` | 58 stretches in nine groups | `pages.py`, `course.py` |
| `/stretches/<stretch>/` | one stretch each, English only (57) | `pages.py` |

## Building and publishing

```
python3 build_site.py            # every page, the sitemaps, robots.txt (~10 s)
python3 check_site.py            # links, structured data, sitemap, hreflang, titles
python3 check_site.py --texts    # the translations of page_text/
```

Then commit and push `musq-site` (GitHub Pages is live after about a minute),
tell IndexNow and Google (see "Search engines"). Raise `VERSION` in
`build_site.py` when `style.css` or `app.js` changed, and `MODIFIED` when the
pages' content did. `phrases.py` keeps Japanese and Chinese headings from
breaking inside a word.

### Which app version the site shows

Two commits of this repo in `build_site.py`:

- `LIVE_REV`: the version people can download today. The number of exercises,
  their names and the library come from it, so the site never promises lifts a
  new download doesn't have.
- `WEB_REV`, `WEB_VERSION`: the newest version. The screens in the phones, the
  lessons and the stretches come from it. While it differs from `LIVE_REV` the
  home page says that this version is on its way to the App Store.

**When Apple releases a version**: set `LIVE_REV` to its commit, build, check,
publish. (On 2026-12-25 1.7 = `5d1c092` was live and 1.8 = `f244f48` waited for
review.) `curl -s "https://itunes.apple.com/lookup?id=6816021196&country=us"`
names the live version.

## Adding exercises

1. Add a row to `exercises.tsv`: slug, the app's exercise name, the model's
   path under `Resources/Models` (no extension), the shared body file it
   references (`AnatomyBody` or `AnatomyBodyV2`) and the app's framing yaw.
2. Add its copy to `page_copy.py` (search snippet, intro, steps, sets/rest,
   FAQ) and its translations (`page_copy_<lang>_*.py`). The form cues, mistakes
   and muscle rows come from `SampleData.swift`; the longer cue text the app no
   longer keeps comes from `CUE_REV`, corrected in `cue_fixes.py`.
   Match the steps to the model the page shows (the app's "Dumbbell Row" is the
   two-dumbbell bent-over row, for example).
3. `./build_models.sh <slug> ...` — Blender 5.1 imports the slim usdc with
   its body, then `web_export.py` brands it and gltfpack packs it into
   `exercises/<slug>/musq-<slug>.glb` (~2.3 MB):
   - the app's 80 m floor plane is replaced by a platform with a silver ring
     and the MUSQ wordmark facing the default camera (and a smaller one
     behind);
   - MUSQ is printed into the shorts mesh itself (back of the waistband and
     both outer thighs): skinned with the shorts' weights, coloured through a
     vertex colour on the shorts' single material and stapled to the shorts'
     faces, so it is not a separate object, material or island;
   - the sneakers are thinned (80k triangles), every animation is merged into
     one clip with the muscles' flex shape keys, and `stamp.py` writes the
     MUSQ copyright into the glTF asset block (gltfpack drops it).
4. Pictures: `python3 capture/jobs.py`, start `capture/server.py <site> 4174`
   (the `musq-capture` preview config), open
   `http://localhost:4174/__capture/` and wait for ALLDONE. It shoots each
   model in model-viewer at the page's own camera: `-poster` at t=0 (the
   viewer's first frame) and `-pose` at the thumbnails' pose time. Then
   `python3 images.py` writes `poster.webp`, `card.webp` and the 1200×630
   `og.jpg`.
   A lift whose best view is not the app's yaw has its angle in
   `web_orbit.json`.
5. Build, check, publish.

When the app's models or coaching change, compare the page with the model
again: on 2026-12-25 nine web models were older than the app's and several
steps described another variant of the lift.

## The app in phones (home page)

- `app_screens.py` makes `exercises/assets/app/<lang>-<screen>.webp` from the
  raw screens of the App Store pictures (`Tools/store-screenshots`), and the
  empty phone that lies over them. The headlines are the store's own
  (`Tools/store-screenshots/words`).
- The first phone holds the live 3D Back Squat. Its labels sit on the model's
  skin (`hero_points.json`); after a change of that model or its camera run
  `capture/hero_points.js` in the page's console and paste the result.
- Say what is Premium and what is Pro next to the feature, as the store does.

## Foundations and stretches

The lines, cues, muscles and names come from the app (`course.py`,
`app_strings.py` for the translations). What the web adds is in `page_text/`:
`en.py`, the same shape in every other language, and `stretch_steps.py` for the
single stretch pages.

- Lesson films: `zsh lessons/make_films.sh <scratch>` (about 2 minutes) draws
  them with RealityKit from the app's own models, without words, so one film
  serves every language. The lines beside a film carry their moments.
- Stretch loops: `stretches/loops.py` (Blender's Python) fits the framing of
  each stretch to a square, `stretches/stretch_video.swift` films it in the
  app's light. How to run both is at the top of each file.
- `python3 place_media.py <lessons> <stretches>` puts films, posters and share
  pictures into the site. `course.py` picks the poster frames, `place_media.py`
  the frames of the share pictures (`SHARE`: the mistake beside the right form).
- A lesson's address takes `?t=<seconds>` and starts its film there; search
  engines use it for the parts of a lesson (`Clip`).

## Languages

The app's eleven: English at the root, `/es/ /pt/ /fr/ /de/ /it/ /id/ /vi/ /ja/
/ko/ /zh/` (`/pt/` is Brazilian Portuguese, `/zh/` Traditional Chinese,
`zh-Hant`). German, French, Italian and Indonesian came on 2026-12-25.
`T()` looks a sentence up by its English in `page_text/<lang>.py`, then in
`site_<lang>.py`; the build names every sentence without a translation. Cue
titles, mistakes, muscles and lesson lines come from the app itself
(`app_strings.py`), so the site follows the style guides in
`Tools/localization/<lang>_glossary.md`. Exercise and stretch names stay
English; page titles start with the name people search for in their language.

A lesson name, film line or interface line of the app can have its own words
on the web: `NAMES` in `page_text/xx.py` (Lunge is the German word for a lung,
so the page says Ausfallschritt). A cue title or mistake of the app that reads badly is
replaced the same way in `xx_src/cues_xx_2.json`, keyed by its English.

A new language needs `site_xx.py`, `xx_src/`, `page_copy_xx_*.py`,
`page_text/xx.py`, its row in `LANGS`, `LANG_NAMES` and `OG_LOCALE`, its
screens (`LANGS` in `app_screens.py`), its words in `search_words.py` and the
words of the play button in the site's `app.js`. “3D · drag to turn” shares its
line with the logo and may have 25 characters.

`wordmark.py` (Blender) made `assets/musq-wordmark.svg` and `wordmark.json`
from the same text as the models' print; rerun only to change the logo.

## The app's studio light (2026-10-22)

The owner liked the web's black lifter more than the app's, so the app now
lights models the web's way (`USDZViewport`): `GymWorkout/Resources/
NeutralStudio.hdr` is model-viewer's own "neutral" environment, built by
`capture/env.html` (its `EnvironmentScene`, captured into a cube map and
unwrapped to a lat-long Radiance file) and halved by `capture/studio_hdr.py`.
The body's specular is turned down to 0.1 (matte, the owner's pick of four
glosses; `lab/model-gloss-options.jpg`) and the model ground is the web's
grey studio (`DS.modelGroundInner`/`Outer`/`Spot`). Stills in `lab/`.

## Pieces

- Viewer: `<model-viewer>` 4.1.0 from jsDelivr with the meshopt decoder
  self-hosted (`assets/meshopt_decoder.js`, meshoptimizer 1.3.0, MIT;
  jsDelivr serves the .cjs as application/node, which browsers refuse).
  Camera theta is `-yaw` in degrees, phi 75°. `gpu_gate()` in the page head
  loads model-viewer only where WebGL runs on a graphics chip; headless
  renderers (PageSpeed, crawlers) and GPU-less devices get the poster with
  a "View in 3D" button instead (`.flat` in style.css, `data-act="3d"` in
  app.js). Before the gate (2026-10-29) PageSpeed timed out on every 3D
  page; after it, lat pulldown scored 99/100/100/100 and the home page
  93/100/100/100 on mobile.
- Waitlist: the Google Sheet "MUSQ Waitlist" in the owner's Drive with
  the bound Apps Script in `waitlist/Code.gs`, deployed as a web app (execute
  as me, anyone can call). GET returns only the count; POST adds a valid,
  new email (honeypot field, formula-safe). The endpoint and the sheet link
  are at the top of `build_site.py`. `/waitlist/` (noindex) opens the
  sheet and can turn on a "View emails" link next to the count on the
  owner's own device.
- Launch: `APP_STORE` in `build_site.py` is set since the app is out: download
  buttons instead of the waitlist forms, and Safari's smart app banner.
- Visits: Cloudflare Web Analytics (`ANALYTICS`), no cookies.
- Preview: `capture/server.py <site> 4174` (the `musq-capture` config) also
  sends parts of a file, which films need to jump to a moment.
- Search engines: Google Search Console has the Domain property
  `sc-domain:musq.app` (verified by a DNS TXT record at Namecheap).
  `sitemap.xml` is submitted there; it names one sitemap per language, so that
  the page report can be read language by language. After pushing a rebuild:
  `python3 indexnow.py` tells Bing and the other IndexNow engines (key file
  `ebb0140d03154f7d807e47e6b9133f88.txt` at the site root); Google has no such
  door for normal pages: all eleven `sitemap-<lang>.xml` are submitted in
  Search Console by themselves too (Google reads a sitemap at once when it is
  sent directly, and only later when the index names it), so send a new
  language's own; then URL inspection → Request indexing for the main new pages
  (about 11 in any 24 hours). Google finds
  the rest by itself: on 2026-12-21 all 227 pages of the first seven languages
  were indexed.
