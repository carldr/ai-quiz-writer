---
name: new-quiz
description: Generate a new pub quiz round by round, with web-verified answers, no repeats from past quizzes, and rendered printable sheets. Use when the user asks to create/generate a quiz. Takes the quiz date as argument.
---

# New quiz

Claude follows this file as instructions when it builds a pub quiz with the
user. Claude proposes themes, drafts and verifies the questions, and renders
the printable sheets; the user picks the themes and approves each round. To
change how a quiz is made, edit this file.

Generate a pub quiz for the date given as argument (ask if missing). Work
one round at a time; never move to the next round without approval. If the
user suggests a round or questions for another round while one is being
set, queue the request and say so in one line. Take it up only once the
current round is approved and its final verification (step 9) is done.

Before anything else, check that the tools the quiz needs are present:
`curl_chrome150` from curl-impersonate (`command -v curl_chrome150`), which
fetches images from sites other than Wikimedia; Google Chrome at
`/Applications/Google Chrome.app` and the iCloud Drive folder
`~/Library/Mobile Documents/com~apple~CloudDocs/`, which `scripts/render.rb`
needs; and `ruby`, `sips` and `file`. If any is missing, name it and ask the
user whether to continue without it.

First, if SUGGESTIONS.md holds any suggestions, say how many and offer to run
`/vet-suggestions` before starting; the quiz draws only on vetted entries, in
CORPUS.md. Then read CORPUS.md.

## Structure

Default: Round 1 picture (15 questions, / 15), then four rounds of 10, final round general knowledge (20 questions, / 20). Total 75. Round 2 is multiple choice, or true/false in about one quiz in three (check ROUND-HISTORY.md for how recently round 2 was true/false), usually themed (past examples: Size Matters, Guess the Year, Fictional Places). Rounds 3–5 mix gimmick rounds and themed open rounds; occasionally one of them is a second multiple-choice round. Ask up front if the user wants a different shape. Then propose 4–5 candidate themes for the quiz, drawn from the date, the season, any special events near it, and any CORPUS.md round that suits the date (a Dead or Alive round for a Halloween quiz), as a checklist — the user picks the ones they like, and none is a fine answer. Each picked theme colours one round only, usually the picture round or round 2, never the whole quiz; fold the picked themes into the per-round theme proposals below.

An anniversary or event near the date that the user does not pick as a theme still earns a question or two, dropped into whichever rounds fit — never a full round. Include a few questions about things happening in the week around the quiz date, but the quiz must not become a current-affairs quiz unless a round is specifically that. Propose a sports round only for a special event such as an Olympics or a World Cup, or when ROUND-HISTORY.md shows no sports round in the last six months.

Study `OLD-QUIZZES.md` and every `quizzes/*/quiz.md` for tone and the kinds of
gimmick rounds used before (connections, anagrams, true/false, "X or Y?",
single-letter answers, headlines...). Gimmicks may be reused; questions may
not.

Questions in every round must work for a mix of ages.

## Difficulty

Target an average team score of 70% in every round, about 52 of 75 overall,
with teams bunched close together.

Within a round, difficulty runs on a curve: most questions are easy or
gettable, and a short tail is hard. For a round of 10, roughly:

| Questions | Chance an average team gets each |
|---|---|
| 3 | 95%, obviously easy |
| 4 | 75% |
| 2 | 50% |
| 1 | 20%, only the strongest teams |

That averages 7 in 10. Scale the same shape to rounds of 15 and 20.

Rounds 1–5 are accessible: a team that does not know an answer can still reach
it, by recognising a face, ruling out an option, or making an educated guess.
In a multiple-choice round 2, each question has at least one silly option
that any team can rule out. In a true/false round 2, most statements are ones
a team can reason out. Either way, a team guessing a lot still scores 70%. Round 6, general knowledge,
needs the answer to be known, which makes it the distinguisher: the average
is still 70%, but the stronger teams pull ahead there.

