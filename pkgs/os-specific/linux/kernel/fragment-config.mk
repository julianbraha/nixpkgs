
# Use Kbuild's architecture and default target selection. Most defconfigs
# are files, but some architectures assemble theirs with a make target.
nixpkgs-defconfig := $(if $(filter defconfig,$(NIXPKGS_DEFCONFIG)),$(KBUILD_DEFCONFIG),$(NIXPKGS_DEFCONFIG))
nixpkgs-base := $(srctree)/arch/$(SRCARCH)/configs/$(nixpkgs-defconfig)

PHONY += nixpkgs_baseconfig nixpkgs_modulesconfig
nixpkgs_baseconfig:
ifneq ($(wildcard $(nixpkgs-base)),)
	$(Q)cp $(nixpkgs-base) $(KCONFIG_CONFIG)
else
	$(Q)$(MAKE) -f $(srctree)/Makefile $(NIXPKGS_DEFCONFIG)
endif

hostprogs += module-defaults
module-defaults-objs := module-defaults.o $(common-objs)

nixpkgs_modulesconfig: $(obj)/module-defaults
	$(Q)$< $(Kconfig) > modules.config
