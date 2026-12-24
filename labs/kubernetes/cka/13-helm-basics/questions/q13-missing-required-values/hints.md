## Direction
The chart tells you what it misses, one setting at a time. When it installs, compare the page with the facts character by character.

## Resource
The function `required` in the templates shows every setting that the chart insists on. YAML decides by itself whether an unquoted value is text or a number.

## Near-solution
Set `contact`, `site.code`, `hours.from` and `hours.to` in `gym.yaml`. Put quotes around `52e7`, because YAML reads it as a number in scientific notation.
