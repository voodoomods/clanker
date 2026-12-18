# Sound

A program for a computer that says `using Sound;` can make sound. The same
source builds for Linux and Windows.

<!-- check: computer -->
```clanker
using Sound;

void Main() {
    short[2048] s;                       // left, right, left, right ...
    if (!Start(48000)) {                 // frames a second
        Print("this computer has no sound\n");
        Exit(1);
    }
    int at = 0;
    while (at < 48000 && On()) {
        int n = Min(Min(Room(), 1024), 48000 - at);
        for (int i = 0; i < n; i++) {
            int v = (at + i) / 100 % 2 == 0 ? 2000 : -2000;     // 240 Hz, square
            s[2 * i] = (short)v;
            s[2 * i + 1] = (short)v;
        }
        at += Put(s, n);
        DelayMs(10);
    }
    Finish();
}
```

A *frame* is one number for the left and one for the right, each a `short`.
The program gives frames ahead of time, about 1/8 of a second of them, and
adds more as they are played. There is no callback and no thread: the
program comes back to it within 1/10 of a second or so, which a window's loop
does by itself. One that stays away longer leaves a gap in the sound.

| | |
|---|---|
| `bool Start(int rate)` | sound of `rate` frames a second, 8000 to 192000; `false` where there is none. May take half a second when the computer's sound was asleep |
| `int Room()` | how many frames can be given now; 0 until there is room for 1/20 of a second |
| `int Put(in short[] s, int n)` | gives the first `n` frames of `s`; how many were taken |
| `int Ahead()` | frames given and not heard yet: what is heard now is that far behind |
| `void Drop()` | what was not heard yet is dropped, after a seek or a stop |
| `void Hold(bool on)` | silence, with everything kept, until `Hold(false)` |
| `bool On()` | whether there is sound; `false` after the system took it away |
| `void Finish()` | waits until everything was heard, then ends |
| `void End()` | ends now |

Every function may be called when there is no sound, and then does nothing. A
program that uses [Gui](gui.md) too writes `Sound.Start`, `Sound.Put` and so on
where a name could be either's.

`examples/cpu/tone.clank` plays a scale, and
`examples/cpu/gui/player.clank` is a whole player: a synthesizer, a ten-band
equalizer, and a spectrum, meters and a trace of what is heard at the moment.

## Where the sound goes

- **Windows**: the output the user chose, through `winmm.dll`, which a
  program without `using Sound;` does not ask for.
- **Linux**: the desktop's sound server, PipeWire or PulseAudio. The
  program speaks the PulseAudio protocol itself, over the server's socket on
  the same computer; no library is needed. `PULSE_SERVER` and `PULSE_SINK` are
  heeded. A computer without a sound server (ALSA alone) has no sound here.

## Not there

Recording, more than two channels, reading sound files (a program can open
[files](files.md), but nothing here knows their formats), and a choice of
output from inside the program.
