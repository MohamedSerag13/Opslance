mkdir -p ~/q05/festival && cd ~/q05/festival
cat > kustomization.yaml <<'Y'
resources: [../base]
replicas:
- {name: seatmap, count: 3}
- {name: queue, count: 2}
- {name: newsletter, count: 0}
Y
kubectl apply -k . -n tickets-q05
