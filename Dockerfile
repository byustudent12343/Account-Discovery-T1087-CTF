# =============================================================================
#  Acme Corp "acme-db02" - CTF for MITRE ATT&CK T1087.001
#  (Account Discovery: Local Account)
#
#  Builds on the T1087 tutorial: the same techniques work here, but the
#  accounts are different, so the tutorial's example output isn't the answer.
#
#  Flag format: CYBER266{A_B}
#    A = tag of the account with admin (sudo) rights
#    B = tag of the hidden service account that can log in
#  Every account's comment field holds a "tag=" word; the rest are decoys.
#
#  Harmless training target: fake accounts only, no services, no exploits.
# =============================================================================
FROM ubuntu:24.04

LABEL description="T1087.001 Local Account Discovery CTF (Acme Corp acme-db02)"

# Remove the base image's default "ubuntu" user (UID 1000).
RUN userdel -r ubuntu 2>/dev/null || true

# -----------------------------------------------------------------------------
# Service accounts (UID < 1000). Only one of them can log in interactively.
# svc_legacy is a decoy: it says "disabled" and uses /bin/false.
# -----------------------------------------------------------------------------
RUN useradd -r -U -u 990 -M -d /var/www       -s /usr/sbin/nologin \
        -c "Web app runner,,,,tag=w3b"              svc_web \
 && useradd -r -U -u 991 -M -d /var/lib/mon    -s /usr/sbin/nologin \
        -c "Monitoring agent,,,,tag=m0n1t0r"        svc_mon \
 && useradd -r -U -u 992 -M -d /var/lib/ftp    -s /bin/false \
        -c "Old FTP sync - disabled,,,,tag=0ld"     svc_legacy \
 && useradd -r -U -u 993 -M -d /var/lib/sync   -s /bin/bash \
        -c "Nightly file sync,,,,tag=c0mpl3t3"      svc_sync \
 && useradd -r -U -u 994 -M -d /var/spool/mail -s /usr/sbin/nologin \
        -c "Mail relay,,,,tag=m41l"                 svc_mail \
 && mkdir -p /var/lib/mon /var/lib/ftp /var/lib/sync \
 && chown svc_sync:svc_sync /var/lib/sync && chmod 750 /var/lib/sync

# -----------------------------------------------------------------------------
# Employees (UID >= 1000). Job titles can mislead: the "IT Administrator"
# isn't in the sudo group (only adm, which reads logs); the intern is.
# -----------------------------------------------------------------------------
RUN useradd -m -U -s /bin/bash -G adm \
        -c "Dana Kim,,,IT Administrator,tag=r00t"   dkim \
 && useradd -m -U -s /bin/bash -G sudo \
        -c "Eli Brooks,,,Summer Intern,tag=r3c0n"   eli \
 && useradd -m -U -s /bin/bash \
        -c "Farah Patel,,,Accountant,tag=s3cur3"    fpatel \
 && useradd -m -U -s /bin/bash \
        -c "Grace Wu,,,Developer,tag=p4ssw0rd"      gwu \
 && useradd -m -U -s /bin/bash \
        -c "Hank Jones,,,Sales,tag=h4ck3r"          hjones \
 && useradd -m -U -s /bin/bash \
        -c "Student (you!),,,,tag=st4rt"            student \
 && chmod 750 /home/*

# Random, never-shown passwords, so nobody can su into the accounts they
# discover. root stays locked.
RUN for u in svc_sync dkim eli fpatel gwu hjones student; do \
        echo "$u:$(head -c 24 /dev/urandom | base64)"; \
    done | chpasswd

# Flag checker. It stores only a SHA-256 hash, not the flag.
COPY checkflag /usr/local/bin/checkflag
RUN chmod 755 /usr/local/bin/checkflag

USER student
WORKDIR /home/student
CMD ["sleep", "infinity"]
