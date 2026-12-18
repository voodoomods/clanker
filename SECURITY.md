# Security

## Reporting a vulnerability

Please do not open a public issue for a vulnerability. Report it
privately through this repository's **Security** tab ("Report a
vulnerability"), with:

- what is affected: the compiler, a library (the network stack, TLS,
  the update code, a driver), or a tool;
- the version (`clanker --version`) and the chip;
- how to reproduce it, as small as you can make it.

## What counts

- A compiled program doing what its source does not say: a check the
  compiler removed that it could not prove, memory read or written
  outside what the program names.
- A fault in the network stack, TLS, the certificate checks or the
  firmware update code that someone on the network could use.
- A tool in this repository that runs or writes something it should
  not.

## Supported versions

Fixes are made on the latest release. [The changelog](CHANGELOG.md)
names any release that fixes a vulnerability.

## What is known

Clanker's cryptography is its own code, written for small chips, and
has not had an outside audit. [Known limitations](LIMITATIONS.md) lists
what was and was not checked.
