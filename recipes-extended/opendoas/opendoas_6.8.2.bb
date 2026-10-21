# SPDX-License-Identifier: MIT
# Copyright (C) 2026 RobertH

SUMMARY = "Portable OpenBSD doas implementation"
DESCRIPTION = "Minimal privilege escalation utility for Linux"
HOMEPAGE = "https://github.com/Duncaen/OpenDoas"

LICENSE = "ISC"
LIC_FILES_CHKSUM = "file://LICENSE;md5=04e889a3020fba01897448b98f439baf"

SRC_URI = "https://github.com/Duncaen/OpenDoas/releases/download/v${PV}/opendoas-${PV}.tar.xz"
SRC_URI[sha256sum] = "4e98828056d6266bd8f2c93e6ecf12a63a71dbfd70a5ea99ccd4ab6d0745adf0"

SRC_URI += "file://doas.pam"

S = "${UNPACKDIR}/opendoas-${PV}"
B = "${S}"

inherit pkgconfig features_check

REQUIRED_DISTRO_FEATURES = "pam"

DEPENDS = "libpam bison-native"

do_configure() {
    ${S}/configure \
        --prefix=${prefix} \
        --bindir=${bindir} \
        --mandir=${mandir} \
        --sysconfdir=${sysconfdir} \
        --build=${BUILD_SYS} \
        --host=${HOST_SYS} \
        --with-pam \
        --without-timestamp
}

do_compile() {
    oe_runmake
}

do_install() {
    oe_runmake DESTDIR=${D} install

    # Replace upstream system-auth PAM configuration
    # with the common-* stacks used by OpenEmbedded.
    install -m 0644 ${UNPACKDIR}/doas.pam \
        ${D}${sysconfdir}/pam.d/doas
}


CONFFILES:${PN} += "${sysconfdir}/pam.d/doas"

# you will need to create file for doas to work, for example if you want the group wheel to get root privileges:
# printf 'permit :wheel\n' > /etc/doas.conf
