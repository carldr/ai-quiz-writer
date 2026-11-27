# Picture Review Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the user choose a picture round's theme, items and images from a page that shows the real candidate images cropped to 4:3, and copy the choices back to the conversation.

**Architecture:** `scripts/picture_review.rb` reads `candidates/manifest.json` and writes a self-contained `candidates/picture-review.html`, with its CSS and JS inlined from `scripts/render/` and the manifest embedded as JSON. The page runs entirely in the browser. `/new-quiz` is changed to fetch and crop candidates before the theme is chosen, and to use the page.

**Tech Stack:** Stock Ruby 4.0 (`json`, `cgi`, Minitest), plain JS and CSS, headless Chrome for the page test.

**Spec:** `docs/superpowers/specs/2026-11-27-picture-review-design.md`

**Mockup:** `/private/tmp/claude-501/-Users-carl-Development-ai-quiz-writer/b70b9928-1da8-4c2d-9de7-315353451d01/scratchpad/mockup/template.html` is the page the user approved. Port its layout and behaviour; it is a throwaway and may be gone, so the steps below restate what matters.

## Global Constraints

- No gems, no HTTP server. Stock Ruby only.
- Style by class, never by element; class names in full, not abbreviated (AGENTS.md).
- The page grid matches the printed picture grid: 3 across, 4:3 cells, `object-fit: cover`.
- Every name says the whole thing it is (`picture_review_page`, not `page`).
- Code comments follow ASD-STE100 sentence rules (user's CLAUDE.md).
- Copied text format, exactly:
  ```
  Theme: <theme name>
  <theme-slug>-<NN> <answer>: <letter|drop>[ — <comment>]
  ```

## Review Focus

1. An answer with an apostrophe, quote, `&` or `<` (Harry Potter and the Philosopher's Stone) shows as typed and does not break the page. The mockup used unescaped `innerHTML`; build DOM nodes with `textContent` instead.
2. An item with 1 or 2 candidates, not 3, renders and copies its letter correctly.
3. An answer or name containing `</script>` does not end the embedded JSON early.
4. A theme with fewer items than `needed` shows the red count and still copies.
5. A manifest that names a candidate file not on disk fails at build time with the file's path, not as a broken image in the browser.

---

### Task 1: Picture review page builder

**Files:**
- Create: `scripts/picture_review.rb` (entry point)
- Create: `scripts/lib/picture_review_page.rb`
- Create: `scripts/render/picture-review.css`, `scripts/render/picture-review.js`
- Create: `test/picture_review_test.rb`
- Create: `test/fixture/candidates/manifest.json` and four tiny images it names (copy any small JPG/PNG; two themes, one item with 2 candidates, one answer `Harry Potter and the Philosopher's Stone`, one answer containing `</script>`)
- Modify: `AGENTS.md` (Commands: add the build command and the test command)

**Interfaces:**
- Produces: `PictureReviewPage.build(candidates_dir) -> String` (the path written, `<candidates_dir>/picture-review.html`). Raises `RenderError` (from `scripts/lib/quiz.rb`) when `manifest.json` is missing, invalid JSON, a theme slug repeats, or a candidate file is missing; the message names the path or slug.
- Produces: `ruby scripts/picture_review.rb quizzes/YYYY-MM-DD` builds from `quizzes/YYYY-MM-DD/images/candidates/`, prints the HTML path, and `abort`s with the error message on `RenderError`.
- Manifest shape (candidate paths relative to the candidates directory):
  ```json
  {"needed": 15,
   "themes": [{"slug": "big-birthday", "name": "The Big Birthday Round",
               "items": [{"id": "01", "answer": "Rocky", "chance": 95,
                          "candidates": ["big-birthday-01-a.jpg", "big-birthday-01-b.png"]}]}]}
  ```

- [ ] **Step 1: Write the failing tests** in `test/picture_review_test.rb`:
  - `test_build_writes_page_beside_manifest`: returns `<fixture>/candidates/picture-review.html` and the file exists.
  - `test_page_references_every_candidate`: every candidate filename appears in the HTML.
  - `test_missing_candidate_file_is_an_error_naming_it`: copy the fixture to a tmpdir, delete one image, `assert_raises(RenderError)` and the message includes that filename.
  - `test_repeated_theme_slug_is_an_error`
  - `test_missing_manifest_is_an_error_naming_the_path`
  - `test_script_end_tag_in_data_is_escaped`: the HTML contains exactly one `</script>` per inlined script block; the fixture's `</script>` answer appears as `<\/script>`.
  - `test_page_in_chrome_shows_answers_and_default_choices`: run Chrome `--headless=new --allow-file-access-from-files --virtual-time-budget=3000 --dump-dom` on the built page; assert the DOM contains `Harry Potter and the Philosopher's Stone` as text, and the choices textarea contains `Theme: <first theme name>` and `<slug>-01 <answer>: a`, and for the 2-candidate item `: a`. Skip with `skip` if `Cli::CHROME` is absent.
- [ ] **Step 2: Run** `ruby test/picture_review_test.rb` — expect failures (`cannot load such file`).
- [ ] **Step 3: Implement `PictureReviewPage.build`** — read and validate the manifest. The page inlines only its own `picture-review.css`, which copies the grid rules from `common.css` (`.picture-grid`, `.picture`, `.picture img`); the page is not a printed sheet. Embed the manifest as `const pictureReviewData = <JSON with "</" replaced by "<\/">;` before the inlined JS. Candidate `src` stays relative, so the page works from its own directory.
- [ ] **Step 4: Implement `picture-review.js`** with the mockup's behaviour: theme radio selector (picks per theme kept across switches); per item a row with number, answer, chance, candidates labelled `a`, `b`, `c` (click picks, default `a`), Drop/Keep button, comment input; preview panel of kept items in order with their picks, numbered from 1; `"<kept> kept of <needed> needed"`, class `preview-count-short` when not equal; Copy choices button using `navigator.clipboard.writeText`, falling back to select + `document.execCommand("copy")`; the read-only textarea always holds the text, set through `textContent` so Chrome's `--dump-dom` shows it. Build nodes with `textContent`, never by interpolating data into `innerHTML`. Update only the output and preview on comment input, so the input keeps focus.
- [ ] **Step 5: Run** `ruby test/picture_review_test.rb` and `ruby test/render_test.rb` — expect all pass.
- [ ] **Step 6: Manual check** — build a page from the fixture, open it in Chrome, click a candidate, drop an item, type a comment, switch theme and back, press Copy; confirm the clipboard holds the text in the format above.
- [ ] **Step 7: Commit**
  ```bash
  git add scripts/picture_review.rb scripts/lib/picture_review_page.rb scripts/render/picture-review.css scripts/render/picture-review.js test/picture_review_test.rb test/fixture/candidates AGENTS.md
  git commit -m "Add the picture review page builder"
  ```

### Task 2: Change `/new-quiz` to review real pictures before the theme is chosen

**Files:**
- Modify: `.claude/skills/new-quiz/SKILL.md` (Per round steps 2–3 for a picture round; replace the whole "Picture round" section)

**Interfaces:**
- Consumes: the manifest shape and `ruby scripts/picture_review.rb quizzes/YYYY-MM-DD` from Task 1.

- [ ] **Step 1: Edit Per round step 2** — delete "no images are fetched at this stage"; say a picture round's sub-agents return about 20 items per theme, each with its answer and estimated chance.
- [ ] **Step 2: Rewrite the "Picture round" section** to run between Per round steps 2 and 3, in this order:
  1. Fetch 2–3 candidates per item for every explored theme, into `quizzes/YYYY-MM-DD/images/candidates/`, with sub-agents up to 5 at once, one item each. Keep the existing sub-agent instructions (any source, `curl_chrome150`, archived copies, wait on rate limits, check with `file`, look at each image, no captions or logos, report pixel size and source).
  2. Each sub-agent saves the download as `<theme-slug>-NN-<letter>.original.<ext>` and a 4:3 crop beside it as `<theme-slug>-NN-<letter>.<ext>`, placing the crop over the identifying feature; crop with `sips` when the edges are background, pad with white when content reaches the edges. It looks at the crop and confirms the subject is still identifiable.
  3. Write `candidates/manifest.json` (shape as in Task 1); run `ruby scripts/picture_review.rb quizzes/YYYY-MM-DD`; open the page in Chrome with `open -a "Google Chrome" <path>`; tell the user to choose and paste the copied text.
  4. The pasted text sets the theme, the items and each image; a comment such as "crop wider" is acted on and the item shown again.
  5. Per round steps 4–9 then run on the kept items. A replaced item gets its own fetch and a page with that one item (a manifest with one theme and one item).
  6. Copy each chosen crop to `images/r1-NN.<ext>` in round order. Keep the candidates directory.
  Remove "After the 15 items are approved", the one-at-a-time rule, `contact-sheet.html`, and the separate re-aspect step.
- [ ] **Step 3: Check** — `grep -n "contact-sheet\|one at a time\|no images are fetched" .claude/skills/new-quiz/SKILL.md` returns nothing.
- [ ] **Step 4: Commit**
  ```bash
  git add .claude/skills/new-quiz/SKILL.md
  git commit -m "Review real, cropped picture candidates before choosing the theme"
  ```
