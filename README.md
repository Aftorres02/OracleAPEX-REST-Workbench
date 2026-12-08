# OracleAPEX-REST-Workbench

Test REST APIs **from your Oracle database** and turn the real response into
production-ready PL/SQL and APEX components. Like Postman, but for Oracle APEX
developers.

> Postman tests from your laptop. This tool tests from your database.
> A green test here means it will work in production.

<!-- TODO: replace with a real screenshot of page 210 (Response tab) -->
![Request editor and real response](docs/base/mockups/files_v2/Page%20210%20%E2%80%94%20Endpoint%20editor%20%C2%B7%20Response.png)

## What problem this solves

An Oracle developer who needs to consume a REST API today:

1. Tests the endpoint in Postman. It works.
2. Translates it to PL/SQL. It fails.
3. Loses hours on what Postman can't see: a missing network ACL, a
   certificate missing from the wallet, the database proxy, TLS, real types
   that differ from the documented ones, errors returned inside an HTTP 200.

Postman generates snippets in ~20 languages; **none of them is PL/SQL**.
Generative AI can write the call, but it **cannot observe the real
response**, so the data mapping is always a guess.

REST Workbench (ARW) closes that gap with one cycle:

```
Configure → Execute (from the DB) → Observe the real response → Materialize
```

In the app it is a single gesture: **New request → paste the URL → Send**.

## Features

- **Postman-like editor**: collections, environments, `{{variables}}`,
  Params, Auth (none, basic, bearer, API key), Headers, Body. Send = save +
  execute.

- **Preflight that blocks the call**: ACL, wallet and version checks run
  before every Send. On failure ARW doesn't go to the network, logs the
  attempt and proposes the `dbms_network_acl_admin` fix script.

- **Real execution** with `apex_web_service`, full history, and binary
  responses (image, audio, video, PDF) with preview and download.

- **Automatic data profile**: every successful JSON response re-derives
  paths, types, format masks, lengths and nesting. No guessing.

- **Postman v2.1 collection import.**

- **In-app guide**: quick start + 23 ready-to-send examples.

## What it generates

Materialization has two categories. Postman only has the first.

| Category | Output | What you do with it |
|---|---|---|
| **Paste** | Full `_api` package (logger, JavaDoc, redacted auditing) | Drop into your schema |
| | Anonymous block with `apex_web_service` | Quick test |
| | `json_table` from the observed response | Parse the payload |
| | Target table DDL | Persist the result |
| | cURL | Report an issue to the API provider |
| **Install** | APEXlang REST Data Source (server, credential reference, data profile) | Import with SQLcl / App Builder |
| | Demo app (.zip), GET endpoints | Import and see an Interactive Report on the REST Data Source |

Generated code **never carries the secret**: it references a Web Credential
by static ID that you create at install time.

## Requirements

- Oracle APEX 26.1+ (tested on 26.1.4)

- SQLcl 26.1.2+ to install the app (it is APEXlang) and to import the
  generated APEXlang outputs; App Builder import of those outputs needs
  ORDS 26.1.1+

- [OraOpenSource Logger](https://github.com/OraOpenSource/logger) installed
  and visible to the ARW schema: the packages call it directly and do not
  compile without it

---

## Quickstart

<!-- TODO: run these steps end to end on a clean schema before publishing -->

Run every step with SQLcl, connected as the ARW schema unless the step says
otherwise.

### Clone the repo with the standards submodule

```bash
git clone --recurse-submodules https://github.com/Aftorres02/OracleAPEX-REST-Workbench.git
```

### Create the tables

Run once on a fresh schema. It is plain DDL, so a second run fails with
ORA-00955.

```bash
cd tables && sql <conn> @_install_arw_tables.sql
```

### Run the release

Set `env_schema_name`, `env_apex_app_ids` and `env_apex_workspace` in
`release/load_env_vars.sql` first. The release installs the views, packages,
triggers and seed data (code templates and the guide examples). App IDs in
`env_apex_app_ids` that are not installed yet are skipped.

```bash
cd release && sql <conn> @_release.sql
```

### Import the app

The app lives in `apex/arw/` as APEXlang. Point
`apex/arw/deployments/default.json` at your workspace name, then import it
from SQLcl:

```sql
apex validate -input <absolute path to the repo>/apex/arw
apex import -input <absolute path to the repo>/apex/arw
```

> **Note:** to update an app that is already installed, add
> `-id <application_id>`. Without it, SQLcl creates a second copy of the app.

### Grant network access

The guide examples call public APIs, and the ARW schema can't grant itself
network ACLs. Run this as ADMIN (Autonomous) or a DBA:

```sql
@scripts/grant_guide_hosts.sql <ARW_SCHEMA>
```

### Send your first example

Open the app, go to the Guide and Send an example. One host
(`catfact.ninja`) is left out of the grant on purpose, so you can see the
preflight block a call.

See [`docs/RELEASE.md`](docs/RELEASE.md) for the release workflow.

---

## Known limitations

These are consequences of decisions already made, not open bugs.

> **Simple auth is stored in plain text.** Basic, bearer and API key values
> live in `arw_endpoints` so the Auth tab works without creating Web
> Credentials. They are redacted in the history and never reach the
> generated code, but **don't use real secrets** with this beta. The Web
> Credentials integration is installed but hidden
> ([`docs/future/apex-credentials.md`](docs/future/apex-credentials.md)).

> **Not all APEXlang outputs are exposed yet.** `installScript`, AI agent
> `tool` and `automation` generators exist in `arw_codegen_api` but are not
> shown in the UI until validated.

> **No single-file installer.** Install takes the separate steps above;
> packaging it as an APEXlang `supportingObject` is still a goal.

## Roadmap

- **Next**: response assertions + `is json validate using schema`,
  collection runner, OAuth2 client credentials.

- **Later**: algorithmic auth (SigV4, signed JWT, mTLS), `dbms_cloud`,
  `automation` + JSON Duality Views, OpenAPI import.

- **Out of scope**: publishing REST services (that's ORDS), mock servers,
  WebSocket, GraphQL.

---

## Documentation

- [`docs/base/CONCEPT.md`](docs/base/CONCEPT.md): the problem, the product
  and the design decisions

- [`docs/base/IMPLEMENTATION.md`](docs/base/IMPLEMENTATION.md): architecture,
  data model, packages, preflight, APEXlang outputs, known pitfalls

- [`docs/RELEASE.md`](docs/RELEASE.md): release process

## Layout

This repo follows the
[Oracle APEX Project Template](https://github.com/Aftorres02/OracleAPEX-Project-Template)
layout.

- `apex/arw/`: the ARW app in APEXlang
- `packages/arw_*`: execution, preflight, discovery (data profile), codegen,
  collections, environments, import, guide, credentials
- `tables/`, `triggers/`, `views/`: data model (`arw_` prefix)
- `data/`: code templates, demo seed and the 23 guide examples
- `release/`: single entry point `_release.sql` + re-runnable upgrades in
  `release/code/`
- `scripts/`: APEX disable/export, `grant_guide_hosts.sql`
- `docs/`: concept, implementation, APEXlang examples, mockups

## Standards

Coding standards are consumed as a git submodule at `.claude/`, from
[OracleApex-Code-Standards](https://github.com/Aftorres02/OracleApex-Code-Standards).
After cloning without `--recurse-submodules`, run:

```bash
git submodule update --init --recursive
```

[`CLAUDE.md`](CLAUDE.md) is the index that loads those standards for Claude
Code.

---

## License

Released under the [MIT License](LICENSE).

## Author

Angel Flores ([aflorestorres.com](https://aflorestorres.com))
