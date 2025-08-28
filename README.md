# Reproducer for T-BC holdover transition issues #

This set of configurations and scripts is intended for development excercises of dual e810 T-BC holdover transitions.
The scripts here will execute on both coreOS and RHEL

## Prerequisites

You need podman installed on the system, plus internet access to download the container image of `linuxptp` (special build) and DPLL tools

## Hardware

This example is using two e810 NICs:
- ens4f0 is the NIC connected to the grandmaster time transmitter port. Its time receiver port is ens4f1
- ens8f0 is the follower NIC receiving 1PPS signal from the ens4f0 through SMA1

## Preparations

1. Clone this project into a directory on your system (for example `/home/user/config`)
1. Update the configuration files and scripts with interfaces and identities configured on your specific system:
- ptp4l.0.config - Set time transmitter ports of your boundary clock, domain number of your grandmaster etc. In this example, time transmitter ports are `ens4f0`, `ens8f0`, and domain number is 24.
- ptp4l.1.config - Set the time receiver port of the boundary clock (in this example `ens4f1`) and the domain number
- ts2phc.1.config - set default ports of the NICs and the domain number
- cmdline.sh - in the phc2sys command line flags, set the domain number and the time receiver interface name
- tbc.sh - set the following pin and parent IDs according to your system specifics:

```bash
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
```

## Run

1. Start a container from a pre-built testing image, mounting this folder (RW):

```bash
sudo podman run -it --privileged --network=host --rm -v /home/core/config:/var/run/ptp:rw quay.io/vgrinber/linuxptp-daemon:debug /bin/bash
```

1. Source `tbc.sh`, run `init` and `normal` commands, as shown below:

```bash
[root@cnfdg3 pyynl]# source /var/run/ptp/tbc.sh 
[root@cnfdg3 pyynl]# init
2025-08-28T15:43:27,033596745+00:00
python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '{ "id": "17", "parent-device": [ { "parent-id": "2", "prio": "255", "state": "selectable" }, { "parent-id": "3", "prio": "0", "state": "selectable" } ] }'

[root@cnfdg3 pyynl]# normal
2025-08-28T15:43:34,762241007+00:00
python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '{ "id": "17", "parent-device": [ { "parent-id": "2", "prio": "255", "state": "selectable" }, { "parent-id": "3", "prio": "0", "state": "selectable" } ] }'
python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '{ "id": "29", "parent-device": [ { "parent-id": "2", "state": "disconnected" }, { "parent-id": "3", "state": "disconnected" } ] }'
```

1. Open another terminal window and execute into the same container:

```bash
[core@cnfdg3 ~]$ sudo podman ps |grep debug
44f268171263  quay.io/vgrinber/linuxptp-daemon:debug  /bin/bash   57 seconds ago  Up 58 seconds              practical_maxwell
[core@cnfdg3 ~]$ sudo podman exec -it 44f268171263 /bin/bash
[root@cnfdg3 pyynl]# cd /var/run/ptp/
[root@cnfdg3 ptp]# ls -al
total 2308
drwxr-xr-x. 2 1000 1000     178 Aug 28 15:00 .
drwxr-xr-x. 1 root root      53 Aug 28 15:26 ..
-rwxr-xr-x. 1 1000 1000     452 Aug 28 14:23 cmdline.sh
-rwxr-xr-x. 1 1000 1000      31 Aug 28 14:23 hold.sh
-rw-------. 1 1000 1000 2323687 Aug 26 14:54 nohup.out
-rwxr-xr-x. 1 1000 1000      33 Aug 28 14:23 normal.sh
-rw-r--r--. 1 1000 1000     102 Aug 28 14:23 phc2sys.1.config
-rw-r--r--. 1 1000 1000    1759 Aug 28 14:23 ptp4l.0.config
-rw-r--r--. 1 1000 1000    1737 Aug 28 14:23 ptp4l.1.config
-rwxr-xr-x. 1 1000 1000    8176 Aug 28 15:00 tbc.sh
-rw-r--r--. 1 1000 1000     403 Aug 28 14:23 ts2phc.1.config
[root@cnfdg3 ptp]# 
```

