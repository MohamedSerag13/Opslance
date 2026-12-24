put q14/tidebook/Chart.yaml <<'Y'
name: tidebook
description: High and low tide for harbour offices
version: "1.4-"
appVersion: "2.9"
Y
put q14/tidebook/values.yaml <<'Y'
harbour: Northquay
offsetMinutes: 0
Y
put q14/tidebook/templates/table.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: Tide_Table
data:
  harbour: {{ .Values.harbour | quote }}
  offset: {{ .Values.offsetMinutes | quote }}
Y
