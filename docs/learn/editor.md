---
title: Set up your editor
description: "Write clanker in VS Code: colouring for .clank files, snippets, and a build task that puts the compiler's errors on the lines that caused them. What other editors get."
---

# Set up your editor

Clanker's first editor is VS Code, because that is what most people
already have open. Its extension gives you three things:

- **Colouring** for `.clank` files: keywords, types, attributes such as
  `[Interrupt(...)]` and `[Task(...)]`, `registers` blocks, pin names.
- **Snippets** for what you type most: `main`, `blink`, `task`,
  `interrupt`, `registers`, `requires`, `switch`, `struct`, `enum`.
- **A problem matcher**, so a build's errors appear in the Problems panel
  and as red underlines on the line and column the compiler named.

It does not have completion, go to definition or a debugger. Those need
a language server, which clanker doesn't have yet.

!!! warning "Not in the Marketplace"

    The extension is the folder `editors/vscode` in clanker's own folder,
    and is installed from there. It is not in the VS Code Marketplace. Its
    grammar and snippets have been checked against the compiler; it has
    not yet been used by anyone but its author.

## Install the extension

In VS Code, open the Command Palette (Ctrl+Shift+P), run
**Developer: Install Extension from Location...**, and choose the
`editors/vscode` folder where you unpacked clanker.

Open a `.clank` file. The language in the status bar's corner should say
**Clanker**.

## Build with Ctrl+Shift+B

A build is a task. Put this in `.vscode/tasks.json` in your project's
folder, with your board's name from `clanker boards`:

```json
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "clanker: build",
      "type": "shell",
      "command": "clanker",
      "args": [
        "build", "${file}",
        "--board", "pico-2-w",
        "--elf", "build/${fileBasenameNoExtension}.elf",
        "--uf2", "build/${fileBasenameNoExtension}.uf2"
      ],
      "group": { "kind": "build", "isDefault": true },
      "problemMatcher": "$clanker"
    }
  ]
}
```

That builds a firmware. For the other three kinds of hardware only `args`
changes:

| You build | `args` |
|---|---|
| a program for a computer | `"cpu", "build", "${file}", "-o", "build/${fileBasenameNoExtension}.exe"` (no `.exe` on Linux) |
| a circuit | `"fpga", "build", "${file}", "--board", "my-board.toml"` |
| a kernel | `"gpu", "build", "${file}", "-o", "build/${fileBasenameNoExtension}.ptx"` (`.co` for an AMD card) |

## Other editors

| Editor | What works today |
|---|---|
| **JetBrains IDEs** (CLion, Rider) | They read TextMate bundles: Settings, Editor, TextMate Bundles, add the `editors/vscode` folder. Colouring only. Not tried. |
| **Sublime Text** | Reads the same grammar (`editors/vscode/syntaxes/clanker.tmLanguage.json`). Colouring only. Not tried. |
| **Vim, Neovim** | No clanker syntax file yet. `:set filetype=cs` colours a `.clank` file as C#, which is close: the keywords clanker adds stay plain. |
| **Zed, Helix, Neovim with tree-sitter** | Need a tree-sitter grammar, which clanker doesn't have. |

Every editor can run the build: the compiler's errors are
`file:line:column: error: message`, the form most editors already
understand.

## What editors still lack

A tree-sitter grammar (for Zed, Helix and Neovim), a language server
that reports the compiler's errors as you type, and completion and go
to definition. None of them exists yet.
