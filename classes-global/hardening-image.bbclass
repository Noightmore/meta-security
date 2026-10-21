# Copyright (C) 2026 RobertH

IMAGE_INSTALL:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' packagegroup-hardening', '', d)}"
IMAGE_INSTALL:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' hardening-sysctl', '', d)}"

# Install hardening packages
IMAGE_INSTALL:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' packagegroup-hardening', '', d)}"

harden_home_directories() {
    if [ -d "${IMAGE_ROOTFS}/home" ]; then
        find "${IMAGE_ROOTFS}/home" \
            -mindepth 1 \
            -maxdepth 1 \
            -type d \
            -exec chmod ${HARDENING_HOME_MODE} {} +
    fi
}

# Run only when both conditions are satisfied:
# 1. hardening DISTRO_FEATURE is enabled
# 2. HARDENING_HOME_PERMISSIONS is set to "1"
ROOTFS_POSTPROCESS_COMMAND:append = "${@' harden_home_directories;' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_HOME_PERMISSIONS') == '1' else ''}"

# a small validation function to check if any insecure image features are enabled when hardening is enabled,
# migrated from old meta-hardening layer
python hardening_validate_image_features() {
    if d.getVar("HARDENING_DEVEL") == "1":
        return

    if d.getVar("HARDENING_RESTRICT_IMAGE_FEATURES") != "1":
        return

    insecure = {
        "allow-empty-password",
        "empty-root-password",
        "allow-root-login",
    }

    enabled = set((d.getVar("IMAGE_FEATURES") or "").split())
    enabled.update((d.getVar("EXTRA_IMAGE_FEATURES") or "").split())

    forbidden = insecure.intersection(enabled)

    if forbidden:
        bb.fatal(
            "Hardening: insecure image features enabled: %s"
            % ", ".join(sorted(forbidden))
        )
}

ROOTFS_POSTPROCESS_COMMAND:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' hardening_validate_image_features;', '', d)}"


# Account provisioning is an image-level operation.
# extrausers modifies /etc/passwd, /etc/shadow and /etc/group
# during root filesystem construction.

inherit extrausers

# sudo
python __anonymous() {
    import re

    if not bb.utils.contains(
        'DISTRO_FEATURES', 'hardening', True, False, d
    ):
        return

    disable_root = d.getVar('HARDENING_DISABLE_ROOT') == '1'
    create_admin = d.getVar('HARDENING_CREATE_ADMIN') == '1'

    username = d.getVar('HARDENING_ADMIN_USERNAME') or ''
    group = d.getVar('HARDENING_ADMIN_GROUP') or ''
    password_hash = d.getVar('HARDENING_ADMIN_PASSWORD_HASH') or ''

    valid_name = re.compile(r'^[a-z_][a-z0-9_-]*\$?$')

    commands = []

    if create_admin:
        account_valid = True

        if not username:
            bb.warn(
                'Hardening: administrator username is empty; '
                'skipping account creation'
            )
            account_valid = False

        elif not valid_name.fullmatch(username):
            bb.warn(
                'Hardening: invalid administrator username; '
                'skipping account creation'
            )
            account_valid = False

        elif username == 'root':
            bb.warn(
                'Hardening: administrator username cannot be root; '
                'skipping account creation'
            )
            account_valid = False

        if not password_hash:
            bb.warn(
                'Hardening: administrator password hash is empty; '
                'skipping account creation'
            )
            account_valid = False

        if group and not valid_name.fullmatch(group):
            bb.warn(
                'Hardening: invalid administrator group; '
                'skipping group configuration'
            )
            group = ''

        if account_valid:
            commands.append(
                "useradd -m -p '%s' %s" %
                (password_hash, username)
            )

            if group:
                commands.append('groupadd -f %s' % group)
                commands.append(
                    'usermod -aG %s %s' %
                    (group, username)
                )

    if disable_root:
        commands.append('usermod -L root')

    if commands:
        existing = d.getVar('EXTRA_USERS_PARAMS') or ''

        d.setVar(
            'EXTRA_USERS_PARAMS',
            existing + ' ' + '; '.join(commands) + ';'
        )
}

# doas
python hardening_configure_doas() {
    import os
    import re

    if not bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d):
        return

    rootfs = d.getVar('IMAGE_ROOTFS')
    doas_path = os.path.join(rootfs, 'usr/bin/doas')

    if not os.path.exists(doas_path):
        return

    if d.getVar('HARDENING_CREATE_ADMIN') != '1':
        return

    group = d.getVar('HARDENING_ADMIN_GROUP') or ''

    if not re.fullmatch(r'[a-z_][a-z0-9_-]*', group):
        bb.warn('Hardening: invalid admin group; skipping doas configuration')
        return

    group_file = os.path.join(rootfs, 'etc/group')

    with open(group_file, encoding='utf-8') as f:
        if not any(line.startswith(group + ':') for line in f):
            bb.warn('Hardening: admin group does not exist; skipping doas configuration')
            return

    config_path = os.path.join(rootfs, 'etc/doas.conf')

    if os.path.exists(config_path):
        bb.warn('Hardening: existing doas.conf found; preserving it')
        return

    with open(config_path, 'w', encoding='utf-8') as f:
        f.write('# Generated by hardening-image.bbclass\n')
        f.write('permit :%s\n' % group)

    os.chmod(config_path, 0o600)
}

ROOTFS_POSTPROCESS_COMMAND:append = " hardening_configure_doas; "