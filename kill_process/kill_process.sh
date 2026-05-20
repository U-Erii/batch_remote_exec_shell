#!/usr/bin/env bash

set -eu

if [ $# != 2 ]; then
  echo "invalid parameters"
  echo "usage: $0 grep_cond1,grep_cond2,grep_cond3... ip1,ip2,ip3..."
fi

grep_cond_list=$(echo "$1" | tr ',' ' ')
ip_list=$(echo "$2" | tr ',' ' ')
batch_shell=~/batch_ssh.sh
exec_time=$(date +%Y%m%d%H%M)
exec_log=/tmp/batch_exec_kill_process_$exec_time
exec_cmd="ps aux |grep -v grep"

for cond in $grep_cond_list; do
  exec_cmd="$exec_cmd |grep $cond"
done
exec_cmd="$exec_cmd |awk '{print \$2}' |xargs kill -9"

echo "====================please input login username===================="
read -pr "login username: " login_user
echo ""
echo "====================please input login password===================="
read -prs "login password: " login_pwd
echo ""

echo "====================please input execute username===================="
read -pr "execute username: " exec_user
echo ""
echo "====================please input execute password===================="
read -prs "execute password: " exec_pwd
echo ""

$batch_shell --ip_list="$ip_list" --login_user="$login_user" --login_pwd="$login_pwd" --exec_user="$exec_user" --exec_pwd="$exec_pwd" --exec_cmd="$exec_cmd" --exec_log="$exec_log"
