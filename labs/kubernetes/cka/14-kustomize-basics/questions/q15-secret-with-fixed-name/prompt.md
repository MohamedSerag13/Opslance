At an airline, another team owns the Deployment `lounge` in the namespace `airline-q15`. Its Pod cannot start,
because it reads a Secret named exactly `lounge-login` that does not exist. You may not change the Deployment.

The password is in `/home/candidate/q15/secret/password.txt`. In that directory, write a kustomization that
generates the Secret:

- name `lounge-login`, namespace `airline-q15`, type `kubernetes.io/basic-auth`
- key `username` with the value `frontdesk`
- key `password` with the content of `password.txt`. The password itself must not appear in the kustomization
- label `rotation: quarterly`
- immutable

Deploy it. The Pod of `lounge` must become ready. Do not change `password.txt`.
