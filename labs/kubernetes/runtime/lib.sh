# Prepended to every setup.sh, verify.sh and reset.sh. Runs in the grader, never in the workstation.
LAB_HOME=/home/candidate
CHECKS='[]'

# check NAME EXPECTED ACTUAL [MESSAGE] : passes when both strings are equal
check() {
  local ok=false; [ "$2" = "$3" ] && ok=true
  CHECKS=$(jq -c --arg n "$1" --arg e "$2" --arg a "${3:-<none>}" --arg m "${4:-}" --argjson p $ok \
    '. + [{name:$n, passed:$p, expected:$e, actual:$a, message:(if $p then "" else $m end)}]' <<<"$CHECKS")
}
# check_true NAME EXPECTED MESSAGE COMMAND... : passes when the command succeeds
check_true() {
  local n=$1 e=$2 m=$3; shift 3
  if "$@" >/dev/null 2>&1; then check "$n" "$e" "$e"; else check "$n" "$e" "not met" "$m"; fi
}
# retry SECONDS COMMAND... : bounded wait for convergence. labctl caps the wait (RETRY_CAP) only for the
# untouched and reset states, where nothing is converging; wrong answers always get the full wait.
retry() {
  local s=$1; shift
  [ "$s" -gt "${RETRY_CAP:-$s}" ] && s=$RETRY_CAP
  local end=$((SECONDS + s))
  until "$@" >/dev/null 2>&1; do [ $SECONDS -ge $end ] && return 1; sleep 1; done
}
# jp NAMESPACE RESOURCE JSONPATH : empty when the object or field is missing.
# Asks up to 3 times when the API does not answer: a short overload must not look like a wrong answer.
jp() {
  local out err i; err=$(mktemp)
  for i in 1 2 3; do
    out=$(kubectl -n "$1" get "$2" -o jsonpath="$3" 2>"$err") && break
    out=''; grep -q '(NotFound)' "$err" && break
    grep -qiE 'refused|time(d )?out|unable to connect|unavailable|unable to handle|EOF|etcdserver|connection reset|too many requests' "$err" || break
    [ "$i" = 3 ] || sleep 1
  done
  rm -f "$err"; printf '%s' "$out"
}
# put PATH : write stdin into the learner's home, owned by the learner
put() { mkdir -p "$LAB_HOME/$(dirname "$1")"; cat > "$LAB_HOME/$1"; chown -R 1500:1500 "$LAB_HOME/${1%%/*}"; }
# snapshot DIR : in setup.sh, keep the grader's own copy of a folder under the learner's home
snapshot() { mkdir -p "/root/$1"; cp -a "$LAB_HOME/$1/." "/root/$1/"; }
# unchanged DIR : in verify.sh, true when that folder still matches (dotfiles such as editor swap ignored)
unchanged() { diff -r -x '.*' "/root/$1" "$LAB_HOME/$1"; }
# drop_ns NAMESPACE... : delete namespaces without waiting for Pod grace periods
drop_ns() {
  local n; for n in "$@"; do kubectl -n "$n" delete pod --all --force --grace-period=0 >/dev/null 2>&1 || true; done
  kubectl delete ns "$@" --ignore-not-found --wait --timeout=150s >/dev/null
}
# fresh_ns NAMESPACE : plain Pods are refused until the default ServiceAccount exists
fresh_ns() {
  kubectl create ns "$1" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
  retry 30 kubectl -n "$1" get sa default
}
report() { jq -c '{passed: (length > 0 and all(.passed)), checks: .}' <<<"$CHECKS"; }
