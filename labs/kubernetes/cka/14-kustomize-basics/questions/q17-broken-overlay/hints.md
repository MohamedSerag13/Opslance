## Direction
First make it build, by reading one error at a time. Then compare the output with the required result line by line, because Kustomize says nothing about an entry that matches no object.

## Resource
Check the path under `resources`, the object that the patch file refers to, the `images` entry, the name of the generated ConfigMap and the labels that end up on Pods and selectors.

## Near-solution
Compare each name in `harbour` with the base: the directory, the Deployment name in `scale.yaml`, the image name without its tag, and the ConfigMap name in `configMapRef`. Then compare the selector of the Service with the labels of the Pod template.
