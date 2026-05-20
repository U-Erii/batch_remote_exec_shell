#!/usr/bin/env bash

#set -x
set -eu

ip_list=
login_user=
login_pwd=
exec_user=
exec_pwd=
exec_cmd=
exec_log=
exec_timeout=60
exec_interval=0.25
shell_dir=$(dirname "$(readlink -f "$0")")
exp_file=batch_ssh.exp

show_usage() {
  echo "$0"
  echo "  --ip_list     set ip list"
  echo "  --login_user  set login username"
  echo "  --login_pwd   set login password"
  echo "  --exec_user   set execute username"
  echo "  --exec_pwd    set execute password"
  echo "  --exec_cmd    set execute command"
  echo "  --exec_log    set execute log dir"
}

check_result() {
  exec_count=$(find "$exec_log" -type f | wc -l)
  echo "batch execute count: $exec_count"

  start_time=$(date +%s)
  while true; do
    echo "--------------------batch shell executing--------------------"
    exec_succeeded_count=0
    connect_failed_count=0
    exec_failed_count=0
    exec_res_unknown_count=0
    connect_failed_ip_list=()
    exec_failed_ip_list=()
    exec_res_unknown_ip_list=()

    exec_succeeded_count=$(find "$exec_log" -type f -exec grep -q "exec succeeded" {} \; -print | wc -l)
    echo "execute succeeded count: $exec_succeeded_count"

    while IFS= read -r file; do
      connect_failed_count=$((connect_failed_count + 1))
      connect_failed_ip_list+=("$(basename "$file")")
    done < <(find "$exec_log" -type f -exec grep -l "connect failed" {} \;)
    if [ ${#connect_failed_ip_list[@]} -gt 0 ]; then
      echo "connect failed count: $connect_failed_count"
      echo "connect failed ip list: ${connect_failed_ip_list[*]}"
    fi

    while IFS= read -r file; do
      exec_failed_count=$((exec_failed_count + 1))
      exec_failed_ip_list+=("$(basename "$file")")
    done < <(find "$exec_log" -type f -exec grep -l "exec failed" {} \;)
    if [ ${#exec_failed_ip_list[@]} -gt 0 ]; then
      echo "execute failed count: $exec_failed_count"
      echo "execute failed ip list: ${exec_failed_ip_list[*]}"
    fi

    while IFS= read -r file; do
      exec_res_unknown_count=$((exec_res_unknown_count + 1))
      exec_res_unknown_ip_list+=("$(basename "$file")")
    done < <(find "$exec_log" -type f -empty)
    if [ ${#exec_res_unknown_ip_list[@]} -eq 0 ]; then
      echo "********************batch shell executed********************"
      break
    fi

    current_time=$(date +%s)
    if [ "$current_time" -gt $((start_time + exec_timeout)) ]; then
      echo "********************batch shell timeout********************"
      if [ ${#exec_res_unknown_ip_list[@]} -gt 0 ]; then
        echo "execute timeout count: $exec_res_unknown_count"
        echo "execute timeout ip list: ${exec_res_unknown_ip_list[*]}"
      fi
      break
    fi
    sleep 5
  done
}

if ! options=$(getopt -o "" -l "ip_list:,login_user:,login_pwd:,exec_user:,exec_pwd:,exec_cmd:,exec_log:,help" -- "$@"); then
  show_usage
  exit 1
fi
eval set -- "$options"
while true; do
  case "$1" in
    --ip_list)
      shift
      ip_list=$1
      ;;
    --login_user)
      shift
      login_user=$1
      ;;
    --login_pwd)
      shift
      login_pwd=$1
      ;;
    --exec_user)
      shift
      exec_user=$1
      ;;
    --exec_pwd)
      shift
      exec_pwd=$1
      ;;
    --exec_cmd)
      shift
      exec_cmd=$1
      ;;
    --exec_log)
      shift
      exec_log=$1
      ;;
    --help)
      show_usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
  esac
  shift
done

if [ -z "$ip_list" ] || [ -z "$login_user" ] || [ -z "$login_pwd" ] || [ -z "$exec_user" ] || [ -z "$exec_pwd" ] || [ -z "$exec_cmd" ]; then
  if [ -z "$exec_log" ]; then
    echo "missing required parameters"
    show_usage
    exit 1
  else
    check_result
    exit 0
  fi
fi

mkdir -p "$exec_log"
echo "batch execute log: $exec_log"
mapfile -t unique_ip_list <<< "$(echo "${ip_list[@]}" | tr ' ' '\n' | sort -u)"
echo "ip list count: ${#unique_ip_list[@]}"
for ip in "${unique_ip_list[@]}"; do
  touch "$exec_log/$ip"
  nohup /usr/bin/expect -f "$shell_dir/$exp_file" "$ip" "$login_user" "$login_pwd" "$exec_user" "$exec_pwd" "$exec_cmd" "$exec_log" 1>/dev/null 2>&1 &
  sleep "$exec_interval"
done

check_result
