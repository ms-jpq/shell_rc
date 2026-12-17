.PHONY: layers tar
all: layers

DIRS := root home
REQS :=

REQS += ./layers/posix/home/.config/kitty/conf.d/colours.conf
./layers/posix/home/.config/kitty/conf.d/colours.conf: ./libexec/kitty.sh ./layers/posix/home/.config/kitty/map.json ./layers/posix/home/.config/ttyd/theme.json
	'$<' >'$@'

define FS_TEMPLATE

$(TMP)/$1/$2: | helix nvim
$(TMP)/$1/$2: ./libexec/lsync.sh $(shell shopt -u failglob && printf -- '%s ' ./layers/{posix,nix,$1}/$2/**/*) $(REQS) $(if $(filter home,$2),$(TMP)/$1/rc/.bashrc $(TMP)/$1/rc/.config/zsh/.zshrc)
	'$$<' '$$@' ./layers/{posix,nix,$1}/$2/$(if $(filter home,$2), $(TMP)/$1/rc/)
ifeq ($2,home)
	chmod g-rwx,o-rwx '$$@/.gnupg' '$$@/.ssh' '$$@/.local/secrets'
endif

layers: $(TMP)/$1/$2

endef

$(foreach dir,$(DIRS),$(foreach os,$(GOOS),$(eval $(call FS_TEMPLATE,$(os),$(dir)))))


define TAR_TEMPLATE

$(TMP)/$1.$2.tar: $(TMP)/$1/$2 | $(BIN)
	'$$|/tar' --create --file '$$@' --directory '$$<' .

tar: $(TMP)/$1.$2.tar

endef

$(foreach dir,$(DIRS),$(foreach os,$(GOOS),$(eval $(call TAR_TEMPLATE,$(os),$(dir)))))
