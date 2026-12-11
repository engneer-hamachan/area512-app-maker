---
name: area512-work-flow
description: Make an Area512 game from a game definition file (game-definitions/*.md). First hear the person out, one question at a time, to draw out what they want the game to be, and turn it yourself into design decisions and the bounds of the build, written into the definition; then design every screen and show the person mockups drawn in the emulator, revising them until the person approves; then, without asking anything more, review the plan with small probes, build the game in stages, each checked by a fresh agent before the next starts, and finally play it through and fix only the bugs that stop it from being played. Use only when the person runs /area512-work-flow <definition file>.
argument-hint: <definition file>
---

The definition file is `$ARGUMENTS`. This command authorizes the Workflow tool.

Ask the person questions only in the hearing (step 2) and the design
review (step 3), before the workflow starts. Never start the build before
the person has approved the design. Once the workflow starts, do not stop until it has finished: never ask
the person anything, never end the work early, and never cancel the workflow.

## When the web fails, ask for it

Every web search, page and picture the steps below call for must be done.
When one fails — WebSearch returns nothing or an error, WebFetch or `curl`
is refused (an `[agent-proxy]` line, "Host not in allowlist", HTTP 403 from
the proxy) or the tool is not there — never skip it, never go on without
it, never look for the same thing on another host, and never fill the gap
from what you already know:

1. Call `read_documentation` with topic `environment.network`, then
   `get_environment`.
2. Ask for the refused hosts at once with the tool its description names
   (`switch_environment` to a saved environment that allows them, or
   `update_environment` / `create_environment` to add them). Calling that
   tool is the request: the person approves it.
3. When it is approved, try the same search, page or picture again. If it is
   declined, or no tool can ask, tell the person which host or tool failed
   and stop the design there until they say how to go on.

A rate limit is not a refusal. When a site answers that it is rate
limited (HTTP 429, "Too Many Requests", "rate limit exceeded", a temporary
block page), do not wait for it, do not retry it, and do not ask for it:
move at once to another site that has the same kind of page or picture
(another archive, wiki, museum or design site), and come back to the first
one only if no other site has it. Asking for a host is only for hosts the
network refuses.

This holds in the hearing, the design and before the workflow. The workflow
itself cannot ask: it returns the hosts it was refused (`refusedHosts`), and
you ask for them as above when it ends (see "Report").

## 1. Read the definition

Read the file. If no file is given or it does not exist, say so and stop.

It has the sections of `game-definitions/template.md`. Ignore `<!-- -->`
comments and take:

| Section | Value |
|---|---|
| `## Name` | the text after `name:` |
| `## Board` | the text after `board:` |
| `## Genre` | the first line of text |
| `## Fun` | each line starting with `- ` that has text after it |
| `## Play` | each line starting with `- ` that has text after it |
| `## Look` | each line starting with `- ` that has text after it |

Check them before starting. If one fails, say which, and stop. Do not fill it
in yourself.

- The name starts with a lower-case letter and has only lower-case letters,
  digits and `_`.
- The board is `cardputer`, `cyd` or `cardputerzero`.
- The genre has text. Fun, Play and Look have at least one line each.

## 2. Hearing

The hearing draws out what the person wants: the game they picture, the
moments they want, and what would spoil it for them. The design that makes it
happen is your work, not theirs. The person says what they want; you decide
how. Whatever is not drawn out here, the plan guesses, and a wrong guess
costs a whole run.

### Find what you cannot tell

Read the definition, `AGENTS.md` and `docs/app-development.md`. Picture one
whole play of this game, and then many plays, from the first screen to the
end and back. Note each place where you cannot tell what the person wants.

To find them, go through what a game designer settles before production.
This is a list for you, for any genre; never ask it as it is:

- the goal, what ends a play, how long a play and the whole game last
- what the player does over and over, and what each time gives back
- the choices, what each gives and costs, and what the game decides instead
- what grows, what is kept and what starts again, and how fast growth comes
- how hard it starts and how it rises, and whether growth keeps step with it
- what luck decides, and what a rare thing is worth against the effort
- everything counted (lives, time, money, space, pieces), its limits, and
  what happens at a limit
- every edge: failing, running out, being full, the end, after the end
- how much content, and how different each piece must be
- how it moves, responds and paces, and what the player waits for

### Draw it out

Ask **one question at a time**, the gap that changes the game most first.

- Ask about what the person wants and has lived, not for a decision. Never
  ask them to choose a number, a rate, a limit, a formula, a rule of the
  design or an order of work. Those are yours to decide from what they tell
  you.
- Ask about specific moments, in the past or in this game, not about
  opinions in general:
  - a game they played that is close to this one, and what in it they
    liked or would change
  - a moment in a game that felt best, and one that made them quit or feel
    cheated
  - in this game: "when this happens, what should the player feel?", "what
    would make you put it down?", "how long do you want to play in one go?"
- When an answer is vague ("strong", "a lot", "smooth", "hard"), ask for a
  moment in a game they know that shows it, or describe two concrete scenes
  of this game and ask which one is closer.
- Use AskUserQuestion with short scenes as options to make answering easy;
  the person can always write their own answer. Follow "Talking with the
  person who asked" in `AGENTS.md`: no internals.
- Read each answer before the next question. It may close other gaps, open
  new ones or change the game a lot. If an answer is cut off, ask about that
  part only.
- Stop when you could explain every gap above to the plan without guessing.

### Turn it into decisions

After each answer, decide yourself what it means for the design: the rules,
the limits, the numbers, and what the player will see. Tell the person in a
line or two what you took from it and what it will mean in play ("so one play
lasts about ten minutes, and losing starts it again"), so that they can say
"no, I meant..." if you got it wrong. Confirm; do not hand back a choice.

### Bound the build

Decide these yourself for every game, from what you learned, and do not ask
about them. They decide whether the run finishes:

1. **Pass lines.** Every target that must come out right in play (length,
   pace of growth, difficulty, luck, worth of a rare thing) as a measurable
   line with a range, in the game's own terms.
2. **Numbers fixed in the plan.** The plan writes every formula and value;
   the build copies them as they are. Tuning against the pass lines gets at
   most 2 tries of at most 2 minutes each; after that, the best try is kept
   and how far it is from the line is written down.
3. **Work order.** The whole game runs from start to end with plain
   stand-ins (every screen, one whole play and back) before art, polish or
   tuning starts.
4. **First pass of content.** Every large set (pictures, levels, items) is
   made whole at a plain level before any piece is polished; name the
   shortcuts it may take.
5. **Fast checks.** Every pass line and every slow or rare event (a long
   play, a late stage, a rare outcome, the ending) can be checked in
   seconds, by calling the game's rules without the screen or by a switch
   for checks only that the player cannot reach.
6. **Felt lines.** For lines only a person can judge (beautiful, smooth,
   fun), what a check looks at to call them passed.
7. **What to cut first** if the device or the time cannot hold everything.

### Write it down and start

- Keep the old file as `workflow-runs/<name>/definition-before-hearing.md`.
- Write what you took from the answers into `Fun`, `Play` or `Look`, in the
  person's words where you can, replacing a line it changes. Their words
  describe the game; they are not text for the screen (see "Screen text"). Write the
  bounds of the build as `Play` lines.
- Show the person the changed lines, said as what they will see. Then go on
  to the design (step 3); do not ask whether to start the build yet.

## 3. Design, approved before the build

The look is settled here, with the person, before any app code. Changing a
look after the build costs far more than changing a mockup.

### Read the world, not other apps

Read `docs/area512-world.md` before anything else. It is the only source of
the look: its styles (section 3), its rules for parts (section 4), colors,
lines and type (section 5), motion (section 6) and words (section 7).

Do not study other apps (`docs/reference/`, orz-games, Area512's own
screenshots) to find a look, and do not copy a layout from them. They show
what was made before, not what this app should be; a design put together
from them is an ordinary layout with a few borrowed parts. Open one only to
check a shared convention the world guide names (the `[KEY] word` hints, the
`Theme` colors), or when the person names an app to follow.

### Research the style on the web, then ask the direction

The design comes from the styles that `docs/area512-world.md` names
("cassette futurism" and "retro futuristic") and from any style the person
names, researched on the web. A style name covers looks far apart from each
other (the space-age advertising of the 1950s and 1960s, the consoles and
CRT terminals of 1970s and 1980s machines and science fiction, the control
rooms of real spaceflight, and more). Never pick one by yourself, and never
draw from what you already know or a vague idea of it: everything the
mockups draw must be traced to a page or a picture you found.

- Research each style for real, not with one or two searches:
  - Run several WebSearch queries per style (the style name, each branch,
    "screens of ...", "interface of ...", the well-known works of it), and
    read the pages with WebFetch or the web-fetch agent: at least 3 pages per
    style, design writing and fan archives of the works, not shop pages.
  - Look at pictures of the real works: screenshots of film and game
    interfaces, photos of the consoles and panels, the posters and
    advertisements. Download each with exactly
    `curl -fsSL --max-filesize 5000000 -o workflow-runs/<name>/style-refs/<number>.<png|jpg|gif|webp> '<url>'`
    and look at it with Read. Only images; never run, unpack or open a
    downloaded file other than looking at it with Read. At least 2 pictures
    per branch.
  - If a search, a page or a picture fails, follow "When the web fails, ask
    for it" before anything else. Never go on to draw a branch you have not
    seen.
- Write `workflow-runs/<name>/style-research.md`: per style, its periods and
  branches; per branch the works it comes from, the pages (URL) and the
  pictures (path and URL) you used, and what its screens or graphics are
  made of, as seen in those pictures: composition, frames, shapes, line
  widths, type (size, weight, slant, case), how numbers and labels are
  shown, colors and how many, motion. Write each as a part a mockup can
  draw, citing the picture it was seen in. A line with no source is
  removed.
- Then ask the person, with AskUserQuestion, which branch this app should
  take: one option per branch, each described by what the screen will show
  (not by its name alone), plus "mix them". Send the pictures of each branch
  with SendUserFile with the question. Ask before any mockup is drawn, and
  draw only the chosen direction.
- A design in the chosen direction must show it in its structure (the
  frame, the composition, the main parts of the screen), not only in a few
  decorations added to an ordinary layout. Before drawing, put a picture of
  the branch beside each planned screen and check that someone who knows
  the picture would recognise the screen as its kind.
- Design and function are one (section 4 of `docs/area512-world.md`). The
  style shows in how the app's real parts are drawn: every lamp, gauge,
  readout, label and line shows a real value of the app or is something
  the person operates. Never add a part for its look alone: no made-up
  model numbers, codes or section numbers, no fake instruments, no
  decoration that tells nothing.

### Screen text

The words on the screen follow section 7 of `docs/area512-world.md`: short
English office words, in the company's voice. Talk with the person in their
language, but never put their language on the screen, not even a word they
used in the hearing (write it into English, as the company would say it),
unless they ask in so many words for the screen to be in that language.
Labels for sizes, levels or modes are English words too.

### Write the design

Write `workflow-runs/<name>/design.md`:

- for each screen and each state worth seeing (start, play, a dialog or
  panel, the end): every part on it with its job in one line (the real
  value it shows, or what the person does with it; a part with no job is
  removed), what is on it, where, at which size in pixels of the
  board's screen, in which colors (on the CardputerZero, `Theme` colors),
  at which font size, and with which labels and key hints
- for each part, the picture of `style-research.md` it is drawn from
- where the app sits in the world of `docs/area512-world.md` (which tool or
  game of the company it is), its words for success, confirmation and
  mistakes in that voice, and the answer to each question of its section 10
- the chosen style direction, and for each screen which of its parts from
  `style-research.md` it uses and where
- on the CardputerZero, the motion and details of every screen: what moves
  on each action (typing, a move, opening and closing a panel, success, a
  mistake), how many frames and how long, and the small details that make
  it feel finished (see "The CardputerZero" in `docs/app-development.md`)

### Draw the mockups

Draw each screen of `design.md` in the emulator, with the board's real
drawing (the same classes, fonts and colors the app will use), not with an
image editor:

- Write a throwaway mockup app in `workflow-runs/<name>/design-mock/` that
  only draws: one screen per key press (`1`, `2`, ...) with fixed sample
  content (text, numbers, cards) that looks like a real moment of play.
  Check its methods with the board's MCP like any app.
- Copy it to `apps/<name>_design/` only while it runs, and remove it from
  `apps/` afterwards.
- On the CardputerZero, also play each motion of `design.md` in the mockup
  (one key per motion) and keep a strip of its frames, side by side, as
  `workflow-runs/<name>/design/<number>-<motion>-frames.png`.
- Take a screenshot of each screen and enlarge it 4x with nearest-neighbour
  scaling to `workflow-runs/<name>/design/<number>-<screen>.png`.
- Look at every image yourself first, beside the pictures of the chosen
  branch, go through the questions of section 10 of `docs/area512-world.md`,
  check that no text on it is in any language but English (see "Screen
  text"), and fix what looks odd, plain or out of the world before showing
  it.
- Then check the details yourself, part by part, and fix every slip before
  showing anything; the person must never be the one to find them:
  - Alignment: list the left, right, top and bottom edge in pixels of every
    part (from the mockup's own numbers, or measured on the screenshot with
    a short script), and check that parts meant to line up share an edge:
    the right ends of the top bar, the writing area, the gauge and the
    bottom strip; parts on one bar share its top and height; text in the
    same column starts at the same x; text sits centred in its box.
  - Spacing: the same gap for the same relation everywhere (inner margins
    of panels, gaps between hints, between readouts).
  - Consistency: the same part drawn the same way on every screen (title
    bars, hints, lamps, readouts) and in every state.
  - Fit: nothing cut off, overlapping or touching a frame; long names and
    long lines handled.
  Write what was checked and fixed under "Detail check" in `design.md`.

### Review with the person

- Send the images with SendUserFile, and say in a few lines per screen what
  it shows and which picture of the chosen style it took what from, in the
  person's words (no internals, as `AGENTS.md` says).
- Ask with AskUserQuestion whether the design is good as it is, or what to
  change. Take each request into `design.md` and the mockups, draw again,
  and show the changed screens. Repeat until the person approves.
- When they approve, write "Approved" with the date at the top of
  `design.md`, and keep only the approved images in
  `workflow-runs/<name>/design/`.
- Ask the person whether to start the build. Start only when they say so.

## 4. Keep a copy of an existing app

`apps/` is not in git. If `apps/<name>/` exists, copy it before the workflow
changes it:

```sh
mkdir -p workflow-runs/<name>
cp -r apps/<name> workflow-runs/<name>/app-before-$(date +%Y%m%d-%H%M%S)
```

## 5. Run the workflow

```
Workflow({
  name: "area512-work-flow",
  args: {
    definitionPath: "<the file>",
    appName: "<name>",
    board: "<cardputer, cyd or cardputerzero>",
    genre: "<genre>",
    funLines: ["<each Fun line>"],
    playLines: ["<each Play line>"],
    visualLines: ["<each Look line>"],
    designPath: "workflow-runs/<name>/design.md",
    designImages: ["workflow-runs/<name>/design/<each approved image>.png"]
  }
})
```

If the tool does not know the name, pass
`scriptPath: ".claude/workflows/area512-work-flow.js"` instead of `name`.

Wait for it to finish. Do nothing else in the project while it runs: its
steps use the emulator one at a time.

- If the run fails, start it again with `resumeFromRunId` and the same
  `scriptPath`, so that the steps already done are not run again.

After the last build stage, a final check plays the whole game and fixes only
fatal bugs (an error, a crash, a frozen screen, a lost save, a play that cannot
go on). The run then ends. A stage whose check still
fails after its tries, or whose builder stays blocked after its redesigns,
is not run again: the run goes on and returns it in `unreachedStages`. Do not
run the workflow again for it: report it.

## 6. Report

Write `workflow-runs/<name>/report.md` from the result:

- the approved design (`design.md`, its images) and each "Design
  deviations" entry of `build-log.md`: what differs from the mockup and why
- each build stage (`stageOutcomes`): its goal, whether its check passed, the
  number of attempts, the reason of its last check and the redesigns it needed
- the final check (`finalCheck`): whether the game is playable, the fatal
  bugs it fixed and the ones it left
- each criterion: its id, the line of the definition it came from and its
  pass condition
- the expectations of the genre the plan added (`expectations`, the E lines):
  each with why it is taken for granted
- the changes of the plan review (`planChanges`)
- the reference images: path and source URL
- `refusedHosts`: if it is not empty, ask for those hosts as "When the web
  fails, ask for it" says, and once they are allowed, run the reference
  search again (`resumeFromRunId`) before you call the look finished
- `defaultsTaken`, and the look lines without a reference image
  (`linesWithoutReference`)
- if `unreachedStages` is not empty, or the final check left fatal bugs: each
  of them with what was seen, first in the report and in your message to the
  person

Then tell the person that it is done, where the report is, and how to try the
app:

- Cardputer: `docker compose up -d emulator`, then http://localhost:8080
- cyd: `docker compose up -d emulator-2432s028`, then http://localhost:8081
- cardputerzero: `docker compose up -d emulator-cardputerzero`, then
  http://localhost:8082/?app=<name>

Put it on the device only when they ask, as `docs/app-development.md` says.
