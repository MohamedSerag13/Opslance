A library upgraded the release `catalog` in the namespace `books-q20` to chart version 1.1.0, and the upgrade failed.
Readers still see the old page. The chart is in `/home/candidate/q20/catalog`.

Version 1.1.0 is new in two ways: it runs a check before every upgrade, and it has a health probe. The developers
admit that they tested neither of them.

Find out what is wrong, repair the chart, and upgrade the release:

- the current revision is deployed from chart version 1.1.0, and all Pods are ready
- the check stays part of every upgrade, tests the same thing as now, and has run successfully
- the health probe stays an HTTP request to the web server
- the Service `catalog` keeps its port and serves the page `Catalogue 1.1`
