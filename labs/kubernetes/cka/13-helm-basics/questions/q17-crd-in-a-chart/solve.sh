kubectl apply --server-side --force-conflicts -f ~/q17/observatory/crds/
helm -n astro-q17 upgrade observatory ~/q17/observatory
