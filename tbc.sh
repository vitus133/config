#!/bin/bash

TIME_RECEIVER_NIC="${TIME_RECEIVER_NIC:-ens4f0}"
PPS_FOLLOWER_NIC="${PPS_FOLLOWER_NIC:-ens8f0}"
UPSTREAM_PORT="${UPSTREAM_PORT:-ens4f1}"

# Time receiver NIC pin IDs
GNSS_ID="${GNSS_ID:-23}"
SDP23_ID="${SDP23_ID:-29}"
SDP21_ID="${SDP21_ID:-28}"
SDP22_ID="${SDP22_ID:-17}"
SDP20_ID="${SDP20_ID:-18}"

# Time receiver NIC pin parent IDs
PPID_EEC=2
PPID_PPS=3

# Functions

# in-container mk disable input command
mk_disable_input_cmd_local() {
    id=$1
    JSON_STR=$(jq -n --arg id "$id" --arg PPID_EEC "$PPID_EEC" --arg PPID_PPS "$PPID_PPS" \
          '{"id": $id,"parent-device":[{"parent-id":$PPID_EEC,"prio":255},{"parent-id":$PPID_PPS,"prio":255}]}')
    CMD="python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '${JSON_STR}'"
    echo $CMD

}

# in-container disable output command
mk_disable_output_cmd_local () {
    id=$1
    JSON_STR=$(jq -n --arg id "$id" --arg PPID_EEC "$PPID_EEC" --arg PPID_PPS "$PPID_PPS" \
          '{"id": $id,"parent-device":[{"parent-id":$PPID_EEC,"state":"disconnected"},{"parent-id":$PPID_PPS,"state":"disconnected"}]}')
    CMD="python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '${JSON_STR}'"
    echo $CMD

}

# in-container enable input command 
mk_enable_input_cmd_local () {
    id=$1
    eec_prio=$2
    pps_prio=$3
    JSON_STR=$(jq -n --arg id "$id" --arg PPID_EEC "$PPID_EEC" --arg PPID_PPS "$PPID_PPS" --arg eec_prio "$eec_prio" --arg pps_prio "$pps_prio"\
          '{"id": $id,"parent-device":[{"parent-id":$PPID_EEC,"prio":$eec_prio,"state":"selectable"},{"parent-id":$PPID_PPS,"prio":$pps_prio,"state":"selectable"}]}')
    CMD="python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '${JSON_STR}'"
    echo $CMD

}

# enable output command local
mk_enable_output_cmd_local () {
    id=$1
    JSON_STR=$(jq -n --arg id "$id"  --arg PPID_EEC "$PPID_EEC" --arg PPID_PPS "$PPID_PPS" \
          '{"id": $id,"parent-device":[{"parent-id":$PPID_EEC,"state":"connected"},{"parent-id":$PPID_PPS,"state":"connected"}]}')
    CMD="python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '${JSON_STR}'"
    echo $CMD

}

# Runs command given as a string in $1
run_command () {
    local CMD=$1
    eval $CMD
        rv=$?
        if [ $rv -ne 0 ]; then
        echo "Error"
    fi
}


nosudo_enable_e810_1_pps_output () {
     bash -c "echo 2 0 0 1 0 > /sys/class/net/$TIME_RECEIVER_NIC/device/ptp/ptp*/period"
}

nosudo_enable_sma_1_pps () {
     bash -c "echo 2 1 > /sys/class/net/$TIME_RECEIVER_NIC/device/ptp/*/pins/SMA1"
     bash -c "echo 2 2 > /sys/class/net/$TIME_RECEIVER_NIC/device/ptp/*/pins/SMA2"
     bash -c "echo 1 1 > /sys/class/net/$PPS_FOLLOWER_NIC/device/ptp/*/pins/SMA1"
    # for measurements:
     bash -c "echo 2 2 > /sys/class/net/$PPS_FOLLOWER_NIC/device/ptp/*/pins/SMA2"
}


init () {
    date -Ins    
    nosudo_enable_sma_1_pps
    # Enable 1PPS from E810 in the driver
    nosudo_enable_e810_1_pps_output

    # Disable inputs
    for i in "$GNSS_ID" "$SDP20_ID"; do
        cmd=$(mk_disable_input_cmd_local $i)
        res=$(run_command "$cmd")
            if [[ "$res" != "None" ]]; then
              echo "Failed to run command: $cmd"
            fi
    done

    # enable SDP22 PPS only
    CMD=$(mk_enable_input_cmd_local $SDP22_ID 255 0)
    echo $CMD
        res=$(run_command "$CMD")
        if [[ "$res" != "None" ]]; then
            echo "Failed to run command: $cmd"
                return 1
        fi
    
    # Disable outputs
    for i in "$SDP21_ID"; do
        cmd=$(mk_disable_output_cmd_local $i)
        res=$(run_command "$cmd")
            if [[ "$res" != "None" ]]; then
            echo "Failed to run command: $cmd"
            return 1
            fi
    done
    sleep 1
    dpll-cli dumpPins |jq -cr 'select(.clockId |test("0x507c6fffff1fb1b8|0x507c6fffff1fb580")) |select(.boardLabel != "") | select(.boardLabel | test("RCLK|PHY|MAC") | not)'
}


normal () {
    date -Ins
    ip link set $UPSTREAM_PORT up
    CMD=$(mk_enable_input_cmd_local $SDP22_ID 255 0)
    echo $CMD

    res=$(run_command "$CMD")
    if [[ "$res" != "None" ]]; then
        echo "Failed to run command: $cmd"
	return 1
    fi
    cmd=$(mk_disable_output_cmd_local $SDP23_ID)
    echo $cmd
    res=$(run_command "$cmd")
    if [[ "$res" != "None" ]]; then
            echo "Failed to run command: $cmd"
            return 1
    fi
}


hold () {
    date -Ins
    ip link set $UPSTREAM_PORT down

    cmd=$(mk_disable_input_cmd_local $SDP22_ID)
    echo $cmd
    res=$(run_command "$cmd")
    if [[ "$res" != "None" ]]; then
        echo "Failed to run command: $cmd"
        return 1
    fi

    cmd=$(mk_enable_output_cmd_local $SDP23_ID)
    echo $cmd
    res=$(run_command "$cmd")
    if [[ "$res" != "None" ]]; then
        echo "Failed to run command: $cmd"
        return 1
    fi
}

