# Security Policy

## Supported scope

This repository is a reference implementation. It is not a hosted service and no public deployment is operated from this repository.

## Reporting a vulnerability

Use the repository's private vulnerability-reporting feature when available. Do not include credentials, personal data, private video, or exploit details in a public issue.

If private reporting is unavailable, open a minimal issue asking the maintainer to enable a private channel. Do not publish proof-of-concept material until the maintainer has acknowledged the report and remediation is available.

## Deployment responsibilities

Anyone deploying this code must provide authentication, authorization, rate limits, upload validation, secrets management, TLS, encrypted storage, audit logs, and retention controls appropriate to the data being processed. Default development settings are not a security boundary.
