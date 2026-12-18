---
title: "Windows and pictures: the Gui library"
description: "One source for a window on Windows and on Linux: widgets, skins, shaped windows, drawing and text, drawn by clanker itself."
---

# Windows and pictures: the Gui library

`using Gui;` gives a program on a computer (`clanker cpu build`) a window it
draws in, the same source on Windows and on Linux:

<!-- check: computer -->
```clanker
using Gui;

void Main() {
    if (!Open("Hello", 360, 140)) {
        Print("no display\n");
        Exit(1);
    }
    while (Frame()) {
        Heading("Hello");
        Label("This window is drawn by Clanker, with no C library.");
        if (Button("Close")) Close();
    }
}
```

```
clanker cpu build hello.clank -o hello          a Linux program (X11)
clanker cpu build hello.clank -o hello.exe      a Windows program
```

The library draws every pixel itself, in whole numbers: the same events give
the same pixels on every computer. It does not look like the system's own
widgets, and isn't meant to: it wears a *skin*, in the manner of the media
players of around 2000.

The examples are in `examples/cpu/gui`: `hello`, `counter`, `form`, `canvas`,
`calculator`, `notes` and `player`. Each builds unchanged for both systems; given any
argument, each runs off the screen and prints its picture (a PPM file). The
pictures on this page are theirs.

![The player: one sculpted body with a dome for the volume knob, its playlist tucked under it](../assets/img/gui/player.png)

![The player with its equalizer out](../assets/img/gui/player-eq.png)

## How a program runs