In rounds 1–5, a misjudged question should be too easy, never too hard. When a
question's difficulty is uncertain, choose the more accessible version.

Difficulty is set by wording. To move a question along the curve, reword it
before replacing it: add or remove clues, or switch between open and multiple
choice. After two rewordings that still miss, replace it.

A hard fact can become an easy, surprising question as multiple choice or
true/false. Asked openly, "What were Simon & Garfunkel first called?" is
rarely answered. "True or false: Simon & Garfunkel first recorded as Tom and
Jerry" is a fair guess, and a team that gets it wrong is still glad to learn
it. A fact that is fun to learn earns its place this way, even when it is too
hard to ask openly.

Write short, plain questions by default: everyday words, one clause where
possible, and the clue that matters stated plainly. In a long question, one
misheard word can change the answer. Lengthening a question to add a clue is
a fair way to make a hard question easier, and better than replacing it.

Aim for two or three trick questions per quiz, in whichever rounds suit them;
fewer is fine when the rounds don't lend themselves to one. In a trick
question, the premise misleads. The question assumes something that is not
true, and the answer overturns that assumption. "How many times did Alfred
Hitchcock win the Oscar for Best Director?" is one: the question assumes he
won, and the answer is none. A team that stops to question the premise can
reach the answer. A trick question sits in the hard tail of its round's
curve.

A question with a true premise and a tempting wrong answer is a hard
question, not a trick. "Which actress has won the most acting Oscars?"
tempts teams to say Meryl Streep, but the question's premise is true, and
the answer is Katharine Hepburn.

A trick question is not a technicality. When the right answer holds only under
a classification or definition most of the room would reject, such as Cyprus
counting as Asia because the UN's regions put it there, teams feel cheated
rather than caught out. Drop the question.

## Per round

1. Read ROUND-HISTORY.md and CORPUS.md, then propose 3–4 round
   themes with a one-line description each, as a checklist — the user can pick more
   than one. Do not propose a theme used in a recent quiz. CORPUS.md
   holds rounds and questions ready to use; draw on
   it rather than starting from nothing, and say in the proposal which themes
   come from it. Everything in that file is a candidate, and no question and
   answer pair in it is taken literally: rephrase a question or change its
   format to fit the round, as the Difficulty section describes. It still goes
   through steps 4 to 8 in full, and its answers are re-verified and
   re-deduped from scratch.
2. Start a sub-agent per picked theme, in parallel, each generating example
   questions for its theme. Give each sub-agent ROUND-HISTORY.md to read for
   tone and to avoid recent overlaps, and the Difficulty section to pitch its
   questions against. For a picture round, each sub-agent returns about 20
   items, each with its answer, its estimated chance and the picture it
   needs. Then fetch the pictures, as the Picture round section says, before
   step 3.
3. Present the example questions for every picked theme. The user picks the final
   theme. For a picture round, the user picks the theme, the items and the
   images on the picture review page.
4. Start a sub-agent to review the chosen theme's questions, then offer the
   sub-agent's improvements or changes to the user. Give it the Difficulty
   section; it rates each question's chance of being answered by an average
   team, and flags a round whose average misses 70% or whose ratings do not
   follow the curve.
5. Draft the full round in the quiz file format (see docs/quiz-format.md).
   Where an answer is surprising or has an interesting story behind it, add
   a bracketed note of trivia for the quizmaster to read out with the
   answer. Not every answer needs one, but err towards adding them: the
   quizmaster can skip a note, so too many costs little. Always add a note
   that answers the obvious follow-up a team will ask on hearing the answer.
   "Which actor was first cast as Indiana Jones but couldn't get out of a TV
   contract? — Tom Selleck" makes every team ask "which TV show?", so the
   note says "Magnum, P.I.". A note must be about what the question
   asks: "Which Beatle mortgaged his house to produce Life of Brian?" earns a
   note on how he came to fund it. A fact about the person or film that has
   nothing to do with the question, such as an actor's early career or where
   their stage name came from, does not qualify. In a picture round, add a
   note only where the answer or the picture is surprising, such as the
   hours an actor spent in make-up for the role.
   Include only trivia confirmed by sources you are certain of. A repeated
   myth is as bad as a wrong answer, so cut any note in doubt. For example: "George Harrison (he
   set up HandMade Films to make it after EMI pulled out; Eric Idle called it
   'the most expensive cinema ticket ever issued')". Verify the trivia with
   the answer in step 6. Never put a clue to the answer in the question
   because it makes good trivia; keep it for the note.
