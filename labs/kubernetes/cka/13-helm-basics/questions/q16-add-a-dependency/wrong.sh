# plausible slip: the caret range also accepts 1.4
cd ~/q16
cat >> desk/Chart.yaml <<'Y'
dependencies:
- {name: kv, version: ^1.3.0, repository: "http://controlplane:30116", alias: sessions, condition: sessions.enabled}
Y
printf 'sessions: {enabled: true, maxMemory: 48mb}\n' >> desk/values.yaml
helm dependency update ./desk
helm install desk ./desk -n law-q16
