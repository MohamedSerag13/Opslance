fresh_ns astro-q17
crd() { cat <<'Y'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: telescopes.q17.example.com
spec:
  group: q17.example.com
  scope: Namespaced
  names: {plural: telescopes, singular: telescope, kind: Telescope}
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            required: [target]
            properties:
              target: {type: string}
Y
}
rm -rf /root/q17; old=/root/q17/v1/observatory
mkdir -p $old/crds $old/templates
crd > $old/crds/telescope.yaml
printf 'apiVersion: v2\nname: observatory\ndescription: Telescopes of an observatory\nversion: 1.0.0\n' > $old/Chart.yaml
printf 'target: Saturn\n' > $old/values.yaml
cat > $old/templates/main.yaml <<'Y'
apiVersion: q17.example.com/v1
kind: Telescope
metadata:
  name: main
spec:
  target: {{ .Values.target }}
Y
new=$LAB_HOME/q17/observatory; mkdir -p $LAB_HOME/q17; rm -rf $new; cp -r $old $new
{ crd; echo '              exposureSeconds: {type: integer, minimum: 1}'; } > $new/crds/telescope.yaml
sed -i 's/1.0.0/2.0.0/' $new/Chart.yaml
echo 'exposureSeconds: 30' >> $new/values.yaml
echo '  exposureSeconds: {{ .Values.exposureSeconds }}' >> $new/templates/main.yaml
chown -R 1500:1500 $LAB_HOME/q17; cp -r $new /root/q17/observatory
helm -n astro-q17 status observatory >/dev/null 2>&1 || {
  helm -n astro-q17 install observatory $old >/dev/null
  retry 30 kubectl -n astro-q17 get telescopes
  printf 'apiVersion: q17.example.com/v1\nkind: Telescope\nmetadata: {name: hobby}\nspec: {target: Andromeda}\n' |
    kubectl -n astro-q17 create -f - >/dev/null
  helm -n astro-q17 upgrade observatory $new >/dev/null 2>&1 || true # the attempt from the task
}
kubectl -n astro-q17 get telescope hobby -o jsonpath='{.metadata.uid}' > /root/q17/hobby
