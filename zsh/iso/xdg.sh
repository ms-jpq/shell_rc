#!/usr/bin/env -S -- bash

# shellcheck disable=SC2154
export -- AWS_CONFIG_FILE="$XDG_CONFIG_HOME/aws/config"
export -- AWS_SHARED_CREDENTIALS_FILE="$XDG_CONFIG_HOME/aws/credentials"
export -- BUNDLE_USER_CONFIG="$XDG_CONFIG_HOME/bundle/config"
export -- NPM_CONFIG_USERCONFIG="$XDG_CONFIG_HOME/npm/rc.conf"
export -- NUGET_PACKAGES="$XDG_DATA_HOME/NuGet/packages"
export -- PIP_CONFIG_FILE="$XDG_CONFIG_HOME/pip/pip.conf"
export -- PNPM_HOME="$XDG_DATA_HOME/pnpm"
export -- PYTHONSTARTUP="$XDG_CONFIG_HOME/python/rc.py"
export -- REDISCLI_RCFILE="$XDG_CONFIG_HOME/rediscli/rc.conf"
export -- RIPGREP_CONFIG_PATH="$XDG_CONFIG_HOME/ripgrep/rc.conf"
export -- TF_CLI_CONFIG_FILE="$XDG_CONFIG_HOME/terraform/config.tfrc"
export -- WGETRC="$XDG_CONFIG_HOME/wget/config"

export -- AWS_DATA_PATH="$XDG_CACHE_HOME/aws/models"
export -- BUNDLE_USER_CACHE="$XDG_CACHE_HOME"/bundle
export -- BUNDLE_USER_HOME="$XDG_CACHE_HOME/bundle"
export -- DOTNET_CLI_HOME="$XDG_CACHE_HOME/dotnet"
export -- DOTNET_CLI_TELEMETRY_OPTOUT=1
export -- GRADLE_USER_HOME="$XDG_CACHE_HOME"/gradle
export -- PYTHONPYCACHEPREFIX="$XDG_CACHE_HOME/python"
export -- W3M_DIR="$XDG_DATA_HOME/w3m"

export -- MYSQL_HISTFILE="$XDG_STATE_HOME/shell_history/mysql"
export -- PYTHON_HISTORY="$XDG_STATE_HOME/shell_history/python"
export -- R_HISTFILE="$XDG_STATE_HOME/shell_history/r"
export -- REDISCLI_HISTFILE="$XDG_STATE_HOME/shell_history/redis"
export -- RLWRAP_HOME="$XDG_STATE_HOME/rlwrap"
export -- RUBY_DEBUG_HISTORY_FILE="$XDG_STATE_HOME/shell_history/rdbg"
export -- SQLITE_HISTORY="$XDG_STATE_HOME/shell_history/sqlite"
