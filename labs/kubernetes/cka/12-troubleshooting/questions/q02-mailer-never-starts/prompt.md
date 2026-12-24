A travel agency sends booking confirmations with the Deployment `mailer` in the namespace `mail-q02`. It was
deployed this morning and its Pod has never started.

Get `mailer` running. The application reads its password from the environment variable `SMTP_PASSWORD`, and the value
must come from the Secret `smtp-account`.

The Secret belongs to another team and is correct. Do not change it.
