FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:hardening-enforced = " \
    file://common-password-hardening \
    file://common-auth-hardening \
    file://faillock-hardening.conf \
"

do_install:append() {
    if ${@bb.utils.contains('DISTRO_FEATURES', 'hardening', 'true', 'false', d)} && \
       [ "${HARDENING_DEVEL}" != "1" ]; then

        install -d "${D}${sysconfdir}/pam.d"
        install -d "${D}${sysconfdir}/security"

        install -m 0644 \
            "${UNPACKDIR}/common-password-hardening" \
            "${D}${sysconfdir}/pam.d/common-password"

        install -m 0644 \
            "${UNPACKDIR}/common-auth-hardening" \
            "${D}${sysconfdir}/pam.d/common-auth"

        install -m 0644 \
            "${UNPACKDIR}/faillock-hardening.conf" \
            "${D}${sysconfdir}/security/faillock.conf"

        # Password policy substitutions
        sed -i \
            -e "s|@HARDENING_PWQUALITY_RETRY@|${HARDENING_PWQUALITY_RETRY}|g" \
            -e "s|@HARDENING_PAM_PASSWORD_HISTORY@|${HARDENING_PAM_PASSWORD_HISTORY}|g" \
            "${D}${sysconfdir}/pam.d/common-password"

        # Failed authentication policy substitutions
        sed -i \
            -e "s|@HARDENING_PAM_FAILLOCK_DENY@|${HARDENING_PAM_FAILLOCK_DENY}|g" \
            -e "s|@HARDENING_PAM_FAILLOCK_INTERVAL@|${HARDENING_PAM_FAILLOCK_INTERVAL}|g" \
            -e "s|@HARDENING_PAM_FAILLOCK_UNLOCK_TIME@|${HARDENING_PAM_FAILLOCK_UNLOCK_TIME}|g" \
            "${D}${sysconfdir}/security/faillock.conf"

        # Optional silent mode
        if [ "${HARDENING_PAM_FAILLOCK_SILENT}" = "1" ]; then
            sed -i \
                's|@HARDENING_PAM_FAILLOCK_SILENT@|silent|' \
                "${D}${sysconfdir}/security/faillock.conf"
        else
            sed -i \
                's|@HARDENING_PAM_FAILLOCK_SILENT@|# silent disabled|' \
                "${D}${sysconfdir}/security/faillock.conf"
        fi

        # Optional root lockout
        if [ "${HARDENING_PAM_FAILLOCK_EVEN_DENY_ROOT}" = "1" ]; then
            sed -i \
                's|@HARDENING_PAM_FAILLOCK_EVEN_DENY_ROOT@|even_deny_root|' \
                "${D}${sysconfdir}/security/faillock.conf"
        else
            sed -i \
                's|@HARDENING_PAM_FAILLOCK_EVEN_DENY_ROOT@|# root lockout disabled|' \
                "${D}${sysconfdir}/security/faillock.conf"
        fi
    fi
}

FILES:${PN}:append:hardening-enforced = " \
    ${sysconfdir}/pam.d/common-password \
    ${sysconfdir}/pam.d/common-auth \
    ${sysconfdir}/security/faillock.conf \
"

CONFFILES:${PN}:append:hardening-enforced = " \
    ${sysconfdir}/pam.d/common-password \
    ${sysconfdir}/pam.d/common-auth \
    ${sysconfdir}/security/faillock.conf \
"