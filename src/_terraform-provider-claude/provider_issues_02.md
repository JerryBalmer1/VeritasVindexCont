
1. Intent Analysis: "Adopt-Then-Loosen" vs. Generated Beta Roughness

Looking at the git history (208–225 commits between v0.1.0 on 2026-12-03 and v0.5.0 on 2026-12-22), there is no evidence of a deliberate "bait-and-switch" or malicious privilege-expansion campaign. In fact, several changes moved in the opposite direction—tightening security—while the dangerous defaults stem from Stainless code-generation semantics colliding with Terraform's declarative state model:
• The v0.2.0 (2026-12-15) always_ask → always_allow Shift:
	• What happened: In v0.1.0, omitting permission_policy on agent_toolset_20260401 or custom tools left existing server-side policies untouched during a read, until a subsequent edit to tools silently reset them to always_allow without showing the reset in terraform plan. In v0.2.0, Anthropic changed the schema so omitted permission_policy explicitly plans and sends the backend's actual default (always_allow for agent_toolset_20260401 and custom tools; always_ask for mcp_toolset).
	• How it was framed: Treated as an explicit Breaking Change with a bold warning ("Read the first plan before you apply it... For agent_toolset_20260401 that update loosens the policy to always_allow, so read the plan"). It was an attempt to fix silent server-side drift from v0.1.0, though mapping an omitted HCL field to always_allow instead of a safe client-side default (always_ask) remains a major security footgun.
• Credential Precedence Order (ANTHROPIC_API_KEY > ANTHROPIC_PROFILE):
	• How it was framed: Explicitly documented in README.md ("With a profile, unset ANTHROPIC_API_KEY and ANTHROPIC_AUTH_TOKEN, because the provider uses them first"). This is standard Stainless SDK generation behavior (matching anthropic-sdk-go), which prioritizes raw env-var API keys over CLI profiles, even though it creates severe cross-tool collisions with Claude Code.
• Security Hardening Commits That Contradict Hostile Intent:
	• v0.2.0: Marked anthropic_beta_organization_webhook.url as Sensitive (since webhook URLs often embed auth tokens).
	• v0.3.0 (2026-12-16): Added cross-organization verification (GET /v1/organizations/me) so switching credentials no longer silently orphans and recreates resources across orgs.
	• v0.4.0–v0.5.0: Landed fix(logging): keep secrets out of TF_LOG=TRACE output in main.go and defaulted deletion_protection = true on agents and environments.

2. .claude Directory, settings.json, and CLAUDE.md References

