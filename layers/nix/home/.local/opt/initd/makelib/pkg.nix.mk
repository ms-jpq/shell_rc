export PATH := $(LOCAL)/nix/bin:$(PATH)

helix: | pkg
$(LOCAL)/nix: | pkg
