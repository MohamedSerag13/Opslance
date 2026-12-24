cd ~/q02/stack
for d in booking records; do printf 'resources:\n- deployment.yaml\n- service.yaml\n' > $d/kustomization.yaml; done
cat > kustomization.yaml <<'Y'
namespace: vetclinic-q02
commonAnnotations:
  support.vet/contact: desk-4
resources:
- booking
- records
Y
kubectl apply -k .
