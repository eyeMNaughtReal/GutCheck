# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| Current development branches | Reports accepted; no production support commitment |
| Public App Store releases | Not established for GutCheck 2.0 |

GutCheck 2.0 is a development project undergoing validation. Do not infer a supported public release from a branch or tag.

## Reporting a Vulnerability

**Please do not open a public GitHub issue for security vulnerabilities.**

To report a security issue, use GitHub's private vulnerability reporting:

1. Go to the [GutCheck Security Advisories](https://github.com/eyeMNaughtReal/GutCheck/security/advisories) page
2. Click **"Report a vulnerability"**
3. Fill in the details of the issue

If private reporting is unavailable, contact gutcheckapp@protonmail.com with a brief, non-sensitive description. Do not send credentials, real medical records or full journal exports. Confirm mailbox access before launch. Coordinate disclosure privately.

### What to Include

A good report includes:
- A clear description of the vulnerability and its potential impact
- Steps to reproduce, or a proof-of-concept if applicable
- The affected file(s), function(s), or component(s)
- Any suggested remediation if you have one

## Proposed response targets (not an SLA)

| Stage | Target |
|-------|--------|
| Acknowledgement | Within 48 hours |
| Initial assessment | Within 7 days |
| Fix or mitigation | Within 30 days (severity-dependent) |
| Public disclosure | After fix is released |

## Scope

This policy applies to the GutCheck iOS application source code and CI/CD workflows contained in this repository.

**Out of scope:** Third-party dependencies. The 2.0 package lockfile contains no pins. Report provider-specific issues to the relevant maintainer; also report any potential GutCheck data exposure privately.

## Preferred Languages

English preferred; Spanish accepted.
