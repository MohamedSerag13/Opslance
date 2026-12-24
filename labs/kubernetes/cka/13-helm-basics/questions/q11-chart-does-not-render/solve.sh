cd ~/q11/waitroom/templates
sed -i 's/"waitroom.label"/"waitroom.labels"/' service.yaml
sed -i 's/^        resources:/        {{- end }}\n        resources:/; s/toYaml .Values.resources | nindent 8/toYaml .Values.resources | nindent 10/' deployment.yaml
helm install waitroom ~/q11/waitroom -n clinic-q11