`Frame()` waits until something happens (a click, a key, the window's size)
and then returns true; the program then says what the window holds, every
time, from the top. There is no tree of widgets to keep: a widget is a call,
and the program's own variables are its state.

<!-- check: computer; using Gui; body -->
```clanker
int count = 0;
while (Frame()) {
    if (Button("Add")) count++;
    LabelInt(count);
}
```

A window that has nothing to do takes no CPU: `Frame()` sleeps in the system
until an event comes. Something that moves on its own asks for it:
`Animate()` asks for the next pass in 16 ms, `Wake(ms)` for one in `ms`
milliseconds (a clock, a time-out). `Wake(0)` asks for the next pass at once:
the system's waiting events are taken first, each a pass of its own, with no
sleep. A program showing text that arrives a piece at a time calls it once a
piece. `RedrawAll()` draws the whole window
anew in the next pass (it is never needed for a right picture; see below).

Each pass takes at most one event. A click is a pass in which the button
reports the press, and the pass after it draws what the click changed: what
is on the screen is always what the program said after the event.

### Which widget is which

A widget is known by its label, the group it is in (`Group`, `Scroll`,
`Panel`, `PushId`) and how many widgets of the same label came before it in
that group. Two buttons named "Delete" in a list are told apart with
`PushId(i)` ... `PopId()` around each row; without it they are the first and
the second "Delete", which is right until the list changes under the mouse.

A click belongs to what the user saw. The library keeps where each widget was
in the picture last shown, and a press goes to the widget that was there. If
the program has moved it since (a list that changed), the press goes to the
widget that has the same name, wherever it is now; if there is none, the press
is dropped. A release clicks only if the pointer is still over the widget as
shown.

### The keyboard

Tab and Shift+Tab move the focus through every widget that takes it, in the
order the program calls them. Space or Enter presses a button, a check or a
choice; arrows move a slider, a knob, a list or the tabs; Page Up/Down and
Home/End too. The focus is shown with a ring only once the keyboard is used,
as on Windows. `Pressed(Key.Escape)` and the like read a key no widget took.

## Widgets

| Call | What it is |
|---|---|
| `Label(text)`, `LabelInt(n)`, `Heading(text)` | text |
| `Button(text)` | true when clicked |
| `Check(text, ref bool)`, `Radio(text, ref int, mine)` | |
| `Slider(text, ref v, lo, hi)`, `SliderV(...)`, `Knob(...)` | true when changed |
| `TextBox(text, ref Field)` | a line of text to edit: arrows, Ctrl+arrows, Home/End, selection with Shift, Ctrl+A/C/X/V |
| `TextArea(text, ref bytes, ref Edit, rows)` | text of several lines to edit, in the program's own array; true when changed (below) |
| `Paragraph(bytes, at, n)`, `ParagraphPlain(...)`, `ParagraphWith(..., markdown, dim)` | wrapped text to read, select and copy, with light markdown (below) |
| `List(items, ref chosen, rows)`, `Tabs(names, ref chosen)` | items are one string, `\n` between them |
| `Progress(v, most)`, `Meter(text, level)`, `Led(text, on, colour)` | |
| `Digits(text, cells)` | glowing seven-segment digits (0-9, `-`, `:`, `.`, some letters) |
| `Marquee(text)` | dot-matrix text, scrolling when it is longer than its place |
| `Spectrum(levels, n)`, `Scope(samples, n)` | bars with falling peaks; a trace (levels 0-1000, samples -1000 to 1000) |
| `Transport(playing)` | previous, play, pause, stop, next: which one was clicked |
| `Group(title)` ... `EndGroup()`, `Scroll(h)` ... `EndScroll()`, `ScrollFollow(h)` ... `EndScroll()`, `Panel(x, y, w, h)` | containers; `ScrollFollow` keeps to its end while it is there, `ScrollToEnd()` goes there |
| `Image(pixels, w, h)`, `Canvas(w, h)` with `Line`, `Rect`, `RoundRect`, `Circle`, `TextAt`, `Pixels`, `MouseX/Y/Over/Held/Down/Up` | pictures and drawing |

Layout is in points (1/96 inch; the library scales by the screen's own
setting: 1.5 on a laptop at 150%). Widgets go one under the other; `Row(n)`
puts the next `n` side by side, `Column(w)` starts a column, `At(x, y, w, h)`
places the next widget exactly.

`Enabled(false)` greys what follows. `Width()`, `Height()` and `Scale()` give
the window's size in points and its scale (256 is 1).

`Min` and `Max` are built into the language; `Clamp(v, lo, hi)` comes with
the library (`Gui.Clamp`). A program's own `Clamp` still works and is the one
its calls reach.

### Text of more than one line

`Paragraph(bytes, at, n)` shows `n` bytes of the program's text from `at`,
wrapped at spaces to the width of its place (a word longer than a line is
cut between characters; `\n` starts a new line), with the markdown language
models write, lightly: a fenced block (between lines of three backquotes) is
in the Mono font in a sunken well, cut at the width rather than wrapped, with
a Copy button in its corner; `code` is in Mono, `**bold**` in Bold, a line
that starts with `#` is bold, and lines that start with `- `, `* ` or `1. `
are items with their later lines indented. Text that is still arriving may
end anywhere: an unclosed `**` or backquote holds to the end of its line, an
unclosed block to the end of the text, and lines already shown stay as they
were. `ParagraphPlain` takes the text as it is; `ParagraphWith(..., markdown,
dim)` chooses, and dims the colour.

The mouse selects in a paragraph (a press and a drag, a double click for a
word, Shift and a press to stretch it); Ctrl+C copies the selected bytes as
they are in the source, Ctrl+A selects the whole paragraph. Tab passes
paragraphs by. One paragraph has a selection at a time.

`TextArea(label, ref bytes, ref Edit, rows)` edits text of several lines in
the program's own array, of any length; an `Edit` keeps its length, caret,
selection and scroll. It grows from one line to `rows`, then scrolls. Up and
Down move by shown lines; Home/End, Ctrl+arrows, Ctrl+Home/End, Page Up/Down
and Shift with each of them as in any editor; a paste keeps its line breaks,
and what does not fit in the array is dropped, whole characters at a time.
With `sends` set, Enter sets `enter` for that pass and Shift+Enter makes a
new line; without it, Enter makes a new line. `Hint(text)` gives the grey
text shown while it is empty.

<!-- check: computer; using Gui; body -->
```clanker
byte[65536] said;                       // the conversation, end to end
int saidN = 0;
byte[2048] typed;
Edit edit;
edit.sends = true;
edit.Hint("Write a message");
while (Frame()) {
    ScrollFollow(300);                  // keeps to its end while it is there
    Paragraph(said, 0, saidN);
    EndScroll();
    TextArea("", ref typed, ref edit, 5);
    if (edit.enter) {
        for (int i = 0; i < edit.length && saidN < said.Length; i++) {
            said[saidN] = typed[i];
            saidN++;
        }
        edit.Clear();
        ScrollToEnd();
    }
}
```

`ScrollFollow(h)` is a `Scroll` that, while it is at its end, stays at the end
as what is in it grows; scrolled up, it stays where it was put, and back at
the end it follows again. Text arriving from elsewhere (a language model's
answer, a piece at a time) is added to the array and `Wake(0)` called: only
the lines that changed are worked out and drawn.

![The notes example](../assets/img/gui/notes.png)

![A form in Gunmetal](../assets/img/gui/form-gunmetal.png)

![The same form in Chrome, Gel and Classic](../assets/img/gui/form-other-skins.png)

![The calculator](../assets/img/gui/calculator.png)

## Skins

<!-- check: computer; using Gui; body -->
```clanker
Skin(Gunmetal());      // dark brushed metal, green glass displays (the default)
Skin(Chrome());        // light brushed metal, blue displays
Skin(Gel());           // glossy colours on white stripes
Skin(Classic());       // grey bevels of the nineties
```

A skin is a `Look`, a struct of colours and sizes: copy one and change it.

Contrast is measured, not judged: `tests/cpu/gui_contrast.clank` draws a form
of every widget in each skin, at rest, under the pointer, pressed, with the
focus, chosen and disabled, and works out, by the WCAG formula, the contrast
of each text's colour with every pixel it covers well, as that pixel was
before the text. Every text must reach 4.5 to 1 (disabled text 3 to 1). The
worst of each skin is Gunmetal 4.59, Chrome 4.67 (a dim paragraph), Gel 5.32
and Classic 5.69, over 7014 texts. The digits and the marquee's
dots are not letters of the fonts and are not measured.

`OpenSkinned(title, w, h)` opens a window without the system's frame: the
library draws its title bar, its buttons (minimize, maximize, close) and
edges. Dragging the title moves it, the edges resize it, a double click on
the title maximizes it. `Shape(r)` rounds its corners; `ShapeFree()` makes
the window exactly what is drawn on it (the player), so that a click where
nothing is drawn goes to the window behind. `Bare(true)` takes the title bar
away too: the program draws all of the window, a press on it that no widget
takes moves the window, and the program offers `Close()` and `Minimize()`
its own way.

### Sculpted shapes

An outline of lines, curves and circles becomes a raised piece of the skin's
metal (`Body`) or a piece sunk into what is around it (`Bay`), with a soft
shadow and a bevel that follows the outline, curves and holes alike:

<!-- check: computer; using Gui; body -->
```clanker
Outline();
OutlineMove(70, 40);
OutlineLine(330, 40);
OutlineCurve(420, 40, 474, 54);     // a curve to (474, 54), pulled towards (420, 40)
OutlineArc(548, 128, 104, 225, 495); // round a circle, in degrees, clockwise
OutlineCurve(260, 212, 140, 228);
OutlineLine(24, 84);
Body(6);                            // raised 6 points

Outline();
OutlineCircle(548, 79, 40);
Bay(4);                             // a bay 4 points deep
```

Points are window points from the window's top left corner. The player's
body is one such piece; on a `ShapeFree` window the window is that shape.

## Text

Text is UTF-8. The library carries three fonts made from DejaVu Sans, DejaVu
Sans Bold and DejaVu Sans Mono (`clanker/lib/cpu/gui/*.font`, made by
`tools/font.py`; their licence is `clanker/lib/cpu/gui/DEJAVU-LICENSE.txt`):
Latin with its accents, Greek, Cyrillic, punctuation, arrows, box drawing and
common symbols, 846 characters, with kerning. A character the fonts don't
have shows as a box; bytes that aren't UTF-8 show as U+FFFD.

The letters are drawn one by one, left to right: scripts that need shaping
(Arabic, the Indic scripts) or that run right to left are not drawn right.
There is no hinting. `Paragraph` and `TextArea` are the widgets of more than
one line (above); the others hold one line each.

A font a program doesn't use isn't in it: Sans is 92 KB, Bold 85 KB, Mono
79 KB. A program with a window is about 210-400 KB: `counter` 212 KB,
`canvas` 214 KB, `calculator` 220 KB, `hello` 283 KB (it uses Bold), `form`
337 KB, `player` 397 KB (Linux; Windows builds are a few KB different).

## Limits

The library's memory is fixed; nothing anyone does with a window stops the
program. Past each limit:

| What | Limit | Past it |
|---|---|---|
| a window | 8192 pixels a side, 8,294,400 pixels (3840x2160) | drawn up to the limit; the rest of the window stays blank |
| widgets in one pass | 1024 | the ones after are drawn but can't be clicked or focused |
| groups inside groups | 16 | a deeper one's widgets are laid out as part of the 16th |
| widgets that keep a state (scrolls, marquees, lists) | 64 | the oldest is forgotten (it starts from the top again) |
| stored parts (faces of buttons, backgrounds) | 512 parts, 4,194,304 pixels | the store is emptied and filled again |
| letters stored | 2048, in a 1024x1024 store | emptied and filled again; letters over 160 pixels are drawn each time |
| a `Field` | 255 bytes | typing past it is dropped, whole characters only |
| a `TextArea`'s text | the program's array | typing and pastes past it are dropped, whole characters only |
| an `Edit`'s hint | 128 bytes | cut, whole characters only |
| a paragraph's lines | 8192 | the text past them is not shown |
| paragraphs' lines kept worked out | 512 paragraphs, 32,768 lines | the one used longest ago is worked out again when next shown |
| what a paragraph copies | 65,536 bytes | cut, whole characters only |
| selections | one paragraph's at a time | a press in another moves it there |
| the clipboard of a window off the screen | 4096 bytes | cut |
| events waiting | 1024 | the newest are dropped (a close is never dropped) |
| a spectrum's bars | 32 | the first 32 are drawn; the places of the rest stay empty |
| a marquee's text | 1024 dot columns (about 170 letters) | the letters past them are dropped; bytes outside ASCII show as `?` |
| an outline | 1024 steps | the steps past it are dropped; the outline closes where it got to |
| a sculpted piece | 1,048,576 pixels (its box at the window's scale) | drawn flat, with no bevel or shadow |
| pieces drawn in one pass (each widget, group, panel, canvas, outline) | 2048 | every pass draws the whole window again: right, but slower |
| a list's or tabs' items | none (they are read from the string) | |

## Testing with no screen

`OpenHidden(w, h)` (and `OpenHiddenSkinned`) is a window that is never shown:
the same drawing, in memory. A test sends it events and reads back pixels:

<!-- check: computer -->
```clanker
using Gui;

static int count;

static void Ui() {
    if (Button("Add")) count++;
}

void Main() {
    OpenHidden(480, 300);
    while (Frame()) Ui();
    SendClick(40, 60);              // also SendMove, SendDown, SendUp, SendWheel,
    while (Frame()) Ui();           // SendKey, SendChar, SendText, SendSize, SendScale
    Print($"{PixelHash():X16}\n");  // or PixelAt(x, y), or PrintPicture()
}
```

A hidden window's clock moves only by `SendTime(ms)`, so what it draws is the
same on every computer and every run. `tests/cpu/gui_draw.clank` works every
widget by mouse and keys, with long, empty and broken texts, windows from 1x1
to the largest, four skins at three scales and 20,000 random events, and a
conversation of paragraphs arriving a piece at a time, markdown cut
anywhere, with text areas worked by every key they take; it prints
the same bytes on Linux x86-64, Linux arm64 and Windows.

## Drawing only what changed

Each pass, every widget works out what it would draw (its place, its state,
its value, the skin, the scale, the text, the pixels of an image) as a number
and compares it with what it drew the pass before. Only the 16x16 tiles of
the pieces that differ, where they are now and where they were, are drawn
again, from the bottom up (the window's ground, then every piece that covers
those tiles, in the program's order), and only those tiles are sent to the
screen. A piece that went away gives back the tiles it covered; a change of
skin, size or scale draws everything. Nothing stale can stay: a tile is
either untouched (and every piece over it drew the same as last time) or
drawn whole from the ground up. `tests/cpu/gui_draw.clank` tests it on
every pass of its 20,000 random events: the picture must equal, pixel for
pixel, one drawn whole from nothing (7,657 comparisons, no difference).

## Speed

On a Core 7 240H, off the screen at scale 1.5: a frame of the player while it
plays takes 0.3 ms, with only what changed drawn, and its whole window
(996 x 840 pixels) drawn anew 1.5 ms. A mouse move over a quiet window of
1920 x 1080 takes 41 microseconds, and shows nothing. A window with nothing to
do uses no CPU.

A conversation of 64 KB in 40 paragraphs, with markdown, in a `ScrollFollow`
of 900 x 700 points (1398 x 1098 at scale 1.5, off the screen), its last
paragraph growing by a word each pass (`tests/cpu/gui_paper_speed.clank`):
drawn whole, 1.8 ms; following the end, a word takes 0.41 ms on average over
its passes (0.19 ms a pass); a word that starts a new line moves the whole
view up and redraws it, 2.4-3 ms, 45 passes of 845 over 1 ms. Scrolled up, so
that the growing paragraph is out of view, a word takes 0.18 ms (0.09 ms a
pass, the slowest 0.6 ms). Working out the lines of 64 KB of new text takes
0.6-0.8 ms. `Wake(0)` gives about 900,000 passes a second with nothing new to
draw, and 230,000 (Windows) to 370,000 (Linux, WSLg) with a number drawn each
pass (`tests/cpu/gui_window_wake.clank`).

The player with its music playing (62 passes a second) uses 6-7% of one core
on Windows at scale 1.5, the making of the sound and the system's own work
for the window counted in. [Sound](sound.md) is a library of its own.

What the player shows on the screen was read back (`PrintWindow` on Windows,
X11 `GetImage` under WSLg) and set against the same player drawn off the
screen: every pixel's colour is the same on both. The systems give back no
clearness, so the edges' alpha is checked only off the screen.
