url=$(yq -r '.repositories[] | select(.name == "orchard") | .url' $LAB_HOME/.config/helm/repositories.yaml 2>/dev/null)
check "Repository orchard" "http://controlplane:30101" "${url%/}" "List the repositories that Helm knows in your terminal."
check "Chart version in version.txt" "3.1.1" "$(tr -d ' \n\r' < $LAB_HOME/q01/version.txt 2>/dev/null | sed 's/^v//')" "Compare the chart versions with the application versions. Which chart delivers cider 2.4.1?"
app=$(for f in $LAB_HOME/q01/*.tgz; do helm show chart "$f" 2>/dev/null | yq -r '.name + " " + .version + " delivers " + .appVersion'; done | xargs)
check "Packaged chart in /home/candidate/q01" "cider 3.1.1 delivers 2.4.1" "$app" "Look at the .tgz files in the folder. Is there exactly one, and what does its Chart.yaml say?"
