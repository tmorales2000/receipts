# Security

Please report vulnerabilities privately through GitHub's **Report a vulnerability** button on the
Security tab of this repository. Do not open public issues for security problems.

Scope notes:

- `receiptsd` binds to loopback by default and requires a bearer token. Reports about exposure
  when bound to other interfaces are welcome.
- Receipts never stores provider keys outside the Keychain. Any path that writes a key to disk,
  logs, fixtures, or cassettes is a vulnerability.
