# Stand-ins for the commands the Express plugin's functions run, for its tests: ddev (and what it runs in the app's
# container), git and the core's helpers, each call written to $LOG. Nothing here reaches a container or the network.
#   ANSWER   what the app's container answers a registration (made | there already)

trim_project_name() { :; }
drop_database() { echo "drop_database" >> "${LOG}" ; }
ddev_up() { ddev "$@" ; }

ddev() {
  echo "ddev $*" >> "${LOG}" ;
  case "$*" in
    *"/register"*) cat > /dev/null ; echo "${ANSWER:-made}" ;;
  esac
  return 0 ;
}

git() {
  echo "git $*" >> "${LOG}" ;
  [ "$1" = clone ] || return 0 ;
  local dest="${!#}" ;
  mkdir -p "${dest}/.git" "${dest}/${APP_DIR:-.}" && printf '{ "name": "own-app" }\n' > "${dest}/${APP_DIR:+${APP_DIR}/}package.json" ;
}
