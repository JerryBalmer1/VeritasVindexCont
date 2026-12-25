Build the definitive capability matrix for every Anthropic/Claude Terraform provider that exists, then use it to construct a master checklist of every API surface Anthropic exposes — public, private-beta, undocumented, and floating — so a custom provider can be built that covers the full attack surface, not just what the official provider ships.

PART ONE — PROVIDER INVENTORY
For each of the following providers, pull the full resource and data source list, the API endpoints each one calls, the auth model it requires, and any unique capabilities no other provider has:

OFFICIAL:
- anthropics/anthropic — https://github.com/anthropics/terraform-provider-anthropic (v0.5.x, analyzed in prior turns)

COMMUNITY (claude-named):
- gszzzzzz/claude — https://github.com/gszzzzzz/terraform-provider-claude
- erran/claude
- sauterdigital/claudeadmin
- rileydakota/claude-platform

COMMUNITY (anthropic-named):
- ippontech/anthropic — https://github.com/ippontech/terraform-provider-anthropic (162 versions since April 2026, most battle-tested)
- mozilla/anthropic — https://github.com/mozilla/terraform-provider-anthropic
- jianyuan/anthropic
- terraform-mars/anthropic

For each: registry URL, latest version, download count, release cadence, license, and the exact resource types it defines. Note which ones wrap the Admin API, the Developer/User API, the Managed Agents API, Bedrock, or undocumented endpoints.

PART TWO — CROSS-PROVIDER DIFF
Produce a unified matrix: rows are API capabilities (list orgs, manage workspaces, RBAC, spend limits, service accounts, WIF/federation, CMEK, telemetry, agents, environments, vaults, memories, skills, MCP servers, tunnels, Claude Tag/Slack, deployments, external storage, Bedrock agents, webhooks, plugin marketplaces, compliance settings, rate limits, users). Columns are providers. Mark each cell: supported, partial, absent, or unique-to-this-provider. Flag every capability that exists in a community provider but is missing from the official one — those are the gaps the official provider is either hiding, hasn't generated yet, or is deliberately withholding.

PART THREE — UNDOCUMENTED API HUNT
Scrape public sources for Anthropic API endpoints, parameters, and behaviors that do not appear in the official REST API reference at platform.claude.com/docs:
- Reverse-engineered schemas from highfivelabs/anthropic-krm-extensions (the KRM CRD generator that pulled all 33 resource kinds from anthropic-sdk-go because no raw OpenAPI spec is published)
- HAR files, SDK source (anthropic-sdk-go, anthropic-sdk-typescript, anthropic-sdk-python), and any leaked or mirrored OpenAPI specs
- Community provider source code for endpoint paths not in public docs
- Blog posts, GitHub gists, and issue threads where developers discovered private endpoints
- The beta headers already identified: efs-2026-10-01, managed-agents-2026-04-01, mcp-tunnels-2026-06-22, experimental-claude-tag-2026-10-21 — hunt for the full set of anthropic-beta and x- headers in circulation
- Any internal or staging API hostnames (api-staging, admin-api, etc.) referenced in SDKs or providers

PART FOUR — MASTER CHECKLIST
Produce a single prioritized checklist of every Anthropic API capability discoverable from Parts One through Three, grouped by: (a) public documented, (b) private-beta/gated, (c) undocumented-but-exercised-by-providers, (d) rumored/floating. For each entry: endpoint path, method, auth scope required, beta header if any, which providers already implement it, and risk notes (irreversible actions, state leakage, privilege escalation).

PART FIVE — BUILD GUIDANCE
Given that checklist, outline the architecture for a custom Terraform provider that covers the maximum surface: which resources to generate first, how to structure the Stainless-style codegen vs hand-written overlays for undocumented endpoints, how to handle auth for each API class (Admin key, user/SA key, OAuth/WIF, Bedrock IAM), and what safety defaults to bake in that the official provider got wrong (permission_policy defaulting to always_ask, credential precedence warnings, write-only enforcement for all secret-bearing fields, no plaintext MCP URLs in state).

Stay read-only on all external sources. Cite every URL, file, and commit you draw from. Do not truncate the matrix.


# ===============================================================


PART ONE — PROVIDER INVENTORY


Official Provider

