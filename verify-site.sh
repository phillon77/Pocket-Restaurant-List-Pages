#!/usr/bin/env bash
set -euo pipefail

xmllint_stderr=$(mktemp)
trap 'rm -f "$xmllint_stderr"' EXIT

if xmllint --html --noout index.html privacy/index.html support/index.html 2>"$xmllint_stderr"; then
  xmllint_status=0
else
  xmllint_status=$?
fi

# libxml2 reports known HTML5 semantic elements as diagnostics in HTML mode.
unexpected_xmllint=$(awk '
  /: HTML parser error : Tag (header|nav|main|section|footer) invalid$/ {
    suppress = 1
    next
  }
  suppress == 1 && /^[[:space:]]*<(header|nav|main|section|footer)([[:space:]>]|$)/ {
    suppress = 2
    next
  }
  suppress == 2 && /^[[:space:]]*\^[[:space:]]*$/ {
    suppress = 0
    next
  }
  suppress != 0 {
    print
    suppress = 0
    next
  }
  { print }
' "$xmllint_stderr")

if [[ -n "$unexpected_xmllint" ]]; then
  printf 'Unexpected xmllint diagnostics:\n%s\n' "$unexpected_xmllint" >&2
  if (( xmllint_status == 0 )); then
    exit 1
  fi
fi

if (( xmllint_status != 0 )); then
  cat "$xmllint_stderr" >&2
  exit "$xmllint_status"
fi

rg -q "version 1.3" privacy/index.html
rg -q "1.3 版本" privacy/index.html
rg -q "lzz.1999@gmail.com" privacy/index.html support/index.html
rg -q 'href="../privacy/"' support/index.html
rg -q 'href="../support/"' privacy/index.html
# Reject executable forms of tracking, cookies, and embedded analytics integrations.
! rg -n -i '<script\b|<form\b|document\.cookie|(?:google-analytics|googletagmanager|gtag\(|ga\(|plausible|matomo|mixpanel|segment\.com|amplitude|hotjar|fbq\(|tracking[- ]pixel)' index.html privacy/index.html support/index.html
