---
title: A language model
description: "Talk to a language model on your own graphics card, in a window or a terminal. One file, written in clanker: the processor draws, the card thinks. Raced against llama.cpp."
---

# A language model

The largest programs written in clanker so far run language models, from the
files that llama.cpp and ollama use (GGUF). One is a window to talk in, one
is for a terminal. Each is a single file of about 2 MB, for Windows or Linux,
with nothing to install beside an NVIDIA driver. There is no PyTorch, no
ggml, no CUDA toolkit and no Python in it.

![The chat window: a model's answer with a block of C code in it, its speed, its likeliest next words as bars, and a list of models on the left](../assets/img/gui/chat.png)

The processor draws every pixel of that window, and the graphics card does
the model. While the card works on a word, the window is drawn, so neither
waits for the other.

## Talk to one

1. **Get a model.** Any `.gguf` file of the families [below](#what-it-runs).
   What ollama has downloaded already is found by itself. A file of 2 GB
   wants a card with 4 GB, one of 4 GB a card with 6 or more.
2. **Build the window**, and start it. On Linux leave out `.exe`:

    ```text
    $ clanker cpu build examples/cpu/llm/chat.clank -o chat.exe
    $ chat.exe
    ```

3. **Choose the model on the left** and write something. Enter sends,
   Shift+Enter makes a new line, Escape stops an answer.

| | |
|---|---|
| The list | the models in this folder, in `models` in your own folder, and ollama's. Type another folder under it, or open a file |
| Context | how much of the conversation the model can see, in thousands of tokens. More takes more of the card's memory |
| Warmth | 0 always takes the likeliest word. More is livelier, and less sure |
| The model is told | what it reads before you: who it is, how to answer |
| The bars | the sixteen likeliest next tokens. One tall bar is a model that is sure |
| Another look | four of them |

![The same window in its dark look, with another model](../assets/img/gui/chat-dark.png)

When a conversation no longer fits the context, the oldest question and its
answer are left out of what the model sees. They stay on the screen.

The same in a terminal:

```text
$ clanker cpu build examples/cpu/llm/ask.clank -o ask.exe
$ ask.exe smallthinker-3b-q4_0.gguf                       a conversation
$ ask.exe smallthinker-3b-q4_0.gguf "What is a pointer?"  one question
$ ask.exe smallthinker-3b-q4_0.gguf info                  what is in the file
```

On Linux the window needs X11, which a Wayland desktop has as XWayland.

## In a program of your own

`using Llm;` is the engine both are made with:

<!-- check: computer -->
```clanker
using Llm;

void Main() {
    byte[2048] path;
    int n = Arg(1, ref path);
    if (n < 1 || n > path.Length) Exit(2);
    if (Llm.Open(path, 0, n, 4096)) {
        while (Llm.More()) { }                      // the weights, a part at a time
    }
    if (Llm.stage != 2) {
        Write(Llm.trouble, 0, Llm.troubleN);
        Exit(1);
    }
    Llm.Usual(0.7);
    Llm.Ask("Name three rivers.", 0, 18);
    int shown = 0;
    while (Llm.answering) {
        if (!Llm.Turn()) continue;                  // one step, and more text when it says so
        int there = Llm.Shown(1);                   // message 1, the answer: its whole characters
        Write(Llm.talkText, Llm.sayAt[1] + shown, there - shown);
        shown = there;
    }
    Print("\n");
    Llm.Close();
}
```

| | |
|---|---|
| `bool Open(in byte[] path, int at, int n, int places)` | begins a model, with a context of `places` tokens (0: 4,096, or as many as there is room for) |
| `bool More()` | loads the next part; `Llm.loaded` of `Llm.toLoad` is how far it is |
| `void System(in byte[] s, int at, int n)` | what the model is told before the conversation |
| `void Usual(double temperature)` | how the next token is picked |
| `bool Ask(in byte[] s, int at, int n)` | a question; with all that came before it |
| `bool GoOn(in byte[] s, int at, int n)` | text to go on with, in no chat format |
| `bool Turn()` | one step of the answer. It never waits longer than the card takes for a token |
| `void Stop()`, `void Forget()` | ends an answer; begins a new conversation |
| `float PromptSpeed()`, `float AnswerSpeed()` | tokens a second |

A file that is cut off or damaged is refused with a message: 1,200 of them,
cut and changed at random, were each refused or read, and none stopped the
program.

## How it works

<!-- figure: model "SmallThinker 3B on a BC-250. Its first choice after *The capital of France is* was *Paris*, with 84% of the weight." -->

A model does one thing: given some text, it scores every piece of text that
could come next. The engine picks one, adds it, and asks again. Each turn
reads every weight of the model once: 1.62 GiB for this one, whose weights
are 4 bits each. So writing is mostly a question of how quickly a kernel
gets numbers out of the card's memory, and reading a prompt, whose tokens
are all known at the start, is a question of how quickly it multiplies.

The kernels are in clanker's library (`clanker/lib/gpu/llm`), one source for
AMD and NVIDIA. An engine in Python ran them first, and it is what the races
below were run with. The engine in clanker starts the same kernels:

<!-- lines: bench/llm/results/native.md -->
|  | in clanker | from Python |
|---|--:|--:|
| RTX 5060 Laptop, smallthinker-3b: Reading 512 tokens | 6,555.8 | 6,197.9 |
| RTX 5060 Laptop, smallthinker-3b: Writing 128 | 169.1 | 159.3 |
| RTX 5060 Laptop, deepseek-coder-6.7b: Reading 512 tokens | 2,957.0 | 2,793.8 |
| RTX 5060 Laptop, deepseek-coder-6.7b: Writing 128 | 76.1 | 75.1 |
| GTX 1650 SUPER, smallthinker-3b: Reading 512 tokens | 858.1 | 851.5 |
| GTX 1650 SUPER, smallthinker-3b: Writing 128 | 83.9 | 80.3 |
<!-- /lines -->

Tokens a second, the median of 25 rounds. Writing starts from an empty context here.

Both give the same scores, bit for bit: over small models in ten number
formats and two real ones, on both cards.

## Against llama.cpp and ollama's build

The same card, the same model file, the same prompts, in turns. Tokens a
second, the median of five rounds; more is better. llama.cpp was run with
its flash attention off and on ("flash" below), and clanker is judged against the better.
llama.cpp's figures are by its own clock, which leaves out its server and
its tokenizer, because clanker is timed without either.

### RTX 5060 Laptop

<!-- table: models models-rtx5060 -->
| | clanker | llama.cpp, flash off | llama.cpp, flash on | Clanker is |
|---|--:|--:|--:|---|
| Reading 512 tokens | **6,294.7** | 4,955.5 | 5,653.4 | ahead |
| Reading 3,500 tokens | **5,075.8** | 3,254.3 | 4,960.4 | ahead |
| Writing, after a short prompt | **134.0** | 126.2 | 131.6 | level |
| Writing, after 512 tokens | **132.2** | 120.7 | 124.5 | ahead |
| Writing, after 3,500 tokens | **120.8** | 108.5 | 111.9 | ahead |
<!-- /table -->

### GTX 1650 SUPER, against ollama's build

<!-- table: models models-gtx1650s -->
| | clanker | ollama 0.12.11's llama.cpp, flash off | ollama 0.12.11's llama.cpp, flash on | Clanker is |
|---|--:|--:|--:|---|
| Reading 512 tokens | **850.3** | 297.9 | 318.8 | ahead |
| Reading 3,500 tokens | **647.1** | 229.4 | 278.8 | ahead |
| Writing, after a short prompt | **80.2** | 76.8 | 74.1 | ahead |
| Writing, after 512 tokens | **79.0** | 70.4 | 70.3 | ahead |
| Writing, after 3,500 tokens | **71.5** | 50.5 | 68.2 | ahead |
<!-- /table -->

This is the llama.cpp that ollama 0.12.11 ships, run by ollama's own
runner. It lacks an option that helps a card like this one read prompts, so
the two prompt rows say more about that build than about llama.cpp.

### AMD BC-250

<!-- table: models models-bc250 -->
| | clanker | llama.cpp, flash off | llama.cpp, flash on | llama.cpp, flash on, graphs | llama.cpp, flash on, graphs, Q4_K file | Clanker is |
|---|--:|--:|--:|--:|--:|---|
| Reading 512 tokens | **1,241.0** | 579.2 | 590.5 | 590.1 | 848.0 | ahead |
| Reading 3,500 tokens | **905.7** | 514.3 | 540.9 | 539.9 | 760.6 | ahead |
| Writing, after a short prompt | **121.2** | 92.6 | 101.9 | 107.4 | 108.6 | ahead |
| Writing, after 512 tokens | **117.6** | 83.5 | 100.9 | 106.5 | 106.9 | ahead |
| Writing, after 3,500 tokens | **100.9** | 58.1 | 91.8 | 97.8 | 97.9 | ahead |
<!-- /table -->

"Graphs" is an option of llama.cpp's that helps on this card. The last
column is the same model in the 4-bit format its prompt kernel is tuned
for.

Clanker's median is ahead in every row. The closest is the RTX 5060 after a
short prompt, where the two sides' rounds overlap: call that one level.
[The charts, with every round's source](https://clankerlang.dev/benchmarks/models/).

## Is it the same text?

Both sides continued eight prompts by 64 tokens, always taking the
likeliest. Two to four of the eight were the same to the last token,
depending on the card and on llama.cpp's settings. Where the texts part, a
third implementation that doesn't round was asked: it chose clanker's token
at every place, with scores within 0.022 of clanker's. Most of those places
are near ties between two tokens; two prompts part where they are not.

## What it runs

- **NVIDIA cards, from the GTX 16 series on,** under Windows and Linux. It
  was run on a GTX 1650 SUPER and an RTX 5060 Laptop. The AMD card in the
  races ran the same kernels from the engine in Python, which is not in
  clanker's package.
- **Two families of model,** `llama` and `qwen2`, with sizes that are
  multiples of 32. A file's weights may be in any of ten formats (`F16`,
  `Q8_0`, `Q4_K_M` and others); on the card they are 4 or 8 bits. Llama 3.1 and later, and mixtures of
  experts, are refused with a message that says so.
- **One conversation at a time.**
- **One model was raced,** SmallThinker 3B, in contexts up to 4,096
  tokens. Nothing is shown here about other models.