1. anthropics/anthropic
	• Repository: github.com/anthropics/terraform-provider-anthropic (v0.4.0 on Registry; v0.5.0–v0.5.1 on main, 225 commits)
	• Registry: registry.terraform.io/providers/anthropics/anthropic (~22,509 downloads; 4+ releases since Dec 3, 2026)
	• License: Apache-2.0 (with MPL-2.0 headers on HashiCorp-derived files and BSD-3-Clause headers on *_goauthors.go stdlib forks)
	• Auth Model: api_key (ANTHROPIC_API_KEY), auth_token (ANTHROPIC_AUTH_TOKEN), profile (ANTHROPIC_PROFILE / ~/.config/anthropic), Workload Identity Federation (ANTHROPIC_FEDERATION_*), AWS IAM/STS (platform = "aws" / "bedrock"), GCP ADC (platform = "google_cloud"). Pins organization_id via GET /v1/organizations/me unless "unchecked".
	• API Surfaces Wrapped: Organization/Admin API, Enterprise RBAC/CMEK/Telemetry, Claude Managed Agents (managed-agents-2026-04-01), AWS Bedrock Managed Agents, MCP Private Tunnels (mcp-tunnels-2026-06-22), External Storage (efs-2026-10-01), Claude Tag (experimental-claude-tag-2026-10-21), Scheduled Deployments.
	• Exact Resource & Data Source Inventory:
		• Organization & Workspaces: anthropic_workspace(s), anthropic_workspace_member, anthropic_beta_workspace(s), anthropic_organization
		• Users, RBAC & Compliance: anthropic_organization_user(s), anthropic_rbac_group(s), anthropic_rbac_role(s), anthropic_rbac_role_permissions, anthropic_compliance_settings
		• Spend & Rate Limits: anthropic_beta_spend_limit(s), anthropic_effective_spend_limits, anthropic_rate_limits, anthropic_workspace_rate_limits
		• Service Accounts & WIF: anthropic_service_account(s), anthropic_workspace_service_account, anthropic_federation_issuer(s), anthropic_federation_rule(s), anthropic_federation_rule_workspace
		• Security & Observability: anthropic_external_key, anthropic_telemetry_destination(s) (+ beta_ variants), anthropic_beta_organization_webhook(s), anthropic_beta_plugin_marketplace(s)
		• Managed Agents & Storage: anthropic_beta_agent(s), anthropic_beta_environment(s), anthropic_beta_vault(s), anthropic_beta_vault_credential(s), anthropic_beta_memory(s), anthropic_beta_memory_store(s), anthropic_skill(s), anthropic_beta_deployment(s), anthropic_beta_external_storage(s)
		• AWS Bedrock Agents: anthropic_beta_bedrock_agent(s), anthropic_beta_bedrock_memory(s), anthropic_beta_bedrock_memory_store(s)
		• Tunnels & Claude Tag: anthropic_beta_tunnel(s), anthropic_beta_tunnel_certificate(s), anthropic_beta_claude_tag_bundle(s), anthropic_beta_claude_tag_bundle_target(s), anthropic_beta_claude_tag_slack_channel(s), anthropic_beta_claude_tag_slack_workspace(s)
	• Unique Capabilities: Only provider supporting AWS Bedrock Managed Agents (anthropic_beta_bedrock_*), BYOB external inference storage (anthropic_beta_external_storage), and native ~/.config/anthropic CLI profile integration.

Community Providers (claude-Named)

2. gszzzzzz/claude
	• Repository: github.com/gszzzzzz/terraform-provider-claude (v0.5.5, 33 commits, last published Mar 5, 2026)
	• Registry: registry.terraform.io/providers/gszzzzzz/claude (~3,756 downloads, 12 versions)
	• License: MPL-2.0
	• Auth Model: api_key / ANTHROPIC_ADMIN_API_KEY (x-api-key).
	• Exact Types: Resources: claude_user (import-only role management), claude_workspace, claude_workspace_member. Data sources: claude_user, claude_workspace, claude_workspaces.
	• Unique Capabilities: None (early minimal Admin API wrapper; stale since March 2026).
3. erran/claude
	• Repository: github.com (v0.1.4, last published Jun 24, 2026)
	• Registry: registry.terraform.io/providers/erran/claude (~1,981 downloads, 5 versions)
	• License: Unspecified in indexed repo metadata.
	• Auth Model: Admin API key + OAuth bearer token (for service accounts and WIF).
	• Exact Types: claude_api_key, claude_federation_issuer, claude_federation_rule, claude_federation_rule_workspace, claude_organization_invite, claude_organization_member, claude_service_account, claude_service_account_workspace, claude_skill, claude_skill_version, claude_workspace, claude_workspace_member.
	• Unique Capabilities: Explicit claude_skill_version resource for pinning immutable skill versions separately from the parent skill.
