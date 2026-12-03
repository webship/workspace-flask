# Stand-ins for the commands the Flask plugin's functions run, for its tests: ddev (and what it runs in the app's
# container), curl, tar, git and the core's helpers, each call written to $LOG. Nothing here reaches a container or the
# network.
#   FAIL     dump | restore: that step fails
#   ANSWER   what the app's container answers a registration (made | there already)

trim_project_name() { :; }
drop_database() { echo "drop_database" >> "${LOG}" ; }
ddev_up() { ddev "$@" ; }
export_project_db() { echo "export_project_db $*" >> "${LOG}" ; }

ddev() {
  echo "ddev $*" >> "${LOG}" ;
  case "$*" in
    *"src.backup(dst)"*) cat > /dev/null 2>&1 ; [ "${FAIL:-}" = dump ] && return 1 ; printf 'SQLite format 3\000fake' ;;
    *"PRAGMA integrity_check"*) cat > /dev/null ; printf '\033[0m' >&2 ; [ "${FAIL:-}" = restore ] && { echo 'not whole: page 2' ; return 1 ; } ; echo restored ;;
    *"/auth/register"*) cat > /dev/null ; echo "${ANSWER:-made}" ;;
  esac
  return 0 ;
}

curl() { echo "curl $*" >> "${LOG}" ; printf 'tarball' ; }
tar() {
  echo "tar $*" >> "${LOG}" ;
  cat > /dev/null ;
  local into ; into="$(echo "$*" | sed -n 's/.*-C \([^ ]*\).*/\1/p')" ;
  mkdir -p "${into}/flaskr" && printf 'def create_app(): pass\n' > "${into}/flaskr/__init__.py" && printf '[project]\nname = "flaskr"\n' > "${into}/pyproject.toml" ;
}
git() {
  echo "git $*" >> "${LOG}" ;
  [ "$1" = clone ] || return 0 ;
  local dest="${!#}" ;
  mkdir -p "${dest}/.git" "${dest}/${APP_DIR:-}" && printf 'flask\n' > "${dest}/${APP_DIR:+${APP_DIR}/}requirements.txt" ;
}
