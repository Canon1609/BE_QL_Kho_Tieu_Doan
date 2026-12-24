#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
install -o root -g root -m 0750 /usr/local/sbin/d5-staging-deploy /usr/local/sbin/d5-staging-deploy
cat >/etc/sudoers.d/d5-staging-deploy <<'EOF'
d5deploy ALL=(root) NOPASSWD: /usr/local/sbin/d5-staging-deploy fe *
d5deploy ALL=(root) NOPASSWD: /usr/local/sbin/d5-staging-deploy be *
EOF
chmod 0440 /etc/sudoers.d/d5-staging-deploy
visudo -cf /etc/sudoers.d/d5-staging-deploy
