A security review has to approve the chart `lighthouse` before anybody may install it. The review covers version
`1.3.0` only. The chart is in the repository `coastline`, which is already registered in your terminal.

Prepare two files for the reviewers in `/home/candidate/q03`:

- `values.yaml` contains the complete default values of that version
- `facts.txt` contains exactly two lines: first the Kubernetes version constraint that this chart version declares,
  then the email address of its maintainer

Install nothing.
