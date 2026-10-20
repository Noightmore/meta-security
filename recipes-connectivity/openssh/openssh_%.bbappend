FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append = "${@' file://60-hardening.conf' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_DEVEL') != '1' else ''}"

do_install:append() {
    if ${@'true' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_DEVEL') != '1' else 'false'}; then

        install -d "${D}${sysconfdir}/ssh/sshd_config.d"

        install -m 0644 \
            "${UNPACKDIR}/60-hardening.conf" \
            "${D}${sysconfdir}/ssh/sshd_config.d/60-hardening.conf"

        # Substitute configurable hardening values
        sed -i \
            -e "s|@PERMIT_ROOT_LOGIN@|${HARDENING_SSH_PERMIT_ROOT_LOGIN}|g" \
            -e "s|@CLIENT_ALIVE_INTERVAL@|${HARDENING_SSH_CLIENT_ALIVE_INTERVAL}|g" \
            -e "s|@CLIENT_ALIVE_COUNT_MAX@|${HARDENING_SSH_CLIENT_ALIVE_COUNT_MAX}|g" \
            -e "s|@TCP_KEEPALIVE@|${HARDENING_SSH_TCP_KEEPALIVE}|g" \
            "${D}${sysconfdir}/ssh/sshd_config.d/60-hardening.conf"

        # Ensure sshd reads the drop-in before other directives.
        if ! grep -Eq '^[[:space:]]*Include[[:space:]]+.*sshd_config\.d/' \
            "${D}${sysconfdir}/ssh/sshd_config"; then

            sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' \
                "${D}${sysconfdir}/ssh/sshd_config"
        fi
    fi
}

# disables this setting if devel is enabled
FILES:${PN}-sshd:append = "${@' ${sysconfdir}/ssh/sshd_config.d/60-hardening.conf' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_DEVEL') != '1' else ''}"