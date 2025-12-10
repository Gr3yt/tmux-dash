#!/bin/bash

# --------- DASHBOARD INFO ----------
dash() {
DATE=$(date +"%Y-%m-%d %H:%M:%S")
HOST=$(hostname)
OS=$(lsb_release -ds 2>/dev/null || uname -a)
UPTIME=$(uptime -p)
CPU_LOAD=$(uptime | awk -F'load average:' '{print $2}')
MEMORY=$(free -h | awk '/Mem:/ {print $3 "/" $2}')
DISK=$(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 " used)"}')

NET_IFACE=$(ip route | awk '/default/ {print $5; exit}')
IP_ADDR=$(ip -4 addr show "$NET_IFACE" | awk '/inet / {print $2}')
WIFI_SSID=$(iwgetid -r 2>/dev/null)

echo "=========================================="
echo "   Tmux Session Dashboard"
echo "=========================================="
echo " Time:       $DATE"
echo " Hostname:   $HOST"
echo " OS:         $OS"
echo " Uptime:     $UPTIME"
echo " CPU Load:   $CPU_LOAD"
echo " Memory:     $MEMORY"
echo " Disk:       $DISK"
echo " Network:"
echo "   Interface: $NET_IFACE"
echo "   IP:        ${IP_ADDR:-No IPv4}"
[[ -n "$WIFI_SSID" ]] && echo "   WiFi SSID: $WIFI_SSID"
echo "=========================================="
echo
}

# Read keypresses including arrows
read_key() {
  IFS= read -rsn1 key
  if [[ $key == $'\e' ]]; then
    # Read the next two characters for arrow keys
    IFS= read -rsn2 -t 0.1 key2
    key+=$key2
  fi
  echo "$key"
}

while true; do
  # Load sessions into array
  sessions=($(tmux list-sessions -F '#S' 2>/dev/null))

  menu=("New session" "${sessions[@]}" "Exit")
  index=0

  while true; do
    clear
    dash
    echo "Use ↑/↓ to move, Enter to select"
    echo

    for i in "${!menu[@]}"; do
      if [[ $i -eq $index ]]; then
        echo " > ${menu[$i]}"
      else
        echo "   ${menu[$i]}"
      fi
    done

    key=$(read_key)

    case "$key" in
      $'\e[A')  # Up
        ((index--))
        ((index < 0)) && index=$((${#menu[@]} - 1))
        ;;
      $'\e[B')  # Down
        ((index++))
        ((index >= ${#menu[@]})) && index=0
        ;;
      "") # Enter
        break
        ;;
    esac
  done

  clear

  selection="${menu[$index]}"

  if [[ "$selection" == "New session" ]]; then
    read -p "Enter new session name: " name
    [[ -n "$name" ]] || exit 0
    tmux new -s "$name"
    exit 0
  elif [[ "$selection" == "Exit" ]]; then
          exit 0
  else
    tmux attach -t "$selection"
    exit 0
  fi
done
