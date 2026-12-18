---
title: JSON and REST
description: Clanker's Json library for writing and reading JSON without a heap, and the Rest library for a JSON API on the HTTP server and for asking another one.
---

# JSON and REST

Two libraries, for the two halves of talking to the rest of the world
in JSON:

- **`Json`** writes a JSON text into an array of your own, and reads
  values out of one that came. It is in every firmware, like `Text`,
  and has nothing to do with a network: the text can as well go over a
  serial port.
- **`Rest`** is a JSON API on the [HTTP server](#a-json-api): requests
  matched against patterns like `/leds/{n}`, their parts, query and
  body read, and answers sent. It also asks other servers.

Neither has a heap, and neither builds a tree. A value is found in the
bytes that arrived, where they are.

<!-- check: chips h7 pico s3; run h7 "{\"temp\":21.5,\"on\":true,\"name\":\"pump\"}"; run s3 "rate 250, led on" -->
```clanker
static byte[64] reply;
static string body = "{\"rate\": 250, \"led\": true}";

void Main() {
    int n = 0;
    Json.Open(ref reply, ref n, "");
    Json.Fixed(ref reply, ref n, "temp", 215, 1);
    Json.Bool(ref reply, ref n, "on", true);
    Json.String(ref reply, ref n, "name", "pump");
    Json.Close(ref reply, ref n);
    if (n < 0) return;              // it did not fit in the 64 bytes
    Write(reply, 0, n);
    Print("\n");

    int rate = 0;
    bool led = false;
    if (Json.TryInt(body, body.Length, "rate", out rate) && Json.TryBool(body, body.Length, "led", out led)) {
        Print($"rate {rate}, led {(led ? "on" : "off")}\n");
    }
}
```

## Writing JSON

A text is built as `Text` builds one: in an array you give, with the
count of bytes so far beside it. Each function writes one member and
puts the comma before it when one is due.

| Function | Writes |
|---|---|
| `Json.Open(ref to, ref n, name)` and `Json.Close(ref to, ref n)` | `{` and `}` |
| `Json.OpenList(ref to, ref n, name)` and `Json.CloseList(ref to, ref n)` | `[` and `]` |
| `Json.Number(ref to, ref n, name, v)` | a whole number (`long`) |
| `Json.Unsigned(ref to, ref n, name, v)` | a `ulong` |
| `Json.Fixed(ref to, ref n, name, v, decimals)` | `215` with 1 decimal is `21.5` |
| `Json.Bool(ref to, ref n, name, v)` | `true` or `false` |
| `Json.String(ref to, ref n, name, text)` | a text in quotes, escaped |
| `Json.StringFrom(ref to, ref n, name, text, start, count)` | part of an array as a text |
| `Json.Null(ref to, ref n, name)` | `null` |
| `Json.Raw(ref to, ref n, name, text, count)` | JSON that is made already |

- **The name** is the member's. In a list, and for the outermost value,
  it is `""`.
- **What does not fit** makes `n` `-1`, and it stays `-1` through the
  calls that follow, so a run of them needs one test at its end.
- **Texts are escaped**: a quote, a backslash and the control characters.
  Bytes above 127 go as they are, so UTF-8 stays UTF-8.
- **There are no floats.** A reading is kept as a whole number of its
  last decimal (tenths of a degree, millivolts) and written with `Fixed`.
  A chip without a float unit pays nothing.

<!-- check: chips h7 pico s3; run h7 "{\"leds\":[true,false],\"net\":{\"name\":\"lan\"}}" -->
```clanker
static byte[64] reply;
static bool[2] lit = { true, false };

void Main() {
    int n = 0;
    Json.Open(ref reply, ref n, "");
    Json.OpenList(ref reply, ref n, "leds");
    for (int i = 0; i < 2; i++) Json.Bool(ref reply, ref n, "", lit[i]);
    Json.CloseList(ref reply, ref n);
    Json.Open(ref reply, ref n, "net");
    Json.String(ref reply, ref n, "name", "lan");
    Json.Close(ref reply, ref n);
    Json.Close(ref reply, ref n);
    if (n < 0) return;
    Write(reply, 0, n);
    Print("\n");
}
```

## Reading JSON

The `Try` functions read a member of the outermost object in
`b[0 .. count]`. Each is false when there is no such member, or it is of
another kind, or what comes before it is not JSON.

| Function | Reads |
|---|---|
| `Json.TryInt(b, count, name, out v)` | a whole number into an `int` |
| `Json.TryUInt(b, count, name, out v)` | into a `uint` |
| `Json.TryFixed(b, count, name, decimals, out v)` | `21.5` with 1 decimal is `215` |
| `Json.TryBool(b, count, name, out v)` | `true` or `false` |
| `Json.TryString(b, count, name, ref to)` | a text into `to`, its escapes undone: its length, or `-1` |
| `Json.IsNull(b, count, name)` | whether the member is there and is `null` |
| `Json.Valid(b, count)` | whether all of it is one JSON value and nothing else |

A value inside a value is found by asking twice. `Find` gives where a
member's value starts and how long it is; `Item` does the same for an
item of a list; and the functions whose names end in `At` read a value
from there.

<!-- check: chips h7 pico s3; run h7 "3 ports, the second is 443" -->
```clanker
static string body = "{\"net\": {\"name\": \"lan\", \"ports\": [80, 443, 8080]}}";

void Main() {
    int at = 0;
    int length = 0;
    int second = 0;
    if (!Json.Find(body, 0, body.Length, "net", out at, out length)) return;
    if (!Json.Find(body, at, length, "ports", out at, out length)) return;
    int ports = Json.Count(body, at, length);
    if (!Json.Item(body, at, length, 1, out at, out length)) return;
    if (!Json.IntAt(body, at, length, out second)) return;
    Print($"{ports} ports, the second is {second}\n");
}
```

| Function | Gives |
|---|---|
| `Json.Find(b, at, count, name, out start, out length)` | a member of the object at `b[at ..]` |
| `Json.Item(b, at, count, index, out start, out length)` | an item of the list there |
| `Json.Count(b, at, count)` | how many items the list has, or `-1` |
| `Json.KindAt(b, at, length)` | a `Json.Kind`: `Object`, `List`, `String`, `Number`, `True`, `False`, `Null` |
| `Json.IntAt`, `UIntAt`, `FixedAt`, `BoolAt`, `StringAt`, `StringIs` | the value there |

- **What is read is checked as it is passed over.** Nothing is found in
  text that is not JSON up to the member asked for. What follows the
  member is not looked at: `Json.Valid` checks a whole text.
- **Numbers** are whole or fixed. `5.0` and `1e3` are not whole numbers
  to `TryInt`; `TryFixed` reads the first and refuses the second.
- **Of two members of one name**, the first is found.
- **Depth:** objects and lists may be 32 deep.

## A JSON API

`Rest` needs the network library and the HTTP server under it, which a
program names on its build line (see
[the Pico 2 W's example](https://clankerlang.dev/examples/mcu/pico-2-w/#rest-api)). The
program takes each request and asks what it is:

<!-- check: chips pico; with parts/cyw43/cyw43.clank parts/cyw43/link.clank net/net.clank net/udp.clank net/dhcp.clank net/dns.clank net/tcp.clank net/stream.clank services/http.clank services/rest.clank -->
```clanker
static Rest.Request r;
static byte[128] reply;
static bool[4] lit;

static void Answer() {
    while (Rest.Next(ref r)) {
        uint which = 0;
        bool on = false;
        if (r.Is(Http.Method.Get, "/leds/{n}")) {
            if (!r.ArgUInt(0, out which) || which >= 4) {
                r.ReplyError(404, "no such led");
                continue;
            }
            int n = 0;
            Json.Open(ref reply, ref n, "");
            Json.Bool(ref reply, ref n, "on", lit[which]);
            Json.Close(ref reply, ref n);
            r.Reply(200, reply, n);
        } else if (r.Is(Http.Method.Put, "/leds/{n}")) {
            if (!r.ArgUInt(0, out which) || which >= 4 || !r.BodyBool("on", out on)) {
                r.ReplyError(422, "send {\"on\": true} to /leds/0 .. /leds/3");
                continue;
            }
            lit[which] = on;
            r.ReplyEmpty(204);
        } else {
            r.NotFound();
        }
    }
}
```

`Answer` is called in the program's loop, after the network has been
given its turn (`Link.Service` on the Pico 2 W) and `Http.Poll`.

- **Patterns.** A part in braces takes any one part of the path, and
  `ArgInt`, `ArgUInt`, `Arg` (as text, its `%XX` undone) and `ArgIs`
  read it by its place, from 0. A pattern that ends in `/*` takes
  whatever follows. A slash at the end is not looked at.
- **The query.** `QueryInt("times", out v)`, `Query("q", ref to)` (its
  `%XX` and `+` undone) and `QueryHas("verbose")`.
- **The body.** `BodyInt`, `BodyUInt`, `BodyFixed`, `BodyBool` and
  `BodyString` read a member of its outermost object; `BodyValid` says
  whether it is JSON at all; `Body(ref to)` copies it out for `Json`'s
  own functions.
- **Answers.** `Reply(status, json, count)`, `ReplyEmpty(status)`,
  `ReplyText(status, "text")`, `ReplyWith(status, contentType, body,
  count)` and `ReplyError(status, "message")`, which sends
  `{"error":"message"}`. `Reply` with a count of `-1` (a text that did
  not fit its array) answers 500 instead of sending half an answer.
- **`NotFound()`** answers 404, or 405 if a pattern fitted the path
  with another method.
- **Browsers.** `Rest.AllowAnyOrigin()` makes every answer say that a
  page from another site may read it, and answers the question a browser
  asks first (`OPTIONS`).
- **Nothing is copied.** A request's path, query and body are read where
  the HTTP server holds them, until the request is answered.

The server takes three requests at once, each up to 2,048 bytes with
its head, and an answer sent at once may be about 3,900 bytes
(`Http.ReplyHead` and `ReplyMore` send one of any length).

## Asking another API

<!-- check: chips pico; with parts/cyw43/cyw43.clank parts/cyw43/link.clank net/net.clank net/udp.clank net/dhcp.clank net/dns.clank net/tcp.clank net/stream.clank services/http.clank services/rest.clank -->
```clanker
static byte[256] answer;

static uint Ms() {
    return (uint)(Uptime() / 1000);
}

static void Report(int tenths) {
    byte[64] body;
    int n = 0;
    Json.Open(ref body, ref n, "");
    Json.Fixed(ref body, ref n, "temperature", tenths, 1);
    Json.Close(ref body, ref n);
    if (n < 0) return;
    if (!Rest.SendWith(Http.Method.Post, "http://192.168.1.10:8080/readings",
                       "Authorization: Bearer abc123\r\n", body, n)) return;
    int got = 0;
    while (true) {
        Link.Service(Ms());
        Http.Poll();
        Http.Fetch state = Rest.Gather(ref answer, ref got);
        if (state == Http.Fetch.Failed) return;
        if (state == Http.Fetch.Done) break;
    }
    int id = 0;
    if (Http.Status() == 201 && Json.TryInt(answer, got, "id", out id)) Print($"stored as {id}\n");
}
```

- **`Rest.Get(url)`** asks, saying JSON is wanted. **`Rest.Send(method,
  url, json, count)`** sends JSON with `Post`, `Put`, `Patch` or
  `Delete`. **`Rest.SendWith`** adds lines to the request's head: a
  token, an API key.
- **`Rest.Gather(ref to, ref n)`**, called after each `Http.Poll`, adds
  what has come of the answer to `to`. `Done`: all of it is there, and
  `Http.Status()` is the server's status. `Failed`: `Http.Why()` says
  why, or the answer was more than `to` holds.
- **`https://`** works when the program is built with the TLS files, as
  for `Http.Get`.
