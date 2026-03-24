XTOOL ?= xtool
CONFIGURATION ?= release
VARIANT_SCRIPT := tools/build_variant.sh
.DEFAULT_GOAL := help

.PHONY: help trollstore sideload prepare-trollstore prepare-sideload clean-variants

help:
	@printf '%s\n' \
	  'make trollstore         Build TrollStore IPA with widget/app-group entitlements' \
	  'make sideload           Build sideload IPA without widget/app-group entitlements' \
	  'make prepare-trollstore Generate the TrollStore staging workspace only' \
	  'make prepare-sideload   Generate the sideload staging workspace only' \
	  'make clean-variants     Remove generated variant workspaces'

trollstore:
	@sh "$(VARIANT_SCRIPT)" trollstore build "$(CONFIGURATION)" "$(XTOOL)"

sideload:
	@sh "$(VARIANT_SCRIPT)" sideload build "$(CONFIGURATION)" "$(XTOOL)"

prepare-trollstore:
	@sh "$(VARIANT_SCRIPT)" trollstore prepare "$(CONFIGURATION)" "$(XTOOL)"

prepare-sideload:
	@sh "$(VARIANT_SCRIPT)" sideload prepare "$(CONFIGURATION)" "$(XTOOL)"

clean-variants:
	@rm -rf .build/variants
