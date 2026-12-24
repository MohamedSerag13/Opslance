d=$LAB_HOME/q03
check "Default values in values.yaml" '{"foghorn":{"enabled":true},"lamp":{"colour":"amber","rotationSeconds":12},"runAsUser":1012}' "$(yq -cS . $d/values.yaml 2>/dev/null)" "Compare values.yaml with the defaults of the version under review."
line() { sed -n "$1p" $d/facts.txt 2>/dev/null | tr -d " \"'\r"; }
check "Kubernetes constraint in facts.txt" ">=1.29.0-0" "$(line 1)" "Read the metadata of version 1.3.0. Which field is about the cluster version?"
check "Maintainer in facts.txt" "keeper@coastline.example" "$(line 2)" "Read the metadata of version 1.3.0. Who maintains it?"
check "Lines in facts.txt" "2" "$(grep -c . $d/facts.txt 2>/dev/null)" "The file must contain exactly two lines."
