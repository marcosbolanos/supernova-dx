#!/usr/bin/bash
set -euo pipefail

jq -e '
  type == "object" and
  (keys == ["exclude", "include"]) and
  ([.include, .exclude] | all(.[];
    type == "array" and
    all(.[]; type == "string" and test("^[A-Za-z0-9][A-Za-z0-9+_.-]*$")) and
    (length == (unique | length)))) and
  ((.include - .exclude) | length) == (.include | length)
' "${1:-packages.json}" >/dev/null
