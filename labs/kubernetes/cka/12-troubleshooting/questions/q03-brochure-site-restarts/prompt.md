A tour operator serves its spring brochure with the Deployment `brochure` in the namespace `site-q03`. Since the
last change its Pod restarts again and again, and the Service `brochure` does not answer.

Repair `brochure`, so that `http://brochure` in that namespace returns the text of the brochure on port 80.

The page is stored in the ConfigMap `brochure-pages`. Do not change the ConfigMap or the Service.
