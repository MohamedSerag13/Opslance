rev=$(helm -n menu-q09 history bistro -o json | jq '.[] | select(.description | test("chef")) | .revision')
helm -n menu-q09 rollback bistro "$rev"
