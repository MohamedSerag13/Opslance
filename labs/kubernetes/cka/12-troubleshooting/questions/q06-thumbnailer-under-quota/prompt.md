A photo service creates previews with the Deployment `thumbnailer` in the namespace `thumbs-q06`. Its Pods stop
a moment after they start, and the log shows no error. The developers confirm that the program loads a
cache of about 48 MiB at the start and cannot work with less.

Get both Pods of `thumbnailer` available.

The namespace is shared, so its ResourceQuota must not change, and every `thumbnailer` container must keep a memory
limit of at most 100 MiB. Do not change the image or the command.
