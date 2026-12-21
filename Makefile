MAKEFLAGS += --check-symlink-times
MAKEFLAGS += --jobs
MAKEFLAGS += --no-builtin-rules
MAKEFLAGS += --no-builtin-variables
MAKEFLAGS += --shuffle
MAKEFLAGS += --warn-undefined-variables
SHELL := bash
.DELETE_ON_ERROR:
.ONESHELL:
.SHELLFLAGS := --norc --noprofile -Eeuo pipefail -O inherit_errexit -O dotglob -O nullglob -O extglob -O failglob -O globstar -c

.DEFAULT_GOAL := all

.PHONY: all clean clobber wagie

clean:
	shopt -u failglob
	rm -v -rf -- '$(TMP)'

clobber: clean
	shopt -u failglob
	rm -v -rf -- '$(VAR)' ./node_modules

GOOS  := darwin ubuntu nixos nt
VAR   := var
TMP   := $(VAR)/tmp
BIN   := $(VAR)/nix/bin
TOOLS := $(wildcard $(BIN)/)
NIX   := $(if $(filter linux%,$(shell printf -- '%s' "$$OSTYPE")),sudo -- )nix

$(VAR) $(TMP):
	mkdir -v -p -- '$@'

include layers/posix/home/.local/opt/initd/lib/*.mk
include makelib/*.mk

wagie:
	$(MAKE) --directory wagie -- GNUMAKEFLAGS=
