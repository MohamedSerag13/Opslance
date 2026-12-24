## Fastest method

```bash
cd /home/candidate/q13
grep -rn required locker/templates
cat > gym.yaml <<'EOF'
contact: desk@gym.example
site:
  code: "52e7"
hours:
  from: 6
  to: 22
EOF
helm template locker ./locker -f gym.yaml | grep 52
helm install locker ./locker -n gym-q13 -f gym.yaml
```

## YAML alternative

`--set-string site.code=52e7` always gives text. It helps on the command line, but the task asks for a file.

## Why it works

`required` stops the rendering with a message when a value is empty. It does not check the type. Without quotes,
`52e7` is the number 520000000, and the page shows `5.2e+08`. Quotes make it text. Helm 3 and Helm 4 behave the same
here.

## Common mistakes

- Trusting an installation without errors. The chart accepts the wrong site code.
- Removing `required` from the template or adding defaults to the chart.
