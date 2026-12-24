A newspaper serves its front page from the Deployment `press` in the namespace `news-q14`, deployed from
`/home/candidate/q14/site`. The page is in the ConfigMap `front-page`, which somebody maintains by hand in
`configmap.yaml`. Editors complain that Pods do not restart when the page changes.

The new edition is ready in `/home/candidate/q14/site/index.html`.

Change the kustomization so that:

- the ConfigMap is generated from the file `index.html`, and `configmap.yaml` is no longer used
- every later change of `index.html`, followed by a normal deployment of the directory, rolls the Pods

Deploy it. The Service `press` must serve the new edition. Do not change `index.html`, `deployment.yaml` or
`service.yaml`.
