nohup bash -c "dpll-cli monitor -t all & \
/bin/chrt -f 10 /usr/sbin/ts2phc -f /var/run/ptp/ts2phc.1.config  -s generic -a --ts2phc.rh_external_pps 1 & \
/bin/chrt -f 10 /usr/sbin/ptp4l -f /var/run/ptp/ptp4l.1.config  -2 --summary_interval -4 -m  & \
/bin/chrt -f 10 /usr/sbin/ptp4l -f /var/run/ptp/ptp4l.0.config  -2 --summary_interval -4 -m & \
sleep 5 && /bin/chrt -f 10 /usr/sbin/phc2sys -f /var/run/ptp/phc2sys.1.config  -r -n 24 -N 8 -R 16 -u 0 -m -s ens4f1 & "
