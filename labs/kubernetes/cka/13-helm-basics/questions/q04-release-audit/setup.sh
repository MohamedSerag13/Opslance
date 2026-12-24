for n in north south west; do fresh_ns fleet-$n-q04; done
install -d -o 1500 -g 1500 "$LAB_HOME/q04"
helm -n fleet-south-q04 status dispatch >/dev/null 2>&1 && exit 0 # already built
t=$(mktemp -d); mkdir -p $t/tracker/templates
printf 'apiVersion: v2\nname: tracker\ndescription: Position service for vehicles\nversion: 0.0.0\n' > $t/tracker/Chart.yaml
printf 'region: none\n' > $t/tracker/values.yaml
cat > $t/tracker/templates/configmap.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ .Release.Name }}-tracker
data:
  {{ .Values.region | quote }}: active
Y
while read -r chart app; do helm package $t/tracker -d $t --version $chart --app-version $app >/dev/null; done <<'V'
1.8.0 5.0.2
2.1.0 1.9.4
2.3.0 5.1.0
V
put_release() { # namespace release chart region
  helm -n fleet-$1-q04 upgrade --install $2 $t/tracker-$3.tgz --set-string region="$4" >/dev/null 2>&1
}
put_release north gps 2.1.0 n1
put_release north fuel 1.8.0 n2
put_release south gps 1.8.0 s1
put_release west routes 1.8.0 w1
put_release west routes 2.1.0 w1
put_release west fuel 2.3.0 w2
# a ConfigMap key with a space is rejected by the API server, so this release fails
put_release south dispatch 2.3.0 "south coast" || true
rm -rf $t
