A restaurant publishes its menu with the release `bistro` in the namespace `menu-q09`. Several people changed the
release today, and now a new Pod does not start and the prices are wrong.

The chef approved one of the earlier revisions. The people who deployed left a short description with each revision.

Bring the release back to exactly the state that the chef approved. All Pods must be ready, the Service `bistro` must
serve the approved menu, and the history of the release must stay complete.
