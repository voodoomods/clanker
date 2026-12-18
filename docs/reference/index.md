---
title: Language reference
description: Every rule of the clanker language, with an example of each, checked by the compiler.
---

# Language reference

What the language is, rule by rule. Each page states its rules in a fixed
order, gives a short example of each, and says what the compiler
refuses, in the words of its error. Every example is compiled for the
STM32H7, the Pico 2 W and the ESP32-S3. Clanker builds for more chips
than these three; how far each is tested is in
[limitations](https://clankerlang.dev/resources/limitations/).

## The pages

| Page | What it covers |
|---|---|
| [Files and names](files-and-names.md) | a program's files, namespaces, `using` |
| [Types and values](types.md) | whole numbers, floats, `bool`, constants, conversions, wrapping |
| [Expressions](expressions.md) | operators and how tightly they bind, calls, casts, `? :` |
| [Statements](statements.md) | variables, `if`, `switch`, loops, `break`, `return`, blocks |
| [Functions and parameters](functions.md) | declaring and calling, `ref`, `in`, `out`, `extern`, `public`, `[Export]` |
| [Structs and methods](structs.md) | fields, methods, `public`, copies |
| [Arrays and spans](arrays.md) | fixed arrays, arrays of any length, text, `[Dma]` |
| [Enums](enums.md) | named numbers that are a type of their own |
| [Registers and devices](registers.md) | register layouts, named bits, devices at addresses |
| [Attributes](attributes.md) | `[Export]`, `[Interrupt]`, `[Task]`, `[Core]`, `[Ram]`, `[Inline]`, `[Small]`, `[Dma]`, `[External]` |
| [Interrupts and sharing](interrupts.md) | handlers, and what the compiler does with what they share |
| [Atomic](atomic.md) | code nothing runs in the middle of |
| [Tasks](tasks.md) | tasks, priorities, `Sleep`, `Channel`, `Signal`, both cores |
| [Checks and requires](checks.md) | what is checked, what is proven, what a stop does |
| [References and aliasing](references.md) | what a reference may do, and the calls refused |
| [A firmware's life](program.md) | from reset to `Main`, tasks, the end, the console |
| [Mixing with C](c.md) | clanker in a C firmware, and C in clanker |

## The words of the language

Keywords: `atomic` `bool` `break` `byte` `case` `const` `continue`
`default` `do` `double` `else` `enum` `extern` `false` `float` `for` `if`
`in` `int` `long` `namespace` `out` `public` `ref` `registers` `return`
`sbyte` `short` `static` `struct` `switch` `this` `true` `uint` `ulong`
`ushort` `using` `var` `void` `while`. A program can't give its own
things these names. `global`, `at` and `requires` mean something only
where they are used.

## The grammar at a glance

In one view, what the pages above say piece by piece:

```text
program  := top*
top      := 'global'? 'using' path ';'
          | 'namespace' path ';'
          | 'namespace' path '{' top* '}'
          | decl
decl     := 'struct' name '{' member* '}'
          | 'enum' name ( ':' type )? '{' ( name ( '=' expr )? ),* '}'
          | 'registers' name ( 'at' expr )? '{' register* '}'
          | type name 'at' expr ';'
          | attr* modifier* ( 'const' type name '=' init ( ',' name '=' init )* ';'
                            | type name ( '=' init )? ( ',' name ( '=' init )? )* ';'
                            | type name '(' params ')' ( block | ';' ) )
init     := expr | '{' init ( ',' init )* ','? '}'
member   := 'public'? 'atomic'? ( type name ( ',' name )* ';'
                                | type name '(' params ')' block )
register := type name 'at' expr ( ';' | '{' ( type name 'at' expr ( ':' expr )? ';' )* '}' )
params   := ( ( 'ref' | 'in' | 'out' )? type name ),*
path     := name ( '.' name )*
attr     := '[' ( 'Export' '(' string ')' | 'Interrupt' '(' expr ')'
               | 'Task' '(' expr [',' expr] ')' | 'Core' '(' expr ')'
               | 'Ram' | 'Inline' | 'Small' | 'Dma' | 'External' ) ']'
modifier := 'public' | 'static' | 'extern' | 'atomic'
type     := ( int | uint | ... | path ) ( '[' expr? ']' )*
switch   := 'switch' '(' expr ')' '{' ( label+ stmt* )* '}'
label    := 'case' range ( ',' range )* ':' | 'default' ':'
range    := expr ( '..' expr )?
```

## Not in clanker

Readers coming from C# look for these first:

| C# has | Clanker has instead |
|---|---|
| classes, `new`, a heap | [structs](structs.md), statics and locals: every variable's room is known when the program is built |
| strings that grow, `+` on strings | a `string` that never changes, and text built in an array of your own ([Text and strings](text.md)) |
| `foreach` | `for (int i = 0; i < a.Length; i++)` ([Statements](statements.md#not-in-clanker)) |
| generics | a span, `in T[]`, for any length; a function for each type |
| exceptions | a `bool` result and an `out` parameter; a [stop](checks.md#what-a-stop-does) for what must never happen |
| properties | a method, `Value()` |
| lambdas, delegates | a function called by its name; an `[Interrupt]` or a `[Task]` for code the chip or the tasks run |
| `goto` | `break`, `continue`, `return` |
| `++`, `--` and `=` inside an expression | a statement of their own ([Expressions](expressions.md#assignment)) |
