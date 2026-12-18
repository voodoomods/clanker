# Made-up files for the examples' check

The network examples read the network's name and passphrase, and the HTTPS
one a server's root certificate, from files you write under `~/wifi/`.
The check of the examples (`.github/scripts/build-examples.sh`) builds them
with these instead: `ExampleNet` and `example-passphrase`, and 600 random
bytes where a certificate would be. They are enough to build with, and join
nothing.
