---
title: Writing the docs
description: How clanker's documentation is written, how its code is checked, and what every page must have.
---

# Writing the docs

This page is for anyone who writes a page of clanker's documentation.
The documentation has one aim: that people start using clanker, and keep
using it. Every rule here serves that.

## Before you write: which kind of page

Every page is one of four kinds. A reader should always know which one
they are on, so never mix them on one page: link instead.

| Kind | It is for | It reads like | Where it goes |
|---|---|---|---|
| Tutorial | learning, by building something | a lesson | `tour/`, `tutorial/` |
| How-to guide | one task, for someone who knows the basics | a recipe | `how-to/` |
| Reference | looking a fact up | a dictionary | `reference/`, `library/`, `boards/`, `tools/` |
| Explanation | understanding why | an article | `how-it-works/`, `coming-from/` |

### A tutorial

- Opens with what the reader will have at the end, and what they need:
  the board, the parts, the time it takes.
- Moves in small steps. Each step ends with something the reader can see
  working: a line on the console, an LED.
- Explains only what the step needs; links to the reference for the rest.
- Never offers choices. One way, the one that works on every board, or a
  tab per board.
- Ends with what was learned and where to go next.

### A how-to guide

- Its title says the task: "Read a button without bounce", not "Buttons".
- Starts from what the reader already has, says what they need, and gets
  to the code.
- Says which boards it works on.
- Ends when the task is done. No teaching on the way.

### A reference page

- States facts, completely, in a fixed order. No story, no opinion.
- Every rule has a short example, and every example is checked.
- Says what the compiler refuses, with the words of its error.
- Names the boards when something isn't on all three.

### An explanation

- Answers one "why" or "how does it work".
- May give opinions and history, and compare with C, Rust and C#.
- Links to the reference for the rules and to the numbers for any claim
  about speed or size.

## Words

- **Plain words, short sentences.** Say the thing itself. "The compiler
  puts a test in the code" before "a runtime check is emitted".
- **Present tense, active voice.** "The handler runs", not "the handler
  will be run".
- **"You" in tutorials and how-to guides.** Reference and explanation
  pages speak of the program and the compiler.
- **No hype.** No "blazing", "seamless", "zero-cost", "simply", "just",
  "easy". If it is fast, give the number and its link; if it is free,
  give what it costs.
- **Say what is checked, not "safe".** "An index outside its array stops
  the program" tells a reader what they get; "memory-safe" makes them
  guess.
- **Clanker has no undefined behaviour.** Don't write "undefined"; say
  what happens (it wraps, it stops).
- **One word for one thing**, from the [glossary](../glossary.md). If a
  page needs a word the glossary doesn't have, add it there first.
- **British spelling with -ize**, as the repository writes: colour,
  behaviour, optimize.
- **Sentence-case headings**: "Read a button", not "Read A Button".
- **Clanker** with a capital at the start of a sentence and in titles,
  `clanker` in commands and code.

## Code

Every block of clanker code is fenced as `clanker`, and every one is
compiled before the pages are published. A block that doesn't compile
fails that check, as a broken test would.

- **Whole programs.** A reader copies a block and it builds. A block with
  no `void Main()` is checked with an empty one added, so a block of
  declarations is fine; a block of statements says `body` (below).
- **What works on all three chips**, unless the page is about one chip.
  The functions with the same name on all three are the ones to reach for.
- **Comments say why**, not what. Code a reader can read needs no comment.
- **72 characters a line**, so a block fits a phone without scrolling far.
- **Names as the library writes them**: `PascalCase` for functions,
  types, constants and devices; `camelCase` for variables and fields.
- **Output** goes in a `text` block after the code, and only output a run
  printed.

### Telling the checker what a block is

An HTML comment as the last thing before the fence says what to check.
It doesn't show on the page.

```markdown
<!-- check: chips h7 pico; run h7 "one second" -->
```

| It says | Meaning |
|---|---|
| (no comment) | a whole program, for the H7, the Pico and the S3 |
| `chips h7 pico` | only for these chips (`h7`, `pico`, `s3`) |
| `kernel` | a kernel: compiled for an AMD and an NVIDIA card |
| `body` | statements: checked inside `void Main() { }` |
| `refuse "words"` | the compiler must refuse it, with these words in its error: for pages that show a mistake. Say before the block that it is refused, and show the error after it in a `text` block |
| `run h7 "words"` | `--run` runs it in the chip's emulator; its console must show these words |
| `seconds 60` | how long a run may take (30 when not said) |
| `skip "why"` | not checked, and the reason is printed each time: use it as little as possible |
| `with net/net.clank services/http.clank` | library files the program names on its build line, from `clanker/lib/` |

Parts go together with `;`. The emulators: Renode for the H7, QEMU for
the S3; picoem runs no tasks, so a Pico program with tasks is built, not
run.

### Code in other languages

C, Rust and C# blocks are fenced as `c`, `rust` and `csharp`. They aren't
checked, so keep them short and say what they are for. Never fence
clanker as `csharp`: the checker would miss it.

## Boards and status

Anything that isn't on all three chips says so, in one line under its
heading:

> **Works on:** STM32H7, Pico 2 W · **Status:** preview

The status words are **stable** (works, and will not change without a
release note), **preview** (works; may change) and **not yet** (not there). Missing things are written down plainly; a reader who
finds out late stops trusting the rest.

## Numbers

A number about speed or size appears only with a link to the run that
made it, and next to the comparison it came from. Losses are written as
plainly as wins. Numbers come from the results, through the generated
pages; they are never typed into a page by hand.

## Pages

- File names are lower case with hyphens: `read-a-button.md`.
- One `#` heading per page, the same as its title.
- Every page has a `description` in its front matter: one sentence, for
  search engines and link previews.
- Titles stay under 60 characters.
- Links between pages are relative links to the `.md` file; the strict
  build checks every one.
- Pictures have alt text that says what the picture shows. Photos are
  `.webp`; diagrams are SVG.
- Notes and warnings (`!!! note`, `!!! warning`) only, and rarely: one a
  screen at most.

## Checking a page

The site is built from these pages with MkDocs, in VoodooMods's own
repository, where every link and every block of code is checked before it is
published. Say in your pull request which blocks you built, and for what.

Read the page as someone who has never seen clanker, on a phone as
well as a computer. Before each release, someone walks the getting-started
pages on fresh Windows, macOS and Linux machines and times how long the
first blink takes.
