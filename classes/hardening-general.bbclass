# Copyright (C) 2026 RobertH
#
# general hardening settings

harden_home_directories() {
    if [ -d "${IMAGE_ROOTFS}/home" ]; then
        find "${IMAGE_ROOTFS}/home" -mindepth 1 -maxdepth 1 -type d \
            -exec chmod "${HARDENING_HOME_MODE}" {} +
    fi
}

ROOTFS_POSTPROCESS_COMMAND:append = "${@' harden_home_directories;' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_HOME_PERMISSIONS') == '1' else ''}"