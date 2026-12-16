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

.PHONY: all wagie sync git clobber clobber.git clobber.wagie

VAR   := var
LOCAL := $(wildcard ../layers/posix/home/.config)
ROOT  := $(if $(LOCAL),..,$(VAR)/shell_rc)
OUT   := $(if $(LOCAL),../)$(VAR)/wagie

all: wagie
clobber: clobber.git clobber.wagie

clobber.wagie:
	rm -vfr -- '$(OUT)'

define META_2D
$(foreach line,$($1),$(eval $(call $2,$(firstword $(subst !, ,$(line))),$(lastword $(subst !, ,$(line))))))
endef

define GIT_TEMPLATE

.PHONY: clobber.git.$(notdir $1)
clobber.git: clobber.git.$(notdir $1)
clobber.git.$(notdir $1):
	rm -v -rf -- '$1'

git: $1
$1:
	if [[ -d '$$@' ]]; then
		git -C '$$@' pull --recurse-submodules --force --no-tags
	else
		git clone --recurse-submodules --shallow-submodules --depth=1 -- '$2' '$$@'
	fi

endef

define GIT_REPOS

$(VAR)/coq.thirdparty  https://github.com/ms-jpq/coq.thirdparty
$(VAR)/coq_nvim        https://github.com/ms-jpq/coq_nvim
$(VAR)/deepslop        https://github.com/ms-jpq/deepslop
$(VAR)/fzf             https://github.com/junegunn/fzf
$(VAR)/helix           https://github.com/helix-editor/helix
$(VAR)/snips           https://github.com/ms-jpq/snips

endef

ifeq ($(LOCAL),)
$(eval $(call GIT_TEMPLATE,$(ROOT),https://github.com/ms-jpq/shell_rc))
endif

GIT_REPOS := $(shell tr -s -- ' ' '!' <<<'$(GIT_REPOS)')

$(call META_2D,GIT_REPOS,GIT_TEMPLATE)

wagie: git
	'$(ROOT)/wagie/compile.sh' '$(OUT)' '$(VAR)'
	'$(VAR)/deepslop/wagie/compile.sh' '$(OUT)'

sync: all
	cp -a -f -- '$(OUT)/.' ./
	'$(OUT)/link.sh' .