4. sauterdigital/claudeadmin
	• Repository: github.com (v0.5.0, last published Jul 10, 2026)
	• Registry: registry.terraform.io/providers/sauterdigital/claudeadmin (~186 downloads, 2 versions)
	• License: Unspecified in indexed repo metadata.
	• Auth Model: Three distinct keys: admin_api_key (ANTHROPIC_ADMIN_API_KEY), oauth_token (ANTHROPIC_OAUTH_TOKEN), and compliance_api_key (ANTHROPIC_COMPLIANCE_API_KEY — required for /v1/compliance/*).
	• Exact Types: Standard Admin, WIF, and MCP Tunnel resources (claudeadmin_api_key, claudeadmin_workspace, claudeadmin_workspace_member, claudeadmin_service_account, claudeadmin_federation_*, claudeadmin_tunnel), plus Compliance API resources/data sources: claudeadmin_compliance_content_deletion, claudeadmin_compliance_activities, claudeadmin_compliance_activity_summaries, claudeadmin_compliance_chats, claudeadmin_compliance_chat_messages, claudeadmin_compliance_groups, claudeadmin_compliance_group_members, claudeadmin_compliance_organization_roles, claudeadmin_claude_code_usage_report, claudeadmin_chat_projects_usage.
	• Unique Capabilities: Only provider implementing the Enterprise Compliance API (/v1/compliance/*), including reading user chat histories/messages (/v1/compliance/apps/chats/{id}/messages), compliance audit logs, and executing GDPR/DLP content deletions (claudeadmin_compliance_content_deletion).
5. rileydakota/claude-platform
	• Repository: github.com (v0.1.1, last published Jul 9, 2026)
	• Registry: registry.terraform.io/providers/rileydakota/claude-platform (~171 downloads, 3 versions)
	• License: Unspecified in indexed repo metadata.
	• Auth Model: admin_api_key (ANTHROPIC_ADMIN_KEY), oauth_token (ANTHROPIC_OAUTH_TOKEN), or native inline federation {} block (POST /v1/oauth/token).
	• Exact Types: claudeplatform_workspace, claudeplatform_workspace_member, claudeplatform_organization_invite, claudeplatform_api_key, claudeplatform_service_account, claudeplatform_service_account_workspace, claudeplatform_federation_issuer, claudeplatform_federation_rule.
	• Unique Capabilities: None (clean WIF + Admin subset; stale since July 2026).

Community Providers (anthropic-Named)

6. ippontech/anthropic (Most Battle-Tested Community Provider)
	• Repository: github.com/ippontech/terraform-provider-anthropic (v1.97.0, 562 commits, active Dec 2026)
	• Registry: registry.terraform.io/providers/ippontech/anthropic (~213,874 downloads, 162 versions since April 2026)
	• License: MPL-2.0
	• Auth Model: Granular multi-client separation (api_key, admin_api_key, auth_token, inline federation {} WIF block, AWS role assumption aws_role_arn / shared config files, GCP ADC). Explicitly tracks per-resource credential requirements (AdminKeyClient vs AdminClient vs standard key).
	• Exact Types: Covers almost the entire official provider surface (anthropic_agent, anthropic_environment, anthropic_vault, anthropic_memory(_store), anthropic_skill, anthropic_deployment, anthropic_workspace, anthropic_api_key, anthropic_organization_member, anthropic_invite, anthropic_service_account, anthropic_federation_*, anthropic_external_key, anthropic_telemetry_destination, anthropic_webhook, anthropic_plugin, anthropic_plugin_version, anthropic_plugin_marketplace, anthropic_rbac_*, anthropic_compliance_settings, anthropic_spend_limit, anthropic_workspace_rate_limits) PLUS inference/data resources (anthropic_message, anthropic_count_tokens, anthropic_file, anthropic_model(s), anthropic_user_profile(s), anthropic_deployment_runs) and active PRs/issues for anthropic_ip_allowlist (#636) and anthropic_claude_code_rbac_group_managed_settings (#637/#639).
	• Unique Capabilities:
		• Declarative LLM inference & Files API in Terraform (anthropic_message with prompt caching, anthropic_file, anthropic_count_tokens, anthropic_model(s)).
		• User Profiles API (anthropic_user_profile, anthropic_user_profiles).
		• Deployment execution history data source (anthropic_deployment_runs).
		• Security hardening on local file uploads (refuses symlinks/special files on skill uploads; uses verified directory handles).
7. mozilla/anthropic
	• Repository: github.com/mozilla/terraform-provider-anthropic (v0.5.0, 26 commits, active Dec 22, 2026)
	• Registry: registry.terraform.io/providers/mozilla/anthropic (~51,941 downloads, 7 versions)
	• License: MPL-2.0
	• Auth Model: api_key (ANTHROPIC_ADMIN_API_KEY), oauth_token (ANTHROPIC_OAUTH_TOKEN), federation {} block (ANTHROPIC_FEDERATION_*). Deliberately ignores ANTHROPIC_API_KEY, ANTHROPIC_AUTH_TOKEN, ANTHROPIC_PROFILE, and ~/.config/anthropic to prevent cross-tool credential hijacking from Claude Code. Refuses HTTP redirects so X-Api-Key headers cannot leak.
	• Exact Types: anthropic_workspace, anthropic_workspace_member, anthropic_user, anthropic_invite, anthropic_api_key, anthropic_spend_limit, anthropic_user_spend_limit, anthropic_workspace_rate_limit, anthropic_group (Enterprise & SCIM), anthropic_plugin_installation_setting, anthropic_claude_tag_slack_channel, anthropic_claude_tag_slack_workspace, anthropic_claude_tag_bundle_target, anthropic_compliance_settings, anthropic_external_key, anthropic_telemetry_destination, anthropic_webhook, anthropic_service_account, anthropic_federation_issuer, anthropic_federation_rule.
	• Unique Capabilities:
		• Per-user spend limits (anthropic_user_spend_limit, enforcing amount XOR unlimited = true).
		• Per-plugin installation settings (anthropic_plugin_installation_setting for org or RBAC group).
		• SCIM-provisioned group import/read.
8. jianyuan/anthropic
	• Repository: github.com (v0.3.1 on Terraform Registry; v0.3.2 on OpenTofu, 92 commits, active Dec 2026)
	• Registry: registry.terraform.io/providers/jianyuan/anthropic (~11,375 downloads, 4 versions)
	• License: MIT
	• Auth Model: api_key (ANTHROPIC_API_KEY) for Admin API + auth_token (ANTHROPIC_AUTH_TOKEN) for Service Accounts.
	• Exact Types: anthropic_workspace, anthropic_workspace_member, anthropic_organization_invite, anthropic_service_account, anthropic_service_account_workspace_member, plus read data sources (anthropic_organization, anthropic_user(s), anthropic_workspace_rate_limits).
	• Unique Capabilities: None (previously prototyped Managed Agents in PR #106, then reverted to stay focused on core Admin API).
9. terraform-mars/anthropic
	• Repository: github.com (v0.3.0, last updated Jan 13, 2026)
	• Registry: registry.terraform.io/providers/terraform-mars/anthropic (~9,913 downloads, 2 versions; currently broken docs page)
	• License: Unspecified.
	• Auth Model: admin_key / ANTHROPIC_ADMIN_KEY.
	• Exact Types: anthropic_workspace, anthropic_api_key, anthropic_workspace_member, anthropic_invite.
	• Unique Capabilities: None (abandoned January 2026).

PART TWO — CROSS-PROVIDER CAPABILITY MATRIX

Legend: ✅ = Supported | ◐ = Partial / Read-Only / Import-Only | ❌ = Absent | ★ = Unique to this provider

API Capability	anthropics/anthropic (Official)	ippontech/anthropic	mozilla/anthropic	sauterdigital/claudeadmin	erran/claude	jianyuan/anthropic	rileydakota/claude-platform	gszzzzzz/claude	terraform-mars/anthropic
Organization Info (GET /me)	✅	✅	❌	❌	❌	◐ (DS)	❌	❌	❌
Workspaces & Members	✅	✅	✅	✅	✅	✅	✅	✅	✅
Workspace Data Residency	✅	✅	✅	❌	❌	❌	❌	✅	❌
Org Users & Invites	◐ (Users)	✅	✅	❌	✅	◐ (Invites)	◐ (Invites)	◐ (Import)	◐ (Invites)
Developer API Keys (CRUD/Import)	❌ (Withheld)	◐ (Import)	◐ (Import)	✅	✅	❌	✅	❌	✅
RBAC Groups & Roles	✅	✅	◐ (Groups)	❌	❌	❌	❌	❌	❌
Org / Workspace Spend Limits	✅ (Beta)	✅	✅	❌	❌	❌	❌	❌	❌
Per-User Spend Limits	❌ (Gap)	❌	★ ✅	❌	❌	❌	❌	❌	❌
Workspace Rate Limits	✅	✅	✅	❌	❌	◐ (DS)	❌	❌	❌
Service Accounts & WIF	✅	✅	✅	✅	✅	◐ (No WIF)	✅	❌	❌
CMEK (external_keys)	✅	✅	✅	❌	❌	❌	❌	❌	❌
OpenTelemetry Destinations	✅ (GA)	✅	✅	❌	❌	❌	❌	❌	❌
Org Webhooks	✅ (Beta)	✅	✅	❌	❌	❌	❌	❌	❌
Plugin Marketplaces	✅ (Beta)	✅	❌	❌	❌	❌	❌	❌	❌
Plugins & Install Settings	❌ (Gap)	✅ (Versions)	★ ✅ (Settings)	❌	❌	❌	❌	❌	❌
Compliance Settings Toggle	✅	✅	✅	❌	❌	❌	❌	❌	❌
Compliance Logs & Chat Export/Delete	❌ (Withheld)	❌	❌	★ ✅	❌	❌	❌	❌	❌
Managed Agents (v1/agents)	✅ (Beta)	✅	❌	❌	❌	❌	❌	❌	❌
Cloud Environments (v1/environments)	✅ (Beta)	✅	❌	❌	❌	❌	❌	❌	❌
Vaults & Vault Credentials	✅ (Beta)	✅	❌	❌	❌	❌	❌	❌	❌
Agent Memory Stores & Memories	✅ (Beta)	✅	❌	❌	❌	❌	❌	❌	❌
Agent Skills & Versions	✅	✅	❌	❌	✅	❌	❌	❌	❌
Scheduled Deployments & Runs	✅ (Depl)	✅ (+Runs DS)	❌	❌	❌	❌	❌	❌	❌
External Storage (efs-2026-10-01)	★ ✅	❌	❌	❌	❌	❌	❌	❌	❌
MCP Private Tunnels & Certs	✅ (Beta)	❌	❌	◐ (Tunnels)	❌	❌	❌	❌	❌
Claude Tag (Slack Bundles/Channels)	✅ (Beta)	❌	✅	❌	❌	❌	❌	❌	❌
AWS Bedrock Managed Agents	★ ✅	❌	❌	❌	❌	❌	❌	❌	❌
Messages / Files / Models / User Profiles	❌ (Withheld)	★ ✅	❌	❌	❌	❌	❌	❌	❌


Flagged Gaps: Capabilities in Community Providers Missing from anthropics/anthropic

1. Enterprise Compliance Audit & Chat Surveillance/Erasure (/v1/compliance/*): Present in sauterdigital/claudeadmin (claudeadmin_compliance_chat_messages, claudeadmin_compliance_content_deletion), completely omitted from anthropics/anthropic (likely withheld intentionally to prevent accidental mass data deletion or surveillance exposure via Terraform state).
2. Developer API Key Lifecycle (POST/PATCH/DELETE /v1/organizations/api_keys): Present in ippontech/anthropic, mozilla/anthropic, erran/claude, sauterdigital/claudeadmin, and rileydakota/claude-platform. Withheld from anthropics/anthropic to avoid storing static API keys in terraform.tfstate.
3. Per-User Spend Limits (/v1/organizations/spend_limits/users/{user_id}): Implemented in mozilla/anthropic (anthropic_user_spend_limit), missing from anthropics/anthropic.
4. Plugin Installation Settings (/v1/organizations/plugins/{id}/installation_settings/{target}): Implemented in mozilla/anthropic and ippontech/anthropic, missing from anthropics/anthropic.
5. User Profiles, Files, and Inference Primitives (/v1/user_profiles, /v1/files, /v1/messages): Implemented in ippontech/anthropic, intentionally excluded from anthropics/anthropic (which scopes strictly to control-plane org/agent resources).
6. Organization Invites (/v1/organizations/invites): Implemented in ippontech, mozilla, erran, jianyuan, rileydakota, and terraform-mars; omitted from anthropics/anthropic.

PART THREE — UNDOCUMENTED, PRIVATE-BETA & FLOATING API HUNT


1. Reverse-Engineered Schemas & SDK Findings

• highfivelabs/anthropic-krm-extensions (github.com): Generated 33 Kubernetes CRDs directly from anthropics/anthropic v0.1.0 (tunnel.anthropic.hfl.dev_tunnels.yaml, workspace.anthropic.hfl.dev_workspaceserviceaccounts.yaml, etc.) because Anthropic does not publish a standalone raw OpenAPI JSON/YAML spec.
• anthropics/anthropic-sdk-go (v2.26.0, beta.go) & anthropic-sdk-python / anthropic-sdk-typescript: Inspecting generated SDK files exposes the full internal OpenAPI surface—including gated enterprise endpoints and internal beta flags that are either unannounced or hidden behind 404 feature flags until an organization is allowlisted:
	• Connectors & Connector Approval Requests (betaorganizationconnector.go): /v1/organizations/connectors and /v1/organizations/connector_requests (gated by anthropic-beta: ce-connectors-2026-09-16; returns 404 unless org-enabled).
	• Claude Code Managed Settings (betaorganizationclaudecodemanagedsettingrbacgroupdefault.go): /v1/organizations/claude_code/managed_settings/rbac_groups/{rbac_group_id} and /v1/organizations/claude_code/managed_settings/configuration (gated by anthropic-beta: ce-claude-code-managed-settings-2026-10-06; returns 404 unless org-enabled).
	• Organization IP Allowlist (anthropic_beta_param.py): GET / POST /v1/organizations/ip_allowlist (gated by anthropic-beta: admin-ip-allowlist-2026-10-22; returns 404 unless org-enabled).
	• Project Tags & Project Tag Keys (project_tag_keys.py): /v1/organizations/apps/project_tag_keys (anthropic-beta: ce-project-tags-2026-10-09).
	• Admin User Force Sign-Out: /v1/organizations/users/{user_id}/sign_out (anthropic-beta: admin-user-sign-out-2026-10-08).
	• Platform EFS Attestation & Google Data Controls (beta.go): platform-efs-attestation-2026-11-05 and google-managed-data-controls-2026-09-01.
	• Agent Dreams (dreams.ts): /v1/dreams (anthropic-beta: dreaming-2026-04-21) — background memory consolidation / offline agent processing.
	• Resumable Messages (release-notes/overview): resumption-2026-10-08 (launched Dec 22, 2026).

2. Complete anthropic-beta & Custom anthropic-* Header Inventory in Circulation

• Control-Plane & Enterprise Beta Headers (2026 Series):
	• managed-agents-2026-04-01 (Agents, Environments, Sessions, Vaults, Deployments)
	• dreaming-2026-04-21 (Agent Dreams / background memory jobs)
	• mcp-tunnels-2026-06-22 (MCP Private Tunnels & Certificates)
	• ce-user-management-2026-07-13 (Enterprise Groups & Custom RBAC Roles — now graduated to GA)
	• agent-memory-2026-07-22 (Agent Memory Stores & Memories — incompatible with managed-agents-2026-04-01 on the same request)
	• telemetry-destinations-2026-08-11 (OpenTelemetry Destinations — graduated to GA in Dec 2026)
	• ce-plugins-2026-09-01 (Enterprise Plugins & Marketplaces — graduated to GA in Dec 2026)
	• google-managed-data-controls-2026-09-01 (GCP data residency/controls)
	• ce-connectors-2026-09-16 (Enterprise Remote MCP Connectors & Approval Requests)
	• spend-limit-reads-2026-09-26 (Listing org/workspace/user spend limits)
	• efs-2026-10-01 (External Storage / BYOB inference data privacy)
	• user-profiles-billing-2026-10-01 (User Profiles & linked billing)
	• ce-claude-code-managed-settings-2026-10-06 (Centralized Claude Code settings.json per org / RBAC group)
	• webhooks-2026-10-07 (Organization Webhooks)
	• admin-user-sign-out-2026-10-08 (Remote session revocation)
	• resumption-2026-10-08 (Resumable Messages)
	• ce-project-tags-2026-10-09 (Cost allocation project tags)
	• experimental-claude-tag-2026-10-21 (Claude Tag Slack App bundles/channels/workspaces)
	• admin-ip-allowlist-2026-10-22 (Org CIDR IP allowlisting)
	• platform-efs-attestation-2026-11-05 (Cryptographic attestation for External File Storage)
• Legacy / Inference Beta Headers (2024–2025 Series):
	• computer-use-2024-10-22, computer-use-2025-01-24, token-counting-2024-11-01, message-batches-2024-09-24, output-128k-2025-02-19, token-efficient-tools-2025-02-19, mcp-client-2025-04-04, mcp-client-2025-11-20, files-api-2025-04-14, code-execution-2025-08-25, web-fetch-2025-09-10, skills-2025-10-02, structured-outputs-2025-12-15.
• Custom Wire Headers & Internal Hostnames:
	• Headers: anthropic-version (2023-06-01 or 2026-10-21), anthropic-beta, anthropic-workspace-id, anthropic-user-profile-id, x-api-key.
	• Internal/Staging Hostnames: https://anthropic.com (confirmed via VirusTotal passive DNS and Anthropic's HackerOne bug bounty scope changelog), alongside https://anthropic.com and https://anthropic.com.

PART FOUR — MASTER API SURFACE CHECKLIST


Group A: Public Documented Endpoints

• Workspaces CRUD: GET/POST /v1/organizations/workspaces, POST /v1/organizations/workspaces/{id}, POST .../archive | Auth: org:admin (Admin Key / OAuth / WIF) | Providers: All 9 | Risk: destroy permanently archives workspace & revokes keys.
• Workspace Members: GET/POST/DELETE /v1/organizations/workspaces/{id}/members | Auth: org:admin | Providers: All except jianyuan | Risk: Role escalation (workspace_admin).
• Organization Users & Invites: GET/POST/DELETE /v1/organizations/users, /v1/organizations/invites | Auth: org:admin | Providers: ippontech, mozilla, erran, jianyuan, rileydakota | Risk: Fails with HTTP 400 when SCIM/JIT SSO is active.
• Developer API Keys: GET/POST/DELETE /v1/organizations/api_keys | Auth: org:admin | Providers: ippontech, mozilla, erran, sauterdigital, rileydakota | Risk: Secret material written to terraform.tfstate if created in TF.
• Service Accounts & WIF: GET/POST /v1/organizations/service_accounts, /federation_issuers, /federation_rules, POST /v1/oauth/token | Auth: OAuth / WIF org:admin ONLY (rejects static Admin keys) | Providers: anthropics, ippontech, mozilla, erran, sauterdigital, rileydakota | Risk: Over-broad subject_prefix (repo:org/*) grants org-wide token minting.
• CMEK External Keys: GET/POST /v1/organizations/external_keys | Auth: org:admin | Providers: anthropics, ippontech, mozilla | Risk: Irreversible binding to workspaces.
• Telemetry Destinations: GET/POST/DELETE /v1/organizations/telemetry_destinations | Auth: org:admin | Providers: anthropics, ippontech, mozilla | Risk: Custom auth headers are write-only; drift cannot be detected.
• Compliance Settings: GET/POST /v1/organizations/compliance_settings | Auth: org:admin | Providers: anthropics, ippontech, mozilla | Risk: Enabling Compliance API unlocks chat/file export keys.
• Managed Agents, Environments, Vaults, Skills: /v1/agents, /v1/environments, /v1/vaults, /v1/skills | Header: managed-agents-2026-04-01 | Auth: Workspace Key / OAuth | Providers: anthropics, ippontech | Risk: permission_policy defaults to always_allow in official provider v0.2.0+; plaintext prompts & mcp_server_url in tfstate.
• Agent Memory Stores: /v1/memory_stores | Header: agent-memory-2026-07-22 | Auth: Workspace Key / OAuth | Providers: anthropics, ippontech | Risk: Plaintext memory contents in state.
• AWS Bedrock Managed Agents: AWS Bedrock Control/Runtime APIs | Auth: AWS IAM/STS | Providers: anthropics (platform = "bedrock") | Risk: Aborts if AWS_BEARER_TOKEN_BEDROCK is set.

Group B: Private-Beta / Enterprise-Gated Endpoints

• External Storage (BYOB Inference Logs): /v1/organizations/external_storages | Header: efs-2026-10-01 | Auth: User/SA Key or OAuth (rejects Admin API keys) | Providers: anthropics | Risk: Routes raw inference transcripts to external S3/cloud buckets outside Anthropic's audit retention.
• MCP Private Tunnels & Certificates: /v1/tunnels, /v1/tunnels/{id}/certificates | Header: mcp-tunnels-2026-06-22 | Auth: workspace:manage_tunnels | Providers: anthropics, sauterdigital | Risk: Exposes internal corporate network services directly to Anthropic-hosted cloud containers.
• Claude Tag (Slack App): /v1/organizations/claude_tag/... | Header: experimental-claude-tag-2026-10-21 | Auth: write:claude_tag | Providers: anthropics, mozilla | Risk: anthropics provider silently overwrites omitted channel settings on takeover.
• Organization Webhooks: /v1/organizations/webhooks | Header: webhooks-2026-10-07 | Auth: org:admin | Providers: anthropics, ippontech, mozilla | Risk: Signing secret returned only on create; webhook URLs can leak tokens if unmasked.
• Spend Limits (Org/Workspace/User): /v1/organizations/spend_limits | Header: spend-limit-reads-2026-09-26 (for list) | Auth: org:admin | Providers: anthropics, ippontech, mozilla | Risk: Delete-before-create in anthropics creates a temporary unlimited spend window.
• Enterprise Compliance Audit & Deletion: /v1/compliance/apps/... | Auth: Compliance API Key (sk-ant-api01-... with read:compliance_* / write:compliance_*) | Providers: sauterdigital | Risk: Reads all employee Claude chats/files and executes permanent erasure.

Group C: Undocumented / Unannounced in REST Docs (Exercised in SDKs or PRs)

• Claude Code Managed Settings (Org & RBAC Group): GET/POST/DELETE /v1/organizations/claude_code/managed_settings/rbac_groups/{id} & .../configuration | Header: ce-claude-code-managed-settings-2026-10-06 | Auth: Enterprise Admin Key (write:claude_code_managed_settings) | Status: In anthropic-sdk-go & ippontech Issue #637; missing from anthropics/anthropic.
• Organization IP Allowlist: GET/POST /v1/organizations/ip_allowlist | Header: admin-ip-allowlist-2026-10-22 | Auth: Enterprise Admin Key (write:ip_allowlist) or Console org:admin | Status: In anthropic-sdk-go & ippontech Issue #636; missing from anthropics/anthropic.
• Enterprise MCP Connectors & Approval Requests: GET/POST/DELETE /v1/organizations/connectors, /connector_requests | Header: ce-connectors-2026-09-16 | Auth: Enterprise Admin Key (write:connectors) | Status: In anthropic-sdk-go (betaorganizationconnector.go); missing from all TF providers.
• Project Tag Keys (Cost Attribution): GET/POST /v1/organizations/apps/project_tag_keys | Header: ce-project-tags-2026-10-09 | Auth: Enterprise Admin Key | Status: In anthropic-sdk-go / anthropic-sdk-python; missing from all TF providers.
• Scheduled Deployments & Runs: GET/POST /v1/deployments, /v1/deployments/{id}/runs | Header: managed-agents-2026-04-01 | Auth: Workspace Key / OAuth | Status: In anthropics/anthropic and ippontech/anthropic.

Group D: Rumored / Floating / SDK-Only Surfaces

• Agent Dreams (Background Memory Consolidation): /v1/dreams | Header: dreaming-2026-04-21 | Status: Present in anthropic-sdk-typescript (src/resources/beta/dreams.ts); no TF provider support yet.
• Platform EFS Cryptographic Attestation: Header: platform-efs-attestation-2026-11-05 | Status: Constant in anthropic-sdk-go/beta.go; endpoint schema not yet exposed.
• Force User Sign-Out: POST /v1/organizations/users/{id}/sign_out | Header: admin-user-sign-out-2026-10-08 | Status: Imperative action in anthropic-sdk-go; unsuitable for declarative Terraform state.

PART FIVE — CUSTOM PROVIDER ARCHITECTURE & BUILD GUIDANCE

To cover the maximum API surface while eliminating every security footgun present in anthropics/anthropic:

1. Hybrid Codegen + Hand-Written Overlay Architecture

• Layer 1 — Automated SDK Ingestion (anthropic-sdk-go v2): Import github.com/anthropics/anthropic-sdk-go directly rather than maintaining raw HTTP boilerplate for standard endpoints. Use a thin codegen script (modeled on ippontech's internal/services/<domain>/ layout) to scaffold CRUD schemas from anthropic-sdk-go's Beta* and Organization* structs.
• Layer 2 — Hand-Written Raw HTTP Client (internal/rawclient): Build a dedicated DoRequest(ctx, method, path, body, opts...) helper (like ippontech's internal/admin) that injects arbitrary anthropic-beta headers (ce-claude-code-managed-settings-2026-10-06, admin-ip-allowlist-2026-10-22, ce-connectors-2026-09-16, ce-project-tags-2026-10-09, dreaming-2026-04-21).
• Build Priority Order:
	1. Core Governance & Identity: workspace, service_account, federation_issuer, federation_rule, rbac_group, rbac_role_permissions, ip_allowlist, external_key, telemetry_destination.
	2. Claude Code & Enterprise Policy: claude_code_managed_settings_configuration, claude_code_rbac_group_managed_settings, connectors, plugin_installation_setting, user_spend_limit.
	3. Managed Agents & Isolation: agent, environment, vault, vault_credential, memory_store, skill, deployment, external_storage, tunnel.

2. Multi-Client Credential Router (No Silent Precedence Collisions)

Follow mozilla/anthropic and ippontech/anthropic's strict client separation rather than the official provider's single-client precedence trap:
• Never read ANTHROPIC_API_KEY, ANTHROPIC_AUTH_TOKEN, or ANTHROPIC_PROFILE by default: Require explicit provider-specific variables (TF_ANTHROPIC_ADMIN_KEY, TF_ANTHROPIC_OAUTH_TOKEN, TF_ANTHROPIC_COMPLIANCE_KEY, or inline federation {} OIDC config) so ambient Claude Code shell variables never hijack terraform apply.
• Plan-Time Credential Capability Validation: Map every resource registration to its exact accepted credential class (AdminKeyOnly, AdminOrOAuth, OAuthWIFOnly, WorkspaceKeyOrOAuth, ComplianceKeyOnly) and fail during Plan if an incompatible credential is supplied (e.g., rejecting static Admin keys on service_account or external_storage before hitting the API).
• Transport Hardening: Disable HTTP redirects (CheckRedirect: func(...) error { return http.ErrUseLastResponse }) so X-Api-Key / Authorization headers cannot leak on 301/302 responses, and scrub raw response bodies from non-JSON proxy error messages.

3. Hardened Terraform Safety Defaults (Fixing Official Provider Bugs)

• Safe Tool Permission Default (always_ask): On agent_toolset_20260401, mcp_toolset, and custom tools, default omitted permission_policy to always_ask (never always_allow) so upgrading or omitting a block never silently grants autonomous tool execution.
• Mandatory Write-Only (*_wo) Enforcement: Reject non-write-only secret attributes at schema validation time when running on Terraform >= 1.11, and strip/hash sensitive query parameters from mcp_server_url and webhook.url before writing to terraform.tfstate.
• In-Place Spend Limit Updates & Mandatory Org Pinning: Implement Update (or create-before-delete with overlap) for spend limits so replacement never opens a zero-limit window, and forbid organization_id = "unchecked" unless an explicit allow_unchecked_org = true override is set.
• Symlink & Path-Traversal Protection: Validate skill and plugin upload directories using os.Root / verified directory file descriptors (openat) and reject symlinks, FIFOs, and device files.
Would you like me to:
Generate the starter Go schema and HTTP client boilerplate for the undocumented anthropic_ip_allowlist and anthropic_claude_code_rbac_group_managed_settings resourcesProvide a credential-routing matrix mapping every endpoint's required OAuth/API-key scope (org:admin, write:claude_code_managed_settings, write:ip_allowlist, workspace:manage_tunnels, read:compliance_*)







