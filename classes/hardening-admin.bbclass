
# Copyright (C) 2026 RobertH
#
# Administrator account provisioning for hardened images.
#
# Uses extrausers to create an administrator account,
# optionally assign a group, and optionally lock root.
#
# Intended to be inherited by hardening-image.bbclass.

inherit extrausers

python __anonymous() {
    import re

    if not bb.utils.contains(
        'DISTRO_FEATURES', 'hardening', True, False, d
    ):
        return

    create_admin = d.getVar('HARDENING_CREATE_ADMIN') == '1'
    disable_root = d.getVar('HARDENING_DISABLE_ROOT') == '1'

    if disable_root and not create_admin:
        bb.fatal(
            'Hardening: refusing to lock root without '
            'administrator provisioning enabled'
        )

    username = (d.getVar('HARDENING_ADMIN_USERNAME') or '').strip()
    group = (d.getVar('HARDENING_ADMIN_GROUP') or '').strip()
    password_hash = d.getVar('HARDENING_ADMIN_PASSWORD_HASH') or ''
    root_hash = d.getVar('ROOT_PASSWORD_HASH') or ''

    valid_name = re.compile(r'^[a-z_][a-z0-9_-]*$')

    if not valid_name.fullmatch(username) or username == 'root':
        bb.fatal(
            'Hardening: invalid administrator username: %s'
            % username
        )

    if group and not valid_name.fullmatch(group):
        bb.fatal(
            'Hardening: invalid administrator group: %s'
            % group
        )

    if not password_hash:
        bb.fatal(
            'Hardening: administrator password hash is empty. '
            'Set HARDENING_ADMIN_PASSWORD_HASH in local.conf.'
        )

    # Basic validation of the password hash.
    #
    # Supported: SHA-512 crypt ($6$), SHA-256 crypt ($5$),
    # and yescrypt ($y$).
    #
    # This checks syntax, not whether the password is usable.
    #if not password_hash.startswith(('$6$', '$5$', '$y$')):
    #    bb.fatal(
    #        'Hardening: unsupported administrator password hash. '
    #        'Expected SHA-512 crypt, SHA-256 crypt, or yescrypt.'
    #    )

    # Escape '$' for the extrausers shell command.
    # The hash must reach useradd without shell expansion.
    #escaped_hash = password_hash.replace('$', '\\$')

    commands = []

    # Create the administrator group when requested.
    if group:
        commands.append(
            'groupadd -f %s' % group
        )

    # Create the administrator account with a home directory.
    commands.append(
        "useradd -m -s /bin/sh -p '%s' %s"
        % (password_hash, username)
    )

    # Add the administrator to the privilege group.
    if group:
        commands.append(
            'usermod -a -G %s %s'
            % (group, username)
        )

    # Lock root only after configuring the administrator.
    if disable_root:
        commands.append('usermod -L root')

    elif root_hash:
        commands.append(
            "usermod -p '%s' root"
            % root_hash
        )


    if commands:
        existing = d.getVar('EXTRA_USERS_PARAMS') or ''
        generated = '; '.join(commands) + ';'

        d.setVar(
            'EXTRA_USERS_PARAMS',
            existing + ' ' + generated
        )
}