1. Run PTP and start monitoring

```bash
[root@cnfdg3 ptp]# ./cmdline.sh 
nohup: ignoring input and appending output to 'nohup.out'
[root@cnfdg3 ptp]# tail -f nohup.out 
ptp4l[100579.316]: [ptp4l.1.config:6] master offset      -2942 s0 freq      +1 path delay      1587
phc2sys[100579.323]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        21 s2 freq   +2917 delay    493
ptp4l[100579.379]: [ptp4l.1.config:6] master offset      -2940 s0 freq      +1 path delay      1585
phc2sys[100579.386]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        17 s2 freq   +2920 delay    498
ptp4l[100579.441]: [ptp4l.1.config:6] master offset      -2937 s0 freq      +1 path delay      1585
phc2sys[100579.448]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        12 s2 freq   +2920 delay    499
ptp4l[100579.504]: [ptp4l.1.config:6] master offset      -2940 s0 freq      +1 path delay      1586
phc2sys[100579.511]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         7 s2 freq   +2918 delay    499
ptp4l[100579.566]: [ptp4l.1.config:6] master offset      -2943 s0 freq      +1 path delay      1586
phc2sys[100579.573]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         4 s2 freq   +2918 delay    495
ptp4l[100579.629]: [ptp4l.1.config:6] master offset      -2955 s0 freq      +1 path delay      1586
phc2sys[100579.636]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -12 s2 freq   +2903 delay    490
ptp4l[100579.691]: [ptp4l.1.config:6] master offset      -2943 s0 freq      +1 path delay      1586
phc2sys[100579.698]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -5 s2 freq   +2906 delay    492
ts2phc[100579.732]: [ts2phc.1.config:7] adding tstamp 1756395341.000000000 to clock /dev/ptp10
ts2phc[100579.732]: [ts2phc.1.config:6] /dev/ptp10 offset          0 s2 freq      +0
ptp4l[100579.754]: [ptp4l.1.config:6] master offset      -2942 s0 freq      +1 path delay      1585
phc2sys[100579.761]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -12 s2 freq   +2898 delay    492
{"timestamp":"2025-08-28T15:35:04.069749159Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":0,"state":"connected","phaseOffsetPs":-18808.03}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
ptp4l[100579.816]: [ptp4l.1.config:6] master offset      -2936 s0 freq      +1 path delay      1585
phc2sys[100579.824]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -1 s2 freq   +2905 delay    490
ptp4l[100579.879]: [ptp4l.1.config:6] master offset      -2935 s0 freq      +1 path delay      1583
phc2sys[100579.886]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -5 s2 freq   +2901 delay    491
```
1. Wait for the control loops to converge. The ptp4l master offset should reach steady state (the TE noise will depend on your setup). The DPLL phase offset should reach around +/- hundreds of picoseconds.

1. Switch back to the "commands" terminal window and issue the `hold` command. It will set the upstream link down and switch the DPLL direction:

```bash
[root@cnfdg3 pyynl]# hold
2025-08-28T16:16:16,448300089+00:00
python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '{ "id": "17", "parent-device": [ { "parent-id": "2", "prio": 255 }, { "parent-id": "3", "prio": 255 } ] }'
python3 cli.py --spec /lin/Documentation/netlink/specs/dpll.yaml --do pin-set --json '{ "id": "29", "parent-device": [ { "parent-id": "2", "state": "connected" }, { "parent-id": "3", "state": "connected" } ] }'
```

1. Check the holdover transition in the other window. This example shows the problem:

