# repo-aws-tgw-terraform

AWS hub-and-spoke networking with a Transit Gateway, central inspection and a BGP Site-to-Site VPN to an on-prem Juniper SRX. It's built with Terraform and changed only through a GitHub Actions pipeline.

> **Personal lab, December 2026.** Not production code, and not taken from any employer or client.
> Built with AI assistance (Claude Code), which wrote most of the Terraform, workflows and SRX configuration. I set the design and the goals, reviewed and approved every change, and tested it end to end.

![Network: on-prem SRX to an AWS Transit Gateway hub-and-spoke with central inspection](docs/network.png)

## What it builds (65 resources, `ap-southeast-2`, two AZs)

- **Three VPCs:** `app` 10.10.0.0/16, `shared` 10.20.0.0/16, `inspection` 10.30.0.0/16. All private: no internet gateway, no NAT gateway, no public IPs. Each VPC has dedicated /28 subnets for its TGW attachment.
- **Transit Gateway** (ASN 64512) with the default route table association and propagation **turned off**. Every association and propagation is explicit:
  - `spokes` (app, shared): `0.0.0.0/0 → inspection`. Spoke-to-spoke and spoke-to-on-prem traffic always goes through inspection.
  - `inspection` (inspection VPC): the spoke CIDRs are propagated, and the on-prem prefix is learned over BGP.
  - `onprem` (the VPN): `10.0.0.0/8 → inspection`. This is also the only route the TGW advertises to the SRX.
- **Appliance mode** on the inspection attachment, so both directions of a flow use the same AZ (needed for a stateful firewall).
- **Site-to-Site VPN** to the on-prem SRX: two IKEv2 tunnels (AES-256, SHA2-256, DH 14) with BGP over each.
- **Two test hosts** (t4g.nano, Amazon Linux 2023): `host-app` and `host-shared`, which serves a web page on port 80. They have IMDSv2 only, encrypted gp3 volumes and no public IP. Shell access is through an **EC2 Instance Connect Endpoint**, or SSH from on-prem over the VPN.

## Design decisions

| Decision | Why |
|---|---|
| Explicit TGW route tables, no defaults | The routing intent is visible in code and in review. A new attachment can't silently reach everything. |
| Central inspection VPC + appliance mode | One place to inspect east-west and hybrid traffic. Appliance mode keeps flows symmetric across AZs. |
| AWS Network Firewall **not deployed** | Cost. The `firewall` subnets (one per AZ) are where its endpoints go. The TGW-tier route would point at the endpoint, and only the firewall tier would point back at the TGW (see `envs/dev/main.tf`). Without it, traffic hairpins through the inspection VPC. |
| BGP: the TGW advertises one summary; the SRX advertises only its NAT range | Small, predictable routing tables. Nothing on-prem leaks into AWS except what's meant to. |
| Tunnel 1 primary in **both** directions | On the SRX, local-pref 200 on routes in from tunnel 1. Towards AWS, the SRX prepends its AS path on tunnel 2. Traffic never goes out one tunnel and back the other, which would break a stateful firewall. |
| Source NAT on the SRX (LAN → 10.99.0.0/24) | Home LAN addresses never reach AWS, and security groups allow one well-known range. |
| The on-prem public IP is a GitHub **secret** and a `sensitive` Terraform variable | It never appears in the code, the PR plan comment or the logs. |
| Remote state in S3 with **S3-native locking** (`use_lockfile`) | Versioned, encrypted, public access blocked. No DynamoDB table needed (Terraform ≥ 1.10). |

## Pipeline

![Pipeline: PR checks and plan, review, approval-gated apply, OIDC to AWS](docs/pipeline.png)

- **Pull request** (`terraform-pr.yml`): runs `fmt -check`, `validate`, an offline **`terraform test`** against a mocked AWS provider (design assertions in `envs/dev/tests/`), **tflint** (AWS ruleset) and **Checkov**. Then a `plan` with a **read-only** role, **posted as a PR comment** for the reviewer.
- **`main` is protected** (ruleset): changes come only through PRs; checks and plan must pass on an up-to-date branch; no force-push or deletion.
- **Merge** (`terraform-apply.yml`): re-plans and applies in the GitHub Environment **`dev`**, which **waits for a human approval**. Only one run at a time touches the state.
- **Destroy** (`terraform-destroy.yml`): manual. You type `destroy`, then it needs the same approval.
- **No AWS keys in GitHub.** Each job gets a GitHub **OIDC** token and assumes an IAM role for one hour:
  - `gha-plan`: trusted only for pull-request runs of this repo. Read-only, plus the state lock.
  - `gha-apply`: trusted only for jobs in environment `dev`.
  - The trust uses GitHub's immutable owner/repo IDs, so a recreated repo with the same name can't assume the roles.

Every change in this repo went through that flow: PR #1 network, PR #2 test hosts, PR #3 VPN.

## Tested (18 Dec 2026)

- Both IPsec tunnels up and both BGP sessions established. The SRX prefers tunnel 1 (local-pref 200); AWS sees the prepended path on tunnel 2.
- `host-app → host-shared`: ping OK, `curl http://10.20.0.228/` returns HTTP 200 ("reached via Transit Gateway and the inspection VPC").
- On-prem PC → AWS over the VPN: ping `host-app` OK, `curl` to `host-shared` returns HTTP 200.

## Layout

```
bootstrap/          one-off, run from an admin PC: S3 state bucket, GitHub OIDC provider, plan/apply roles
modules/vpc/        VPC, subnets per tier and AZ, route tables
modules/tgw/        Transit Gateway, attachments, route tables, associations/propagations, static routes
envs/dev/           the deployed environment: main.tf (hub-and-spoke), vpn.tf, demo_hosts.tf, tests/
.github/workflows/  terraform-pr, terraform-apply, terraform-destroy, oidc-check
docs/               diagrams
```

## Running it yourself

1. **Bootstrap once** from a PC with temporary admin credentials: `cd bootstrap && terraform init && terraform apply`. Then switch those credentials off; the pipeline doesn't need them.
2. In GitHub:
   - **Variables:** `AWS_REGION`, `TF_STATE_BUCKET`, `AWS_PLAN_ROLE_ARN`, `AWS_APPLY_ROLE_ARN` (from the bootstrap outputs).
   - **Secret:** `ONPREM_PUBLIC_IP`.
   - **Environment:** `dev`, with a required reviewer.
3. Open a PR, read the plan comment, merge, approve the `dev` deployment.
4. On-prem: configure the SRX (or any IKEv2/BGP device) with the tunnel addresses from `envs/dev/vpn.tf`. Get the pre-shared keys from `terraform output` and never commit them.
5. **Destroy when done:** Actions → `terraform-destroy` → type `destroy` → approve.

To run the checks locally without AWS access: `cd envs/dev && terraform init -backend=false && terraform validate && terraform test`.

## Cost

The Transit Gateway attachments and the VPN are billed per hour and aren't in the free tier: about **US$0.30/hour** for this lab as built. Destroy it when you're not using it. The bootstrap (state bucket, OIDC roles) costs next to nothing and stays, so the lab can be rebuilt with one approved run.

## Known gaps / next steps

- **Checkov scans the source, and it silently skipped one file** (`demo_hosts.tf`). The fix is to scan the plan JSON as well (`terraform show -json` → `checkov --framework terraform_plan`).
- Deploy AWS Network Firewall in the inspection VPC, and test the route change described above.
- Failover test: take tunnel 1 down, measure the BGP convergence to tunnel 2, restore.
- A second environment (`test`), promoted from `dev` by the same pipeline.

## Licence

MIT
