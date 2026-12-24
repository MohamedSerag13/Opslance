A clinic keeps test results in the Service `results` in the namespace `results-q10`. The program of the front desk
runs as the Pod `frontdesk` in the namespace `clinic-q10`. The clinic moved to that namespace last week, and since then
`frontdesk` gets no answer from `http://results.results-q10`.

Restore the access for `frontdesk`. The results are confidential, so nothing else may change:

- other Pods in `clinic-q10`, for example `waitingroom`, get no answer
- Pods in other namespaces, for example `visitor` in `guest-q10`, get no answer
- the policy `deny-all` stays as it is

Do not change labels, Pods or the Service.