```bash
phc2sys[103051.472]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         4 s2 freq   +2832 delay    493
ptp4l[103051.516]: [ptp4l.1.config:6] master offset          5 s2 freq      +3 path delay      1583
phc2sys[103051.535]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -7 s2 freq   +2822 delay    493
ptp4l[103051.578]: [ptp4l.1.config:6] master offset          0 s2 freq      -0 path delay      1583
phc2sys[103051.597]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -15 s2 freq   +2812 delay    491
ptp4l[103051.642]: [ptp4l.1.config:6] master offset          8 s2 freq      +5 path delay      1585
phc2sys[103051.660]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -1 s2 freq   +2821 delay    496
ptp4l[103051.704]: [ptp4l.1.config:6] master offset         -1 s2 freq      -1 path delay      1587
phc2sys[103051.722]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         6 s2 freq   +2828 delay    454
ts2phc[103051.732]: [ts2phc.1.config:7] adding tstamp 1756397813.000000000 to clock /dev/ptp10
ts2phc[103051.732]: [ts2phc.1.config:6] /dev/ptp10 offset          0 s2 freq      +0
ptp4l[103051.767]: [ptp4l.1.config:6] master offset         -4 s2 freq      -2 path delay      1585
{"timestamp":"2025-08-28T16:16:16.044074339Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":0,"state":"connected","phaseOffsetPs":899.94}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103051.785]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -9 s2 freq   +2815 delay    493
{"timestamp":"2025-08-28T16:16:16.09576058Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421806.04},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-64.73}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
ptp4l[103051.829]: [ptp4l.1.config:6] master offset         11 s2 freq      +7 path delay      1583
{"timestamp":"2025-08-28T16:16:16.111632331Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421806.04},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-64.73}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103051.847]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -3 s2 freq   +2818 delay    498
ptp4l[103051.892]: [ptp4l.1.config:6] master offset         -5 s2 freq      -3 path delay      1587
phc2sys[103051.910]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -11 s2 freq   +2809 delay    495
ptp4l[103051.954]: [ptp4l.1.config:6] master offset          2 s2 freq      +1 path delay      1587
phc2sys[103051.973]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         6 s2 freq   +2823 delay    498
ptp4l[103052.017]: [ptp4l.1.config:6] master offset        -12 s2 freq      -7 path delay      1588
phc2sys[103052.035]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         7 s2 freq   +2826 delay    496
ptp4l[103052.079]: [ptp4l.1.config:6] master offset          8 s2 freq      +5 path delay      1586
phc2sys[103052.098]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -3 s2 freq   +2818 delay    493
ptp4l[103052.146]: [ptp4l.1.config:6] master offset         -3 s2 freq      -2 path delay      1589
phc2sys[103052.160]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -4 s2 freq   +2816 delay    493
phc2sys[103052.223]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        14 s2 freq   +2833 delay    463
ptp4l[103052.277]: [ptp4l.1.config:3] recvmsg tx timestamp failed: Resource temporarily unavailable
ptp4l[103052.277]: [ptp4l.1.config:3] port 1 (ens4f1): send delay request failed
ptp4l[103052.277]: [ptp4l.1.config:5] port 1 (ens4f1): SLAVE to FAULTY on FAULT_DETECTED (FT_UNSPECIFIED)
phc2sys[103052.285]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        16 s2 freq   +2839 delay    478
ptp4l[103052.297]: [ptp4l.1.config:5] port 1 (ens4f1): link down
ptp4l[103052.297]: [ptp4l.1.config:5] selected local clock 507c6f.fffe.1fb1b9 as best master
ptp4l[103052.297]: [ptp4l.1.config:5] port 1 (ens4f1): assuming the grand master role
phc2sys[103052.348]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -7 s2 freq   +2821 delay    492
phc2sys[103052.411]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -8 s2 freq   +2818 delay    495
phc2sys[103052.473]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         6 s2 freq   +2829 delay    492
phc2sys[103052.536]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         7 s2 freq   +2832 delay    489
{"timestamp":"2025-08-28T16:16:16.848501714Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":0,"state":"connected","phaseOffsetPs":899.94}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103052.598]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         4 s2 freq   +2831 delay    490
{"timestamp":"2025-08-28T16:16:16.868934174Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":255,"state":"connected","phaseOffsetPs":899.94}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103052.661]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         0 s2 freq   +2828 delay    493
phc2sys[103052.723]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         3 s2 freq   +2831 delay    493
ts2phc[103052.732]: [ts2phc.1.config:7] adding tstamp 1756397814.000000000 to clock /dev/ptp10
ts2phc[103052.732]: [ts2phc.1.config:6] /dev/ptp10 offset          0 s2 freq      +0
ts2phc[103052.738]: [ts2phc.1.config:6] port 507c6f.fffe.1fb1b9-1 changed state
ts2phc[103052.738]: [ts2phc.1.config:6] reconfiguring after port state change
ts2phc[103052.738]: [ts2phc.1.config:6] selecting /dev/ptp9 for synchronization
ts2phc[103052.738]: [ts2phc.1.config:6] assuming external reference clock
phc2sys[103052.786]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         4 s2 freq   +2833 delay    491
{"timestamp":"2025-08-28T16:16:17.116652014Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":255,"state":"connected","phaseOffsetPs":-476.6}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103052.849]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -11 s2 freq   +2819 delay    492
{"timestamp":"2025-08-28T16:16:17.164488591Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421681.07},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":60.24}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103052.911]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -6 s2 freq   +2821 delay    489
{"timestamp":"2025-08-28T16:16:17.184952818Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421681.07},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":60.24}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
ts2phc[103052.922]: [ts2phc.1.config:7] adding tstamp 1756397814.190553973 to clock /dev/ptp9
{"timestamp":"2025-08-28T16:16:17.218534843Z","id":29,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP23","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1}],"capabilities":"state-can-change","pinParentDevice":[{"parentID":2,"direction":"output","prio":0,"state":"connected","phaseOffsetPs":9223372036854776},{"parentID":3,"direction":"output","prio":0,"state":"disconnected","phaseOffsetPs":9223372036854776}],"pinParentPin":[],"phaseAdjustMin":-480307,"phaseAdjustMax":480307,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103052.974]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -5 s2 freq   +2820 delay    488
{"timestamp":"2025-08-28T16:16:17.248104738Z","id":29,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP23","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1}],"capabilities":"state-can-change","pinParentDevice":[{"parentID":2,"direction":"output","prio":0,"state":"disconnected","phaseOffsetPs":9223372036854776},{"parentID":3,"direction":"output","prio":0,"state":"connected","phaseOffsetPs":9223372036854776}],"pinParentPin":[],"phaseAdjustMin":-480307,"phaseAdjustMax":480307,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103053.036]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         6 s2 freq   +2830 delay    492
phc2sys[103053.099]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -1 s2 freq   +2825 delay    490
phc2sys[103053.161]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -5 s2 freq   +2820 delay    494
phc2sys[103053.224]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         3 s2 freq   +2827 delay    493
phc2sys[103053.287]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -2 s2 freq   +2823 delay    490
phc2sys[103053.349]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         2 s2 freq   +2826 delay    494
{"timestamp":"2025-08-28T16:16:17.647070999Z","id":3,"moduleName":"ice","mode":"automatic","modeSupported":"automatic","lockStatus":"holdover","clockId":"0x507c6fffff1fb1b8","type":"pps","temp":0}
{"timestamp":"2025-08-28T16:16:17.668608537Z","id":17,"moduleName":"ice","clockId":"0x507c6fffff1fb1b8","boardLabel":"CVL-SDP22","panelLabel":"","packageLabel":"","type":"int-oscillator","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":2,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0},{"parentID":3,"direction":"input","prio":255,"state":"selectable","phaseOffsetPs":0}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":0,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103053.412]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -3 s2 freq   +2822 delay    494
phc2sys[103053.474]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -10 s2 freq   +2814 delay    493
phc2sys[103053.537]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset        -7 s2 freq   +2814 delay    492
phc2sys[103053.599]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -11 s2 freq   +2808 delay    493
phc2sys[103053.662]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset         2 s2 freq   +2817 delay    489
phc2sys[103053.724]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset       -10 s2 freq   +2806 delay    494
ts2phc[103053.732]: [ts2phc.1.config:7] adding tstamp 1756397815.000000000 to clock /dev/ptp10
ts2phc[103053.732]: [ts2phc.1.config:6] /dev/ptp10 offset          0 s2 freq      +0
ts2phc[103053.733]: [ts2phc.1.config:6] /dev/ptp9 offset -809446027 s2 freq -100000000
phc2sys[103053.787]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset  -5138672 s2 freq -5135859 delay    496
phc2sys[103053.850]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -11074319 s2 freq -12613108 delay    494
phc2sys[103053.913]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -16541086 s2 freq -21402170 delay    483
phc2sys[103053.977]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -21459863 s2 freq -31283273 delay    475
{"timestamp":"2025-08-28T16:16:18.254501996Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421434},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":307.3}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
{"timestamp":"2025-08-28T16:16:18.270020277Z","id":38,"moduleName":"ice","clockId":"0x507c6fffff1fb580","boardLabel":"SMA1","panelLabel":"","packageLabel":"","type":"ext","frequency":1,"frequencySupported":[{"frequencyMin":1,"frequencyMax":1},{"frequencyMin":10000000,"frequencyMax":10000000}],"capabilities":"state-can-change,priority-can-change","pinParentDevice":[{"parentID":4,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":-378767421434},{"parentID":5,"direction":"input","prio":3,"state":"connected","phaseOffsetPs":307.3}],"pinParentPin":[],"phaseAdjustMin":-16723,"phaseAdjustMax":16723,"phaseAdjust":7658,"fractionalFrequencyOffset":0,"esyncFrequency":0,"esyncFrequencySupported":[],"esyncPulse":0}
phc2sys[103054.042]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -25758779 s2 freq -42020148 delay    506
phc2sys[103054.107]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -29386259 s2 freq -53375262 delay    513
phc2sys[103054.173]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -32303205 s2 freq -65108085 delay    517
phc2sys[103054.239]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -34486025 s2 freq -76981867 delay    523
phc2sys[103054.307]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -35926117 s2 freq -88767766 delay    526
phc2sys[103054.375]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36628651 s2 freq -100000000 delay    533
phc2sys[103054.444]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36628610 s2 freq -100000000 delay    541
phc2sys[103054.513]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36628414 s2 freq -100000000 delay    543
phc2sys[103054.581]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36628215 s2 freq -100000000 delay    541
phc2sys[103054.650]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36628021 s2 freq -100000000 delay    539
phc2sys[103054.719]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36627833 s2 freq -100000000 delay    544
phc2sys[103054.788]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -36627635 s2 freq -100000000 delay    544
ts2phc[103054.795]: [ts2phc.1.config:7] adding tstamp 1756397816.099618110 to clock /dev/ptp9
ts2phc[103054.795]: [ts2phc.1.config:7] adding tstamp 1756397816.000000000 to clock /dev/ptp10
ts2phc[103054.795]: [ts2phc.1.config:6] /dev/ptp10 offset          0 s2 freq      +0
ts2phc[103054.796]: [ts2phc.1.config:6] /dev/ptp9 offset   99618110 s2 freq +99618110
phc2sys[103054.857]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -26068065 s2 freq -89687549 delay    544
phc2sys[103054.925]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset -14225140 s2 freq -85665044 delay    541
phc2sys[103054.993]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset  -2633895 s2 freq -78341341 delay    530
phc2sys[103055.060]: [ptp4l.1.config:6] CLOCK_REALTIME phc offset   8501119 s2 freq -67996495 delay    532

```

## Clean up

Exit from the container in both windows