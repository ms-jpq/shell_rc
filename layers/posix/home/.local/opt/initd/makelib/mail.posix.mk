.PHONY: mail

mail: $(CONFIG)/isyncrc
$(CONFIG)/isyncrc: | $(CONFIG)/isyncrc.example
	cp -v -f -- '$|' '$@'

ifneq ($(OS),nt)
mail: $(CONFIG)/aerc/binds.conf

$(CONFIG)/aerc/binds.conf: $(CONFIG)/aerc/binds.sed $(LOCAL)/nix
	'$<' -- '$(LOCAL)/nix/share/aerc/binds.conf' > '$@'
endif
