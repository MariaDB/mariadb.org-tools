#!/bin/bash

set -o nounset
set -o pipefail
set -o posix

err() {
  echo >&2 "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*"
  exit 1
}

# necessary commands
for cmd in wget mirmon; do
  command -v $cmd >/dev/null || err "$cmd command not found"
done

if [ "$#" -ne 2 ]; then
  err "Usage: $0 repository ref"
fi

typeset -r var_mirror_list_url="https://github.com/$1/raw/$2/monitoring/mirmon/mariadb_mirror_list"
typeset -r mirror_list=/usr/local/share/mariadb_mirror_list
temp_file=$(mktemp "${mirror_list}.XXXXXX") || err "Unable to create temporary mirror list"
trap '[ -z "$temp_file" ] || rm -- "$temp_file"' EXIT

wget "$var_mirror_list_url" -O "$temp_file" || err "Unable to get mirror list"
[ -s "$temp_file" ] || err "Downloaded mirror list is empty"
if [ -e "$mirror_list" ]; then
  chmod --reference="$mirror_list" "$temp_file" || err "Unable to preserve mirror list permissions"
else
  chmod 644 "$temp_file" || err "Unable to set mirror list permissions"
fi
mv -- "$temp_file" "$mirror_list" || err "Unable to replace mirror list"
temp_file=''
mirmon -q -get update >/opt/webhooks/mirmon_call.log
