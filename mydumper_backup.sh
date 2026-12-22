#!/bin/bash
set -eu
#######################################################
# Name:          backup_mysql.sh
# Author:        gongyong.ma
# Version:       v1.0
# Description:   backup mysql
# Create Date:   2026-01-27
# Deploy_server：mysql db server
# Deploy_path：  /opt/scripts
# Usage:         bash backup_mysql.sh
#######################################################

#[Executive status metrics]
script_status(){
    host_name=`hostname`    
    script_name=$(basename "$0")
    metrics_path="/opt/exporter/node_exporter/prom"
    echo "monitor_script_execute_status{script_name=\"${script_name}\",hostname=\"${host_name}\"} $1" > ${metrics_path}/monitor_script_status_${script_name}.prom
}
 
#[Execution state]
status_code(){
  if [ $? -eq 0 ];then
      #succeed
      script_status 0
      echo "`date +'%F %T.%3N'` Func:${FUNCNAME[1]} ----> ${1} --succeed"
  else
      #failed
      script_status 1
      echo "`date +'%F %T.%3N'` Func:${FUNCNAME[1]} ----> ${1} --failed" && exit 1    
  fi
}

##########################Here are the script functions#############################

db_user=root
db_password=******
db_host=localhost
db_port=3306
thread_num=16
host_ip=`hostname -I | awk '{print $1}'`
nfs_path=/backup/${host_ip}/data
backup_date=`date +"%Y%m%d"`
logfile=${nfs_path}/${backup_date}/${backup_date}.log
backup_dir=${nfs_path}/${backup_date}

#日志
function Log() {
local log_type="$1"
local log_message="$2"
local log_time=$(date +"%F %T")

echo "[${log_time}]-[${log_type}]: ${log_message}"
}

#数据备份
f_backup() {
/usr/bin/mydumper --no-locks -v 3 -t ${thread_num} -c -r 500000 -s 100000000 -G -E -R -h ${db_host} -P ${db_port} -u ${db_user} -p "${db_password}" \
--regex '^(?!(information_schema|performance_schema|test|backup|sys|Database|ibdata|iblogs))' -o ${backup_dir} -L ${logfile}

status_code "f_backup()"
}

f_ok_flag() {
cat > ${backup_dir}/ok.flag <<EOF
backup_host=${host_ip}
backup_port=${db_port}
backup_path=${backup_dir}
backup_date=${backup_date}
start_time="${start_time}"
end_time="${end_time}"
backup_size=${backup_size}
backup_tool=mydumper
backup_type=full
EOF

status_code "f_ok_flag()"
}

#生成校验文件
f_checksum() {
find ${backup_dir} -type f -name "*.sql.gz" | sort -r | xargs -i sha1sum {} > ${backup_dir}/checksum

status_code "f_checksum()"
}

#清理历史备份
f_clear_his() {
find ${nfs_path} -maxdepth 1 -mindepth 1 -type d -mtime +15 -exec rm -rf {} +

status_code "f_clear_his()"
}

########################## Main Procedure#############################
if [ -d ${backup_dir} ]; then
   /bin/rm -rf ${backup_dir}/*
else
   mkdir -p ${backup_dir}
fi

start_time=`date +"%F %T"`
Log Info "Backup begin, for more detail in ${logfile}"
f_backup
end_time=`date +"%F %T"`
backup_size=`du -sm ${backup_dir} | awk '{print $1}'`

Log Info "Backup information to ${backup_dir}/ok.flag"
f_ok_flag

Log Info "Generate checksum file at ${backup_dir}/checksum"
f_checksum

Log Info 'delete history file'
f_clear_his

Log Info 'Backup success and finished!'
exit 0
