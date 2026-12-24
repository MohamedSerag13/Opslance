A notary's office deleted the PersistentVolumeClaim `deeds` in the namespace `notary-q18` by mistake. The files are still
on the PersistentVolume `deeds-q18`. The Deployment `reader` in the same namespace shows them as web pages. It needs the
claim `deeds` and has been waiting since the deletion.

Make the old files available again:

- the claim `deeds` exists again, asks for `300Mi` and is bound to the volume `deeds-q18`
- the Deployment `reader` is available and shows the file `index.html` from the volume
- `deeds-q18` keeps its files if somebody deletes the claim again

Do not change the Deployment, and do not log in to the node to copy files.
