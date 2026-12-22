#!/bin/bash
###########################################################
# Name:                 backup.sh
# Author:               gongyong.ma
# Version:              v1.0
# Description:          dumpling backup tidb, to m40p99
# Create Date:          2024-10-11
# Deploy_server：       m40p20
# Deploy_path：         /opt/scripts/
# Usage:                /bin/bash backup.sh
###########################################################
set -e

if [ $# -ne 1 ] ; then
   echo "Usage: bash $0 dbname"
   exit 1
fi

dbnm=$1
bdate=`date -d '-1 days ago' +"%Y%m%d"`
logfile=/opt/backup/logs/dumpling_${dbnm}_${bdate}.log
backup_dir="/opt/backup/data/mydump/${dbnm}/${bdate}"

source /root/.bash_profile

#根据输入的参数库名，进行逻辑全备
f_backup() {
case "${dbnm}" in
    helios)
    tiup dumpling -c gzip -t 16 -r 20000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'helios.*' -f '!helios.case_detail_archive' -f '!helios.case_log_archive' -f '!helios.case_info_archive' -f '!helios.case_log_push_record_archive' -f '!helios.sms_send_log_archive' -f '!helios.traffic_record_archive' -o ${backup_dir} -L ${logfile}
    ;;
    robotai)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'br_sms.*' -f 'antaios.*' -f 'robotai.*' -f 'robot_sequence.*' -f '!robotai.case_log_push_record_archive_his' -f '!robotai.case_detail_archive_his' -f '!robotai.case_log_archive_his' -f '!robotai.case_detail_archive' -f '!robotai.case_log_archive' -f '!robotai.case_log_push_record_archive' -o ${backup_dir} -L $logfile
    ;;
    antaios)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.202 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'antaios_yz.*' -f "robot_sequence_yz.*" -f "br_auth_yz.*" -f "elastic_job_yz.*" -f "oceanus.*" -o ${backup_dir} -L ${logfile}
    ;;
    asset_cube)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'asset_cube.*' -f "asset_cube_bi.*" -f "asset_nest.*" -f "asset_peregrine.*" -f "asset_raptor.*" -o ${backup_dir} -L $logfile
    ;;
    settlement)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'settlement.*' -o ${backup_dir} -L ${logfile}
    ;;
    raptor)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f "cheetah.*" -f "decision_report.*" -f "eagle.*" -f "eagle_fin_quality_che.*" -f "eagle_system.*" -f "falcon.*" -f "fin_quality_check.*" -f "griffin.*" -f "griffin_nest.*" -f "griffin_owl.*" -f "griffin_peregrine.*" -f "griffin_raptor.*" -f "hawk.*" -f "ipm.*" -f "kestrel.*" -f "lion.*" -f "lynx.*" -f "magpie.*" -f "micro_report.*" -f "nest.*" -f "nest_busi.*" -f "nest_ops.*" -f "ocelot.*" -f "owl.*" -f "peregrine.*" -f "raptor.*" -f "raven.*" -f "roster.*" -f "settlement.*" -f "smart_audit.*" -f "vectis.*" -f "xxl_job.*" -f "zero.*" -o ${backup_dir} -L $logfile
    ;;
    marketing)
    tiup dumpling -c gzip -t 16 -r 50000 -F 5120MiB --tidb-mem-quota-query=8589934592 -h 10.100.140.201 -P 4001 -u root -p ****** --params "tidb_distsql_scan_concurrency=5" -f 'marketing.*' -f 'middle_heaven.*' -f 'marketing_link.*' -f 'marketing_log.*' -o ${backup_dir} -L ${logfile}
    ;;
    *)
    echo "[ERROR]: the dbname: $dbnm error!"
    exit 1
esac
}

# 检查备份是否成功
f_check() {
scnt=`grep "dump data successfully" ${logfile} | wc -l`
if [ $scnt -ne 0 ] ; then
   echo "[INFO]: backup complete ok ."
else
   echo "[ERROR]: backup failed ." 
   exit 1
fi
}

#----------- main ------------
echo "[INFO]: backup begin, $(date +"%F %T")"
f_backup || exit 1
f_check  || exit 1
echo "[INFO]: backup end, $(date +"%F %T")"
exit 0
