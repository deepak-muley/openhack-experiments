# Security

This repository is a local lab for OpenHack and a kind cluster.

- Run kube-portal only on your machine or the `openhack-lab` kind cluster.
- Pentest only that local app, and only after you confirm authorization in OpenHack.
- Do not point OpenHack at systems you do not own or lack permission to test.
- Source scans send code excerpts to the configured model unless that model is local.
- `.openhack-local/` can contain scan data. It is gitignored. Do not commit it.

Report issues in this lab app as lab findings, not as production incidents.
