.PHONY: git clobber.git

clobber: clobber.git

define GIT_TEMPLATE

.PHONY: clobber.git.$(notdir $1)
clobber.git: clobber.git.$(notdir $1)
clobber.git.$(notdir $1):
	rm -v -rf -- '$(call UNIX_2_NT,$1)'

git: $1
$1: | $(CONFIG)/git/config
	./libexec/git-sync.sh '$2' '$$@'

endef

define GIT_REPOS

$(CONFIG)/nvim/pack/local/opt/coq.thirdparty https://github.com/ms-jpq/coq.thirdparty
$(CONFIG)/nvim/pack/local/opt/coq_nvim       https://github.com/ms-jpq/coq_nvim
$(CONFIG)/snips                              https://github.com/ms-jpq/snips
$(OPT)/deepslop                              https://github.com/ms-jpq/deepslop

endef

GIT_REPOS := $(shell tr -s -- ' ' '!' <<<'$(GIT_REPOS)')

$(call META_2D,GIT_REPOS,GIT_TEMPLATE)
