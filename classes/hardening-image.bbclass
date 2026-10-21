# SPDX-License-Identifier: MIT
# Copyright (C) 2026 RobertH
# Image-level integration for the optional hardening DISTRO_FEATURE.

IMAGE_INSTALL:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' packagegroup-hardening hardening-sysctl', '', d)}"

# This class must be inherited by image recipes, not globally by all recipes.
inherit extrausers
inherit hardening-general
inherit hardening-privileges
inherit hardening-admin

python hardening_validate_image_features() {
    if d.getVar('HARDENING_DEVEL') == '1':
        return
    if d.getVar('HARDENING_RESTRICT_IMAGE_FEATURES') != '1':
        return

    insecure = {'allow-empty-password', 'empty-root-password', 'allow-root-login'}
    enabled = set((d.getVar('IMAGE_FEATURES') or '').split())
    enabled.update((d.getVar('EXTRA_IMAGE_FEATURES') or '').split())
    forbidden = insecure & enabled
    if forbidden:
        bb.fatal('Hardening: insecure image features enabled: %s' %
                 ', '.join(sorted(forbidden)))
}

ROOTFS_POSTPROCESS_COMMAND:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' hardening_validate_image_features;', '', d)}"
