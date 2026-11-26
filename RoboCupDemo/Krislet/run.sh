#!/usr/bin/env bash

set -e

cd "$(dirname "$0")"

JASON_JAR="lib/jason-3.3.3.jar"

bash compile.sh

java -cp "${JASON_JAR};build" jason.infra.local.RunLocalMAS robocup.mas2j