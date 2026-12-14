.PHONY: k9s

ifneq ($(OS),nt)
all: k9s

K9S_SKIN := $(CONFIG)/k9s/skins/rose-pine-dawn.yaml

k9s: $(K9S_SKIN)
$(K9S_SKIN): $(LOCAL)/nix
	cp -v -f -- '$</share/k9s/skins/$(@F)' '$@'
endif
