# Picture review page: design

## Intent

The user judges a picture round from the images that will print, not from
descriptions. Today `/new-quiz` describes the pictures in words while the user
picks the theme and approves the 15 items. Images are fetched only after that
approval, and only the chosen image is cropped. The user sees the real pictures
too late to judge the theme or the items by them.

## Goals

- The user sees 2–3 real candidate images for every candidate item of every
  picture theme before choosing the theme.
- Every candidate is shown cropped to 4:3, the shape the renderer prints.
- The user picks one theme, the items and each item's image on one page, and
  sees the picture sheet those picks make.
- The user's choices return to the conversation as text.

## Non-goals

- Non-picture rounds, the renderer and the difficulty rules do not change.
- No HTTP server.

## Approaches

- Local server that saves clicks to a file: rejected. Ruby 4.0 here has no
  `webrick`, and the project uses no gems, so the server would be hand-written
  socket code.
- View-only page, choices typed in chat: rejected. A review of about 40 items
  needs about 55 typed choices.
- Static page with a copy button: chosen. Chrome opens it from disk with the
  local images, and the pasted choices stay in the conversation.

## Design

### Flow in `new-quiz` for a picture round

1. Sub-agents draft about 20 items for each picture theme the user picks to
   explore.
2. Fetch sub-agents, up to 5 at once, one item each, save 2–3 candidates per
   item to `quizzes/YYYY-MM-DD/images/candidates/`. Each candidate is kept as
   `<theme-slug>-NN-<letter>.original.<ext>`, with a 4:3 crop beside it as
   `<theme-slug>-NN-<letter>.<ext>`. The crop is placed over the identifying
   feature. It is padded with white where content reaches the edge. The rule
   that fetched one item at a time goes: it existed only for Wikimedia's rate
   limit.
3. Claude writes `candidates/manifest.json`: the themes, each theme's items with
   answer and estimated chance, and each item's candidate files.
4. `scripts/picture_review.rb` turns the manifest into
   `candidates/picture-review.html`. Claude opens it in Chrome.
5. The user picks a theme, items and images, and pastes the copied choices into
   the conversation.
6. Verification and dedupe run on the kept items, as for any round. A replaced
   item gets its own fetch and a page with that one item.
7. Each chosen crop is copied to `images/r1-NN.<ext>`.

The section that fetches after the 15 items are approved, and
`contact-sheet.html`, are removed.

### The page

Matches the mockup approved on 2026-11-27.

- A theme selector at the top. One theme shows at a time; picks in the other
  themes are kept when the user switches.
- One row per item: number, answer, estimated chance, the candidates as 4:3
  cells labelled a, b, c. Clicking a candidate picks it; candidate a is picked
  by default. A Drop/Keep button and a comment field.
- A sticky panel on the right: the picture sheet with the current picks, in the
  printed 3-across grid of 4:3 cells, numbered in order. Below it, "N kept of
  15 needed", red while N is below 15. Items kept beyond 15 are spares.
- A Copy choices button, and the same text in a read-only box in case the
  clipboard fails. The text is the theme line, then one line per item of the
  selected theme:

  ```
  Theme: The Big Birthday Round
  big-birthday-03 Harry Potter and the Philosopher's Stone: b
  big-birthday-07 Alice in Wonderland: drop
  big-birthday-11 Moana: a — crop wider
  ```

## Left to the builder

- The manifest's exact JSON shape.
- Whether the page reuses `common.css`'s picture-grid rules or its own.
- Test coverage for `picture_review.rb`, in the style of `test/render_test.rb`.
