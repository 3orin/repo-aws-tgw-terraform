#!/bin/bash
# Boot script (EC2 user data) for host-shared: serve a one-line page on port 80.
mkdir -p /srv/www
echo "hello from $(hostname) in the shared VPC - reached via Transit Gateway and the inspection VPC" > /srv/www/index.html

cat > /etc/systemd/system/demo-web.service <<'UNIT'
[Unit]
Description=Demo web page
After=network-online.target

[Service]
ExecStart=/usr/bin/python3 -m http.server 80 --directory /srv/www
Restart=always

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable --now demo-web.service
