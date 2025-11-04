#!/usr/bin/env bash

# Copyright (c) 2021-2024 tteck
# Author: tteck (tteckster)
# License: MIT
# https://github.com/tteck/Proxmox/raw/main/LICENSE

source /dev/stdin <<< "$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt-get install -y curl
$STD apt-get install -y sudo
$STD apt-get install -y mc
$STD apt-get install -y git
$STD apt-get install -y jq
$STD apt-get install -y wget
$STD apt-get install -y ca-certificates
$STD apt-get install -y gnupg
$STD apt-get install -y lsb-release
msg_ok "Installed Dependencies"

msg_info "Installing Additional Tools"
$STD apt-get install -y build-essential
$STD apt-get install -y libssl-dev
$STD apt-get install -y libffi-dev
$STD apt-get install -y python3-dev
$STD apt-get install -y zip
$STD apt-get install -y unzip
msg_ok "Installed Additional Tools"

msg_info "Installing Docker"
$STD apt-get install -y apt-transport-https
mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list
$STD apt-get update
$STD apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable -q --now docker
msg_ok "Installed Docker"

msg_info "Creating Runner User"
adduser --disabled-password --gecos "" runner > /dev/null
usermod -aG sudo runner
usermod -aG docker runner
echo "runner ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/runner
msg_ok "Created Runner User"

msg_info "Installing GitHub Actions Runner"
mkdir -p /opt/actions-runner
cd /opt/actions-runner
RELEASE=$(curl -s https://api.github.com/repos/actions/runner/releases/latest | grep "tag_name" | cut -d '"' -f 4 | sed 's/^v//')
wget -q https://github.com/actions/runner/releases/download/v${RELEASE}/actions-runner-linux-x64-${RELEASE}.tar.gz
tar xzf ./actions-runner-linux-x64-${RELEASE}.tar.gz
rm -f actions-runner-linux-x64-${RELEASE}.tar.gz
chown -R runner:runner /opt/actions-runner
msg_ok "Installed GitHub Actions Runner v${RELEASE}"

msg_info "Installing Runner Dependencies"
cd /opt/actions-runner
$STD ./bin/installdependencies.sh
msg_ok "Installed Runner Dependencies"

msg_info "Creating Service"
cat <<EOF >/etc/systemd/system/actions-runner.service
[Unit]
Description=GitHub Actions Runner
After=network.target docker.service
Wants=docker.service

[Service]
Type=simple
User=runner
WorkingDirectory=/opt/actions-runner
ExecStart=/opt/actions-runner/run.sh
Restart=always
RestartSec=10
KillMode=process
KillSignal=SIGTERM
TimeoutStopSec=5min

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
msg_ok "Created Service"

msg_info "Creating Configuration Helper Script"
cat <<'SCRIPT' >/opt/actions-runner/configure-runner.sh
#!/bin/bash
# Helper script to configure the GitHub Actions runner

if [ "$EUID" -eq 0 ]; then
  echo "Please run this script as the runner user:"
  echo "  sudo -u runner ./configure-runner.sh"
  exit 1
fi

echo "GitHub Actions Runner Configuration"
echo "===================================="
echo ""
echo "Please provide the following information:"
echo ""

read -p "GitHub URL (e.g., https://github.com/owner/repo): " GITHUB_URL
read -p "Registration Token: " GITHUB_TOKEN

if [ -z "$GITHUB_URL" ] || [ -z "$GITHUB_TOKEN" ]; then
  echo "Error: Both URL and token are required!"
  exit 1
fi

# Configure the runner
./config.sh --url "$GITHUB_URL" --token "$GITHUB_TOKEN"

# Save token for potential future use (optional)
echo "$GITHUB_TOKEN" > /opt/actions-runner/.token
chmod 600 /opt/actions-runner/.token

echo ""
echo "Configuration complete!"
echo "Start the runner with: sudo systemctl start actions-runner"
echo "Enable on boot with: sudo systemctl enable actions-runner"
SCRIPT
chmod +x /opt/actions-runner/configure-runner.sh
chown runner:runner /opt/actions-runner/configure-runner.sh
msg_ok "Created Configuration Helper Script"

motd_ssh
customize

msg_info "Cleaning up"
$STD apt-get -y autoremove
$STD apt-get -y autoclean
msg_ok "Cleaned"
