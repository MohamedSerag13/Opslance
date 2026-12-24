said() { tr -d '[:space:]' < "$LAB_HOME/q10/$1" 2>/dev/null; }
check "Container with the most CPU" "kiln-north/recorder" "$(said cpu.txt)" "Measure the real usage per container, and only for Pods with the label line=firing."
check "Container with the most memory" "kiln-south/control" "$(said memory.txt)" "Measure the real usage per container, and only for Pods with the label line=firing."
check "Pods in kiln-q10" "4 running" "$(kubectl -n kiln-q10 get pods --field-selector status.phase=Running -o name | wc -l) running" "The Pods in kiln-q10 must stay as they were."