6. Verify EVERY answer with web search, for the spares as well as the main
   questions, before the list is first shown to the user. Check that each
   clue is still true today and that no other answer fits it. A question the
   user has kept while the list was cut down must never be rejected
   afterwards. Correct or replace any question whose answer cannot be
   confirmed or could be argued; if in doubt, replace it.
7. Dedupe, for the spares as well as the main questions and before the list
   is first shown: grep OLD-QUIZZES.md and every quizzes/*/quiz.md for each question's
   key fact (search for the answer and for distinctive question words, not the
   whole sentence). The grep only finds candidates. A question is a repeat
   only if it asks for the same fact as an old one, even worded differently.
   A new question that merely shares its answer with an old one is fine.
   Replace any repeat. Within the quiz being generated, though, no answer
   may appear twice — check the round against the rounds already approved.
8. Show the round to the user, with each question's estimated chance of being
   answered and the round's expected average against 70%. Apply requested
   swaps (re-verify and re-dedupe replacements) until approved. While the
   round is being shaped, show the spares in the same list as the main
   questions, ordered with them. Change only what the user asks to change;
   never drop, add or replace a question, or change what a clue refers to,
   without first asking which. Once the user agrees the wording and order,
   cut the list down to the round's size, asking which to drop. Throughout
   review, whenever a question is changed, suggested, queried or clarified,
   repeat that question and its answer in full, never by number or
   description alone.

   The user cannot hold a whole round in mind, and rereading settled
   questions wastes their time. Keep each question either settled or open:
   - A question is settled when the user accepts it, changes it to their
     own wording, or picks one of the versions offered.
   - At each turn, show the open questions in full, with their numbers and
     chances. Do not show settled questions again.
   - Under the list, give one line with the settled count and the
     round's expected average, such as "8 settled; round average 52%".
   - When the user asks to see a question or a list, show it exactly as it
     stands. Do not rewrite it, and do not offer new versions unasked.
   - Show the whole round again only when the user asks for it, and at
     approval.
9. Once the user approves the round, start a fresh sub-agent to verify the final
   text of every question, from the round as it now reads rather than as it was
   drafted. The sub-agent in step 4 reviewed an earlier version of the round,
   and every question written or reworded since then has been checked only by
   whoever wrote it. Give the new sub-agent the round and nothing else. Its
   report covers every question: the confirmed answer, the source, and any
   answer that could not be confirmed or that is wrong. Act on the report before
   moving to the next round.
10. Delete from CORPUS.md every entry the approved round used: a whole round
    entry, or a single question. CORPUS.md then never offers anything this
    quiz has already used.

## Picture round

The user judges a picture round from the images that will print. Fetch them
after Per round step 2, for every theme the user picked to explore, before
the user picks the theme.

1. Fetch 2–3 candidate images per item into
   `quizzes/YYYY-MM-DD/images/candidates/`. Start one sub-agent per item, up
   to 5 at once. Tell each sub-agent:
   - Use whatever source gives a good image. curl_chrome150 passes most bot
     checks, and an archived copy of a page often works where a site blocks
     direct requests.
   - Rate limits, such as Wikimedia's, are expected. Wait and retry rather
     than give up.
   - Check every download with the file command, and look at it to confirm
     it shows the right subject, alone, with no captions, text or logos.
   - Prefer an image close to 4:3, the shape of the printed grid cell.
   - Save each download as `<theme-slug>-NN-<letter>.original.<ext>`, with
     the image's real extension, and keep it.
   - Save a 4:3 crop of it beside it as `<theme-slug>-NN-<letter>.<ext>`.
     The renderer cuts off any part of an image outside 4:3, so place the
     crop over the feature that identifies the subject, such as a face or a
     logo, wherever it sits in the image. Keep any other clues needed to
     identify it inside the crop. Crop with sips when the edges are only
     background. Pad with white when content reaches the edges, as it does
     in a logo or a flag.
   - Look at each crop and confirm that the subject is still identifiable.
   - Report each file's pixel size and source.
2. Write `candidates/manifest.json`: the number of items the round needs,
   the themes, each theme's items with their answers and estimated chances,
   and each item's cropped candidates. The format is in
   `scripts/lib/picture_review_page.rb`.
3. Run `ruby scripts/picture_review.rb quizzes/YYYY-MM-DD`. Open the page it
   prints with `open -a "Google Chrome" <path>`. Tell the user to pick a
   theme, the items and their images, and to paste the copied choices.
4. Act on the pasted choices. They set the theme, the items kept and each
   item's image. Act on each comment, such as "crop wider", and show the
   changed item again.
5. Run Per round steps 4–9 on the kept items. A replaced item gets its own
   candidates, numbered with the theme's next unused NN. Write a manifest for
   it alone, `replacement-<theme-slug>-NN.json`, with one theme, that one item
   and `needed` set to 1. Run
   `ruby scripts/picture_review.rb quizzes/YYYY-MM-DD replacement-<theme-slug>-NN.json`.
   It writes `replacement-<theme-slug>-NN.html` and keeps the full review page.
6. Copy each chosen crop to `images/r1-NN.<ext>`, numbered in round order,
   to match the quiz file. Keep the candidates directory.

Image rights are not a concern.

## Gimmick rounds

Guidance for particular gimmick rounds. This list is not exhaustive yet; add
a round here once a version of it has worked.

### Answer Smash

Each question gives two clues, and the two answers overlap into one phrase:
the end of the first answer is the start of the second, as in Big Ben
Affleck or Tony Blair Witch Project.

- Keep each clue short and a little open, so that on its own it could point
  to more than one answer and only the pair pins it down. The challenge is
  finding the two answers that overlap, not decoding either clue. "London
  bell / Batman actor?" works; "Actor who played Batman and married Jennifer
  Lopez" names one answer outright and makes the question trivial. Clues so
  vague that neither half can be reached make it unfair.
- Order the questions strictly by difficulty, easiest first, and end on a
  fun, very long answer, such as A Town Called M-Alice's Adventures in
  Wonderland.
- Score one point for the full smash, with no half points.
- Give two worked examples in the round's instructions, so teams see the
  shape before the first question: one that overlaps on a whole word, as in
  Elton John Lewis, and one that splits a word, as in Buda-pesto. Neither
  example may be a question or answer elsewhere in the quiz.
- Give no trivia notes. The answer is the joined phrase, so there is
  nothing for a note to explain.

## Finish

1. Write quizzes/YYYY-MM-DD/quiz.md (format: docs/quiz-format.md).
2. Run: ruby scripts/render.rb quizzes/YYYY-MM-DD
3. Fix any parse errors, and report the three PDF paths.
4. Report the expected score for each round and for the quiz, against the
   target of about 52 of 75.
5. Add the new quiz's rounds to the top of the ROUND-HISTORY.md table, which
   runs newest first.
6. Check that CORPUS.md holds nothing this quiz used; each round's entries
   were deleted when it was approved. A CORPUS.md round the user passed over
   is dropped. Only when the user asks to keep one, add its theme to the Round
   ideas in SUGGESTIONS.md as a one-line idea, without its drafted questions,
   so that `/vet-suggestions` vets it like any other suggestion.
