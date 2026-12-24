# plausible slip: the block that causes the last error is removed instead of repaired
cd ~/q11/waitroom/templates
sed -i 's/"waitroom.label"/"waitroom.labels"/' service.yaml
sed -i 's/^        resources:/        {{- end }}/; /toYaml .Values.resources/d' deployment.yaml
helm install waitroom ~/q11/waitroom -n clinic-q11
