# SPDX-License-Identifier: Apache-2.0
#
# AOSPEXT project (https://github.com/GloDroid/aospext)
#
# ksmbd-tools (https://github.com/cifsd-team/ksmbd-tools): the user space of the kernel's SMB3 server (ksmbd).
# One binary, ksmbd.tools, that acts by the name it is started as (argv[0]): ksmbd.mountd, ksmbd.control,
# ksmbd.adduser, ksmbd.addshare. Needs GLib (BOARD_BUILD_AOSPEXT_GLIB) and libnl's generic netlink.
#
# BOARD_KSMBDTOOLS_MESON_ARGS: e.g. -Dsysconfdir=<dir> (ksmbd.conf, ksmbdpwd.db and ksmbd.subauth live in
# <dir>/ksmbd) and -Drundir=<dir> (the lock of ksmbd.mountd and the FIFOs of ksmbd.control).

ifneq ($(filter true, $(BOARD_BUILD_AOSPEXT_KSMBDTOOLS)),)

LOCAL_PATH := $(call my-dir)
include $(LOCAL_PATH)/aospext_cleanup.mk

AOSPEXT_PROJECT_NAME := KSMBDTOOLS
AOSPEXT_BUILD_SYSTEM := meson

GLIB_VERSION = $(shell cat $(BOARD_GLIB_SRC_DIR)/meson.build | grep -o "\<version\>\s*:\s*'\w*\.\w*\.\w*'" | grep -o "\w*\.\w*\.\w*" | head -1)

# libnl is one library on Android (genl included); its headers are the ones ksmbd-tools includes (netlink/...).
LOCAL_SHARED_LIBRARIES := libc libglib-2.0 libnl
AOSPEXT_GEN_PKGCONFIGS := glib-2.0:$(GLIB_VERSION) libnl-genl-3.0:3.4.0

MESON_BUILD_ARGUMENTS := \
    -Dkrb5=disabled \
    $(BOARD_KSMBDTOOLS_MESON_ARGS)

# Format: TYPE:REL_PATH_TO_INSTALL_ARTIFACT:VENDOR_SUBDIR:MODULE_NAME:SYMLINK_SUFFIX
# TYPE one of: lib, bin, etc
AOSPEXT_GEN_TARGETS := \
    bin:ksmbd.tools::ksmbd.tools: \
    $(BOARD_KSMBDTOOLS_EXTRA_TARGETS)

LOCAL_MULTILIB := first
include $(LOCAL_PATH)/aospext_cross_compile.mk
include $(LOCAL_PATH)/aospext_gen_targets.mk

#-------------------------------------------------------------------------------

endif # BOARD_BUILD_AOSPEXT_KSMBDTOOLS
