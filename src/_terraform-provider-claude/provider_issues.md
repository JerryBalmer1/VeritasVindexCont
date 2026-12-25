Based on the live repository (v0.5.0 on main, updated December 2026) and official platform documentation, there are no obfuscated backdoors, malicious binaries, or unauthorized telemetry endpoints in anthropics/terraform-provider-anthropic.
However, inspecting the codebase, changelog, and beta schemas surfaces several severe operational traps, privilege-escalation/exposure vectors, silent takeover/policy-loosening behaviors, and gated/undocumented beta endpoints.
(Note: Because GitHub's dynamic code viewer does not expose raw line-by-line AST indices over web search, direct links are anchored to the exact repository files, release notes, and official documentation sections.)

1. High-Risk & "Fucked-Up" Findings (Ranked by Severity)


🔴 HIGH: Upgrade Policy-Loosening Footgun (always_ask \(\rightarrow \) always_allow)

• What happens: Prior to v0.2.0 (2026-12-15), omitting permission_policy on an anthropic_beta_agent toolset left existing policies intact. Starting in v0.2.0, omitting permission_policy on agent_toolset_20260401 silently resets tool execution permissions to always_allow on the next terraform apply (whereas mcp_toolset defaults to always_ask).
• Why it’s dangerous: An agent previously restricted to human-in-the-loop confirmation (always_ask) can be silently upgraded to autonomous tool execution (always_allow) during a routine provider bump unless every tool block explicitly sets permission_policy or uses ignore_changes.
• Evidence: CHANGELOG.md (v0.2.0 Breaking Changes).

🔴 HIGH: Silent Credential Precedence & Cross-Tool Hijacking

• What happens: When platform = "anthropic", the provider resolves ANTHROPIC_API_KEY and ANTHROPIC_AUTH_TOKEN before checking ANTHROPIC_PROFILE or saved ant auth login profiles—and emits zero warning when an ambient shell variable overrides a configured login profile.
• Why it’s dangerous: Engineers running Claude Code or local scripts routinely export ANTHROPIC_API_KEY in their terminal. Running terraform plan or apply silently authenticates with that ambient shell key instead of the intended Terraform profile.
• Evidence: README.md & Authentication Docs.

🔴 HIGH: Plaintext Infrastructure Topology & Prompt Exposure in terraform.tfstate

• What happens: While write-only attributes (*_wo, requiring Terraform \(\ge 1.11\)) keep vault secrets and GitHub repo tokens out of state, the provider persists sensitive operational data in plain text inside terraform.tfstate:
	• MCP Server URLs: All mcp_server_url fields on anthropic_beta_agent and anthropic_beta_vault_credential (including embedded query tokens) are written to state—including for unmanaged agents pulled via the anthropic_beta_agents list data source.
	• System Prompts & Skill Payloads: Full system prompts, multi-agent routing instructions, and inline anthropic_skill files are stored unencrypted in state.
	• Private Tunnel Topologies: Internal runner domains (anthropic_beta_tunnel) and certificate fingerprints (anthropic_beta_tunnel_certificate) are saved in state.
• Evidence: How the Provider Behaves Docs & Operations Docs.

🟠 MEDIUM-HIGH: Recent TF_LOG=TRACE Secret Leak Hotfix (main.go)

• What happens: Commit history on main shows a security hotfix (fix(logging): keep secrets out of TF_LOG=TRACE output, committed Dec 17, 2026) targeting main.go.
• Why it’s dangerous: Early beta versions (v0.1.0–v0.3.0) risked leaking raw authorization headers or write-only secret payloads into CI logs whenever TF_LOG=TRACE was enabled.
• Evidence: main.go commit history.

🟠 MEDIUM-HIGH: Temporary Zero-Spend-Limit Window on Replacement (anthropic_beta_spend_limit)

• What happens: Changing scope or period on anthropic_beta_spend_limit forces a delete-before-create replacement. If the create call fails or is interrupted, the organization or workspace is left with no spend limit at all until a subsequent terraform apply succeeds.
• Evidence: docs/resources/beta_spend_limit.md.

🟠 MEDIUM: Cross-Org State Corruption Bug (Fixed in v0.3.0) & unchecked Bypass

• What happens: Prior to v0.3.0 (2026-12-16), switching organization_id and credentials caused Terraform to silently drop existing organization resources from state and recreate them in the new org. While v0.3.0 now halts with "Resource belongs to another organization", this check is completely bypassed when organization_id = "unchecked", for RBAC groups/members, or for un-updated v0.1.0 resources.
• Evidence: CHANGELOG.md (v0.3.0).

🟠 MEDIUM: Single-Use GitHub Actions OIDC Failure & Local Disk Token Caching

• What happens: Using WIF environment variables (ANTHROPIC_FEDERATION_RULE_ID, ANTHROPIC_IDENTITY_TOKEN_FILE) directly in GitHub Actions causes terraform apply to fail mid-run because Terraform opens two separate plugin connections (plan and apply), and Anthropic's token-exchange endpoint rejects the single-use GitHub OIDC JWT on the second connection.
• Side Effect: Users must write a profile JSON file to ~/.config/anthropic/configs/<name> so the provider caches the exchanged short-lived bearer token on disk—where any co-resident Terraform provider or local-exec script can read it.
• Evidence: Authentication Docs.

🟡 MEDIUM: Silent Slack Channel Takeover & One-Way KMS/Archive Destruction

• Silent Takeover (anthropic_beta_claude_tag_slack_channel): Applying against an existing Slack channel silently takes ownership and wipes omitted attributes (enabled, instructions, model, environment_id, guest_policy) without showing deletions in terraform plan.
• Irreversible CMEK (anthropic_external_key): Binding an external KMS key to a workspace is permanent—it cannot be detached or deleted even after archiving the workspace.
• One-Way Archival: terraform destroy on anthropic_workspace, anthropic_service_account, anthropic_federation_issuer, anthropic_federation_rule, or anthropic_beta_agent permanently archives the entity and revokes associated Developer API keys.
• Pre-v0.3.0 State Breakage: Upgrading from v0.1.0 causes terraform state show to output nothing and terraform show to fail until terraform apply -refresh-only is run.

2. Hostile-Code, Dependencies & Telemetry Review

• Code Generation & Dependencies: Generated by Stainless (anthropic-sdks-writer[bot]) around Anthropic's official Go SDK (https://github.com v2.26.0 in go.mod) and terraform-plugin-framework.
• Embedded Schemas & Stdlib Forks: No raw OpenAPI/Swagger JSON/YAML files are checked into the repo; schemas live as generated Go structs in internal/services/. Per NOTICE, internal/apijson/*_goauthors.go and internal/apiform/*_goauthors.go contain BSD-3-Clause adapted forks of Go's encoding/json and mime/multipart to handle tri-state (null vs. omitted) JSON serialization.
• Obfuscation, Binaries & Telemetry: None detected. All code in internal/, scripts/, and tools/ is readable Go/shell source. Unlike the claude CLI, the Terraform provider sends no usage telemetry or phone-home requests outside https://anthropic.com (or your configured base_url / AWS / GCP endpoints).
• Supply-Chain / Lookalike Warning: Both README.md and SECURITY.md warn that Terraform runs provider binaries as local processes with full access to environment variables and ~/.config/anthropic, meaning any typosquatted provider can exfiltrate all Anthropic credentials.

3. Resource Inventory & Documented vs. Undocumented API Matrix

The provider injects mandatory anthropic-beta headers on beta resources and exposes several private-beta, allowlist-only, or undocumented endpoints missing from the standard public REST API reference:

Resource / Data Source Group	Terraform Types (Resources & Data Sources)	API Endpoint(s) & Beta Header	Required Auth	Public Docs Status
Workspaces & Org	anthropic_workspace(s), anthropic_workspace_member, anthropic_organization	/v1/organizations/workspaces /v1/organizations/workspaces/{id}/members /v1/organizations/me	org:admin (Admin API key or OAuth/WIF)	Documented (Public Admin API)
Beta Workspace & External Storage (BYOB)	anthropic_beta_workspace(s) anthropic_beta_external_storage(s)	/v1/organizations/workspaces (with inference_data_privacy) /v1/organizations/external_storages Header: efs-2026-10-01	User/Service Account API key or OAuth (Admin API keys explicitly rejected for inference_data_privacy)	⚠️ Private Beta / Gated (Requires Anthropic org allowlisting; inference_data_privacy missing from public docs)
Users, RBAC & Compliance	anthropic_organization_user(s), anthropic_rbac_group(s), anthropic_rbac_role(s), anthropic_rbac_role_permissions, anthropic_compliance_settings	/v1/organizations/users /v1/organizations/rbac/... /v1/organizations/compliance_settings	org:admin	Partially Documented (Enterprise-gated RBAC/Compliance)
Spend & Rate Limits	anthropic_beta_spend_limit(s), anthropic_effective_spend_limits, anthropic_rate_limits, anthropic_workspace_rate_limits	/v1/organizations/spend_limits /v1/organizations/workspaces/{id}/rate_limits	org:admin	Documented (Admin API)
Service Accounts & WIF	anthropic_service_account(s), anthropic_workspace_service_account, anthropic_federation_issuer(s), anthropic_federation_rule(s), anthropic_federation_rule_workspace	/v1/organizations/service_accounts /v1/organizations/federation_issuers /v1/organizations/federation_rules /v1/oauth/token	OAuth / WIF (org:admin) — rejects static API keys	Documented (Enterprise WIF API)
CMEK & Telemetry	anthropic_external_key, anthropic_telemetry_destination(s) (+ beta_ variants)	/v1/organizations/external_keys /v1/organizations/telemetry_destinations	org:admin	Documented (Enterprise Security/Observability)
Org Webhooks & Plugins	anthropic_beta_organization_webhook(s), anthropic_beta_plugin_marketplace(s)	/v1/organizations/webhooks /v1/organizations/plugin_marketplaces	org:admin	Gated / Beta
Claude Managed Agents	anthropic_beta_agent(s), anthropic_beta_environment(s), anthropic_beta_vault(s), anthropic_beta_vault_credential(s), anthropic_beta_memory(s), anthropic_beta_memory_store(s), anthropic_skill(s)	/v1/agents, /v1/environments, /v1/vaults, /v1/memories, /v1/skills Header: managed-agents-2026-04-01	Workspace API key or OAuth (org:admin / workspace scope)	Documented (Public Beta)
Bedrock Managed Agents	anthropic_beta_bedrock_agent(s), anthropic_beta_bedrock_memory(s), anthropic_beta_bedrock_memory_store(s)	AWS Bedrock Agent Control/Runtime APIs (platform = "bedrock")	AWS IAM / STS (aws_profile or default chain; aborts if AWS_BEARER_TOKEN_BEDROCK is set)	Documented (AWS Bedrock integration)
Scheduled Deployments	anthropic_beta_deployment(s)	/v1/deployments (GitHub repo mounts & cron schedules)	Workspace API key or OAuth	⚠️ Undocumented / Private Beta (Present in schema; absent from public REST API docs)
MCP Private Tunnels	anthropic_beta_tunnel(s), anthropic_beta_tunnel_certificate(s)	/v1/tunnels, /v1/tunnels/{id}/certificates Header: mcp-tunnels-2026-06-22	workspace:manage_tunnels	⚠️ Allowlist-Only / Undocumented (Requires org enablement by Anthropic)
Claude Tag (Slack Bot)	anthropic_beta_claude_tag_bundle(s), anthropic_beta_claude_tag_bundle_target(s), anthropic_beta_claude_tag_slack_channel(s), anthropic_beta_claude_tag_slack_workspace(s)	/v1/organizations/claude_tag/... Header: experimental-claude-tag-2026-10-21	read:claude_tag / write:claude_tag	⚠️ Experimental / Enterprise-Only (capp_, btgt_, slch_, slws_ IDs)


4. Credential Flow & Leak Risk Diagram

text
[Credential Lookup Chain] (When platform = "anthropic")
  1. Provider block: api_key / auth_token / profile
  2. Env Var: ANTHROPIC_API_KEY         ──┐
  3. Env Var: ANTHROPIC_AUTH_TOKEN      ──┼──► [HIGH RISK] Silently overrides CLI login w/o warning
  4. Env Var: ANTHROPIC_PROFILE         ──┤
  5. Env Vars: ANTHROPIC_FEDERATION_*   ──┼──► [CI BREAKAGE] Single-use GitHub OIDC JWT fails on apply
  6. Disk: ~/.config/anthropic/         ──┘    [LOCAL RISK] Readable by any TF provider/provisioner
        │
        ▼
[Provider Process (Go binary)]
  ├──► Verifies organization_id via GET /v1/organizations/me (skipped if "unchecked")
  ├──► Note: Admin API keys FAIL on inference_data_privacy (requires user/SA key or OAuth)
  ├──► [FIXED in v0.5.0] TF_LOG=TRACE previously risked logging raw headers/secrets
  │
  ├──► Outbound Targets:
  │      ├── platform = "anthropic"    ──► api.anthropic.com (or custom base_url)
  │      ├── platform = "aws"          ──► AWS IAM/STS + Claude Platform on AWS
  │      ├── platform = "google_cloud" ──► GCP ADC + Claude Models on GCP
  │      └── platform = "bedrock"      ──► AWS Bedrock (aborts if AWS_BEARER_TOKEN_BEDROCK set)
  │
  └──► [Terraform State (terraform.tfstate)]
         ├── Write-only args (*_wo)    ──► Omitted from state (Requires Terraform >= 1.11)
         ├── Tunnel auth tokens        ──► Omitted from state (Must retrieve via Console/API)
         └── [LEAK VECTORS] Plaintext in state:
               • All agent & vault mcp_server_url values (even via list data sources)
               • Agent system prompts & inline anthropic_skill file contents
               • Internal tunnel domains & certificate SHA-256 fingerprints
Use code with caution.

5. Direct Reference Links

• Entrypoint & Trace Logging Security Fix: main.go
• Provider Auth, Platform Routing & Org Pinning: internal/provider.go
• Release Notes & Breaking Security/Behavior Changes: CHANGELOG.md & GitHub Releases
• Security Policy & Licensing Notices: SECURITY.md, NOTICE, go.mod
• Official Provider Documentation: Authentication, Behavior, Operations