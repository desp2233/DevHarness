"""Shared filesystem layout constants.

Single source of truth for on-disk directory names so the whole codebase
moves together when the layout changes (e.g. the amcp -> devharness rename).

DEVHARNESS_CONFIG_DIR_NAME overrides the config directory name (default
"devharness"). Set it to the legacy value ("amcp") to keep old deployments
working.
"""

from __future__ import annotations

import os
from pathlib import Path

CONFIG_DIR_NAME = os.environ.get("DEVHARNESS_CONFIG_DIR_NAME", "devharness")
PROJECT_DIR_NAME = ".devharness"

# User-level config/state directory. Honors XDG_CONFIG_HOME so deployments where
# HOME is ephemeral or read-only can relocate it. Modules should import this
# instead of assembling ``~/.config/<name>`` themselves.
CONFIG_DIR = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / CONFIG_DIR_NAME
