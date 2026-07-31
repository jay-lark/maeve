#!/usr/bin/env bash
set -euo pipefail

# Creates the stable self-signed code-signing identity that Maeve's local builds
# are signed with. Run this once per machine.
#
# Why it exists: Tauri does not codesign the bundle, so what ships is the Rust
# linker's ad-hoc signature, whose designated requirement is a bare cdhash. Every
# rebuild changes that hash, and macOS TCC therefore drops the Accessibility,
# Input Monitoring, and Microphone grants on every single build. Signing with a
# stable certificate makes the designated requirement name the bundle ID and the
# certificate instead, so grants survive. See SPIKES.md, S2.

identity_cn="Maeve Dev"
login_keychain="$HOME/Library/Keychains/login.keychain-db"

if security find-identity -v -p codesigning | grep -q "\"$identity_cn\""; then
  echo "identity \"$identity_cn\" already exists, nothing to do"
  security find-identity -v -p codesigning
  exit 0
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

key_path="$tmp_dir/maeve-dev.key.pem"
cert_path="$tmp_dir/maeve-dev.cert.pem"
openssl_conf="$tmp_dir/codesign.cnf"

cat >"$openssl_conf" <<EOF
[req]
distinguished_name = req_distinguished_name
x509_extensions = v3_req
prompt = no

[req_distinguished_name]
CN = $identity_cn

[v3_req]
basicConstraints = critical, CA:FALSE
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
EOF

echo "generating self-signed code-signing certificate for \"$identity_cn\""
openssl req -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
  -keyout "$key_path" -out "$cert_path" \
  -subj "/CN=$identity_cn" \
  -config "$openssl_conf" -extensions v3_req

# Deliberately no PKCS#12 step. Homebrew's OpenSSL 3.x writes p12 files with a
# MAC that macOS's Security framework rejects ("MAC verification failed during
# PKCS12 import"). Importing the PEM key and cert separately sidesteps that and
# needs no transport password, so no secret is generated or handled here at all.
echo "importing private key into login keychain: $login_keychain"
security import "$key_path" -k "$login_keychain" -T /usr/bin/codesign

echo "importing certificate into login keychain"
security import "$cert_path" -k "$login_keychain" -T /usr/bin/codesign

# Deliberately no `security set-key-partition-list`. It reads the keychain
# password from a tty rather than a GUI dialog, which breaks under any
# non-interactive shell, and it is only an optimization: without it the first
# `codesign --sign` shows a keychain-access dialog whose "Always Allow" button
# sets the partition list anyway. One click, once, and no password ever lands on
# a command line where `ps` could read it.

# codesign only accepts an identity that `security find-identity -p codesigning`
# reports as valid, which for a self-signed leaf means the cert must be trusted
# for the codeSign policy. Omitting -d puts that trust in the per-user domain,
# which is enough and needs no sudo. Nothing is added to the system trust store,
# and -p codeSign means it cannot vouch for TLS.
echo "trusting \"$identity_cn\" for code signing (per-user trust, no sudo)"
security add-trusted-cert -r trustRoot -p codeSign -k "$login_keychain" "$cert_path"

echo
echo "done. current codesigning identities:"
security find-identity -v -p codesigning
