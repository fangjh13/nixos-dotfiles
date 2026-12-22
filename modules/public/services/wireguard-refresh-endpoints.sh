# shellcheck shell=bash

interface=$1
config_file=$2
[[ -f $config_file && -r $config_file ]] || exit 0

if [[ $OSTYPE == darwin* ]]; then
    name_file="/var/run/wireguard/$interface.name"
    interface=$(cat "$name_file" 2>/dev/null) || exit 0
    [[ $interface =~ ^utun[0-9]+$ ]] || exit 0
fi

handshakes=$(wg show "$interface" latest-handshakes 2>/dev/null) || exit 0
[[ -n $handshakes ]] || exit 0

# Match each peer in the config with its runtime handshake timestamp.
peers=$(awk -v now="$(date +%s)" '
    function trim(value) {
        sub(/^[[:space:]]+/, "", value)
        sub(/[[:space:]]+$/, "", value)
        return value
    }

    function emit_peer() {
        if (in_peer && public_key in handshake && now - handshake[public_key] > 135 &&
            endpoint ~ /^[[:alnum:]_.-]+:[0-9]+$/ && endpoint !~ /^[0-9.]+:/) {
            print public_key, endpoint
        }
    }

    FILENAME == "-" {
        if ($2 ~ /^[0-9]+$/) handshake[$1] = $2
        next
    }

    {
        sub(/#.*/, "")
        line = trim($0)
        if (line ~ /^\[/) {
            emit_peer()
            in_peer = tolower(line) == "[peer]"
            public_key = endpoint = ""
            next
        }

        separator = index(line, "=")
        if (!in_peer || !separator) next

        field = tolower(trim(substr(line, 1, separator - 1)))
        value = trim(substr(line, separator + 1))
        if (field == "publickey") public_key = value
        if (field == "endpoint") endpoint = value
    }

    END { emit_peer() }
' - "$config_file" <<< "$handshakes")
[[ -n $peers ]] || exit 0

status=0
while read -r public_key endpoint; do
    # Let the scheduler retry temporary DNS errors on the next interval.
    if ! WG_ENDPOINT_RESOLUTION_RETRIES=0 wg set "$interface" peer "$public_key" endpoint "$endpoint" 2>/dev/null; then
        printf '[%s] Failed to refresh a WireGuard peer endpoint on %s\n' \
            "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$interface" >&2
        status=1
    fi
done <<< "$peers"
exit "$status"
