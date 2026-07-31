# Maeve

Hold-to-talk dictation for macOS. Records while you hold a shortcut, transcribes
it with a hosted provider, optionally cleans it up with a model, and inserts the
result into whatever app you were typing in.

Scope lives in `PRD.md`, implementation detail in `TECHNICAL_REQUIREMENTS.md`,
the build order in `TODO.md`, and research verdicts in `SPIKES.md` — all outside
this repo, in `~/projects/sw/`.

## Requirements

- macOS 26 or later, Apple silicon
- Rust 1.96.0 (pinned by `rust-toolchain.toml`)
- Node with npm 11.12.1 (pinned by `packageManager` in `package.json`)

## Everyday commands

```
npm test              # node --test, then cargo test --workspace
npm run app:dev       # dev window with hot reload
npm run app:build     # release build -> target/aarch64-apple-darwin/release/bundle/macos/Maeve.app
```

## Signing setup — do this once per machine

**Run `scripts/setup-signing.sh` before you build anything you intend to launch.**
Skipping it does not break the build, but it makes the app unusable to develop
against.

Tauri never runs `codesign`, so the bundle carries the Rust linker's ad-hoc
signature. That signature's *designated requirement* — the rule macOS uses to
decide "is this the same app as before" — is nothing but a hash of the binary:

```
designated => cdhash H"525273a4e1e3724d6f7251dffa4043b2d817fe21"
```

Every rebuild changes the binary, changes the hash, and macOS stops recognising
the app. **All three permissions Maeve needs — Accessibility, Input Monitoring,
Microphone — are lost on every single build**, and you would be re-granting them
in System Settings dozens of times a day.

Signing with a stable certificate replaces that hash with the bundle ID and the
certificate, neither of which changes when you rebuild:

```
designated => identifier "com.jaylark.maeve" and certificate leaf = H"1c711ede…"
```

Grant the permissions once and they persist. Full evidence in `SPIKES.md`, S2.

### One-time setup

```
bash scripts/setup-signing.sh
```

This creates a self-signed `Maeve Dev` certificate, imports it into your login
keychain, and trusts it for code signing. No `sudo`, and nothing is added to the
system trust store — the trust is per-user and scoped to the `codeSign` policy
only, so the certificate cannot vouch for TLS. Remove it any time by deleting
`Maeve Dev` in Keychain Access.

### Building after that

```
bash scripts/build-signed.sh
```

Builds and signs in one step. The first signing run pops a keychain dialog — click
**Always Allow** and it will not ask again.

### Granting the permissions

Launch the signed app with `open`, never by running the inner binary directly —
running the binary from a terminal makes macOS attribute permissions to the
terminal instead of to Maeve:

```
open target/aarch64-apple-darwin/release/bundle/macos/Maeve.app
```

Then, in System Settings → Privacy & Security, grant **Accessibility**, **Input
Monitoring**, and **Microphone**. Some panes prompt on first use; Accessibility
generally needs the app added by hand with `+`.

If permissions ever get into a confusing state, reset just Maeve's — this touches
no other app:

```
tccutil reset Accessibility com.jaylark.maeve
tccutil reset ListenEvent com.jaylark.maeve
tccutil reset Microphone com.jaylark.maeve
```

## Careful: `npm run app:dev` does not exercise permissions

`tauri dev` runs `target/debug/maeve`, a bare binary rather than a `.app`, so
macOS attributes its permission requests to the terminal that launched it. If
your terminal holds Accessibility and Input Monitoring, **anything
permission-gated will look like it works under `app:dev` and can still fail in
the built app.**

`app:dev` is fine for UI and logic work. Validate anything touching the event
tap, the accessibility APIs, or the microphone against a signed bundle from
`scripts/build-signed.sh`.
