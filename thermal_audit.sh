#!/bin/bash
# thermal_audit.sh — Read CPU temps, frequencies, and thermal status on Linux
# Requires: lm-sensors (optional but recommended), msr-tools (for Intel RAPL)

set -euo pipefail

echo "=== THERMAL AUDIT ==="
echo "Date: $(date)"
echo ""

# --- CPU Temperatures ---
echo "--- CPU Temperatures ---"
if command -v sensors &>/dev/null; then
    sensors 2>/dev/null | grep -E 'Core|Package|Tdie|Tctl' || true
else
    echo "lm-sensors not installed. Install with: sudo pacman -S lm_sensors (or equivalent)"
    echo "Falling back to thermal_zone:"
    paste <(cat /sys/class/thermal/thermal_zone*/type 2>/dev/null) \
          <(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null) 2>/dev/null | \
    awk '{printf "%-25s %6.1f°C\n", $1, $2/1000}' || true
fi
echo ""

# --- Current Frequencies ---
echo "--- Current CPU Frequencies (MHz) ---"
awk '/MHz/ {printf "%-12s %5.0f MHz\n", $1, $4}' /proc/cpuinfo 2>/dev/null | head -n $(nproc) || true
echo ""

# --- Thermal Zones (raw kernel data) ---
echo "--- Thermal Zones (raw) ---"
for zone in /sys/class/thermal/thermal_zone*; do
    [ -d "$zone" ] || continue
    type=$(cat "$zone/type" 2>/dev/null || echo "unknown")
    temp=$(cat "$zone/temp" 2>/dev/null || echo "0")
    trip_points=$(ls "$zone/trip_point_*_temp" 2>/dev/null | wc -l)
    printf "%-25s %6.1f°C  (%d trip points)\n" "$type" "$((temp/1000)).$((temp%1000/100))" "$trip_points"
done
echo ""

# --- Throttling Status (Intel MSR, requires root) ---
echo "--- Thermal Throttle Status ---"
if [ -f /sys/devices/system/cpu/cpu0/thermal_throttle/core_throttle_count ]; then
    for cpu in /sys/devices/system/cpu/cpu[0-9]*; do
        num=${cpu##*/cpu}
        core_throttle=$(cat "$cpu/thermal_throttle/core_throttle_count" 2>/dev/null || echo "N/A")
        pkg_throttle=$(cat "$cpu/thermal_throttle/package_throttle_count" 2>/dev/null || echo "N/A")
        [ "$core_throttle" != "N/A" ] && printf "CPU %-3s  Core throttles: %-6s  Package throttles: %s\n" "$num" "$core_throttle" "$pkg_throttle"
    done
else
    echo "throttle counters not available (older kernel or AMD system)"
fi
echo ""

# --- Power Draw (Intel RAPL, requires root) ---
echo "--- Power Domains (Intel RAPL / AMD power1) ---"
if [ -d /sys/class/powercap/intel-rapl ]; then
    for d in /sys/class/powercap/intel-rapl/intel-rapl:*; do
        [ -d "$d" ] || continue
        name=$(cat "$d/name" 2>/dev/null || echo "unknown")
        power_uw=$(cat "$d/energy_uj" 2>/dev/null || echo "0")
        printf "%-20s %8.2f W (energy counter: %s uJ)\n" "$name" "0" "$power_uw"
    done
else
    for hwmon in /sys/class/hwmon/hwmon*; do
        [ -d "$hwmon" ] || continue
        name=$(cat "$hwmon/name" 2>/dev/null || continue)
        if [ -f "$hwmon/power1_input" ]; then
            power=$(cat "$hwmon/power1_input" 2>/dev/null || echo "0")
            printf "%-20s %8.2f W\n" "$name" "$((power/1000000)).$((power%1000000/100000))"
        fi
    done
fi
echo ""

echo "=== END ==="
