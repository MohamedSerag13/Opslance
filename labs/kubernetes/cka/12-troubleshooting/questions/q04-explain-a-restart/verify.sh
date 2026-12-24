line() { sed 's/[[:space:]]*$//' "$LAB_HOME/q04/$1" 2>/dev/null | sed '/^$/d' | head -c 300; }
check "Name of the container that failed" "convert" "$(line container.txt)" "Which container was started more than once? Write only its name."
got=$(line last-line.txt)
if [ "$got" = "$(cat /root/q04-answer)" ]; then check "Last line before the failure" "the line from the log" "the line from the log"
else check "Last line before the failure" "the complete last line of the instance that failed" "${got:-no file or an empty file}" "Is this line from the instance that failed, or from the one that runs now?"; fi
check_true "The Pod still runs" "original Pod" "The Pod invoice-run must stay as it was." sh -c 'kubectl -n billing-q04 logs invoice-run -c convert --previous | grep -qxF "$(cat /root/q04-answer)"'
