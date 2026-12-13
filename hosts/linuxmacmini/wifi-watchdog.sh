#!/bin/bash
# Wifi watchdog: when the router stops answering, reconnect, then reload the driver, then reboot
# (at most once every 6 hours). The steps and timings are in wifi-watchdog-check. Run it again
# after editing that file:
#   ./hosts/linuxmacmini/wifi-watchdog.sh
# See what it did: sudo journalctl -t wifi-watchdog-check
# Pause it until the next boot: sudo systemctl stop wifi-watchdog.timer
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
source ./utils/confirm.sh
source ./utils/log.sh

host_folder=./hosts/linuxmacmini

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to remove the wifi watchdog?" || exit

    sudo systemctl disable --now wifi-watchdog.timer
    sudo systemctl stop wifi-watchdog.service
    sudo rm -f /usr/local/sbin/wifi-watchdog-check \
        /etc/systemd/system/wifi-watchdog.service /etc/systemd/system/wifi-watchdog.timer
    sudo rm -rf /run/wifi-watchdog /var/lib/wifi-watchdog
    sudo systemctl daemon-reload
    exit
fi

logStep "Installing the wifi watchdog"
# Copied rather than linked: it runs as root, so only root should be able to edit it
sudo install -m 755 "$host_folder/wifi-watchdog-check" /usr/local/sbin/ || exit 1
sudo install -m 644 "$host_folder/wifi-watchdog.service" "$host_folder/wifi-watchdog.timer" \
    /etc/systemd/system/ || exit 1
sudo systemctl daemon-reload
sudo systemctl enable wifi-watchdog.timer || exit 1
sudo systemctl restart wifi-watchdog.timer || exit 1

logStep "Running one check"
if sudo systemctl start wifi-watchdog.service; then
    echo "ok"
else
    echo "The check failed: sudo journalctl -u wifi-watchdog"
    exit 1
fi
systemctl list-timers wifi-watchdog.timer --no-pager
