#!/bin/sh
# Puts an app on the CardputerZero over ssh:
#   send-cardputerzero USER@ADDRESS apps/<name>
#
# As make install-cardputerzero of area512-zero puts the apps of
# area512-zero-app/apps: the app's .rb files and main.manifest go to
# ~/apps/<name>, made anew so that a file removed here is removed there too.
# The CardputerZero's area512-compile-app turns them into the program
# ~/apps/<name>/<name>, and a link to it in ~/.local/bin, a directory of the
# login shell's PATH, makes the launcher list it.
set -eu

if [ $# -ne 2 ]; then
  echo "usage: send-cardputerzero USER@ADDRESS apps/<name>" >&2
  exit 2
fi

ssh_destination=$1
app_path=${2%/}
app_name=$(basename "$app_path")
remote_staging_path=/tmp/area512-send-$app_name

if [ ! -f "$app_path/main.rb" ]; then
  echo "$app_path: no main.rb" >&2
  exit 1
fi

# ssh refuses a key that others can read, as a key mounted from Windows is,
# so the computer's ~/.ssh is used through a copy.
mkdir -p /root/.ssh
cp -R /host-ssh/. /root/.ssh/
chmod -R go-rwx /root/.ssh

staging_path=$(mktemp -d)
# mktemp makes it private; the folder on the CardputerZero takes its mode.
chmod 755 "$staging_path"
cp "$app_path"/*.rb "$staging_path"/

if [ -f "$app_path/main.manifest" ]; then
  cp "$app_path/main.manifest" "$staging_path"/
fi

ssh_options="-o StrictHostKeyChecking=accept-new"

# shellcheck disable=SC2086
ssh $ssh_options "$ssh_destination" "rm -rf $remote_staging_path"
# shellcheck disable=SC2086
scp $ssh_options -r "$staging_path" "$ssh_destination:$remote_staging_path"
# shellcheck disable=SC2086
ssh $ssh_options "$ssh_destination" "set -e
  rm -rf ~/apps/$app_name
  mkdir -p ~/apps ~/.local/bin
  mv $remote_staging_path ~/apps/$app_name
  /usr/local/bin/area512-compile-app ~/apps/$app_name
  ln -sfn ~/apps/$app_name/$app_name ~/.local/bin/$app_name"
