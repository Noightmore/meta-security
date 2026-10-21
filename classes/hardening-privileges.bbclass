
# Copyright (C) 2026 RobertH
#
# Privilege escalation policy for hardened images.
# Supports sudo and OpenDoas.
#
# Administrator provisioning must finish before these
# rootfs postprocessing functions execute.


# ---------------------------------------------------------
# Shared administrator identity validation
# ---------------------------------------------------------

python hardening_get_admin_identity() {
    import os
    import re

    # Reset results for every invocation.
    d.setVar('HARDENING_VALID_ADMIN_USERNAME', '')
    d.setVar('HARDENING_VALID_ADMIN_GROUP', '')

    if d.getVar('HARDENING_CREATE_ADMIN') != '1':
        return

    username = (d.getVar('HARDENING_ADMIN_USERNAME') or '').strip()
    group = (d.getVar('HARDENING_ADMIN_GROUP') or '').strip()

    valid_name = re.compile(r'^[a-z_][a-z0-9_-]*$')

    if not valid_name.fullmatch(username) or username == 'root':
        bb.warn('Hardening: invalid administrator username')
        return

    rootfs = d.getVar('IMAGE_ROOTFS')

    passwd_path = os.path.join(rootfs, 'etc/passwd')
    group_path = os.path.join(rootfs, 'etc/group')

    if not os.path.isfile(passwd_path):
        bb.warn('Hardening: /etc/passwd not found in image')
        return

    # Check that the administrator exists in the rootfs.
    with open(passwd_path, encoding='utf-8') as f:
        user = next(
            (
                parts
                for line in f
                if (parts := line.rstrip('\n').split(':'))
                and len(parts) >= 7
                and parts[0] == username
            ),
            None
        )

    if user is None:
        bb.warn(
            'Hardening: administrator %s does not exist in image'
            % username
        )
        return

    # The administrator is valid independently of group membership.
    d.setVar('HARDENING_VALID_ADMIN_USERNAME', username)

    # Group authorization is optional.
    if not group:
        return

    if not valid_name.fullmatch(group):
        bb.warn(
            'Hardening: invalid administrator group; '
            'using user-specific authorization'
        )
        return

    if not os.path.isfile(group_path):
        bb.warn(
            'Hardening: /etc/group missing; '
            'using user-specific authorization'
        )
        return

    # Verify primary or supplementary group membership.
    with open(group_path, encoding='utf-8') as f:
        for line in f:
            entry = line.rstrip('\n').split(':')

            if len(entry) < 4 or entry[0] != group:
                continue

            primary_member = user[3] == entry[2]
            supplementary_member = username in entry[3].split(',')

            if primary_member or supplementary_member:
                d.setVar('HARDENING_VALID_ADMIN_GROUP', group)
            else:
                bb.warn(
                    'Hardening: administrator is not a member of %s; '
                    'using user-specific authorization' % group
                )

            return

    bb.warn(
        'Hardening: group %s does not exist; '
        'using user-specific authorization' % group
    )
}


# ---------------------------------------------------------
# Sudo authorization
# ---------------------------------------------------------

python hardening_configure_sudo() {
    import os
    import re

    if not bb.utils.contains(
        'DISTRO_FEATURES', 'hardening', True, False, d
    ):
        return

    rootfs = d.getVar('IMAGE_ROOTFS')

    # Configure sudo only when installed in the image.
    if not any(
        os.path.isfile(os.path.join(rootfs, p))
        for p in ('usr/bin/sudo', 'bin/sudo')
    ):
        return

    # Execute shared validation.
    bb.build.exec_func('hardening_get_admin_identity', d)

    username = d.getVar('HARDENING_VALID_ADMIN_USERNAME') or ''
    group = d.getVar('HARDENING_VALID_ADMIN_GROUP') or ''

    if not username:
        bb.warn(
            'Hardening: sudo installed but no valid administrator; '
            'skipping sudo configuration'
        )
        return

    sudoers_path = os.path.join(rootfs, 'etc/sudoers')

    if not os.path.isfile(sudoers_path):
        bb.warn('Hardening: /etc/sudoers missing')
        return

    # Verify that sudo loads /etc/sudoers.d.
    with open(sudoers_path, encoding='utf-8') as f:
        sudoers = f.read()

    includedir = re.compile(
        r'^\s*(?:#includedir|@includedir|@includeDir)\s+'
        r'/etc/sudoers\.d(?:\s|$)'
    )

    if not any(
        includedir.match(line)
        for line in sudoers.splitlines()
    ):
        bb.warn(
            'Hardening: sudoers.d not included by /etc/sudoers; '
            'skipping sudo configuration'
        )
        return

    directory = os.path.join(rootfs, 'etc/sudoers.d')
    os.makedirs(directory, mode=0o750, exist_ok=True)

    path = os.path.join(directory, '90-hardening')

    # Never overwrite an existing policy.
    if os.path.lexists(path):
        bb.warn(
            'Hardening: existing sudo policy preserved: %s' % path
        )
        return

    with open(path, 'x', encoding='utf-8') as f:
        f.write('# Generated by hardening-privileges.bbclass\n')

        # Always authorize the validated administrator.
        f.write('%s ALL=(ALL:ALL) ALL\n' % username)

        # Authorize the group only if membership was verified.
        if group:
            f.write('%%%s ALL=(ALL:ALL) ALL\n' % group)

    os.chmod(path, 0o440)
}


# ---------------------------------------------------------
# OpenDoas authorization
# ---------------------------------------------------------

python hardening_configure_doas() {
    import os

    if not bb.utils.contains(
        'DISTRO_FEATURES', 'hardening', True, False, d
    ):
        return

    rootfs = d.getVar('IMAGE_ROOTFS')

    # Configure OpenDoas only when installed in the image.
    if not any(
        os.path.isfile(os.path.join(rootfs, p))
        for p in ('usr/bin/doas', 'bin/doas')
    ):
        return

    # Execute shared validation.
    bb.build.exec_func('hardening_get_admin_identity', d)

    username = d.getVar('HARDENING_VALID_ADMIN_USERNAME') or ''
    group = d.getVar('HARDENING_VALID_ADMIN_GROUP') or ''

    if not username:
        bb.warn(
            'Hardening: doas installed but no valid administrator; '
            'skipping doas configuration'
        )
        return

    path = os.path.join(rootfs, 'etc/doas.conf')

    # Never overwrite an existing policy.
    if os.path.lexists(path):
        bb.warn(
            'Hardening: existing doas policy preserved: %s' % path
        )
        return

    with open(path, 'x', encoding='utf-8') as f:
        f.write('# Generated by hardening-privileges.bbclass\n')

        # Always authorize the validated administrator.
        f.write('permit %s\n' % username)

        # Authorize the group only if membership was verified.
        if group:
            f.write('permit :%s\n' % group)

    os.chmod(path, 0o600)
}


# ---------------------------------------------------------
# Image rootfs integration
# ---------------------------------------------------------

ROOTFS_POSTPROCESS_COMMAND:append = "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' hardening_configure_sudo; hardening_configure_doas;', '', d)}"
