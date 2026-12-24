# the first metrics of new Pods need up to a minute
until kubectl -n kiln-q10 top pod -l line=firing --containers --no-headers 2>/dev/null | awk '{cpu += $3; mem += $4} END {exit !(cpu > 60 && mem > 38)}'; do sleep 3; done
top() { kubectl -n kiln-q10 top pod -l line=firing --containers --no-headers | sort -k$1 -n -r | awk 'NR == 1 {print $1 "/" $2}'; }
top 3 > ~/q10/cpu.txt
top 4 > ~/q10/memory.txt
