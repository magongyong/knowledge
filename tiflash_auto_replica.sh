#!/bin/bash

f_table_list ()
{
/usr/bin/mysql -uroot -p****** -h10.100.140.202 --port=4001 --skip-column-names <<!
select concat(t1.table_schema,'.',t1.table_name) 
  from information_schema.tables t1
  left join information_schema.tiflash_replica t2 on t1.table_schema = t2.table_schema
   and t1.table_name = t2.table_name
 where t1.table_schema in ('antaios_yz','oceanus','br_sms','robotai','elastic_job_yz','helios')
   and t2.table_name is null;
exit
!
}

for t in `f_table_list` ; do
   echo "[INFO]: begin: $t ,$(date +"%F %T")"
   /usr/bin/mysql -uroot -p****** -h10.100.140.202 --port=4001 --skip-column-names <<!
   alter table $t set tiflash replica 2;
   exit
!
   echo "end: $t "`date`
   sleep 1
done
