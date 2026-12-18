# Clanker for VS Code

Colouring, snippets and a problem matcher for the clanker language
(`.clank` files).

- **Colouring:** keywords, types, attributes (`[Interrupt(...)]`,
  `[Task(...)]`, `[Ram]` and the rest), `registers` blocks, numbers with
  `_` and suffixes, pin names.
- **Snippets:** `main`, `blink`, `printn`, `interrupt`, `task`,
  `channel`, `registers`, `requires`, `struct`, `enum`, `switch`, `for`,
  `forarr`, `atomic`.
- **Problem matcher `$clanker`:** for a build task, so the compiler's
  `file:line:column: error: message` lines land in the Problems panel.

It has no completion, no go to definition and no debugger: those need a
language server, which clanker doesn't have yet.

## Install from this folder

In VS Code, run **Developer: Install Extension from Location...** from
the Command Palette and choose this folder.

## A build task

`.vscode/tasks.json`:

```json
{
  "version": "2.0.0",
  "tasks": [
    {
      "label": "clanker: build",
      "type": "shell",
      "command": "clanker",
      "args": ["build", "${relativeFile}", "--board", "pico-2-w",
               "--elf", "build/${fileBasenameNoExtension}.elf"],
      "group": { "kind": "build", "isDefault": true },
      "problemMatcher": "$clanker"
    }
  ]
}
```

The site's page on editors is `docs/learn/editor.md`.

## What it is made of

No code: `package.json` names a grammar
(`syntaxes/clanker.tmLanguage.json`), a language configuration, the
snippets and the problem matcher. The keywords and the attributes are
the compiler's own lists; when those change, the grammar changes with
them.

Before a release every snippet is expanded and compiled, and the problem
matcher is checked against the compiler's real error line.
