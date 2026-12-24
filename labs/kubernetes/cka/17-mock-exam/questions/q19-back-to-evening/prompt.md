A newspaper changed the Deployment `gazette` in the namespace `press-q19` several times today. The last change does not
start, and the editors do not like the change before it either. They want the version back in which the container had the
variable `EDITION=evening`, with every other setting of the container exactly as it was then.

- Return the Deployment `gazette` to that version. All 3 Pods must be available.
- From now on, an update must never take a ready Pod away before its replacement is ready, and it may create at most
  1 extra Pod.
