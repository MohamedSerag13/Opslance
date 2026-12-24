A veterinary clinic keeps its software in two folders under `/home/candidate/q02/stack`:

- `booking/` holds `deployment.yaml` and `service.yaml`
- `records/` holds `deployment.yaml` and `service.yaml`

Set the folders up so that:

- `booking` and `records` can each be built with Kustomize on their own
- building `/home/candidate/q02/stack` gives all four objects
- in the output of `/home/candidate/q02/stack`, every object has the namespace `vetclinic-q02` and the
  annotation `support.vet/contact` with the value `desk-4`

Then deploy the complete stack. The namespace already exists. Do not edit the four manifests.
