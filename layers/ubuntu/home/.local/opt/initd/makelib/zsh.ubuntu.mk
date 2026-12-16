.PHONY: zsh.ubuntu

zsh: zsh.ubuntu

ZSH := $(LOCAL)/nix/bin/zsh
ifneq ($(shell getent passwd "$$(id -u)" | cut -d: -f7),$(ZSH))
zsh.ubuntu: | package.nix
	[[ -x '$(ZSH)' ]]
	sudo -- usermod --shell '$(ZSH)' "$$(id -un)"
endif
