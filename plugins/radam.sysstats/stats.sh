#!/bin/bash
# Prints one line: cpu_total cpu_idle mem_used_kib mem_total_kib gpu_state gpu_util vram_used_mib vram_total_mib cpu_temp_c
# gpu_state is "on", "off" (NVIDIA chip asleep, not woken) or "none".
read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
total=$((user + nice + system + idle + iowait + irq + softirq + steal))
idle_all=$((idle + iowait))

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
mem_used=$((mem_total - mem_avail))

gpu_state=none; gpu_util=0; vram_used=0; vram_total=0
for dev in /sys/bus/pci/devices/*; do
  [[ $(<"$dev/vendor") == 0x10de && $(<"$dev/class") == 0x03* ]] || continue
  # Ask nvidia-smi only when the chip is already awake; asking wakes it and drains the battery.
  if [[ $(<"$dev/power/runtime_status") == active ]] && command -v nvidia-smi >/dev/null; then
    if out=$(timeout 2 nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -1); then
      IFS=', ' read -r gpu_util vram_used vram_total <<<"$out"
      gpu_state=on
    else
      gpu_state=off
    fi
  else
    gpu_state=off
  fi
  break
done
# CPU package temperature in whole degrees C (coretemp "Package id 0"), 0 if unreadable.
temp=0
for hw in /sys/class/hwmon/hwmon*; do
  [[ $(<"$hw/name") == coretemp ]] || continue
  for label in "$hw"/temp*_label; do
    [[ $(<"$label") == "Package id 0" ]] || continue
    raw=$(<"${label%_label}_input") && temp=$((raw / 1000))
    break 2
  done
done

echo "$total $idle_all $mem_used $mem_total $gpu_state ${gpu_util:-0} ${vram_used:-0} ${vram_total:-0} $temp"
