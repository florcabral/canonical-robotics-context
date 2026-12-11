#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

usage() {
    echo "Usage: bash $0 {preflight|disconnected|all|master-one|master-zero} [gadget-snap-name]" >&2
    exit 2
}

phase=${1:-}
gadget=${2:-pc}
case "$phase" in
    preflight|disconnected|all|master-one|master-zero) ;;
    *) usage ;;
esac
if (( $# > 2 )); then
    usage
fi

client=ighethercat
plug="$client:ethercat"
host_cli=${HOST_ETHERLAB_CLI:-ethercat}
blocked=0

for index in 0 1; do
    node="/dev/EtherCAT$index"
    if [[ ! -c $node ]]; then
        printf 'BLOCKED: %s is not an available character device\n' "$node" >&2
        blocked=1
    fi
done

if ! host_cli_path=$(command -v "$host_cli") || [[ $host_cli_path == /snap/bin/* ]]; then
    echo 'BLOCKED: set HOST_ETHERLAB_CLI to the unconfined EtherLab CLI' >&2
    blocked=1
fi

if ! confinement=$(snap debug confinement) || [[ $confinement != strict ]]; then
    echo 'BLOCKED: the test system must support strict snap confinement' >&2
    blocked=1
fi

if ! installed=$(snap list "$client"); then
    printf 'BLOCKED: consumer snap %s is not installed\n' "$client" >&2
    blocked=1
elif awk 'NR == 2 && $NF ~ /(^|,)(classic|devmode)(,|$)/ {found = 1} END {exit !found}' <<< "$installed"; then
    printf 'BLOCKED: %s is installed with classic or devmode confinement\n' "$client" >&2
    blocked=1
fi

if (( blocked )); then
    exit 2
fi

probe() {
    local expected=$1 index=$2 output result
    shift 2
    printf '$ %s\n' "$*"
    if output=$("$@" 2>&1); then
        result=0
    else
        result=$?
    fi
    printf '%s\nexit: %s\n' "$output" "$result"

    if [[ $expected == allow ]] &&
        (( result == 0 )) && grep -Fxq "Master$index" <<< "$output"; then
        return 0
    fi
    if [[ $expected == deny ]] && (( result != 0 )) &&
        [[ $output == *"Failed to open master device /dev/EtherCAT$index: Permission denied"* ]]; then
        return 0
    fi
    printf 'FAIL: expected %s for master %s\n' "$expected" "$index" >&2
    return 1
}

if [[ $phase == preflight ]]; then
    snap version
    stat -c '%n %F %a %U:%G' /dev/EtherCAT0 /dev/EtherCAT1
    printf '%s\n' "$installed"
    probe allow 1 "$host_cli_path" --master 1 master
    probe allow 0 "$host_cli_path" --master 0 master
    exit 0
fi

connections=$(snap connections "$client")
printf '%s\n' "$connections"
slot=$(awk -v plug="$plug" '$1 == "ethercat-etherlab" && $2 == plug { print $3 }' <<< "$connections")
master_one=deny
master_zero=deny
case "$phase" in
    disconnected)
        if [[ $slot != - ]]; then
            printf 'FAIL: expected %s to be disconnected\n' "$plug" >&2
            exit 1
        fi
        ;;
    all)
        case "$slot" in
            :ethercat-etherlab|core:ethercat-etherlab|snapd:ethercat-etherlab) ;;
            *) echo 'FAIL: expected exactly one connection to the implicit slot' >&2; exit 1 ;;
        esac
        master_one=allow
        master_zero=allow
        ;;
    master-one|master-zero)
        if [[ $slot != "$gadget:$phase" ]]; then
            printf 'FAIL: expected exactly one connection to %s:%s\n' "$gadget" "$phase" >&2
            exit 1
        fi
        if [[ $phase == master-one ]]; then
            master_one=allow
        else
            master_zero=allow
        fi
        ;;
esac

failed=0
probe "$master_one" 1 snap run "$client.ethercat" --master 1 master || failed=1
probe "$master_zero" 0 snap run "$client.ethercat" --master 0 master || failed=1
exit "$failed"
