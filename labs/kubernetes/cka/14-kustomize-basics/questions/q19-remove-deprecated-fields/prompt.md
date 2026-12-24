A city library has an old overlay in `/home/candidate/q19/overlay`. It still builds, but Kustomize prints a list of
warnings about deprecated fields, and the next major version may refuse it.

Rewrite the overlay so that:

- building `/home/candidate/q19/overlay` prints no deprecation warning
- it renders exactly the same objects, with the same content, as it does now

The URL in the Deployment must still be derived from the name of the Service, and not be written as fixed text. It
has to stay right when the name prefix of the overlay changes.

You may change files in `overlay` and in `base`. Nothing needs to be deployed.
