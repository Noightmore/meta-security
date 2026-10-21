# SPDX-License-Identifier: MIT
#
# Copyright (C) 2026 RobertH

SUMMARY = "Runtime kernel sysctl hardening policies"
DESCRIPTION = "Installs configurable sysctl security settings."
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

inherit allarch features_check

REQUIRED_DISTRO_FEATURES = "hardening"

HARDENING_SYSCTL_FILES = " \
    60-hardening-general.conf \
    60-hardening-bpf.conf \
    60-hardening-network.conf \
    60-hardening-filesystem.conf \
"

# Module lockdown is irreversible until reboot.
# Never apply it automatically in development mode.
HARDENING_SYSCTL_FILES:append = "${@' 60-hardening-modules.conf' if d.getVar('HARDENING_DISABLE_KERNEL_MODULES') == '1' and d.getVar('HARDENING_DEVEL') != '1' else ''}"

SRC_URI = "${@' '.join('file://' + f for f in d.getVar('HARDENING_SYSCTL_FILES').split())}"

S = "${UNPACKDIR}"

do_configure[noexec] = "1"
do_compile[noexec] = "1"

do_install() {
    install -d "${D}${sysconfdir}/sysctl.d"

    # Install the selected sysctl configuration files.
    for file in ${HARDENING_SYSCTL_FILES}; do
        install -m 0644 \
            "${UNPACKDIR}/$file" \
            "${D}${sysconfdir}/sysctl.d/$file"
    done

    # General kernel settings
    sed -i \
        -e "s|@HARDENING_PERF_EVENT_PARANOID@|${HARDENING_PERF_EVENT_PARANOID}|g" \
        -e "s|@HARDENING_TTY_LDISC_AUTOLOAD@|${HARDENING_TTY_LDISC_AUTOLOAD}|g" \
        -e "s|@HARDENING_KERNEL_SYSRQ@|${HARDENING_KERNEL_SYSRQ}|g" \
        "${D}${sysconfdir}/sysctl.d/60-hardening-general.conf"

    # BPF restrictions
    sed -i \
        -e "s|@HARDENING_UNPRIVILEGED_BPF_DISABLED@|${HARDENING_UNPRIVILEGED_BPF_DISABLED}|g" \
        "${D}${sysconfdir}/sysctl.d/60-hardening-bpf.conf"

    # Network restrictions
    sed -i \
        -e "s|@HARDENING_IPV4_RP_FILTER@|${HARDENING_IPV4_RP_FILTER}|g" \
        "${D}${sysconfdir}/sysctl.d/60-hardening-network.conf"

    # Development mode:
    # Preserve the kernel/distribution defaults for profiling
    # and Magic SysRq rather than enforcing production restrictions.
    if [ "${HARDENING_DEVEL}" = "1" ]; then
        sed -i \
            -e '/^[[:space:]]*kernel\.perf_event_paranoid[[:space:]]*=/d' \
            -e '/^[[:space:]]*kernel\.sysrq[[:space:]]*=/d' \
            "${D}${sysconfdir}/sysctl.d/60-hardening-general.conf"
    fi
}

FILES:${PN} += "${sysconfdir}/sysctl.d"