#!/bin/bash
# MySQL 5.7 全量备份脚本 (xtrabackup 2.4.X)
# Usage: ./mysql_full_backup.sh <ip> <port> <days>

set -euo pipefail

# -----------------------------
# 参数
# -----------------------------
ip=${1:-}
P=${2:-}
DAYS=${3:-}

if [[ -z "$ip" || -z "$P" || -z "$DAYS" ]]; then
    echo "Usage: $0 <ip> <port> <days>"
    exit 1
fi

ipstr=$(echo "$ip" | sed 's/\.//g')
bak_dir="/backup/$ip"
compress_tmp_dir="/backup/$ip/compress_tmp"
dbuser="root"
dbpwd="*******"
log_dir="/opt/backup/log"
mkdir -p "$bak_dir" "$compress_tmp_dir" "$log_dir"

# 日志文件
log_file="${log_dir}/backup_full_${P}.log"

# 核心数
total_core_num=$(lscpu | awk '/^CPU\(s\):/ {print $2; exit}')
real_core_num=$(( total_core_num / 2 ))
[[ $real_core_num -lt 1 ]] && real_core_num=1

# -----------------------------
# 备份目录
# -----------------------------
bak_dir_date="Mysql_$(date +%F)_${ip}_${P}"
lastdir="${bak_dir}/${bak_dir_date}_full"
mkdir -p "$lastdir"

med_time=$(date +%Y%m%d%H%M)
file_name="mysql${P}_${med_time}"

# -----------------------------
# 检查 pigz
# -----------------------------
if ! rpm -q pigz >/dev/null 2>&1; then
    yum install -y pigz
fi

# -----------------------------
# 执行全量备份 (xtrabackup 8.x)
# -----------------------------
echo "[$(date '+%F %T')] INFO: Start full backup for $ip:$P ..." | tee -a "$log_file"

if /usr/bin/innobackupex \
    --defaults-file="/etc/my.cnf" \
    --socket="/opt/mysql/data/mysql.sock" \
    --user="$dbuser" \
    --password="$dbpwd" \
    --throttle=500 \
    --no-timestamp \
    --stream=xbstream \
    --tmpdir="$compress_tmp_dir" \
    --extra-lsndir=${lastdir} \
    | pigz -p "$real_core_num" > "${lastdir}/${ipstr}${P}full.xbstream.gz"
then
    echo "[$(date '+%F %T')] INFO: Full backup Success ($ip:$P)" | tee -a "$log_file"
else
    echo "[$(date '+%F %T')] ERROR: Full backup Failed ($ip:$P)" | tee -a "$log_file"
fi

# -----------------------------
# 清理历史备份
# -----------------------------
find "$bak_dir" -mindepth 1 -maxdepth 1 -type d -mtime +"$DAYS" -exec rm -rf {} +
echo "[$(date '+%F %T')] INFO: Cleanup old full backups (> ${DAYS} days)" | tee -a "$log_file"
