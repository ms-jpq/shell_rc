.PHONY: zsh.ubuntu

zsh: zsh.ubuntu

/usr/bin/zsh: | pkg.posix

ifneq ($(shell printf -- '%s' "$$SHELL"),/usr/bin/zsh)
zsh.ubuntu: /usr/bin/zsh
	USER="$${USER:-$$(whoami)}"
	sudo -- chsh -s '$<' "$$USER"
endif
