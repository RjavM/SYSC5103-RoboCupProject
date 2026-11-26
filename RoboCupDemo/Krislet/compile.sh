#!/usr/bin/env bash

set -e

cd "$(dirname "$0")"

JASON_JAR="lib/jason-3.3.3.jar"

if [ ! -f "$JASON_JAR" ]; then
    echo "Jason JAR not found. See README.md."
    exit 1
fi

mkdir -p build

javac -cp "$JASON_JAR" -d build *.java

echo "Compilation successful."