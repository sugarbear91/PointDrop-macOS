#!/bin/bash
set -euo pipefail
mkdir -p out
xcrun swiftc -D TESTING -swift-version 5 -import-objc-header Sources/Bridge.h Sources/*.swift tests/Tests.swift -lz -o out/tests
out/tests