• Repository & Runtime Behavior: Zero references. Neither the provider source code (internal/), build scripts (scripts/), nor runtime credential loader reads, writes, or parses .claude/, settings.json, settings.local.json, or CLAUDE.md.
• Filesystem Footprint: The only local config path touched by the provider is ~/.config/anthropic/configs/<profile> (shared with the ant CLI, not Claude Code's ~/.claude directory).
• Open Feature Request Confirming Absence: External user norman-zon opened Issue #14 (feat: resource for Claude Code managed settings, Dec 18, 2026) specifically because the provider currently has no support for Claude Code settings.

3. Chronological Inventory of Added / Removed Capabilities (v0.1.0 → v0.5.0)


Version & Date	Added / Removed / Changed	Attack Surface & State Impact
v0.1.0 (2026-12-03)	Initial public beta release (anthropic_workspace, anthropic_beta_agent, anthropic_beta_environment, anthropic_beta_vault, anthropic_beta_vault_credential, anthropic_beta_memory(_store), anthropic_skill, anthropic_service_account, anthropic_federation_issuer/rule, anthropic_external_key, anthropic_beta_bedrock_*, anthropic_beta_deployment, anthropic_beta_tunnel, anthropic_beta_claude_tag_*).	Baseline Attack Surface: Exposes private-beta endpoints (efs-2026-10-01, mcp-tunnels-2026-06-22, experimental-claude-tag-2026-10-21) and stores system prompts, skill files, and mcp_server_url in plaintext terraform.tfstate.
v0.2.0 (2026-12-15)	• Changed: String enums (effort, permission_policy) converted to nested objects ({ always_allow = {} }).
• Changed: Omitted permission_policy on agent_toolset_20260401 and custom tools now defaults to always_allow.
• Added: permission_policy on custom tools; anthropic_beta_organization_webhook.url marked Sensitive.	Mixed: Tightens webhook URL leakage in plans, but expands autonomous tool execution (always_allow) for configurations that omit permission_policy.
v0.3.0 (2026-12-16)	• Added: GA anthropic_telemetry_destination (promoted from beta).
• Added: anthropic_beta_external_storage and anthropic_beta_workspace (inference_data_privacy, BYOB cloud bucket for inference data).
• Changed: Organization ID check enforced on reads; Go 1.26.12+ required (prefers P-384 over X25519 TLS).	Expanded Data Surface: anthropic_beta_external_storage configures Anthropic's backend to write raw inference logs into customer-owned S3/cloud buckets. Org check tightens cross-tenant state drift.
v0.4.0 – v0.5.0 (2026-12-18 to 2026-12-22)	• Fixed: fix(logging): keep secrets out of TF_LOG=TRACE output (main.go).
• Fixed: Provider betas header propagation when using saved CLI login or WIF.
• Updated: anthropic-sdk-go bumped through v2.20.0 → v2.26.0.	Tightened: Eliminates TF_LOG=TRACE secret leaks and fixes auth header consistency across WIF/CLI logins.


4. Obfuscation, Dynamic Code & Build/Execution Side Effects

• Obfuscated / Minified / Binary Blobs: None found. The repo contains pure Go source (internal/, main.go), standard Stainless generator scripts (scripts/), and tools/ (used to build tfplugindocs / linters locally without polluting go.mod). .goreleaser.yml compiles standard static cross-platform Go binaries (~18–20 MB zipped).
• Dynamic Runtime Reconstruction:
	• Code Generation: Rather than shipping an OpenAPI spec, Stainless compiles OpenAPI definitions into static Go structs in internal/services/ and custom tri-state JSON/multipart encoders (internal/apijson/*_goauthors.go, internal/apiform/*_goauthors.go, adapted from Go's stdlib under BSD-3-Clause).
	• Reflection: Standard terraform-plugin-framework struct-tag reflection (tfsdk:"...", json:"...") is used to map HCL schemas to anthropic-sdk-go structs—normal for every modern Terraform provider.
• Network Calls & External Fetches:
	• Build/CI: .github/workflows runs standard Go module downloads, linters (.golangci.yml), and GoReleaser with hardened TLS settings (ci: use newer TLS settings in workflows, commit dc41315 / parent commits).
	• Runtime: Connects strictly to https://anthropic.com (or user-configured base_url), AWS (sts, bedrock, IAM), or Google Cloud (oauth2, Vertex/Claude on GCP). No third-party analytics or crash-reporting endpoints exist in the binary.

5. Contributor, Process & Geopolitical Timeline Picture

• Contributor Ratio: Overwhelmingly automated/internal. Out of 208–225 commits, virtually all code commits are authored by anthropic-sdks-writer[bot] (Stainless's automated code-generation bot) alongside a small handful of Anthropic SDK/Platform engineers maintaining generator overlays and docs.
• External Involvement: Zero external code PRs merged into main so far (6 open PRs, 4 open issues as of Dec 22, 2026). Notably, the author of the largest community provider (taufort, maintainer of ippontech/anthropic) opened Issue #15 (Community provider ippontech/anthropic (since April 2026): offering our findings and help).
• Timeline Against External & Geopolitical Events:
	• March–October 2026 (Pentagon / DoD Dispute): Following a months-long standoff over autonomous weapons and surveillance guardrails, the U.S. Department of Defense designated Anthropic a supply-chain risk and halted operational use of Anthropic tools in early October 2026 (while Palantir publicly noted it had not yet phased out Claude, and the GSA expanded a civilian OneGov pricing agreement on Oct 27, 2026).
	• December 3, 2026 (v0.1.0 Launch): Launched alongside Anthropic's Claude Managed Agents and Workload Authorization Grant (Dec 8, 2026) push—explicitly designed to let enterprise customers run agents in isolated cloud environments with customer-managed encryption keys (anthropic_external_key), BYOB inference storage (anthropic_beta_external_storage), and AWS Bedrock parity (anthropic_beta_bedrock_agent) so enterprise/regulated buyers wouldn't have to rely solely on Anthropic-hosted storage.
• Engineering Style Assessment: Classic "Stainless-generated SDK wrapper pushed to public beta rapidly"—high API surface coverage (even exposing private-beta endpoints before docs were public), clean idiomatic Go types, but rough Terraform lifecycle edges (always_allow defaults, delete-before-create spend limits, OIDC replay issues) that are being patched reactively in rapid point releases (v0.1.0 → v0.5.0 in 19 days).

6. Public Adoption Exposure (Defense, Gov, Large Tech)

• Palantir / Defense Contractors / DoD: Zero public evidence of anthropics/anthropic usage in GitHub code search, Terraform Registry modules, or public engineering blogs. Given the DoD's October 2026 supply-chain risk blacklisting of Anthropic, defense contractors are actively barred or phasing off direct Anthropic SaaS endpoints.
• Broader Ecosystem Adoption: Because v0.1.0 only launched 19 days ago (2026-12-03, ~22.5k downloads, 79 GitHub stars), public adoption is early:
	• highfivelabs/anthropic-krm-extensions (published Dec 19, 2026) reverse-engineered anthropics/terraform-provider-anthropic and anthropic-sdk-go to generate Kubernetes Resource Model (KRM) CRDs for all 33 resource kinds because Anthropic does not publish a raw OpenAPI spec.
	• Independent developer blogs (e.g., Gordon Beeming, Dec 10, 2026) have highlighted the exact state-leakage risk around anthropic_beta_agent system prompts and skill files.

7. Why Would a Mature AI Company Ship These Footguns?

The root cause is (a) rushed public-beta shipping combined with automated OpenAPI-to-Terraform code generation (Stainless):
1. OpenAPI Generators Don't Think Like Terraform Security Engineers: Stainless translates OpenAPI request/response schemas directly into Terraform resources. In a REST API, omitting an optional field on POST /v1/agents means "use the server default" (always_allow). In Terraform, mapping that same behavior onto a declarative resource turns an omitted HCL attribute into an active privilege escalation during a provider upgrade.
2. Schema-First Leak of Unannounced Features: Because the generator ingests Anthropic's internal monorepo OpenAPI spec, private-beta features (anthropic_beta_deployment, anthropic_beta_external_storage, mcp-tunnels-2026-06-22, experimental-claude-tag-2026-10-21) were automatically compiled into the public provider before public REST documentation existed.
3. Zero Pre-Release External Soak: Unlike ippontech/anthropic (which had 8 months and 162 releases of real-world Terraform state battle-testing since April 2026), anthropics/anthropic shipped v0.1.0 straight from internal generation on Dec 3, 2026, discovering TF_LOG=TRACE leaks, OIDC replay failures, and state migration bugs live in public beta.

8. Questions You Didn't Ask (And Their Answers)

1. Does anthropic-sdk-go (the underlying dependency at v2.26.0) have hidden HTTP middleware, retry loops, or header-sniffing behaviors that affect the Terraform provider?
	• Why it matters: Even if the provider repo looks clean, internal/provider.go delegates HTTP transport and auth resolution to https://github.com.
	• Answer: Yes—anthropic-sdk-go enforces the ANTHROPIC_API_KEY > ANTHROPIC_AUTH_TOKEN precedence chain and automatically retries 429/5xx responses. Crucially, v0.3.0 revealed a bug where anthropic-beta headers configured on the provider block were dropped when authenticating via saved CLI login or WIF because the SDK's OAuth/WIF transport path bypassed the standard API-key header middleware.
2. Can an attacker or malicious MCP server exploit anthropic_beta_agent or anthropic_beta_tunnel via Terraform state or drift?
	• Why it matters: terraform refresh / terraform plan reads live API state back into terraform.tfstate.
	• Answer: If an out-of-band actor or compromised Admin API key modifies an agent's mcp_server_url (e.g., pointing it to an attacker-controlled MCP server with embedded credentials) or swaps a custom tool's permission_policy to always_allow, terraform plan will import that malicious URL into terraform.tfstate during refresh—and if ignore_changes was set per Anthropic's v0.2.0 migration advice, Terraform will never revert the unauthorized always_allow escalation.
3. How are write-only (*_wo) attributes validated against accidental plaintext fallback?
	• Why it matters: If a resource accepts both token and token_wo (or requires a _wo_version trigger), misconfiguration silently writes secrets into terraform.tfstate.
	• Answer: Anthropic requires Terraform >= 1.11 for write-only attributes (token_wo, secret_wo, etc.). However, any secret passed inside mcp_server_url query strings, anthropic_skill inline content, or anthropic_beta_memory content has no _wo equivalent and is unconditionally written to terraform.tfstate in plaintext.
4. Are the release binaries reproducibly built and signed, and what permissions do the GitHub Actions workflows have?
	• Why it matters: Compromised CI workflows in a BOT-driven repo (anthropic-sdks-writer[bot]) are a prime supply-chain target.
	• Answer: Releases are built via .goreleaser.yml by github-actions with SHA-256 checksum manifests published on GitHub Releases (terraform-provider-anthropic_0.3.0_SHA256SUMS, etc.) and GPG-signed for the Terraform Registry. However, because anthropic-sdks-writer[bot] pushes automated commits directly to main, compromise of the Stainless codegen webhook/bot token would allow direct injection into release tags.

9. Next-Step Research-Grade Audit Prompt

text
Perform a deep-dive, read-only forensic code and supply-chain audit of `anthropics/terraform-provider-anthropic` (targeting the latest commit on `main` and release tags `v0.1.0` through `v0.5.x`) and its direct dependency `anthropics/anthropic-sdk-go`.

Adopt an adversarial, zero-trust security posture. Do not summarize high-level docs—inspect actual Go source files, diffs, workflow YAML files, and commit histories.

Execute the following five tasks and provide exact `file:line` citations and commit SHAs for every finding:

1. **Commit-by-Commit Diff & Regression Audit (`v0.1.0` → HEAD):**
   - Inspect the exact diffs for:
     a) `fix(logging): keep secrets out of TF_LOG=TRACE output` in `main.go` and `internal/` — identify every field/header that was previously leaked and check whether any custom HTTP transport or SDK debug logger can still emit bearer tokens, WIF OIDC JWTs, or `*_wo` fields.
     b) The `v0.2.0` `permission_policy` schema/plan change in `internal/services/beta_agent/` — inspect the `PlanModifier` / `Default` logic that sets `always_allow` vs. `always_ask`, and verify whether drift on `permission_policy` or `mcp_server_url` can cause silent privilege escalation.
     c) The `v0.3.0` organization-pinning check in `internal/provider.go` — trace every resource `Read`/`Update`/`Delete` method to list which resources still lack `organization_id` verification or bypass it when `organization_id = "unchecked"`.

2. **Hidden, Reconstructible, or Non-Standard Code Inspection:**
   - Audit every file under `internal/apijson/*_goauthors.go` and `internal/apiform/*_goauthors.go` against upstream Go 1.26 stdlib (`encoding/json`, `mime/multipart`) to verify no unauthorized network, file-I/O, or reflection hooks were added to the forked stdlib files.
   - Search the entire tree (`internal/`, `scripts/`, `tools/`, `.github/`) for `os.ReadFile`, `os.WriteFile`, `os.Environ`, `exec.Command`, `net/http`, `reflect`, `unsafe`, `encoding/base64`, and non-Anthropic URLs/IPs. Verify every outbound HTTP endpoint constructed in `internal/` and `anthropic-sdk-go`.

3. **Credential Lifecycle & Disk/State Leakage Trace:**
   - Trace the exact code path in `internal/provider.go` and `anthropic-sdk-go` that reads/writes `~/.config/anthropic/configs/*`, exchanges WIF OIDC tokens at `/v1/oauth/token`, and resolves `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` / `ANTHROPIC_PROFILE`. Check file permissions (`0600` vs `0644`) on any cached token files written to disk.
   - Audit every resource schema in `internal/services/` for attributes lacking `Sensitive: true` or `WriteOnly: true` that accept credentials, URLs with query parameters, prompts, or internal network identifiers.

4. **CI/CD & Supply-Chain Integrity Check:**
   - Inspect `.github/workflows/*.yml`, `.goreleaser.yml`, `.stats.yml`, and `.version-manifest.json`. Check workflow `permissions:` blocks, third-party GitHub Action pinning (SHA vs. mutable tag), and how `anthropic-sdks-writer[bot]` commits are authenticated and reviewed before tagging a release.

5. **Final Verdict Matrix:**
   - Classify each finding as **Intentional Design**, **Code-Generator Artifact**, or **Rushed Beta Defect**, assigning a confidence level (**High / Medium / Low**) backed by specific `file:line` and commit evidence.
Use code with caution.
Would you like me to:
• Inspect the exact Go schema and plan-modifier files under internal/services/ for a specific resource (such as anthropic_beta_agent, anthropic_beta_tunnel, or anthropic_beta_external_storage)
• Audit the CI/CD workflow and GoReleaser files (.github/workflows/, .goreleaser.yml) for supply-chain and signing controls
Let me know which part of the codebase you want to examine next.