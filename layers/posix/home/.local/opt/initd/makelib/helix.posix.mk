.PHONY: helix bin-link

all helix: bin-link

bin-link: $(TP)/bin-link
$(TP)/bin-link: libexec/bin-link.sh bin-src bin-src/* | $(BIN) $(TP)
	'$<' bin-src '$(BIN)'
	touch -- '$@'

helix: | $(CONFIG)/helix
	'$(CONFIG)/helix/make.sh'
