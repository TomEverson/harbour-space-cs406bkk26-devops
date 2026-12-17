#!/usr/bin/env bash
set -eu
# dedicated non-root user (skip if it already exists)
id myapp >/dev/null 2>&1 || sudo useradd --system --user-group --no-create-home --shell /usr/sbin/nologin myapp

sudo install -d -m 0755 /opt/myapp
# copy to a temp name, then swap it in with mv (safe while the old binary is running)
sudo install -m 0755 /tmp/main /opt/myapp/main.new
sudo mv -f /opt/myapp/main.new /opt/myapp/main

sudo install -m 0644 /tmp/myapp.service /etc/systemd/system/myapp.service
sudo systemctl daemon-reload
sudo systemctl enable myapp
sudo systemctl restart myapp     # restart works whether or not it's already running
rm -f /tmp/main /tmp/myapp.service /tmp/remote-install.sh
