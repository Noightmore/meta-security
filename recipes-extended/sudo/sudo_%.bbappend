FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI:append:hardening = " file://90-hardening-sudoers"

do_install:append() {
    if ${@bb.utils.contains('DISTRO_FEATURES', 'hardening', 'true', 'false', d)}; then

        install -d -m 0755 \
            "${D}${sysconfdir}/sudoers.d"

        username="${HARDENING_ADMIN_USERNAME}"
        group="${HARDENING_ADMIN_GROUP}"
        password_hash="${HARDENING_ADMIN_PASSWORD_HASH}"

        sudoers="${D}${sysconfdir}/sudoers.d/90-hardening-sudoers"

        # Start with an empty policy file.
        : > "$sudoers"

        # Match account provisioning:
        # no password hash means no managed administrator.
        if [ "${HARDENING_CREATE_ADMIN}" = "1" ] && \
           [ -n "$username" ] && \
           [ -n "$password_hash" ]; then

            case "$username" in
                *[!a-zA-Z0-9_-]* | "")
                    bbwarn "Hardening: invalid sudo username; skipping"
                    username=""
                    ;;
            esac

            case "$group" in
                *[!a-zA-Z0-9_-]*)
                    bbwarn "Hardening: invalid sudo group; skipping"
                    group=""
                    ;;
            esac

            if [ -n "$username" ]; then
                printf '%s ALL=(ALL:ALL) ALL\n' \
                    "$username" >> "$sudoers"
            fi

            if [ -n "$group" ]; then
                printf '%%%s ALL=(ALL:ALL) ALL\n' \
                    "$group" >> "$sudoers"
            fi
        fi

        # No rules generated: don't install an empty drop-in.
        if [ ! -s "$sudoers" ]; then
            rm -f "$sudoers"
        else
            chmod 0440 "$sudoers"
        fi
    fi
}

FILES:${PN}:append:hardening = " \
    ${sysconfdir}/sudoers.d/90-hardening-sudoers \
"

CONFFILES:${PN}:append:hardening = " \
    ${sysconfdir}/sudoers.d/90-hardening-sudoers \
"