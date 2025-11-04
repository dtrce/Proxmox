#!/usr/bin/env bash
source <(curl -s https://raw.githubusercontent.com/tteck/Proxmox/main/misc/build.func)
# Copyright (c) 2021-2024 tteck
# Author: tteck (tteckster)
# License: MIT
# https://github.com/tteck/Proxmox/raw/main/LICENSE

function header_info {
clear
cat <<"EOF"
   _______ __  __      __
  / ____(_) /_/ /_  __/ /_
 / / __/ / __/ __ \/ / __ \
/ /_/ / / /_/ / / / / /_/ /
\____/_/\__/_/ /_/_/_.___/
    ___        __  _
   /   | _____/ /_(_)___  ____  _____
  / /| |/ ___/ __/ / __ \/ __ \/ ___/
 / ___ / /__/ /_/ / /_/ / /_/ (__  )
/_/  |_\___/\__/_/\____/\____/____/
    ____
   / __ \__  ______  ____  ___  _____
  / /_/ / / / / __ \/ __ \/ _ \/ ___/
 / _, _/ /_/ / / / / / / /  __/ /
/_/ |_|\__,_/_/ /_/_/ /_/\___/_/

EOF
}
header_info
echo -e "Loading..."
APP="GitHub Actions Runner"
var_disk="4"
var_cpu="2"
var_ram="2048"
var_os="debian"
var_version="12"
variables
color
catch_errors

function default_settings() {
  CT_TYPE="1"
  PW=""
  CT_ID=$NEXTID
  HN=$NSAPP
  DISK_SIZE="$var_disk"
  CORE_COUNT="$var_cpu"
  RAM_SIZE="$var_ram"
  BRG="vmbr0"
  NET="dhcp"
  GATE=""
  APT_CACHER=""
  APT_CACHER_IP=""
  DISABLEIP6="no"
  MTU=""
  SD=""
  NS=""
  MAC=""
  VLAN=""
  SSH="no"
  VERB="no"
  echo_default
}

function update_script() {
header_info
if [[ ! -d /opt/actions-runner ]]; then msg_error "No ${APP} Installation Found!"; exit; fi
msg_info "Updating ${APP}"
cd /opt/actions-runner
sudo -u runner ./config.sh remove --token "$(cat /opt/actions-runner/.token 2>/dev/null || echo 'TOKEN_REQUIRED')"
RELEASE=$(curl -s https://api.github.com/repos/actions/runner/releases/latest | grep "tag_name" | cut -d '"' -f 4 | sed 's/^v//')
wget -q https://github.com/actions/runner/releases/download/v${RELEASE}/actions-runner-linux-x64-${RELEASE}.tar.gz
tar xzf ./actions-runner-linux-x64-${RELEASE}.tar.gz
rm -f actions-runner-linux-x64-${RELEASE}.tar.gz
chown -R runner:runner /opt/actions-runner
msg_ok "Updated ${APP} to v${RELEASE}"
msg_info "Please reconfigure the runner with ./config.sh and restart the service"
exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${APP} has been installed.
         ${BL}Configuration required!${CL}

To configure the runner:
1. Get a registration token from your GitHub repository or organization:
   - Repository: Settings → Actions → Runners → New self-hosted runner
   - Organization: Settings → Actions → Runners → New runner

2. Enter the LXC container:
   ${BL}pct enter $CTID${CL}

3. Configure the runner:
   ${BL}cd /opt/actions-runner${CL}
   ${BL}sudo -u runner ./config.sh --url https://github.com/YOUR_ORG/YOUR_REPO --token YOUR_TOKEN${CL}

4. Start the runner service:
   ${BL}systemctl start actions-runner${CL}
   ${BL}systemctl enable actions-runner${CL}

5. Check runner status:
   ${BL}systemctl status actions-runner${CL}
"
