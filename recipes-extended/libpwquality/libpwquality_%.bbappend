FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:hardening-enforced = " file://pwquality-hardening.conf"

RDEPENDS:${PN}:append:hardening-enforced = " pam-plugin-pwhistory"

do_install:append() {
    if ${@bb.utils.contains('DISTRO_FEATURES', 'hardening', 'true', 'false', d)} && \
       [ "${HARDENING_DEVEL}" != "1" ]; then

        install -d "${D}${sysconfdir}/security"

        install -m 0644 \
            "${UNPACKDIR}/pwquality-hardening.conf" \
            "${D}${sysconfdir}/security/pwquality.conf"

        sed -i \
            -e "s|@HARDENING_PWQUALITY_MINLEN@|${HARDENING_PWQUALITY_MINLEN}|g" \
            -e "s|@HARDENING_PWQUALITY_DCREDIT@|${HARDENING_PWQUALITY_DCREDIT}|g" \
            -e "s|@HARDENING_PWQUALITY_UCREDIT@|${HARDENING_PWQUALITY_UCREDIT}|g" \
            -e "s|@HARDENING_PWQUALITY_LCREDIT@|${HARDENING_PWQUALITY_LCREDIT}|g" \
            -e "s|@HARDENING_PWQUALITY_OCREDIT@|${HARDENING_PWQUALITY_OCREDIT}|g" \
            -e "s|@HARDENING_PWQUALITY_DIFOK@|${HARDENING_PWQUALITY_DIFOK}|g" \
            -e "s|@HARDENING_PWQUALITY_MAXREPEAT@|${HARDENING_PWQUALITY_MAXREPEAT}|g" \
            -e "s|@HARDENING_PWQUALITY_MAXSEQUENCE@|${HARDENING_PWQUALITY_MAXSEQUENCE}|g" \
            -e "s|@HARDENING_PWQUALITY_DICTCHECK@|${HARDENING_PWQUALITY_DICTCHECK}|g" \
            -e "s|@HARDENING_PWQUALITY_USERCHECK@|${HARDENING_PWQUALITY_USERCHECK}|g" \
            -e "s|@HARDENING_PWQUALITY_USERSUBSTR@|${HARDENING_PWQUALITY_USERSUBSTR}|g" \
            -e "s|@HARDENING_PWQUALITY_ENFORCING@|${HARDENING_PWQUALITY_ENFORCING}|g" \
            -e "s|@HARDENING_PWQUALITY_RETRY@|${HARDENING_PWQUALITY_RETRY}|g" \
            "${D}${sysconfdir}/security/pwquality.conf"

        # enforce_for_root is a flag, not a numeric assignment.
        if [ "${HARDENING_PWQUALITY_ENFORCE_FOR_ROOT}" = "1" ]; then
            sed -i \
                -e "s|@HARDENING_PWQUALITY_ENFORCE_FOR_ROOT@|enforce_for_root|g" \
                "${D}${sysconfdir}/security/pwquality.conf"
        else
            sed -i \
                -e "s|@HARDENING_PWQUALITY_ENFORCE_FOR_ROOT@|# enforce_for_root disabled|g" \
                "${D}${sysconfdir}/security/pwquality.conf"
        fi
    fi
}