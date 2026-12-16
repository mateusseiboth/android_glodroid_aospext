#!/usr/bin/make
MESON_DEFS:=[PLACE_FOR_MESON_DEFS]
MESON_LLVM_STUB_VERSION:=[PLACE_FOR_MESON_LLVM_STUB_VERSION]

CONFIGURE_TARGET:=./logs/3.configure.log
BUILD_TARGET:=./logs/4.build.log
INSTALL_TARGET:=./logs/5.install.log

configure: ## Configure the project
configure: export BASE_DIR = $(OUT_BASE_DIR)
configure: $(CONFIGURE_TARGET)
$(CONFIGURE_TARGET): $(PATCH_TARGET)
	@echo Configuring...
	@echo "[constants]" > $(OUT_BASE_DIR)/gen/meson_aosp_cross.out
	@echo "base_dir='$(OUT_BASE_DIR)'" >> $(OUT_BASE_DIR)/gen/meson_aosp_cross.out
	@echo "llvm_dir='$(LLVM_DIR)'" >> $(OUT_BASE_DIR)/gen/meson_aosp_cross.out
	@# rust.bindgen() runs libclang itself, not through the wrapper: it gets the wrapper's AOSP target and its
	@# -nostdlibinc, -isystem (bionic), -I and -D flags, so the bindings match the Android build.
	@echo "bindgen_args=[$$(tr ' ' '\n' < $(OUT_BASE_DIR)/toolchain_wrapper/sharedlib.cflags | \
		awk '!NF { next } prev == "-target" { printf "%s\047--target=%s\047", sep, $$0; sep = "," } \
		/^-(I|isystem|D)./ || $$0 == "-nostdlibinc" { printf "%s\047%s\047", sep, $$0; sep = "," } \
		{ prev = $$0 }')]" >> $(OUT_BASE_DIR)/gen/meson_aosp_cross.out
	@cat $(OUT_BASE_DIR)/gen/meson_aosp_cross >> $(OUT_BASE_DIR)/gen/meson_aosp_cross.out
ifneq ($(MESON_LLVM_STUB_VERSION),)
	@# Mesa's dependency('llvm') falls back to this subproject (llvm-config is /dev/null in the cross file); the
	@# LLVM headers and library come through the toolchain wrapper. It gets the mtime of the copied meson.build,
	@# so writing it again after each copy does not make ninja regenerate the build.
	@mkdir -p $(OUT_SRC_DIR)/subprojects/llvm
	@printf "project('llvm', 'cpp', version : '%s')\ndep_llvm = declare_dependency()\nhas_rtti = false\n" \
		'$(MESON_LLVM_STUB_VERSION)' > $(OUT_SRC_DIR)/subprojects/llvm/meson.build
	@touch -r $(OUT_SRC_DIR)/meson.build $(OUT_SRC_DIR)/subprojects/llvm/meson.build
endif
	@# An existing build directory keeps the options it was set up with unless meson reconfigures it: a
	@# changed BOARD_*_MESON_ARGS or driver list was ignored ("Directory already configured").
	@(cd $(OUT_SRC_DIR) && meson setup $$([ -f $(OUT_BUILD_DIR)/meson-private/coredata.dat ] && echo --reconfigure) $(OUT_BUILD_DIR) --cross-file $(OUT_BASE_DIR)/gen/meson_aosp_cross.out $(MESON_DEFS)) &> $@.tmp || (cat $@.tmp && exit 1)
	@mv $@.tmp $@ -f

build: ## Build the project
build: export BASE_DIR = $(OUT_BASE_DIR)
build: $(BUILD_TARGET)
$(BUILD_TARGET): $(CONFIGURE_TARGET)
	@echo Building...
	@mkdir -p $(OUT_BUILD_DIR)
	@ninja -C $(OUT_BUILD_DIR) &> $@.tmp || (cat $@.tmp && exit 1)
	@mv $@.tmp $@ -f

install: ## Install the project (will execute copy, patch, configure and build prior to install)
install: $(INSTALL_TARGET)
$(INSTALL_TARGET): $(BUILD_TARGET)
	@echo Installing...
	@mkdir -p $(OUT_INSTALL_DIR)
	@DESTDIR=$(OUT_INSTALL_DIR) ninja -C $(OUT_BUILD_DIR) install &> $@.tmp || (cat $@.tmp && exit 1)
	@mv $@.tmp $@ -f

gen_aospless: ## Generate tree for building without AOSP or NDK
	L_AOSP_ROOT=$(AOSP_ROOT) L_AOSP_OUT_DIR=$(AOSP_OUT_DIR) python3 $(OUT_BASE_DIR)/gen_aospless_dir.py
	tar -czf aospless.tar.gz aospless
