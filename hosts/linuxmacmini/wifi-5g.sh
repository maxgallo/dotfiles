#!/bin/bash
# Move the wifi to the 5 GHz network, keeping the 2.4 GHz one (set up by wifi.sh) as a fallback.
# Both networks share the same password, so it's copied from the existing connection.
#   ./hosts/linuxmacmini/wifi-5g.sh
# The switch runs as a systemd unit, so it finishes even if it cuts the SSH session running it.
# If the 5 GHz network doesn't work, it goes back to the 2.4 GHz one.

connection_24=wifi
connection_5=wifi-5g
unit=wifi-5g-switch

current_ip() {
    nmcli -g IP4.ADDRESS connection show "$1" 2> /dev/null | cut -d/ -f1
}

# Runs as root inside the systemd unit: "--switch <ip to keep> <router ip>"
if [ "$1" == "--switch" ]; then
    expected_ip=$2
    router=$3
    if nmcli --wait 45 connection up "$connection_5" \
        && [ "$(current_ip "$connection_5")" == "$expected_ip" ] \
        && ping -c 10 -W 2 "$router"; then
        # Only now let it connect by itself, ahead of the 2.4 GHz one (priority 0)
        nmcli connection modify "$connection_5" connection.autoconnect yes \
            connection.autoconnect-priority 10 && exit 0
    fi
    echo "$connection_5 failed, going back to $connection_24"
    for _ in 1 2 3 4 5; do
        nmcli --wait 45 connection up "$connection_24" && break
        sleep 5
    done
    exit 1
fi

cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
source ./utils/confirm.sh
source ./utils/log.sh

if [ "$1" == "--remove" ] || [ "$1" == "-r" ]; then
    confirm "Are you sure you want to go back to the $connection_24 connection only?" || exit

    if nmcli -t -f NAME connection show --active | grep -qx "$connection_5"; then
        sudo nmcli --wait 45 connection up "$connection_24" || exit 1
    fi
    sudo nmcli connection delete "$connection_5"
    exit
fi

if nmcli -t -f NAME connection show --active | grep -qx "$connection_5"; then
    echo "already on $connection_5"
    exit
fi
if ! nmcli -t -f NAME connection show --active | grep -qx "$connection_24"; then
    echo "The $connection_24 connection isn't active, run ./hosts/linuxmacmini/wifi.sh first"
    exit 1
fi

logStep "Adding the $connection_5 connection"
if ! nmcli -t -f NAME connection show | grep -qx "$connection_5"; then
    read -p "5 GHz SSID: " ssid_5
    [ -n "$ssid_5" ] || exit 1
    sudo nmcli connection clone "$connection_24" "$connection_5" || exit 1
    sudo nmcli connection modify "$connection_5" 802-11-wireless.ssid "$ssid_5" \
        || { sudo nmcli connection delete "$connection_5"; exit 1; }
fi
# No autoconnect until it has worked once, so a reboot goes back to the 2.4 GHz one
sudo nmcli connection modify "$connection_5" connection.autoconnect no || exit 1
if [ -z "$(sudo nmcli -s -g 802-11-wireless-security.psk connection show "$connection_5")" ]; then
    echo "The password wasn't copied, set it with: sudo nmtui"
    exit 1
fi

logStep "Switching to $connection_5 (SSH may freeze for a minute)"
ip=$(current_ip "$connection_24")
router=$(nmcli -g IP4.GATEWAY connection show "$connection_24")
if [ -z "$ip" ] || [ -z "$router" ]; then
    echo "Couldn't read the current IP and router, not switching"
    exit 1
fi
if sudo systemd-run --quiet --collect --wait --unit="$unit" \
    /bin/bash "$PWD/hosts/linuxmacmini/wifi-5g.sh" --switch "$ip" "$router"; then
    echo "Done: on $connection_5, still at $ip. $connection_24 stays as the fallback"
else
    echo "$connection_5 didn't work, so it went back to $connection_24. Details: sudo journalctl -u $unit"
    exit 1
fi
