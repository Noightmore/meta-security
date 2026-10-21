# hardening.inc
# Copyright (C) 2026 RobertH

# enables insecure features like passwordless root login, insecure development image features
# 1 = on; 0 = off (one meaning devel mode is on, so certain features are not enforced)
HARDENING_DEVEL ?= "0"
OVERRIDES:append = "${@':hardening-enforced' if bb.utils.contains('DISTRO_FEATURES', 'hardening', True, False, d) and d.getVar('HARDENING_DEVEL') != '1' else ''}"

# Additional distro features required by hardening (has to be added like that to prevent circular dependency)
HARDENING_REQUIRED_FEATURES := "${@bb.utils.contains('DISTRO_FEATURES', 'hardening', ' pam', '', d)}"
DISTRO_FEATURES:append = "${HARDENING_REQUIRED_FEATURES}"

## User account policies
# Root account policy
HARDENING_DISABLE_ROOT ?= "0"
# Optional administrator account provisioning
HARDENING_CREATE_ADMIN ?= "1"
HARDENING_ADMIN_USERNAME ?= "admin"
HARDENING_ADMIN_GROUP ?= "wheel"
# No default administrator password.
# Must be provided explicitly by the image integrator and should be set in local.conf
# 2fdee79331ade68ed23c3e35
HARDENING_ADMIN_PASSWORD_HASH ?= "\$6\$h2ihdbuzxUgLrm78\$NFz7NAyHaaJSngnOLUIdvPukllCgcUHex0dPHnXqcmsJJGytsmn6L/pAl3NkR1XXyoZZrfONwst17n3sajZev/"


## Hardening-specific config

# Default permissions for newly created files and directories
HARDENING_UMASK ?= "027"
# Default permissions for user home directories
HARDENING_HOME_MODE ?= "0750"
# Enable automatic home-directory permission hardening
HARDENING_HOME_PERMISSIONS ?= "1"
# Root account policy
# 1 = on; 0 = off (0 root account is enabled, 1 root account is disabled)
HARDENING_DISABLE_ROOT ?= "0"
# Reject insecure development image features
# 1 = on; 0 = off
HARDENING_RESTRICT_IMAGE_FEATURES ?= "1"

# sshd hardening
HARDENING_SSH_PERMIT_ROOT_LOGIN ?= "no"
HARDENING_SSH_CLIENT_ALIVE_INTERVAL ?= "300"
HARDENING_SSH_CLIENT_ALIVE_COUNT_MAX ?= "2"
HARDENING_SSH_TCP_KEEPALIVE ?= "yes"

# sysctl hardening
# Disable kernel module loading and unloading at runtime.
# 0 = allow kernel module loading/unloading
# 1 = disable module loading/unloading until reboot
HARDENING_DISABLE_KERNEL_MODULES ?= "0"
# 0 = permit unprivileged BPF
# 1 = disable until reboot
# 2 = disable, but allow administrative reconfiguration
HARDENING_UNPRIVILEGED_BPF_DISABLED ?= "1"
# Restrict unprivileged performance monitoring
HARDENING_PERF_EVENT_PARANOID ?= "3"
# Control automatic TTY line discipline loading
HARDENING_TTY_LDISC_AUTOLOAD ?= "0"
# Magic SysRq permissions bitmask
HARDENING_KERNEL_SYSRQ ?= "0"
# IPv4 reverse-path filtering: 0=off, 1=strict, 2=loose
HARDENING_IPV4_RP_FILTER ?= "1"

# Password quality policy (libpwquality)
HARDENING_PWQUALITY_MINLEN ?= "12"
# Character class credits
HARDENING_PWQUALITY_DCREDIT ?= "0"
HARDENING_PWQUALITY_UCREDIT ?= "0"
HARDENING_PWQUALITY_LCREDIT ?= "0"
HARDENING_PWQUALITY_OCREDIT ?= "0"
# Password similarity and complexity
HARDENING_PWQUALITY_DIFOK ?= "4"
HARDENING_PWQUALITY_MAXREPEAT ?= "3"
HARDENING_PWQUALITY_MAXSEQUENCE ?= "3"
# Dictionary and username checks
HARDENING_PWQUALITY_DICTCHECK ?= "1"
HARDENING_PWQUALITY_USERCHECK ?= "1"
HARDENING_PWQUALITY_USERSUBSTR ?= "4"
# Enforcement
HARDENING_PWQUALITY_ENFORCING ?= "1"
HARDENING_PWQUALITY_ENFORCE_FOR_ROOT ?= "1"
# Number of password change attempts
HARDENING_PWQUALITY_RETRY ?= "3"

# PAM failed authentication policy
HARDENING_PAM_FAILLOCK_DENY ?= "30"
HARDENING_PAM_FAILLOCK_INTERVAL ?= "900"
HARDENING_PAM_FAILLOCK_UNLOCK_TIME ?= "900"
# 1 = suppress informational messages
# 0 = allow normal faillock messages
HARDENING_PAM_FAILLOCK_SILENT ?= "1"
# 1 = include root in lockout policy
# 0 = exclude root
HARDENING_PAM_FAILLOCK_EVEN_DENY_ROOT ?= "0"
# Password history
HARDENING_PAM_PASSWORD_HISTORY ?= "5"



## LYNIS hardening settings ##

# PAM password policy (pam_unix)
LYNIS_PASSWORD_MIN_LENGTH ?= "12"
LYNIS_PASSWORD_HISTORY ?= "5"
LYNIS_PASSWORD_RETRY ?= "3"
LYNIS_FAILLOCK_DENY ?= "30"
LYNIS_FAILLOCK_INTERVAL ?= "900"
LYNIS_FAILLOCK_UNLOCK_TIME ?= "900"
LYNIS_FAILLOCK_SILENT ?= "1"
LYNIS_FAILLOCK_EVEN_DENY_ROOT ?= "0"

# PAM password quality policy (pam_pwquality)
LYNIS_PASSWORD_DCREDIT ?= "0"
LYNIS_PASSWORD_UCREDIT ?= "0"
LYNIS_PASSWORD_LCREDIT ?= "0"
LYNIS_PASSWORD_OCREDIT ?= "0"

LYNIS_PASSWORD_DIFOK ?= "4"
LYNIS_PASSWORD_MAXREPEAT ?= "3"
LYNIS_PASSWORD_MAXSEQUENCE ?= "3"

LYNIS_PASSWORD_DICTCHECK ?= "1"
LYNIS_PASSWORD_USERCHECK ?= "1"
LYNIS_PASSWORD_USERSUBSTR ?= "4"

LYNIS_PASSWORD_ENFORCING ?= "1"
LYNIS_PASSWORD_ENFORCE_FOR_ROOT ?= "1"

