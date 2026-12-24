fresh_ns tax-q05
install -d -o 1500 -g 1500 "$LAB_HOME/q05"
t=$(mktemp -d); mkdir -p $t/ledger/templates
printf 'apiVersion: v2\nname: ledger\ndescription: Book keeping\nversion: 4.0.2\n' > $t/ledger/Chart.yaml
cat > $t/ledger/values.yaml <<'Y'
currency: USD
rounding: half-up
archive:
  years: 5
  compress: true
Y
cat > $t/ledger/templates/config.yaml <<'Y'
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ .Release.Name }}-rules
data:
  currency: {{ .Values.currency }}
  rounding: {{ .Values.rounding }}
  archive: "{{ .Values.archive.years }} years, compress={{ .Values.archive.compress }}"
---
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector: {app: ledger}
  ports:
  - port: 8443
Y
echo 'Ledger is ready. Support desk code: TAX-{{ .Values.archive.years }}{{ .Values.currency }}-{{ .Release.Revision }}' > $t/ledger/templates/NOTES.txt
helm -n tax-q05 status ledger >/dev/null 2>&1 || {
  helm -n tax-q05 install ledger $t/ledger --set currency=CHF >/dev/null
  helm -n tax-q05 upgrade ledger $t/ledger --set currency=CHF --set archive.years=11 >/dev/null
}
rm -rf $t
