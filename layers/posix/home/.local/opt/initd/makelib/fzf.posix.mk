.PHONY: fzf.posix

ifneq ($(OS),nt)
zsh: fzf.posix

fzf.posix: $(CACHE)/fzf/integration.bash $(CACHE)/fzf/integration.zsh

$(CACHE)/fzf:
	mkdir -v -p -- '$@'

$(CACHE)/fzf/integration.%: $(LOCAL)/nix | $(CACHE)/fzf
	fzf '--$*' > '$@'
endif
